// ============================================================
// MM Team — Loja (Edge Function enxuta, separada da `api`)
// ------------------------------------------------------------
// Só as rotas da loja do app, para deploy fácil pelo editor do
// Supabase (a `api` do site tem ~200KB e não precisa ser tocada;
// agendamento/online continuam nela, intactos).
//   POST /order                 cria pedido + checkout InfinitePay
//   GET  /order/:nsu            status (polling; confirma se pago)
//   POST /order/:nsu/cancel     cancela aguardando (confirma se já pagou)
//   POST /order/:nsu/retry      novo link de pagamento
//   POST /webhook/infinitepay   webhook LOJA- (confirma via payment_check)
//   POST /cron                  sweep (x-cron-secret): confirma/expira
//   GET  /                      saúde da função
// Banco da loja = projeto do APP (APP_SUPABASE_URL +
// APP_SUPABASE_SERVICE_KEY). Auth: Bearer = access token do app.
// Pagamento confirma SÓ com payment_check paid:true; payload do
// webhook sozinho nunca aprova. Preço/estoque/cupom sempre do banco.
// Retirada sem endereço e sem frete (só produtos); entrega com
// endereço e frete fixo de R$ 5,00 incluído no total. Verify JWT
// desligado (auth própria).
// ATENÇÃO deploy: rodar app-mm-team/loja-frete.sql (coluna
// shop_orders.freight_cents) ANTES de republicar esta função. Sem a
// coluna há fallback temporário no insert (total já com frete), mas
// o frete não fica gravado — SQL é obrigatório, não opcional.
// Secrets: APP_SUPABASE_SERVICE_KEY, INFINITEPAY_API_KEY (+ HANDLE
// opcional), CRON_SECRET, VAPID_* (push, opcional). SUPABASE_URL e
// a chave do projeto do site são injetadas pela plataforma (push).
// ============================================================

import { Buffer } from "node:buffer";
import { randomBytes } from "node:crypto";

declare const Deno: any;

type Row = Record<string, any>;
type Env = Record<string, string | undefined>;

const PLACEHOLDER_RE =
  /(placeholder|seu_|sua_|troque|substitua|xxx|exemplo|your_|changeme|5500000000000|em_brasco)/i;

function defaultEnv(): Env {
  try {
    if (typeof Deno !== "undefined" && Deno?.env?.toObject) {
      return Deno.env.toObject();
    }
  } catch { /* testes em Node */ }
  return (globalThis as any).process?.env || {};
}

function isPlaceholder(value: unknown): boolean {
  return !value || PLACEHOLDER_RE.test(String(value));
}

function onlyDigits(value: unknown): string {
  return String(value || "").replace(/\D/g, "");
}

function validWhatsapp(value: unknown): boolean {
  const digits = onlyDigits(value);
  return digits.length >= 10 && digits.length <= 13;
}

function trimSlash(value: string): string {
  return String(value || "").replace(/\/$/, "");
}

function secretFromJson(value: string | undefined): string {
  if (!value) return "";
  try {
    const parsed = JSON.parse(value);
    return parsed?.default || Object.values(parsed || {})[0] || "";
  } catch {
    return "";
  }
}

function normalizeMethod(method: unknown): string | null {
  if (!method) return null;
  const s = String(method).toLowerCase();
  if (s.includes("pix")) return "pix";
  if (s.includes("credit") || s.includes("card") || s.includes("cartao") || s.includes("cartão")) {
    return "cartao";
  }
  if (s.includes("debit")) return "cartao";
  return null;
}

function parseInfinitePayWebhook(body: Row) {
  const b = body || {};
  const data = b.data || b;
  return {
    nsu: b.order_nsu || b.nsu || data.order_nsu || data.nsu || null,
    // payment_check exige handle + order_nsu + transaction_nsu + slug.
    transactionNsu: b.transaction_nsu || data.transaction_nsu || null,
    slug: b.invoice_slug || b.slug || data.invoice_slug || data.slug || null,
    method: normalizeMethod(b.payment_method || b.capture_method ||
      data.payment_method || data.capture_method),
    paid: Boolean(b.paid ?? data.paid ?? false),
  };
}

// InfinitePay ($tropasm): links de checkout + payment_check.
function createIntegrations(env: Env, fetchImpl: typeof fetch) {
  const infiniteHandle = env.INFINITEPAY_HANDLE || "tropasm";
  const infiniteApiKey = env.INFINITEPAY_API_KEY || "";
  const infiniteLive = () => !isPlaceholder(infiniteHandle) && !isPlaceholder(infiniteApiKey);

  async function infiniteCreateLink(opts: Row) {
    const res = await fetchImpl("https://api.checkout.infinitepay.io/links", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${infiniteApiKey}`,
        "X-Api-Key": infiniteApiKey,
      },
      body: JSON.stringify({
        handle: infiniteHandle,
        order_nsu: opts.orderNsu,
        options: { require_delivery_address: false, assured_installments: 0, single_payment: true }, // 0 = taxa do cartão repassada ao cliente em todas as parcelas (docs InfinitePay); não limita parcelas (checkout mostra até 12x). single_payment: link encerra após 1 pagamento.
        customer: opts.customer,
        items: [{
          name: opts.itemName || "Loja MM Team",
          description: opts.itemDescription || opts.itemName || "Pedido Loja MM Team",
          quantity: 1,
          price: opts.amountCents,
        }],
        redirect_url: opts.redirectUrl,
        webhook_url: opts.webhookUrl,
      }),
    });
    const raw = await res.text();
    let json: any = null;
    try { json = JSON.parse(raw); } catch { /* noop */ }
    if (!res.ok) throw new Error(`InfinitePay /links respondeu ${res.status}: ${raw.slice(0, 300)}`);
    const url = json?.checkout_url || json?.link || json?.url ||
      json?.data?.checkout_url || json?.data?.url || null;
    if (!url) throw new Error(`InfinitePay não retornou a URL do checkout. Resposta: ${raw.slice(0, 300)}`);
    return { url, raw: json };
  }

  async function infinitePaymentCheck(orderNsu: string, check: Row = {}) {
    const res = await fetchImpl("https://api.checkout.infinitepay.io/payment_check", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${infiniteApiKey}`,
      },
      body: JSON.stringify({
        handle: infiniteHandle,
        order_nsu: orderNsu,
        ...(check.transactionNsu ? { transaction_nsu: check.transactionNsu } : {}),
        ...(check.slug ? { slug: check.slug } : {}),
      }),
    });
    const raw = await res.text();
    let json: any = null;
    try { json = JSON.parse(raw); } catch { /* noop */ }
    if (!res.ok) {
      throw new Error(`InfinitePay /payment_check respondeu ${res.status}: ${raw.slice(0, 300)}`);
    }
    const amountRaw = json?.amount ?? json?.data?.amount;
    const paidAmountRaw = json?.paid_amount ?? json?.data?.paid_amount;
    return {
      paid: json?.success !== false &&
        Boolean(json?.paid ?? json?.data?.paid ?? false),
      // amount = valor da cobrança; paid_amount = pago (cartão com
      // taxa repassada vem maior). Confirmar exige conferir os dois
      // contra o total do pedido (link de R$ 1 com mesmo NSU não vale).
      amount: Number.isFinite(Number(amountRaw)) && amountRaw != null
        ? Math.round(Number(amountRaw)) : null,
      paidAmount: Number.isFinite(Number(paidAmountRaw)) && paidAmountRaw != null
        ? Math.round(Number(paidAmountRaw)) : null,
      installments: json?.installments ?? json?.data?.installments ?? null,
      status: json?.status ?? json?.data?.status ?? null,
      method: normalizeMethod(json?.capture_method ?? json?.payment_method ??
        json?.data?.capture_method ?? json?.data?.payment_method),
      paymentId: json?.payment_id ?? json?.data?.payment_id ?? json?.id ?? json?.data?.id ?? null,
      raw: json,
    };
  }

  return { infiniteLive, infiniteCreateLink, infinitePaymentCheck };
}

