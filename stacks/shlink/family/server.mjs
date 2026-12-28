// Family page for hlav.ac: public guide on /, link form on /novy.
// No npm dependencies on purpose, so the stock Node image runs it as is.
import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import { createPublicKey, verify } from "node:crypto";

const env = process.env;
const PORT = Number(env.PORT || 3000);
const DOMAIN = env.PUBLIC_DOMAIN || "hlav.ac";
const SHLINK_URL = env.SHLINK_URL || "http://shlink:8080";
const API_KEY = env.SHLINK_API_KEY || "";
const TEAM = (env.ACCESS_TEAM_DOMAIN || "").replace(/^https?:\/\//, "").replace(/\/+$/, "");
const AUD = env.ACCESS_AUD || "";
const CERTS_URL = env.ACCESS_CERTS_URL || `https://${TEAM}/cdn-cgi/access/certs`;
const READY = Boolean(API_KEY && TEAM && AUD);

const HOURLY_LIMIT = 30;
const MAX_BODY = 8192;
const RESERVED = new Set(["novy", "rest", "healthz"]);

const HEADERS = {
  "Content-Security-Policy":
    "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; img-src data:; " +
    "connect-src 'self'; form-action 'self'; base-uri 'none'; frame-ancestors 'none'",
  "X-Content-Type-Options": "nosniff",
  "Referrer-Policy": "no-referrer",
};

class HttpError extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

function send(res, status, type, body, cache = "no-store") {
  res.writeHead(status, { ...HEADERS, "Content-Type": type, "Cache-Control": cache });
  res.end(res.req.method === "HEAD" ? undefined : body);
}
const json = (res, status, data) => send(res, status, "application/json", JSON.stringify(data));
const page = async (res, file, status = 200, cache) =>
  send(res, status, "text/html; charset=utf-8", await readFile(new URL(file, import.meta.url)), cache);

// --- Cloudflare Access ------------------------------------------------------

let keys = new Map();
let keysAt = 0;

async function accessKey(kid) {
  const age = Date.now() - keysAt;
  // Refresh hourly, and for an unknown key at most once a minute.
  if (age > 3600_000 || (!keys.has(kid) && age > 60_000)) {
    const r = await fetch(CERTS_URL, { signal: AbortSignal.timeout(5000) });
    if (!r.ok) throw new Error(`Access certs: ${r.status}`);
    const jwks = await r.json();
    keys = new Map(jwks.keys.map((k) => [k.kid, createPublicKey({ key: k, format: "jwk" })]));
    keysAt = Date.now();
  }
  return keys.get(kid);
}

// The LAN can reach this port without passing Cloudflare, so the signed token
// is always checked here. Never trust the plain e-mail header.
async function requireUser(req) {
  if (!READY) throw new HttpError(503, "not_ready");
  const token = req.headers["cf-access-jwt-assertion"];
  const parts = typeof token === "string" ? token.split(".") : [];
  if (parts.length !== 3) throw new HttpError(403, "sign_in");
  let head, claims;
  try {
    [head, claims] = parts.slice(0, 2).map((p) => JSON.parse(Buffer.from(p, "base64url").toString()));
  } catch {
    throw new HttpError(403, "sign_in");
  }
  if (head?.alg !== "RS256" || !claims) throw new HttpError(403, "sign_in");
  const key = await accessKey(head.kid);
  const now = Date.now() / 1000;
  const valid =
    key &&
    verify("RSA-SHA256", Buffer.from(`${parts[0]}.${parts[1]}`), key, Buffer.from(parts[2], "base64url")) &&
    claims.iss === `https://${TEAM}` &&
    [claims.aud].flat().includes(AUD) &&
    typeof claims.exp === "number" && claims.exp > now &&
    (claims.nbf === undefined || claims.nbf <= now + 60) &&
    typeof claims.email === "string" && claims.email.includes("@");
  if (!valid) throw new HttpError(403, "sign_in");
  return claims.email.toLowerCase();
}

// --- Creating links ---------------------------------------------------------

const slugify = (s) =>
  s.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase().trim()
    .replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "");

