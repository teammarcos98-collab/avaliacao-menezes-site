# MM Team — GitHub Pages (HTML único) + Supabase Edge Function

Arquitetura gratuita e sem cartão:

```text
GitHub Pages (repositório público separado, branch main, pasta root)
  index.html único (CSS/JS embutidos, visões internas por #/rota)
        |
        | HTTPS + CORS (somente URL pública da função no HTML)
        v
Supabase Edge Function "api"
  https://SEU_PROJECT_REF.supabase.co/functions/v1/api
        |
        +--> Supabase Postgres (mesmas tabelas do Railway)
        +--> Supabase Storage privado (fotos/resultados)
        +--> InfinitePay Checkout Integrado ($tropasm)
        +--> WhatsApp Meta Cloud API (opcional; sem ela, log no painel)
```

O Railway atual **não é alterado** por esta migração e continua como fallback
até o novo endereço passar nos testes reais.

## Por que um repositório público separado?

- No GitHub Free, Pages publica a partir de repositório **público**; o
  repositório atual do projeto é privado.
- Tornar o repositório atual público exporia também `src/`, `supabase/`,
  testes e histórico. Não há segredos versionados, mas não é necessário
  expor o código do backend.
- O repositório público do site deve conter somente:
  - `index.html` (obrigatório, na raiz);
  - `.nojekyll` (recomendado);
  - `README.md` (opcional);
  - `.github/workflows/cron.yml` (opcional, para lembretes/consulta).
- Tudo que está no `index.html` é público por natureza. Ele contém apenas a
  URL pública da Edge Function. **Nunca** coloque nele chave da InfinitePay,
  chave secreta/service_role do Supabase, token do WhatsApp ou senha.

Sugestão de nome do repositório público: `avaliacao-menezes-site`.
Com a conta atual, o endereço ficaria:
`https://teammarcos98-collab.github.io/avaliacao-menezes-site/`
(confirme o nome escolhido antes de configurar `BASE_URL`).

## 1) Preparar a Edge Function no Supabase

Projeto Supabase atual do site: ref `nqttuefcealhideigpng`.
URL pública esperada da função:
`https://nqttuefcealhideigpng.supabase.co/functions/v1/api`

Pré-requisitos já existentes em produção: tabelas de `supabase/schema.sql`,
bucket privado `avaliacao-fotos`, RLS sem policies públicas e grants de
`service_role`. Se for um projeto novo, rode `supabase/schema.sql` no SQL
Editor antes do deploy.

### Opção A — Supabase CLI (recomendada)

```bash
supabase login
supabase link --project-ref nqttuefcealhideigpng
supabase functions deploy api --project-ref nqttuefcealhideigpng
```

O arquivo `supabase/config.toml` já define, só para esta função:

```toml
[functions.api]
verify_jwt = false
```

Isso é necessário porque a função tem rotas públicas, webhook da InfinitePay
e autenticação própria do painel. As rotas `/admin/*` continuam exigindo
sessão válida no código.

### Opção B — Dashboard do Supabase

1. Abra **Edge Functions → Deploy a new function / Create function**.
2. Nome exato: `api`.
3. Cole o conteúdo de `supabase/functions/api/index.ts`.
4. Desative **Verify JWT** para esta função.
5. Deploy.

## 2) Configurar os secrets da função

No Dashboard: **Edge Functions → Secrets** (ou `supabase secrets set ...`).
Cole os valores diretamente lá; **não envie segredos pelo chat nem commite**.

| Secret | Valor |
|---|---|
| `BASE_URL` | URL pública do GitHub Pages, sem barra final. Ex.: `https://teammarcos98-collab.github.io/avaliacao-menezes-site` |
| `FRONT_SINGLE_PAGE` | `true` |
| `ALLOWED_ORIGINS` | `https://teammarcos98-collab.github.io` |
| `INFINITEPAY_HANDLE` | `tropasm` |
| `INFINITEPAY_API_KEY` | chave de API da conta InfinitePay **$tropasm** |
| `TRAINER_WHATSAPP_NUMBER` | `5561991836535` |
| `PENDING_MINUTES` | `15` |
| `CRON_SECRET` | um segredo longo gerado por você |
| `SUPABASE_STORAGE_BUCKET` | `avaliacao-fotos` (opcional; já é o padrão) |
| `API_BASE_URL` | opcional; só se a URL pública da função for diferente da derivada da requisição |
| `WHATSAPP_TOKEN` | opcional, Meta Cloud API |
| `WHATSAPP_PHONE_NUMBER_ID` | opcional, Meta Cloud API |
| `WHATSAPP_TEMPLATE_NAME` | opcional; padrão `mm_avaliacao_confirmacao` |
| `PAYMENT_POLL_INTERVAL_MS` | opcional; padrão `60000` |

Não crie secrets começando com `SUPABASE_`: `SUPABASE_URL` e a chave
secreta/service_role já são injetadas automaticamente pela plataforma na
Edge Function.