// ---------------- Web Push (VAPID) do painel ----------------
// Mesmo push da função api: avisa o treinador quando um pedido é pago.
// Inscrições ficam no banco do SITE (push_subscriptions).

const b64urlToBytes = (s: string): Uint8Array => {
  const b64 = String(s).replace(/-/g, "+").replace(/_/g, "/");
  const padded = b64 + "=".repeat((4 - (b64.length % 4)) % 4);
  return new Uint8Array(Buffer.from(padded, "base64"));
};
const bytesToB64url = (b: Uint8Array): string =>
  Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

async function hkdfExpand(prk: ArrayBuffer, info: Uint8Array, length: number): Promise<Uint8Array> {
  const key = await crypto.subtle.importKey("raw", prk, { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const data = new Uint8Array(info.length + 1);
  data.set(info); data[info.length] = 1;
  const out = new Uint8Array(await crypto.subtle.sign("HMAC", key, data));
  return out.slice(0, length);
}

async function encryptPushPayload(sub: Row, plaintext: string): Promise<Uint8Array> {
  const uaPublic = b64urlToBytes(sub.p256dh);
  const authSecret = b64urlToBytes(sub.auth);
  const asKeys = await crypto.subtle.generateKey(
    { name: "ECDH", namedCurve: "P-256" }, true, ["deriveBits"],
  ) as CryptoKeyPair;
  const asPublic = new Uint8Array(await crypto.subtle.exportKey("raw", asKeys.publicKey));
  const uaKey = await crypto.subtle.importKey(
    "raw", uaPublic, { name: "ECDH", namedCurve: "P-256" }, false, [],
  );
  const shared = await crypto.subtle.deriveBits(
    { name: "ECDH", public: uaKey }, asKeys.privateKey, 256,
  );
  // PRK = HMAC(auth_secret, shared); IKM via info "WebPush: info"
  const authKey = await crypto.subtle.importKey(
    "raw", authSecret, { name: "HMAC", hash: "SHA-256" }, false, ["sign"],
  );
  const prk = await crypto.subtle.sign("HMAC", authKey, shared);
  const info = new Uint8Array([
    ...new TextEncoder().encode("WebPush: info\0"), ...uaPublic, ...asPublic,
  ]);
  const ikm = await hkdfExpand(prk, info, 32);
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const saltKey = await crypto.subtle.importKey(
    "raw", salt, { name: "HMAC", hash: "SHA-256" }, false, ["sign"],
  );
  const prk2 = await crypto.subtle.sign("HMAC", saltKey, ikm);
  const cek = await hkdfExpand(prk2, new TextEncoder().encode("Content-Encoding: aes128gcm\0"), 16);
  const nonce = await hkdfExpand(prk2, new TextEncoder().encode("Content-Encoding: nonce\0"), 12);
  const aesKey = await crypto.subtle.importKey("raw", cek, { name: "AES-GCM" }, false, ["encrypt"]);
  const padded = new Uint8Array([...new TextEncoder().encode(plaintext), 2]);
  const cipher = new Uint8Array(await crypto.subtle.encrypt(
    { name: "AES-GCM", iv: nonce }, aesKey, padded,
  ));
  const header = new Uint8Array(16 + 4 + 1 + asPublic.length);
  header.set(salt, 0);
  new DataView(header.buffer).setUint32(16, 4096);
  header[20] = asPublic.length;
  header.set(asPublic, 21);
  const body = new Uint8Array(header.length + cipher.length);
  body.set(header); body.set(cipher, header.length);
  return body;
}

async function vapidJwt(env: Env, endpoint: string): Promise<string> {
  const pub = b64urlToBytes(env.VAPID_PUBLIC_KEY || "");
  const x = bytesToB64url(pub.slice(1, 33));
  const y = bytesToB64url(pub.slice(33, 65));
  const key = await crypto.subtle.importKey("jwk", {
    kty: "EC", crv: "P-256", x, y, d: env.VAPID_PRIVATE_KEY || "",
  }, { name: "ECDSA", namedCurve: "P-256" }, false, ["sign"]);
  const enc = (obj: Row) => bytesToB64url(new TextEncoder().encode(JSON.stringify(obj)));
  const aud = new URL(endpoint).origin;
  const unsigned = `${enc({ typ: "JWT", alg: "ES256" })}.${enc({
    aud,
    exp: Math.floor(Date.now() / 1000) + 12 * 3600,
    sub: env.VAPID_SUBJECT || "mailto:teammarcos98@gmail.com",
  })}`;
  const sig = new Uint8Array(await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" }, key, new TextEncoder().encode(unsigned),
  ));
  return `${unsigned}.${bytesToB64url(sig)}`;
}


function createWebPush(env: Env, store: Row, fetchImpl: typeof fetch) {
  const configured = () => Boolean(env.VAPID_PUBLIC_KEY && env.VAPID_PRIVATE_KEY);
  async function sendToSubscription(sub: Row, payload: Row): Promise<number> {
    const body = await encryptPushPayload(sub, JSON.stringify(payload));
    const jwt = await vapidJwt(env, sub.endpoint);
    const res = await fetchImpl(sub.endpoint, {
      method: "POST",
      headers: {
        "Content-Type": "application/octet-stream",
        "Content-Encoding": "aes128gcm",
        TTL: "86400",
        Urgency: "high",
        Authorization: `vapid t=${jwt}, k=${env.VAPID_PUBLIC_KEY}`,
      },
      body,
    });
    return res.status;
  }
  // Best-effort: nunca quebra o fluxo principal (agendamento/pagamento).
  async function notifyTrainer(title: string, body: string, url = "./#/admin") {
    if (!configured()) return { sent: 0, skipped: true };
    let sent = 0;
    try {
      const subs = await store.listPushSubscriptions();
      for (const sub of subs) {
        try {
          const status = await sendToSubscription(sub, { title, body, url });
          if (status === 404 || status === 410) {
            await store.deletePushSubscription(sub.endpoint);
          } else if (status >= 200 && status < 300) sent += 1;
        } catch (err) {
          console.error("[webpush]", String(err));
        }
      }
    } catch (err) {
      console.error("[webpush]", String(err));
    }
    return { sent };
  }
  return { configured, notifyTrainer, sendToSubscription };
}

export function createHandler(options: Row = {}) {
  const env: Env = { ...defaultEnv(), ...(options.env || {}) };
  const fetchImpl: typeof fetch = options.fetchImpl || fetch;
  const nowFn: () => Date = options.now || (() => new Date());
  const nowIso = () => nowFn().toISOString();
  const pollIntervalMs = Number(env.PAYMENT_POLL_INTERVAL_MS || 60000);
  const integrations = createIntegrations(env, fetchImpl);

  // Inscrições de push no banco do site (projeto desta função).
  const siteUrl = trimSlash(env.SUPABASE_URL || "");
  const siteKey =
    env.SUPABASE_SERVICE_ROLE_KEY ||
    env.SUPABASE_SECRET_KEY ||
    secretFromJson(env.SUPABASE_SECRET_KEYS) ||
    "";
  async function siteRest(pathname: string, reqOptions: Row = {}): Promise<any> {
    if (!siteUrl || !siteKey) return null;
    const isSecretKey = siteKey.startsWith("sb_secret_");
    const res = await fetchImpl(`${siteUrl}${pathname}`, {
      ...reqOptions,
      headers: {
        apikey: siteKey,
        ...(isSecretKey ? {} : { Authorization: `Bearer ${siteKey}` }),
        ...(reqOptions.headers || {}),
      },
    });
    const raw = await res.text();
    let jsonBody: any = null;
    if (raw) {
      try { jsonBody = JSON.parse(raw); } catch { /* não-JSON */ }
    }
    if (!res.ok) throw new Error(`Site Supabase respondeu ${res.status}`);
    return jsonBody;
  }
  const pushStore = {
    listPushSubscriptions: async () =>
      (await siteRest("/rest/v1/push_subscriptions?select=*&order=id.asc")) || [],
    deletePushSubscription: async (endpoint: string) => {
      await siteRest(
        `/rest/v1/push_subscriptions?endpoint=eq.${encodeURIComponent(endpoint)}`,
        { method: "DELETE", headers: { Prefer: "return=representation" } },
      );
    },
  };
  const webPush = createWebPush(env, pushStore, fetchImpl);

  function allowedOrigins(): string[] {
    const configured = String(env.ALLOWED_ORIGINS || "")
      .split(",")
      .map((s) => trimSlash(s.trim()))
      .filter(Boolean);
    const origins = new Set(configured);
    if (env.BASE_URL) {
      try { origins.add(new URL(env.BASE_URL).origin); } catch { /* configuração inválida */ }
    }
    origins.add("https://teammarcos98-collab.github.io");
    origins.add("http://localhost:3000");
    origins.add("http://localhost:5173");
    origins.add("http://127.0.0.1:3000");
    origins.add("http://127.0.0.1:5173");
    return [...origins];
  }

  function corsHeaders(req: Request): Headers {
    const headers = new Headers({
      "Access-Control-Allow-Methods": "GET,POST,OPTIONS",
      "Access-Control-Allow-Headers": "Authorization, Content-Type, X-Cron-Secret",
      "Access-Control-Max-Age": "86400",
      Vary: "Origin",
    });
    const origin = req.headers.get("origin");
    if (origin && allowedOrigins().includes(trimSlash(origin))) {
      headers.set("Access-Control-Allow-Origin", origin);
      headers.set("Access-Control-Allow-Credentials", "true");
    }
    return headers;
  }

  function json(req: Request, body: Row, status = 200): Response {
    const headers = corsHeaders(req);
    headers.set("Content-Type", "application/json; charset=utf-8");
    headers.set("Cache-Control", "no-store");
    return new Response(JSON.stringify(body), { status, headers });
  }

  function routeOf(req: Request): { route: string; url: URL; apiBaseUrl: string } {
    const url = new URL(req.url);
    const path = url.pathname.replace(/\/$/, "") || "/";
    // Aceita /functions/v1/loja/order, /loja/order e /order (testes).
    const marker = "/loja/";
    const idx = path.lastIndexOf(marker);
    let route = path;
    let prefix = "";
    if (idx >= 0) {
      route = path.slice(idx + 5); // mantém /order
      prefix = path.slice(0, idx + 5);
    } else if (path.endsWith("/loja")) {
      route = "/";
      prefix = path;
    }
    // Compat: caminhos antigos /shop/order... também funcionam.
    route = route.replace(/^\/shop(?=\/order)/, "");
    const configuredBase = trimSlash(env.LOJA_BASE_URL || env.API_BASE_URL || "");
    return {
      route,
      url,
      apiBaseUrl: configuredBase || `${url.origin}${prefix}`,
    };
  }

  function frontBaseUrl(req: Request): string {
    if (env.BASE_URL) return trimSlash(env.BASE_URL);
    const origin = req.headers.get("origin");
    return origin ? trimSlash(origin) : new URL(req.url).origin;
  }

  async function readJson(req: Request): Promise<Row> {
    try {
      const body = await req.json();
      return body && typeof body === "object" ? body : {};
    } catch {
      return {};
    }
  }

  function genNsu(prefix = "LOJA"): string {
    // 16 bytes aleatórios (NSU é chave de consulta; timestamp + 3
    // bytes era adivinhável). Pedidos antigos seguem válidos.
    return `${prefix}-${randomBytes(16).toString("hex").toUpperCase()}`;
  }

  function frontPageUrl(req: Request, page: string, params: Row = {}): string {
    const qs = new URLSearchParams(params).toString();
    const singlePage = /^(1|true|yes)$/i.test(String(env.FRONT_SINGLE_PAGE || ""));
    return singlePage
      ? `${frontBaseUrl(req)}/#/${page}${qs ? `?${qs}` : ""}`
      : `${frontBaseUrl(req)}/${page}.html${qs ? `?${qs}` : ""}`;
  }

  function checkoutCustomer(name: unknown, whatsapp: unknown): Row {
    const digits = onlyDigits(whatsapp);
    return {
      name: String(name || "Cliente MM Team").trim(),
      email: "teammarcos98@gmail.com",
      phone_number: digits.startsWith("55") ? `+${digits}` : `+55${digits}`,
    };
  }

  const brlText = (cents: number) =>
    `R$ ${(Number(cents) / 100).toFixed(2).replace(".", ",")}`;

  // ---------- Loja MM Team (app): carrinho e pedidos ----------
  // O banco da loja é o do APP (projeto app-mm-team), diferente do banco
  // deste site: acesso via APP_SUPABASE_URL + APP_SUPABASE_SERVICE_KEY
  // (secret da função; sem ela as rotas da loja respondem 503 honesto).
  // Auth do aluno: Bearer = access token do Supabase do app, validado em
  // /auth/v1/user; a ficha é achada por auth_user_id ou id em profiles.
  // Preço/estoque/cupom são SEMPRE conferidos no banco do app — nada de
  // valor vindo do cliente. Pagamento confirma só com payment_check
  // paid:true (webhook, GET do pedido e sweep do /cron), nunca pelo
  // payload. Entrega soma frete fixo de R$ 5,00 ao total; retirada é
  // só o valor dos produtos. Cupom desconta só os produtos, nunca o
  // frete: total = subtotal - desconto + frete.
  const SHOP_PENDING_MINUTES = 15;
  const SHOP_DELIVERY_FREIGHT_CENTS = 500;
  const SHOP_FREIGHT_NOTE = "Entrega R$ 5,00 incluída";
  const appSupabaseUrl = trimSlash(
    env.APP_SUPABASE_URL || "https://uktqmbghbvxylodzffts.supabase.co",
  );
  const appServiceKey = String(env.APP_SUPABASE_SERVICE_KEY || "");
  const shopConfigured = () =>
    Boolean(appSupabaseUrl && appServiceKey && !isPlaceholder(appServiceKey));

  // REST próprio do banco do app (mesma regra de chave do store do site:
  // sb_secret_ vai só em apikey; JWT legada usa Bearer também).
  async function appRest(pathname: string, reqOptions: Row = {}): Promise<any> {
    const isSecretKey = appServiceKey.startsWith("sb_secret_");
    const res = await fetchImpl(`${appSupabaseUrl}${pathname}`, {
      ...reqOptions,
      headers: {
        apikey: appServiceKey,
        ...(isSecretKey ? {} : { Authorization: `Bearer ${appServiceKey}` }),
        ...(reqOptions.headers || {}),
      },
    });
    const raw = await res.text();
    let jsonBody: any = null;
    if (raw) {
      try { jsonBody = JSON.parse(raw); } catch { /* não-JSON */ }
    }
    if (!res.ok) {
      const detail = (jsonBody && (jsonBody.message || jsonBody.error || jsonBody.hint)) ||
        raw.slice(0, 300);
      const err: any = new Error(
        `App Supabase ${reqOptions.method || "GET"} ${pathname.split("?")[0]} respondeu ${res.status}: ${detail}`,
      );
      err.status = res.status;
      throw err;
    }
    return jsonBody;
  }

  function appQuery(params: Row): string {
    const qs = new URLSearchParams();
    for (const [k, v] of Object.entries(params || {})) {
      if (v !== undefined && v !== null) qs.set(k, String(v));
    }
    const s = qs.toString();
    return s ? `?${s}` : "";
  }

  const appSelect = (table: string, params: Row = {}) =>
    appRest(`/rest/v1/${table}${appQuery({ select: "*", ...params })}`);
  const appInsert = (table: string, row: Row) =>
    appRest(`/rest/v1/${table}`, {
      method: "POST",
      headers: { "Content-Type": "application/json", Prefer: "return=representation" },
      body: JSON.stringify(row),
    });
  const appUpdate = (table: string, patch: Row, params: Row) =>
    appRest(`/rest/v1/${table}${appQuery(params)}`, {
      method: "PATCH",
      headers: { "Content-Type": "application/json", Prefer: "return=representation" },
      body: JSON.stringify(patch),
    });
  async function appOne(table: string, params: Row) {
    const rows = await appSelect(table, { ...params, limit: 1 });
    return rows && rows[0] ? rows[0] : undefined;
  }

  const shopNotConfigured = (): Row => ({
    status: 503,
    body: {
      ok: false,
      error: "Loja indisponível: APP_SUPABASE_SERVICE_KEY não configurada na Edge Function.",
    },
  });

  // Valida o access token do app e devolve a ficha (profiles) ou null.
  async function shopAuth(req: Request): Promise<Row | null> {
    const auth = req.headers.get("authorization") || "";
    const token = /^Bearer\s+/i.test(auth) ? auth.replace(/^Bearer\s+/i, "").trim() : "";
    if (!token) return null;
    let user: Row;
    try {
      const res = await fetchImpl(`${appSupabaseUrl}/auth/v1/user`, {
        headers: { apikey: appServiceKey, Authorization: `Bearer ${token}` },
      });
      if (!res.ok) return null;
      user = await res.json();
    } catch {
      return null;
    }
    if (!user?.id) return null;
    const select = "id,role,name,email,whatsapp,auth_user_id";
    const byAuth = await appOne("profiles", { auth_user_id: `eq.${user.id}`, select });
    if (byAuth) return byAuth;
    const byId = await appOne("profiles", { id: `eq.${user.id}`, select });
    return byId || null;
  }

  const canAccessShopOrder = (profile: Row, order: Row) =>
    profile.role === "trainer" || order.student_id === profile.id;

  const getShopOrder = (nsu: string) =>
    appOne("shop_orders", { order_nsu: `eq.${nsu}` });

  // Frete gravado do pedido. Pedido antigo (antes da coluna, frete a
  // combinar fora do total) não tem freight_cents: vale 0. Exceção:
  // pedido novo gravado pelo fallback sem a coluna traz a nota nova e
  // o total já inclui os R$ 5,00 — deriva 500 para a resposta bater.
  function shopFreightCents(order: Row): number {
    if (order.freight_cents != null) return Number(order.freight_cents) || 0;
    return order.freight_note === SHOP_FREIGHT_NOTE
      ? SHOP_DELIVERY_FREIGHT_CENTS
      : 0;
  }

  function publicShopOrder(order: Row): Row {
    const freightCents = shopFreightCents(order);
    return {
      order_nsu: order.order_nsu,
      status: order.status,
      student_id: order.student_id || null,
      customer_name: order.customer_name || null,
      customer_whatsapp: order.customer_whatsapp || null,
      items: Array.isArray(order.items) ? order.items : [],
      subtotal_cents: order.subtotal_cents,
      discount_cents: order.discount_cents,
      freight_cents: freightCents,
      total_cents: order.total_cents,
      subtotal: order.subtotal_cents,
      discount: order.discount_cents,
      freight: freightCents,
      total: order.total_cents,
      coupon_code: order.coupon_code || null,
      coupon_percent: order.coupon_percent ?? null,
      coupon: order.coupon_code
        ? { code: order.coupon_code, percent: order.coupon_percent ?? null }
        : null,
      fulfillment: order.fulfillment,
      delivery_address: order.delivery_address || null,
      freight_note: order.freight_note || null,
      payment_method: order.payment_method || null,
      payment_provider: order.payment_provider || null,
      checkout_url: order.checkout_url || null,
      expires_at: order.expires_at || null,
      paid_at: order.paid_at || null,
      fulfilled_at: order.fulfilled_at || null,
      cancelled_at: order.cancelled_at || null,
      created_at: order.created_at || null,
      updated_at: order.updated_at || null,
    };
  }

  const shopOrderResponse = (order: Row, status = 200): Row => {
    const pub = publicShopOrder(order);
    return { status, body: { ok: true, ...pub, order: pub } };
  };

  const shopItemsSummary = (items: Row[]) =>
    (Array.isArray(items) ? items : [])
      .map((i: Row) => `${i.quantity}x ${i.name}`)
      .join("; ");

  function shopCheckoutDescription(order: Row): string {
    const base = shopItemsSummary(order.items);
    // Item único do checkout cobra total_cents (já com frete na
    // entrega); a descrição diz isso. Pedido antigo de entrega sem
    // frete gravado mantém o texto da época (frete fora do total).
    const entrega = order.fulfillment === "entrega"
      ? shopFreightCents(order) > 0
        ? order.freight_note || SHOP_FREIGHT_NOTE
        : "Entrega — frete a combinar no WhatsApp"
      : "Retirada na loja";
    return `${base} — ${entrega}`.slice(0, 500);
  }

  async function shopCheckoutLink(req: Request, apiBaseUrl: string, order: Row) {
    const link = await integrations.infiniteCreateLink({
      orderNsu: order.order_nsu,
      amountCents: order.total_cents,
      itemName: "Loja MM Team",
      itemDescription: shopCheckoutDescription(order),
      redirectUrl: frontPageUrl(req, "retorno", { nsu: order.order_nsu, type: "shop" }),
      webhookUrl: `${apiBaseUrl}/webhook/infinitepay`,
      customer: checkoutCustomer(order.customer_name, order.customer_whatsapp),
    });
    return link.url;
  }

  // Cupom de cliente fiel: marcador [[MM-IND:{...}]] em anamnesis.notes
  // (mesmo formato do app em rewards.ts).
  function parseReferralMarker(notes: unknown): Row | null {
    const match = String(notes || "").match(/\[\[MM-IND:(\{.*?\})\]\]/s);
    if (!match) return null;
    try {
      const raw = JSON.parse(match[1]);
      return {
        confirmed: typeof raw.confirmed === "number" && raw.confirmed > 0
          ? Math.floor(raw.confirmed)
          : 0,
        percent: typeof raw.percent === "number" ? raw.percent : null,
        couponCode: typeof raw.couponCode === "string" && raw.couponCode
          ? raw.couponCode
          : null,
        couponUsed: raw.couponUsed === true,
        raw,
      };
    } catch {
      return null;
    }
  }

  async function shopCouponFor(studentId: string): Promise<Row | null> {
    const anamnesis = await appOne("anamnesis", {
      student_id: `eq.${studentId}`,
      select: "id,student_id,notes",
    });
    const referral = parseReferralMarker(anamnesis?.notes);
    if (!referral) return null;
    if (referral.confirmed < 2 || !referral.couponCode || referral.couponUsed) return null;
    const percent = Math.round(Number(referral.percent));
    if (!Number.isFinite(percent) || percent < 1 || percent > 90) return null;
    return { code: referral.couponCode, percent };
  }

  // Confere existência/disponibilidade/estoque e monta os itens com o
  // preço do banco. Retorna {items} ou {error, status}.
  async function buildShopItems(rawItems: unknown): Promise<Row> {
    if (!Array.isArray(rawItems) || rawItems.length < 1 || rawItems.length > 20) {
      return { error: "Envie de 1 a 20 itens no pedido.", status: 400 };
    }
    const merged = new Map<number, number>();
    for (const raw of rawItems) {
      const productId = Number(raw?.product_id ?? raw?.id);
      const quantity = Number(raw?.quantity);
      if (!Number.isInteger(productId) || productId < 1) {
        return { error: "Item inválido: product_id é obrigatório.", status: 400 };
      }
      if (!Number.isInteger(quantity) || quantity < 1 || quantity > 10) {
        return { error: "Quantidade inválida: de 1 a 10 por item.", status: 400 };
      }
      merged.set(productId, (merged.get(productId) || 0) + quantity);
    }
    for (const quantity of merged.values()) {
      if (quantity > 10) {
        return { error: "Quantidade inválida: de 1 a 10 por item.", status: 400 };
      }
    }
    const ids = [...merged.keys()];
    const products = await appSelect("shop_products", {
      id: `in.(${ids.join(",")})`,
      select: "id,name,category,price_cents,stock,available",
    });
    const byId = new Map((products || []).map((p: Row) => [Number(p.id), p]));
    const items: Row[] = [];
    for (const [productId, quantity] of merged) {
      const product = byId.get(productId);
      if (!product) {
        return { error: `Produto não encontrado: ${productId}.`, status: 400 };
      }
      if (product.available !== true) {
        return { error: `Produto indisponível no momento: ${product.name}.`, status: 400 };
      }
      if (product.stock != null && Number(product.stock) < quantity) {
        return {
          error: `Estoque insuficiente para ${product.name} (restam ${product.stock}).`,
          status: 409,
        };
      }
      const priceCents = Math.round(Number(product.price_cents));
      items.push({
        product_id: productId,
        name: product.name,
        category: product.category || null,
        price_cents: priceCents,
        quantity,
        line_total_cents: priceCents * quantity,
      });
    }
    return { items };
  }

  async function handleShopCreate(req: Request, apiBaseUrl: string): Promise<Row> {
    if (!shopConfigured()) return shopNotConfigured();
    const profile = await shopAuth(req);
    if (!profile) {
      return { status: 401, body: { ok: false, error: "Não autenticado. Entre no app e tente de novo." } };
    }
    if (!integrations.infiniteLive()) {
      return { status: 503, body: { ok: false, error: "Pagamento InfinitePay não configurado." } };
    }
    const body = await readJson(req);
    const fulfillment = String(body.fulfillment || "").trim().toLowerCase();
    if (!["retirada", "entrega"].includes(fulfillment)) {
      return { status: 400, body: { ok: false, error: "Escolha retirada ou entrega." } };
    }
    const methodRaw = String(body.payment_method || "").trim().toLowerCase();
    const paymentMethod = ["pix_infinitepay", "pix"].includes(methodRaw)
      ? "pix_infinitepay"
      : ["cartao", "cartão", "card", "credit_card"].includes(methodRaw)
      ? "cartao"
      : null;
    if (!paymentMethod) {
      return {
        status: 400,
        body: { ok: false, error: "Escolha a forma de pagamento: Pix InfinitePay ou cartão." },
      };
    }
    let deliveryAddress: Row | null = null;
    let freightNote: string | null = null;
    if (fulfillment === "entrega") {
      const addr = body.delivery_address && typeof body.delivery_address === "object"
        ? body.delivery_address
        : {};
      deliveryAddress = {
        rua: String(addr.rua || "").trim().slice(0, 200),
        numero: String(addr.numero || "").trim().slice(0, 30),
        bairro: String(addr.bairro || "").trim().slice(0, 120),
        cidade: String(addr.cidade || "").trim().slice(0, 120),
        cep: onlyDigits(addr.cep),
        referencia: String(addr.referencia || "").trim().slice(0, 200) || null,
      };
      const missing = ["rua", "numero", "bairro", "cidade"]
        .filter((k) => !deliveryAddress?.[k]);
      if (missing.length || deliveryAddress.cep.length !== 8) {
        return {
          status: 400,
          body: {
            ok: false,
            error: "Para entrega, informe rua, número, bairro, cidade e CEP válido.",
          },
        };
      }
      freightNote = SHOP_FREIGHT_NOTE;
    }
    const whatsapp = onlyDigits(body.whatsapp || profile.whatsapp || "");
    if (!validWhatsapp(whatsapp)) {
      return {
        status: 400,
        body: { ok: false, error: "Informe seu WhatsApp com DDD para o pedido." },
      };
    }
    const built = await buildShopItems(body.items);
    if (built.error) return { status: built.status, body: { ok: false, error: built.error } };
    const items: Row[] = built.items;
    const subtotal = items.reduce((sum, i) => sum + i.line_total_cents, 0);

    // Cupom só do marcador do aluno; nunca do cliente. Se já há outro
    // pedido aguardando com o mesmo cupom, não aplica de novo (o cupom
    // só é marcado usado na confirmação do pagamento).
    let coupon: Row | null = await shopCouponFor(profile.id);
    if (coupon) {
      const pendingWithCoupon = await appSelect("shop_orders", {
        student_id: `eq.${profile.id}`,
        coupon_code: `eq.${coupon.code}`,
        status: "eq.aguardando",
        select: "order_nsu,expires_at",
      });
      if ((pendingWithCoupon || []).some((o: Row) => !o.expires_at || o.expires_at > nowIso())) {
        coupon = null;
      }
    }
    // Cupom só sobre os produtos; frete fixo da entrega entra depois,
    // sem desconto. Retirada: frete 0, total = produtos - cupom.
    const discount = coupon ? Math.round((subtotal * coupon.percent) / 100) : 0;
    const freight = fulfillment === "entrega" ? SHOP_DELIVERY_FREIGHT_CENTS : 0;
    const total = subtotal - discount + freight;
    if (total < 1) {
      return { status: 400, body: { ok: false, error: "Valor do pedido inválido." } };
    }

    const now = nowIso();
    const expiresAt = new Date(nowFn().getTime() + SHOP_PENDING_MINUTES * 60000).toISOString();
    const orderRow: Row = {
      order_nsu: genNsu("LOJA"),
      student_id: profile.id,
      customer_name: profile.name || "Cliente MM Team",
      customer_whatsapp: whatsapp,
      items,
      subtotal_cents: subtotal,
      discount_cents: discount,
      freight_cents: freight,
      total_cents: total,
      coupon_code: coupon ? coupon.code : null,
      coupon_percent: coupon ? coupon.percent : null,
      fulfillment,
      delivery_address: deliveryAddress,
      freight_note: freightNote,
      status: "aguardando",
      payment_method: paymentMethod,
      payment_provider: "infinitepay",
      checkout_url: null,
      expires_at: expiresAt,
      created_at: now,
      updated_at: now,
    };
    let order: Row;
    try {
      order = (await appInsert("shop_orders", orderRow))[0];
    } catch (err) {
      // Degradação temporária se loja-frete.sql ainda não rodou: sem a
      // coluna freight_cents, regrava sem ela (total já inclui o
      // frete). Não substitui o SQL — rodar antes de republicar.
      const detail = String((err as any)?.message || err);
      if (!/freight_cents/.test(detail) ||
          !/(column|schema cache|does not exist)/i.test(detail)) throw err;
      console.error(
        "[shop frete] coluna freight_cents ausente; rode loja-frete.sql. " +
          "Fallback: pedido gravado sem a coluna, total com frete.",
        detail,
      );
      const { freight_cents: _omit, ...rowSemColuna } = orderRow;
      order = { ...(await appInsert("shop_orders", rowSemColuna))[0], freight_cents: freight };
    }
    try {
      const checkoutUrl = await shopCheckoutLink(req, apiBaseUrl, order);
      const updated = await appUpdate("shop_orders", {
        checkout_url: checkoutUrl,
        updated_at: nowIso(),
      }, { order_nsu: `eq.${order.order_nsu}` });
      if (updated && updated[0]) {
        // No fallback sem coluna o update volta sem freight_cents.
        order = { ...updated[0], freight_cents: updated[0].freight_cents ?? freight };
      } else order = { ...order, checkout_url: checkoutUrl };
    } catch (err) {
      console.error("[shop checkout]", order.order_nsu, String(err));
      const pub = publicShopOrder(order);
      return {
        status: 502,
        body: {
          ok: false,
          error: "Pedido criado, mas o link de pagamento falhou. Tente de novo pelo pedido.",
          ...pub,
          order: pub,
        },
      };
    }
    return shopOrderResponse(order);
  }

  // Transição única para pago (só a partir de aguardando/cancelado —
  // cancelado entra porque pagamento pode cair depois da expiração;
  // quem chama já provou paid:true no payment_check). Efeitos colaterais
  // (estoque, cupom, notificação, push) só rodam se ESTA chamada fez a
  // transição.
  async function confirmShopOrder(order: Row, check: Row): Promise<Row> {
    if (!["aguardando", "cancelado"].includes(order.status)) return order;
    const now = nowIso();
    const method = check.method === "pix"
      ? "pix_infinitepay"
      : check.method || order.payment_method;
    const changed = await appUpdate("shop_orders", {
      status: "pago",
      paid_at: now,
      cancelled_at: null,
      payment_id: check.paymentId ? String(check.paymentId) : null,
      payment_method: method,
      payment_provider: "infinitepay",
      last_payment_check: now,
      updated_at: now,
    }, { order_nsu: `eq.${order.order_nsu}`, status: `eq.${order.status}` });
    const confirmed = (changed && changed[0]) || await getShopOrder(order.order_nsu);
    if (!changed || !changed.length) return confirmed;

    // Baixa de estoque (piso 0; estoque null = sem controle).
    for (const item of Array.isArray(confirmed.items) ? confirmed.items : []) {
      try {
        const product = await appOne("shop_products", {
          id: `eq.${item.product_id}`,
          select: "id,stock",
        });
        if (product && product.stock != null) {
          await appUpdate("shop_products", {
            stock: Math.max(0, Number(product.stock) - Number(item.quantity || 0)),
            updated_at: nowIso(),
          }, { id: `eq.${item.product_id}` });
        }
      } catch (err) {
        console.error("[shop estoque]", confirmed.order_nsu, String(err));
      }
    }
    // Cupom marcado usado só agora, e só se o marcador ainda é o mesmo.
    if (Number(confirmed.discount_cents) > 0 && confirmed.coupon_code && confirmed.student_id) {
      try {
        const anamnesis = await appOne("anamnesis", {
          student_id: `eq.${confirmed.student_id}`,
          select: "id,student_id,notes",
        });
        const referral = parseReferralMarker(anamnesis?.notes);
        if (anamnesis && referral && referral.couponCode === confirmed.coupon_code &&
            !referral.couponUsed) {
          const marker = `[[MM-IND:${JSON.stringify({
            ...referral.raw,
            couponUsed: true,
            updatedAt: nowIso(),
          })}]]`;
          const notes = String(anamnesis.notes || "")
            .replace(/\[\[MM-IND:\{.*?\}\]\]/s, marker);
          await appUpdate("anamnesis", { notes, updated_at: nowIso() }, {
            student_id: `eq.${confirmed.student_id}`,
          });
        }
      } catch (err) {
        console.error("[shop cupom]", confirmed.order_nsu, String(err));
      }
    }
    const entregaTexto = confirmed.fulfillment === "entrega"
      ? `Entrega: ${confirmed.delivery_address?.rua || ""}, ` +
        `${confirmed.delivery_address?.numero || ""} - ${confirmed.delivery_address?.bairro || ""}, ` +
        `${confirmed.delivery_address?.cidade || ""} (CEP ${confirmed.delivery_address?.cep || ""}). ` +
        (shopFreightCents(confirmed) > 0
          ? `${confirmed.freight_note || SHOP_FREIGHT_NOTE}.`
          : "Frete a combinar no WhatsApp.")
      : "Retirada na loja.";
    try {
      await appInsert("notifications", {
        student_id: confirmed.student_id,
        kind: "shop_order_paid",
        message: `${confirmed.customer_name || "Aluno"} pagou o pedido ${confirmed.order_nsu} ` +
          `(${brlText(confirmed.total_cents)}): ${shopItemsSummary(confirmed.items)}. ${entregaTexto}`,
        sent_at: now,
        created_at: now,
      });
    } catch (err) {
      console.error("[shop notificacao]", confirmed.order_nsu, String(err));
    }
    await webPush.notifyTrainer(
      "Pedido da loja pago 🛍️",
      `${confirmed.customer_name || "Aluno"} — ${brlText(confirmed.total_cents)} — ` +
        (confirmed.fulfillment === "entrega"
          ? shopFreightCents(confirmed) > 0
            ? "entrega (frete R$ 5,00 incluído)"
            : "entrega (frete a combinar)"
          : "retirada"),
    );
    return confirmed;
  }

  // payment_check com throttle de 10s (expirado sempre checa uma vez:
  // pago confirma mesmo após expirar; não pago cancela). Lança em falha
  // do payment_check para o chamador decidir (GET tolera, webhook 503).
  async function checkShopOrderPayment(order: Row, opts: Row = {}): Promise<Row> {
    if (!order || !["aguardando", "cancelado"].includes(order.status)) return order;
    if (!integrations.infiniteLive()) return order;
    const expired = Boolean(order.expires_at && order.expires_at <= nowIso());
    if (order.status === "cancelado" && !opts.force) return order;
    const last = order.last_payment_check
      ? new Date(order.last_payment_check).getTime()
      : 0;
    if (!opts.force && !expired && last && nowFn().getTime() - last < 10000) return order;
    await appUpdate("shop_orders", {
      last_payment_check: nowIso(),
      updated_at: nowIso(),
    }, { order_nsu: `eq.${order.order_nsu}` });
    const check = await integrations.infinitePaymentCheck(order.order_nsu, {
      transactionNsu: opts.transactionNsu || order.infinitepay_transaction_nsu || null,
      slug: opts.slug || order.infinitepay_slug || null,
    });
    const expectedCents = Math.round(Number(order.total_cents));
    if (check.paid && check.amount === expectedCents &&
        Number(check.paidAmount) >= expectedCents) {
      return confirmShopOrder(order, check);
    }
    if (check.paid) {
      console.error(
        "[payment_check valor divergente loja]", order.order_nsu,
        "esperado", expectedCents, "amount", check.amount,
        "paid_amount", check.paidAmount,
      );
    }
    if (expired && order.status === "aguardando") {
      const now = nowIso();
      const changed = await appUpdate("shop_orders", {
        status: "cancelado",
        cancelled_at: now,
        updated_at: now,
      }, { order_nsu: `eq.${order.order_nsu}`, status: "eq.aguardando" });
      if (changed && changed[0]) return changed[0];
    }
    return await getShopOrder(order.order_nsu) || order;
  }

  async function shopOrderForProfile(req: Request, nsu: string): Promise<Row> {
    if (!shopConfigured()) return shopNotConfigured();
    const profile = await shopAuth(req);
    if (!profile) {
      return { status: 401, body: { ok: false, error: "Não autenticado. Entre no app e tente de novo." } };
    }
    const order = await getShopOrder(nsu);
    if (!order) {
      return { status: 404, body: { ok: false, error: "Pedido não encontrado." } };
    }
    if (!canAccessShopOrder(profile, order)) {
      return { status: 403, body: { ok: false, error: "Este pedido não é seu." } };
    }
    return { profile, order };
  }

  async function handleShopGet(req: Request, nsu: string): Promise<Row> {
    const found = await shopOrderForProfile(req, nsu);
    if (!found.order) return found;
    let order = found.order;
    if (order.status === "aguardando") {
      try {
        order = await checkShopOrderPayment(order);
      } catch (err) {
        console.error("[shop payment_check]", order.order_nsu, String(err));
      }
    }
    return shopOrderResponse(order);
  }

  async function handleShopCancel(req: Request, nsu: string): Promise<Row> {
    const found = await shopOrderForProfile(req, nsu);
    if (!found.order) return found;
    const order = found.order;
    if (order.status !== "aguardando") {
      return {
        status: 400,
        body: { ok: false, error: "Só dá para cancelar pedido aguardando pagamento." },
      };
    }
    // Se já pagou na InfinitePay, confirma em vez de cancelar.
    if (integrations.infiniteLive()) {
      try {
        const checked = await checkShopOrderPayment(order, { force: true });
        if (checked.status === "pago") {
          const pub = publicShopOrder(checked);
          return {
            status: 400,
            body: { ok: false, error: "Este pedido já foi pago.", ...pub, order: pub },
          };
        }
        if (checked.status === "cancelado") return shopOrderResponse(checked);
      } catch (err) {
        console.error("[shop cancel payment_check]", order.order_nsu, String(err));
      }
    }
    const now = nowIso();
    const changed = await appUpdate("shop_orders", {
      status: "cancelado",
      cancelled_at: now,
      updated_at: now,
    }, { order_nsu: `eq.${order.order_nsu}`, status: "eq.aguardando" });
    const cancelled = (changed && changed[0]) || await getShopOrder(order.order_nsu);
    return shopOrderResponse(cancelled);
  }

  async function handleShopRetry(req: Request, apiBaseUrl: string, nsu: string): Promise<Row> {
    const found = await shopOrderForProfile(req, nsu);
    if (!found.order) return found;
    let order = found.order;
    if (["pago", "retirado", "entregue"].includes(order.status)) {
      return { status: 400, body: { ok: false, error: "Este pedido já foi pago." } };
    }
    if (order.status === "cancelado") {
      const cancelledAt = order.cancelled_at
        ? new Date(order.cancelled_at).getTime()
        : 0;
      if (!cancelledAt || nowFn().getTime() - cancelledAt > 24 * 3600 * 1000) {
        return {
          status: 400,
          body: { ok: false, error: "Este pedido foi cancelado há mais de 24h. Faça um novo pedido." },
        };
      }
    }
    if (!integrations.infiniteLive()) {
      return { status: 503, body: { ok: false, error: "Pagamento InfinitePay não configurado." } };
    }
    // Pagamento tardio do link antigo confirma em vez de gerar outro link.
    try {
      const checked = await checkShopOrderPayment(order, { force: true });
      if (checked.status === "pago") return shopOrderResponse(checked);
      order = checked;
    } catch (err) {
      console.error("[shop retry payment_check]", order.order_nsu, String(err));
    }
    // Reconfere estoque/disponibilidade antes de reabrir/renovar o link.
    const built = await buildShopItems(
      (Array.isArray(order.items) ? order.items : []).map((i: Row) => ({
        product_id: i.product_id,
        quantity: i.quantity,
      })),
    );
    if (built.error) return { status: built.status, body: { ok: false, error: built.error } };
    // Reabrir cancelado com cupom: cupom precisa continuar liberado.
    if (order.status === "cancelado" && Number(order.discount_cents) > 0 && order.coupon_code) {
      const coupon = order.student_id ? await shopCouponFor(order.student_id) : null;
      if (!coupon || coupon.code !== order.coupon_code) {
        return {
          status: 409,
          body: { ok: false, error: "O cupom deste pedido já foi usado. Faça um novo pedido." },
        };
      }
    }
    let checkoutUrl: string;
    try {
      checkoutUrl = await shopCheckoutLink(req, apiBaseUrl, order);
    } catch (err) {
      console.error("[shop retry checkout]", order.order_nsu, String(err));
      return {
        status: 502,
        body: { ok: false, error: "Não consegui gerar um novo link de pagamento. Tente de novo." },
      };
    }
    const now = nowIso();
    const changed = await appUpdate("shop_orders", {
      status: "aguardando",
      checkout_url: checkoutUrl,
      expires_at: new Date(nowFn().getTime() + SHOP_PENDING_MINUTES * 60000).toISOString(),
      cancelled_at: null,
      last_payment_check: null,
      updated_at: now,
    }, { order_nsu: `eq.${order.order_nsu}`, status: `eq.${order.status}` });
    const reopened = (changed && changed[0]) || await getShopOrder(order.order_nsu);
    return shopOrderResponse(reopened);
  }

  // Sweep do /cron: pedidos da loja aguardando entram no polling.
  // Nunca derruba o sweep do site (erro aqui só loga).
  async function sweepShopOrders(pollMs: number): Promise<Row> {
    const result = { paid: 0, cancelled: 0 };
    if (!shopConfigured() || !integrations.infiniteLive()) return result;
    try {
      const orders = await appSelect("shop_orders", {
        status: "eq.aguardando",
        order: "created_at.asc",
        limit: 50,
      });
      const nowMs = nowFn().getTime();
      for (const order of orders || []) {
        const expired = Boolean(order.expires_at && order.expires_at <= nowIso());
        if (!expired && order.last_payment_check &&
            nowMs - new Date(order.last_payment_check).getTime() < pollMs) continue;
        try {
          const checked = await checkShopOrderPayment(order);
          if (checked.status === "pago") result.paid += 1;
          else if (checked.status === "cancelado") result.cancelled += 1;
        } catch (err) {
          console.error("[cron payment_check loja]", order.order_nsu, String(err));
        }
      }
    } catch (err) {
      console.error("[cron loja]", String(err));
    }
    return result;
  }

  async function handle(req: Request): Promise<Response> {
    const method = req.method.toUpperCase();
    const { route, apiBaseUrl } = routeOf(req);
    if (method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders(req) });
    }
    try {
      if (method === "GET" && route === "/") {
        return json(req, {
          ok: true,
          service: "mm-team-loja",
          configured: shopConfigured(),
          demoPayments: !integrations.infiniteLive(),
        });
      }

      if (method === "POST" && route === "/order") {
        const result = await handleShopCreate(req, apiBaseUrl);
        return json(req, result.body, result.status);
      }

      let match = route.match(/^\/order\/([^/]+)$/);
      if (method === "GET" && match) {
        const result = await handleShopGet(req, decodeURIComponent(match[1]));
        return json(req, result.body, result.status);
      }

      match = route.match(/^\/order\/([^/]+)\/cancel$/);
      if (method === "POST" && match) {
        const result = await handleShopCancel(req, decodeURIComponent(match[1]));
        return json(req, result.body, result.status);
      }

      match = route.match(/^\/order\/([^/]+)\/retry$/);
      if (method === "POST" && match) {
        const result = await handleShopRetry(req, apiBaseUrl, decodeURIComponent(match[1]));
        return json(req, result.body, result.status);
      }

      if (method === "POST" && route === "/webhook/infinitepay") {
        const body = await readJson(req);
        const parsed = parseInfinitePayWebhook(body);
        if (!parsed.nsu) {
          return json(req, { ok: false, error: "Payload sem order_nsu." }, 400);
        }
        // Esta função só trata pedidos da loja; agendamento/online
        // continuam no webhook da função api.
        if (!String(parsed.nsu).startsWith("LOJA-")) {
          return json(req, { ok: true, paid: false, ignored: "nao_e_loja" });
        }
        if (!shopConfigured()) {
          return json(req, {
            ok: false,
            error: "Loja indisponível: APP_SUPABASE_SERVICE_KEY não configurada na Edge Function.",
          }, 503);
        }
        const shopOrder = await getShopOrder(String(parsed.nsu));
        if (!shopOrder) {
          return json(req, { ok: false, error: "Pedido da loja não encontrado." }, 404);
        }
        if (["pago", "retirado", "entregue"].includes(shopOrder.status)) {
          return json(req, { ok: true, paid: true });
        }
        if (!integrations.infiniteLive()) {
          return json(req, { ok: true, paid: false, demo: true });
        }
        try {
          const checked = await checkShopOrderPayment(shopOrder, {
            force: true,
            transactionNsu: parsed.transactionNsu,
            slug: parsed.slug,
          });
          return json(req, { ok: true, paid: checked.status === "pago" });
        } catch (err) {
          console.error("[webhook InfinitePay loja]", String(err));
          return json(req, { ok: false, error: "Falha ao confirmar pagamento." }, 503);
        }
      }

      // Sweep: confirma pagos e expira aguardando (mesmo CRON_SECRET
      // do site; pode ser chamado pelo cron que já existe ou à mão).
      if (method === "POST" && route === "/cron") {
        const secret = env.CRON_SECRET || "";
        if (!secret || isPlaceholder(secret)) {
          return json(req, { ok: false, error: "CRON_SECRET não configurado." }, 401);
        }
        if (req.headers.get("x-cron-secret") !== secret) {
          return json(req, { ok: false, error: "CRON_SECRET inválido." }, 401);
        }
        const result = await sweepShopOrders(pollIntervalMs);
        return json(req, {
          ok: true,
          paidShopOrders: result.paid,
          cancelledShopOrders: result.cancelled,
        });
      }

      return json(req, { error: "Rota não encontrada." }, 404);
    } catch (err) {
      console.error("[loja]", method, route, String(err));
      return json(req, { error: "Erro interno. Tente novamente." }, 500);
    }
  }

  return handle;
}

let defaultHandler: ((req: Request) => Promise<Response>) | null = null;
export function handleRequest(req: Request): Promise<Response> {
  if (!defaultHandler) defaultHandler = createHandler();
  return defaultHandler(req);
}

export const __test = { parseInfinitePayWebhook };

// Só sobe servidor no runtime Deno/Supabase. Em testes Node, importar
// este arquivo não abre porta nem acessa produção.
if (typeof Deno !== "undefined" && typeof Deno.serve === "function") {
  Deno.serve(handleRequest);
}
