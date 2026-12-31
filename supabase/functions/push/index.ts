// Appelée par un webhook à chaque nouvelle ligne de « notifications ».
import { createClient } from "npm:@supabase/supabase-js@2";
import { JWT } from "npm:google-auth-library@9";

const account = JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT")!);
const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
const google = new JWT({
  email: account.client_email,
  key: account.private_key,
  scopes: ["https://www.googleapis.com/auth/firebase.messaging"],
});

const texts: Record<string, Record<string, string>> = {
  thursday: { fr: "Rappel : dahira demain.", ar: "تذكير: الدائرة غدًا.", wo: "Fàttali : suba la daayira." },
  host_assigned: { fr: "Vous accueillez le dahira.", ar: "ستستضيف الدائرة.", wo: "Yaay dalal daayira ji." },
  host_reminder: {
    fr: "Rappel : bientôt votre tour d’accueil.",
    ar: "تذكير: اقترب دورك في الاستضافة.",
    wo: "Fàttali : sa waxtu dalal daayira ji jege na.",
  },
};

Deno.serve(async (req) => {
  if (req.headers.get("x-webhook-secret") !== Deno.env.get("WEBHOOK_SECRET")) {
    return new Response("refusé", { status: 401 });
  }
  const { record } = await req.json();
  const { data: devices, error } = await db.from("device_tokens")
    .select("token, lang").eq("member_id", record.member_id);
  if (error) return new Response(error.message, { status: 500 });
  if (!devices.length) return new Response("aucun téléphone");

  const { token: access } = await google.getAccessToken();
  for (const d of devices) {
    const body = texts[record.kind]?.[d.lang] ?? texts[record.kind]?.fr ??
      record.data?.[`title_${d.lang}`] ?? record.data?.title_fr ?? "Nouvelle notification";
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
      {
        method: "POST",
        headers: { Authorization: `Bearer ${access}`, "Content-Type": "application/json" },
        body: JSON.stringify({
          message: {
            token: d.token,
            notification: { title: "Fathoul Wahab", body: body || record.data?.title_fr },
            android: { priority: "high" },
            webpush: { fcm_options: { link: "https://fallou30.github.io/fathul_wahab/" } },
          },
        }),
      },
    );
    // 404 : l'application a été désinstallée ou le membre s'est déconnecté.
    if (res.status === 404) await db.from("device_tokens").delete().eq("token", d.token);
    else if (!res.ok) console.error(await res.text());
  }
  return new Response("ok");
});