function parseTarget(raw) {
  let s = typeof raw === "string" ? raw.trim() : "";
  if (s && !/^[a-z][a-z0-9+.-]*:/i.test(s)) s = `https://${s}`;
  let url;
  try {
    url = new URL(s);
  } catch {
    throw new HttpError(400, "bad_url");
  }
  if (!/^https?:$/.test(url.protocol) || !url.hostname.includes(".") || s.length > 4000) {
    throw new HttpError(400, "bad_url");
  }
  if (url.hostname === DOMAIN) throw new HttpError(400, "own_url");
  return url.href;
}

const recent = new Map();
function checkLimit(email) {
  const since = Date.now() - 3600_000;
  const times = (recent.get(email) || []).filter((t) => t > since);
  if (times.length >= HOURLY_LIMIT) throw new HttpError(429, "too_many");
  recent.set(email, [...times, Date.now()]);
}

async function readJson(req) {
  // A JSON body plus the Origin check stops other sites posting for the user.
  if (!/^application\/json\b/.test(req.headers["content-type"] || "")) throw new HttpError(415, "bad_request");
  if (req.headers.origin !== `https://${DOMAIN}`) throw new HttpError(403, "bad_request");
  let body = "";
  for await (const chunk of req) {
    body += chunk;
    if (body.length > MAX_BODY) throw new HttpError(413, "bad_url");
  }
  try {
    return Object(JSON.parse(body));
  } catch {
    throw new HttpError(400, "bad_request");
  }
}

async function createLink(req, email) {
  const input = await readJson(req);
  const longUrl = parseTarget(input.url);
  const wanted = typeof input.name === "string" ? input.name.trim() : "";
  const slug = slugify(wanted);
  if (wanted && (slug.length < 3 || slug.length > 50)) throw new HttpError(400, "bad_name");
  if (RESERVED.has(slug)) throw new HttpError(409, "name_taken");
  checkLimit(email);

  const r = await fetch(`${SHLINK_URL}/rest/v3/short-urls`, {
    method: "POST",
    headers: { "Content-Type": "application/json", "X-Api-Key": API_KEY },
    body: JSON.stringify({
      longUrl,
      tags: ["rodina", `od-${slugify(email.split("@")[0])}`],
      ...(slug && { customSlug: slug }),
    }),
    signal: AbortSignal.timeout(15_000),
  });
  const data = await r.json().catch(() => ({}));
  if (r.ok) return { shortUrl: data.shortUrl };
  if (String(data.type).endsWith("/non-unique-slug")) throw new HttpError(409, "name_taken");
  console.error(`Shlink answered ${r.status}: ${data.type || "unknown error"}`);
  throw new HttpError(502, "failed");
}

// --- Routes -----------------------------------------------------------------

async function handle(req, res) {
  const { pathname } = new URL(req.url, "http://local");
  const route = `${req.method === "HEAD" ? "GET" : req.method} ${pathname.replace(/(.)\/$/, "$1")}`;
  switch (route) {
    case "GET /healthz":
      return send(res, 200, "text/plain", "ok");
    case "GET /":
      return page(res, "index.html", 200, "public, max-age=300");
    case "GET /novy":
      await requireUser(req);
      return page(res, "novy.html");
    case "GET /novy/api/me":
      return json(res, 200, { email: await requireUser(req) });
    case "POST /novy/api/links":
      return json(res, 201, await createLink(req, await requireUser(req)));
    default:
      throw new HttpError(404, "not_found");
  }
}

createServer(async (req, res) => {
  try {
    await handle(req, res);
  } catch (e) {
    const status = e instanceof HttpError ? e.status : 500;
    if (status === 500) console.error(e);
    if (res.headersSent) return res.end();
    if (req.url.startsWith("/novy/api/")) return json(res, status, { error: e.code && status !== 500 ? e.code : "failed" });
    return page(res, "nejde.html", status).catch(() => res.end());
  }
}).listen(PORT, () => console.log(`Listening on ${PORT}, link form ${READY ? "on" : "off (Access or API key not set)"}`));

for (const s of ["SIGTERM", "SIGINT"]) process.on(s, () => process.exit(0));