Atenção à chave da InfinitePay: a chave criada anteriormente foi exibida uma
única vez e está mascarada no Railway, então pode não ser copiável. Se não
tiver a chave guardada, crie uma **nova** API Key na conta $tropasm
(Checkout → Configurações → API Keys), copie na hora e cole somente nos
secrets do Supabase. Depois do teste, revogue a antiga se ela não for mais
usada pelo Railway.

## 3) Apontar o HTML único para a função

No `index.html` da raiz deste repositório, troque somente:

```js
API_BASE_URL: "https://SEU_PROJECT_REF.supabase.co/functions/v1/api"
```

por:

```js
API_BASE_URL: "https://nqttuefcealhideigpng.supabase.co/functions/v1/api"
```

Depois sincronize a cópia pública:

```bash
npm run sync:github-pages
```

O script atualiza `github-pages/index.html`, cria `.nojekyll` e preserva uma
`API_BASE_URL` já configurada na cópia.

## 4) Publicar no GitHub Pages

1. Crie um repositório **público** separado, por exemplo
   `avaliacao-menezes-site`.
2. Copie para a **raiz** dele o conteúdo de `github-pages/`:
   `index.html`, `.nojekyll`, `README.md` e, se quiser, `.github/`.
3. Commit na branch **`main`**.
4. No repositório público: **Settings → Pages → Build and deployment**.
5. Source: **Deploy from a branch**.
6. Branch: **`main`**; pasta: **`/ (root)`**. Salve.
7. Aguarde a URL do Pages aparecer e abra o site.

Atualizações futuras: edite o `index.html` da raiz do repositório privado,
rode `npm run sync:github-pages`, copie `github-pages/index.html` para o
repositório público e faça commit na `main`. O Pages republica sozinho.

## 5) Cron gratuito (lembrete, expiração e consulta de pagamento)

Edge Function não tem processo contínuo. O webhook aprova o pagamento e as
telas de retorno/área do cliente também consultam `payment_check`, mas o
lembrete de 1h e a varredura de pendentes precisam de chamada periódica a:

```text
POST https://nqttuefcealhideigpng.supabase.co/functions/v1/api/cron
Header: X-Cron-Secret: <CRON_SECRET>
```

A cópia pública inclui `.github/workflows/cron.yml` (a cada 5 minutos).
Para ativar, no repositório público crie em **Settings → Secrets and
variables → Actions**:

- secret `MM_API_BASE_URL` = `https://nqttuefcealhideigpng.supabase.co/functions/v1/api`
- secret `MM_CRON_SECRET` = o mesmo valor do secret `CRON_SECRET` do Supabase

Sem esses secrets, o workflow termina sem fazer nada. Agendamentos do GitHub
Actions podem atrasar alguns minutos; trate o lembrete como “cerca de 1h
antes”, não como garantia de minuto exato.

## 6) Testes antes de divulgar o novo link

1. Abra `https://nqttuefcealhideigpng.supabase.co/functions/v1/api/config`
   e confira `demoPayments:false` (com a chave real configurada).
2. Abra o GitHub Pages: calendário visível, feriados em vermelho/bloqueados,
   janela de 3 meses e botão de WhatsApp.
3. Entre em `#/admin` com a **mesma senha atual** do painel (o banco é o
   mesmo do Railway). Confira agenda, histórico e avaliações online.
4. Faça um teste real controlado presencial de **R$ 40 no Pix**: pague,
   volte para `#/retorno?...` e confira aprovação automática no painel, sem
   comprovante. Cancele a reserva de teste depois.
5. Faça um teste real controlado online de **R$ 90** (ou valide primeiro com
   fotos de teste e pagamento real somente com autorização do treinador):
   confira fotos só no painel, resultado e download do cliente.
6. Teste cartão em pelo menos um dos fluxos.
7. Só depois divulgue o novo link e considere tirar o site antigo/Railway
   do ar. Links de checkout antigos continuam apontando para o retorno do
   Railway; reservas novas pelo Pages apontam para `#/retorno`.

## Limites e lacunas conhecidos

- **Supabase Free** pode pausar o projeto após período sem atividade e tem
  quotas de banco, storage e invocações. Uso regular do site mantém atividade,
  mas monitore o dashboard.
- **GitHub Pages** é hospedagem estática pública. Confira os termos do GitHub
  para uso comercial/transacional; se houver restrição para o caso, o front
  pode ser movido sem mudar a Edge Function.
- Sem domínio próprio, o endereço é o `github.io` do repositório.
- O token do painel fica em `sessionStorage` no modo Pages (cookie de
  terceiros pode ser bloqueado). Fechar a aba encerra esse armazenamento;
  a sessão no servidor expira em 12h.
- A reserva ainda usa “verifica vaga e depois insere”, sem trava única no
  banco para o mesmo horário; em corrida simultânea raríssima, o painel pode
  precisar cancelar uma duplicidade. Uma constraint/RPC transacional é a
  melhoria recomendada.
- WhatsApp automático continua dependendo de número/templates aprovados na
  Meta Cloud API. Sem isso, as notificações ficam no log do painel e o botão
  público de WhatsApp continua funcionando.
