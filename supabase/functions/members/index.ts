// Inscription d'un membre par le bureau (avec ou sans e-mail).
// La clé de service reste ici : l'application ne la connaît jamais.
import { createClient } from "npm:@supabase/supabase-js@2";

const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
  auth: { persistSession: false },
});
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const reply = (body: unknown, status = 200) =>
  Response.json(body, { status, headers: cors });
const validEmail = (e: string) => /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(e);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  // Qui appelle ? Seul un membre accepté qui gère les membres est autorisé.
  const token = (req.headers.get("Authorization") ?? "").replace("Bearer ", "");
  const { data: caller } = await db.auth.getUser(token);
  if (!caller?.user) return reply({ error: "not_allowed" }, 401);
  const { data: me } = await db.from("profiles")
    .select("status, is_super_admin, permissions").eq("id", caller.user.id).single();
  if (me?.status !== "accepted" || !(me.is_super_admin || me.permissions.includes("manage_members"))) {
    return reply({ error: "not_allowed" }, 403);
  }

  const body = await req.json();
  const email = String(body.email ?? "").trim().toLowerCase();
  if (email && !validEmail(email)) return reply({ error: "bad_email" }, 400);

  if (body.action === "add") {
    const fullName = String(body.full_name ?? "").trim();
    if (fullName.length < 2) return reply({ error: "bad_name" }, 400);
    const { data, error } = await db.auth.admin.createUser({
      email: email || `sans-compte-${crypto.randomUUID()}@fathoulwahab.invalid`,
      password: crypto.randomUUID() + "aA1!",
      email_confirm: true,
      user_metadata: {
        full_name: fullName,
        phone: String(body.phone ?? ""),
        neighbourhood: String(body.neighbourhood ?? ""),
        consent: "true",
        password_pending: true,
      },
    });
    if (error) return reply({ error: error.message }, 400);
    const { error: update } = await db.from("profiles")
      .update({ status: "accepted" }).eq("id", data.user.id);
    if (update) return reply({ error: update.message }, 500);
    await db.from("journal").insert({ actor: caller.user.id, action: "add_member", target: data.user.id });
    return reply({ id: data.user.id });
  }

  if (body.action === "email") {
    // Seulement pour un membre inscrit sans e-mail : on ne remplace jamais une adresse existante.
    const { data: member } = await db.from("profiles").select("email").eq("id", body.member).single();
    if (!email || !member || member.email !== "") return reply({ error: "not_allowed" }, 400);
    const { error } = await db.auth.admin.updateUserById(body.member, { email, email_confirm: true });
    if (error) return reply({ error: error.message }, 400);
    await db.from("profiles").update({ email }).eq("id", body.member);
    await db.from("journal").insert({ actor: caller.user.id, action: "set_email", target: body.member });
    return reply({ id: body.member });
  }

  return reply({ error: "bad_action" }, 400);
});
