-- App MM Team — Loja: modo de uso dos produtos + carrinho/pedidos (19/12/2026)
-- Executar no SQL Editor do Supabase, projeto app-mm-team. Idempotente:
-- pode rodar mais de uma vez sem duplicar nem apagar pedidos.
-- Pré-requisitos: loja-glp1-postural.sql (shop_products) e
-- rls-avaliacao.sql (is_trainer/current_profile_id) já executados.
--
-- O pedido NASCE na Edge Function do site (service key do projeto do app),
-- nunca direto pelo aluno: por isso aluno só LÊ os próprios pedidos aqui.
-- Preço, desconto de cupom e baixa de estoque são conferidos no servidor.

-- ---------------------------------------------------------------------------
-- 1) Modo de uso (instructions) em shop_products
-- ---------------------------------------------------------------------------
alter table public.shop_products
  add column if not exists instructions text;

-- Textos genéricos e seguros por categoria, sem promessa médica.
-- A dose é sempre a do rótulo do fabricante.
update public.shop_products p set
  instructions = v.instructions,
  updated_at = now()
from (values
  ('Feel Good Feel Protein 900g - Chocolate',
   'Misture 1 dose (conforme o rótulo) em água ou leite. Pode usar depois do treino ou entre as refeições, dentro do seu plano alimentar. Não substitui uma refeição completa sem orientação. Em caso de alergia ou restrição alimentar, confira o rótulo e fale com o treinador/nutricionista.'),
  ('Profit Isolate Beef Protein 910g - Orange Juice',
   'Misture 1 dose (conforme o rótulo) em água ou leite. Pode usar depois do treino ou entre as refeições, dentro do seu plano alimentar. Não substitui uma refeição completa sem orientação. Em caso de alergia ou restrição alimentar, confira o rótulo e fale com o treinador/nutricionista.'),
  ('Profit Isolate Beef Protein 910g - Morango com Maracujá',
   'Misture 1 dose (conforme o rótulo) em água ou leite. Pode usar depois do treino ou entre as refeições, dentro do seu plano alimentar. Não substitui uma refeição completa sem orientação. Em caso de alergia ou restrição alimentar, confira o rótulo e fale com o treinador/nutricionista.'),
  ('Profit Anabolic Mass 28500',
   'Misture 1 dose (conforme o rótulo) em água ou leite, entre as refeições, dentro do seu plano alimentar. É um complemento calórico: a quantidade por dia depende da sua dieta. Não substitui uma refeição completa sem orientação. Em caso de alergia ou restrição alimentar, confira o rótulo e fale com o treinador/nutricionista.'),
  ('ASR Labs Acabou o Amor Pré-Workout 300g',
   'Use 1 dose (conforme o rótulo) diluída em água, 20 a 30 minutos antes do treino. Contém cafeína: não exceda a dose do rótulo, evite usar à noite e não combine com outros produtos com cafeína sem orientação. Gestantes, menores de idade e pessoas com pressão alta ou outra condição de saúde devem consultar um profissional de saúde antes de usar.'),
  ('Feel Fire Pré-Workout 210g',
   'Use 1 dose (conforme o rótulo) diluída em água, 20 a 30 minutos antes do treino. Contém cafeína: não exceda a dose do rótulo, evite usar à noite e não combine com outros produtos com cafeína sem orientação. Gestantes, menores de idade e pessoas com pressão alta ou outra condição de saúde devem consultar um profissional de saúde antes de usar.'),
  ('Profit Insane Extreme Pré-Workout',
   'Use 1 dose (conforme o rótulo) diluída em água, 20 a 30 minutos antes do treino. Contém cafeína: não exceda a dose do rótulo, evite usar à noite e não combine com outros produtos com cafeína sem orientação. Gestantes, menores de idade e pessoas com pressão alta ou outra condição de saúde devem consultar um profissional de saúde antes de usar.'),
  ('Fullife Thermo Cutter Slim 210g - Tangerina',
   'Use 1 dose (conforme o rótulo) diluída em água, pela manhã ou antes do treino. Contém cafeína: não exceda a dose do rótulo, evite usar à noite e não combine com outros produtos com cafeína sem orientação. Gestantes, menores de idade e pessoas com pressão alta ou outra condição de saúde devem consultar um profissional de saúde antes de usar.')
) as v(name, instructions)
where p.name = v.name;

-- ---------------------------------------------------------------------------
-- 2) Pedidos da loja (shop_orders)
--    items: [{product_id, name, category, price_cents, quantity,
--             line_total_cents}] — preço congelado do banco na criação.
--    delivery_address: {rua, numero, bairro, cidade, cep, referencia}
--    (só quando fulfillment='entrega'; retirada grava null).
--    Frete NÃO entra no total: freight_note avisa que é a combinar
--    no WhatsApp.
-- ---------------------------------------------------------------------------
create table if not exists public.shop_orders (
  id bigint generated always as identity primary key,
  order_nsu text not null unique,
  student_id uuid references public.profiles(id) on delete set null,
  customer_name text,
  customer_whatsapp text,
  items jsonb not null default '[]'::jsonb,
  subtotal_cents int not null check (subtotal_cents >= 0),
  discount_cents int not null default 0 check (discount_cents >= 0),
  total_cents int not null check (total_cents >= 0),
  coupon_code text,
  coupon_percent int check (coupon_percent is null or coupon_percent between 1 and 90),
  fulfillment text not null check (fulfillment in ('retirada', 'entrega')),
  delivery_address jsonb,
  freight_note text,
  status text not null default 'aguardando'
    check (status in ('aguardando', 'pago', 'retirado', 'entregue', 'cancelado')),
  payment_method text,
  payment_provider text,
  payment_id text,
  checkout_url text,
  expires_at timestamptz,
  last_payment_check timestamptz,
  paid_at timestamptz,
  fulfilled_at timestamptz,
  cancelled_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists shop_orders_status_created_idx
  on public.shop_orders (status, created_at desc);
create index if not exists shop_orders_student_idx
  on public.shop_orders (student_id, created_at desc);

-- updated_at sempre fresco, mesmo em update manual pelo painel/SQL.
create or replace function public.shop_orders_touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists shop_orders_touch_updated_at on public.shop_orders;
create trigger shop_orders_touch_updated_at
  before update on public.shop_orders
  for each row execute function public.shop_orders_touch_updated_at();

-- ---------------------------------------------------------------------------
-- 3) RLS: treinador tudo; aluno só lê os próprios pedidos.
--    Sem insert/update/delete para aluno — pedido nasce e muda de status
--    só pela Edge Function (service key, que ignora RLS).
-- ---------------------------------------------------------------------------
alter table public.shop_orders enable row level security;

drop policy if exists "trainer tudo shop_orders" on public.shop_orders;
create policy "trainer tudo shop_orders" on public.shop_orders
  for all to authenticated
  using (public.is_trainer()) with check (public.is_trainer());

drop policy if exists "aluno le proprios shop_orders" on public.shop_orders;
create policy "aluno le proprios shop_orders" on public.shop_orders
  for select to authenticated
  using (student_id = public.current_profile_id());

grant select, insert, update, delete on public.shop_orders to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- Conferência rápida após executar:
select
  (select count(*) from public.shop_products where instructions is not null)
    as produtos_com_modo_de_uso,
  (select count(*) from public.shop_orders) as pedidos;
