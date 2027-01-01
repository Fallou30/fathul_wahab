// Lit les balises de partage d'une page, pour les publications faites depuis le web.
// Réservée aux personnes autorisées à publier.
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const reply = (body: unknown, status = 200) => Response.json(body, { status, headers: cors });

// Seulement des sites publics : ni adresse IP, ni nom interne.
const allowed = (u: URL) =>
  (u.protocol === "https:" || u.protocol === "http:") && !u.port && !u.username &&
  u.hostname.includes(".") && !u.hostname.includes(":") &&
  !/^[\d.]+$/.test(u.hostname) && !/\.(local|internal|localhost)\.?$/i.test(u.hostname);

const decode = (s: string) =>
  s.replace(/&#(x?)([0-9a-f]+);/gi, (m, x, n) => {
    const code = parseInt(n, x ? 16 : 10);
    return code <= 0x10ffff ? String.fromCodePoint(code) : m;
  }).replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim();

async function read(link: string) {
  let url = new URL(link);
  for (let hop = 0; hop < 5; hop++) {
    if (!allowed(url)) break;
    const res = await fetch(url, {
      redirect: "manual",
      signal: AbortSignal.timeout(8000),
      headers: {
        "user-agent": /facebook|fb\./.test(url.hostname)
          ? "facebookexternalhit/1.1"
          : "TelegramBot (like TwitterBot)",
      },
    });
    const next = res.headers.get("location");
    if (res.status >= 300 && res.status < 400 && next) {
      await res.body?.cancel();
      url = new URL(next, url);
      continue;
    }
    if (!res.ok || !res.headers.get("content-type")?.includes("html") || !res.body) break;
    const text = new TextDecoder();
    let html = "";
    for await (const chunk of res.body) {
      html += text.decode(chunk, { stream: true });
      if (html.length > 2_000_000) break;
    }
    return { html, url };
  }
  return null;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  const user = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
    auth: { persistSession: false },
  });
  const { data: canPost } = await user.rpc("can_post");
  if (canPost !== true) return reply({ error: "not_allowed" }, 403);

  try {
    const page = await read(String((await req.json()).url ?? ""));
    if (!page) return reply({});
    const meta = new Map<string, string>();
    for (const tag of page.html.match(/<meta\s[^>]*>/gi) ?? []) {
      const attributes = new Map(
        [...tag.matchAll(/([a-z:]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/gi)]
          .map((a) => [a[1].toLowerCase(), a[2] ?? a[3] ?? ""]),
      );
      const key = (attributes.get("property") ?? attributes.get("name") ?? "").toLowerCase();
      const value = attributes.get("content");
      if (key && value && !meta.has(key)) meta.set(key, value);
    }
    const first = (...keys: string[]) =>
      decode(keys.map((k) => meta.get(k)).find((v) => v) ?? "");
    let image = first("og:image", "og:image:url", "twitter:image");
    if (image) image = new URL(image, page.url).href;
    return reply({
      title: (first("og:title", "twitter:title") ||
        decode(page.html.match(/<title[^>]*>([^<]*)<\/title>/i)?.[1] ?? "")).slice(0, 200),
      description: first("og:description", "twitter:description", "description").slice(0, 300),
      image: image.startsWith("https://") ? image : "",
    });
  } catch (error) {
    console.error(error);
    return reply({});
  }
});
