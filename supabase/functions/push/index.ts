// Appelée par un webhook à chaque nouvelle ligne de « notifications » :
// envoie la notification sur les téléphones, puis un e-mail.
import { createClient } from "npm:@supabase/supabase-js@2";
import { JWT } from "npm:google-auth-library@9";

const account = JSON.parse(Deno.env.get("FCM_SERVICE_ACCOUNT")!);
const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
const google = new JWT({
  email: account.client_email,
  key: account.private_key,
  scopes: ["https://www.googleapis.com/auth/firebase.messaging"],
});
const site = "https://fallou30.github.io/fathul_wahab/";

const texts: Record<string, Record<string, string>> = {
  thursday: { fr: "Rappel : dahira demain.", ar: "تذكير: الدائرة غدًا.", wo: "Fàttali : suba la daayira." },
  host_assigned: {
    fr: "Vous accueillez le dahira.",
    ar: "ستستضيف الدائرة.",
    wo: "Yaay dalal daayira ji.",
  },
  host_reminder: {
    fr: "Rappel : bientôt votre tour d’accueil.",
    ar: "تذكير: اقترب دورك في الاستضافة.",
    wo: "Fàttali : sa waxtu dalal daayira ji jege na.",
  },
  approval: { fr: "Une annonce attend votre validation.", ar: "إعلان ينتظر موافقتكم.", wo: "Am na yégle yu ñu wara nangu." },
  rejected: { fr: "Votre annonce a été refusée.", ar: "تم رفض إعلانكم.", wo: "Nanguwuñu sa yégle." },
  swap_request: { fr: "Un membre demande un échange.", ar: "عضو يطلب تبديل دوره.", wo: "Am na ku laaj wecco." },
  swap_refused: { fr: "Votre échange a été refusé.", ar: "تم رفض طلب التبديل.", wo: "Nanguwuñu sa wecco." },
  swap_done: { fr: "Votre date d’accueil a changé.", ar: "تغيّر موعد استضافتكم.", wo: "Sa bés bu ngay dalal soppi na." },
  // Pour les tâches, le titre est ajouté à la suite.
  task: { fr: "Nouvelle tâche :", ar: "مهمة جديدة:", wo: "Liggéey bu bees :" },
  task_due: { fr: "Tâche à finir demain :", ar: "مهمة تنتهي غدًا:", wo: "Liggéey bi war a jeex suba :" },
  task_done: { fr: "Tâche terminée :", ar: "تم إنجاز المهمة:", wo: "Liggéey bi jeex na :" },
  task_validated: { fr: "Tâche validée :", ar: "تم اعتماد المهمة:", wo: "Nangu nañu liggéey bi :" },
  payment_declared: { fr: "Paiement à vérifier :", ar: "دفعة تنتظر التحقق:", wo: "Feyit bu ñu wara seet :" },
  payment_confirmed: { fr: "Paiement confirmé :", ar: "تم تأكيد الدفعة:", wo: "Dëggal nañu sa feyit :" },
  payment_rejected: { fr: "Paiement refusé :", ar: "تم رفض الدفعة:", wo: "Nanguwuñu sa feyit :" },
  campaign: { fr: "Nouvelle collecte :", ar: "حملة جمع جديدة:", wo: "Dajale bu bees :" },
};

// Le rappel du jeudi ne part pas par e-mail : il épuiserait le quota gratuit.
const emailKinds = [
  "announcement", "host_assigned", "host_reminder", "event_reminder", "task", "task_due",
];

async function sendPush(record: any, text: (lang: string) => string) {
  const { data: devices, error } = await db.from("device_tokens")
    .select("token, lang").eq("member_id", record.member_id);
  if (error) throw error;
  if (!devices.length) return;
  const { token: access } = await google.getAccessToken();
  for (const d of devices) {
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
      {
        method: "POST",
        headers: { Authorization: `Bearer ${access}`, "Content-Type": "application/json" },
        body: JSON.stringify({
          message: {
            token: d.token,
            notification: { title: "Fathoul Wahab", body: text(d.lang) },
            android: { priority: "high" },
            webpush: { fcm_options: { link: site } },
          },
        }),
      },
    );
    // 404 : l'application a été désinstallée ou le membre s'est déconnecté.
    if (res.status === 404) await db.from("device_tokens").delete().eq("token", d.token);
    else if (!res.ok) console.error(await res.text());
  }
}

// Sans les deux secrets Brevo, aucun e-mail n'est envoyé.
async function sendEmail(to: string, subject: string) {
  const key = Deno.env.get("BREVO_API_KEY"), from = Deno.env.get("EMAIL_FROM");
  if (!key || !from || !to) return;
  const res = await fetch("https://api.brevo.com/v3/smtp/email", {
    method: "POST",
    headers: { "api-key": key, "Content-Type": "application/json" },
    body: JSON.stringify({
      sender: { name: "Fathoul Wahab", email: from },
      to: [{ email: to }],
      subject,
      textContent: `${subject}\n\n${site}`,
    }),
  });
  if (!res.ok) console.error(await res.text());
}

Deno.serve(async (req) => {
  if (req.headers.get("x-webhook-secret") !== Deno.env.get("WEBHOOK_SECRET")) {
    return new Response("refusé", { status: 401 });
  }
  const { record } = await req.json();
  const { data: member, error } = await db.from("profiles")
    .select("email, lang, notify_push, notify_email").eq("id", record.member_id).single();
  if (error) return new Response(error.message, { status: 500 });

  const text = (lang: string) => {
    const title = record.data?.[`title_${lang}`] || record.data?.title_fr || "";
    const fixed = texts[record.kind]?.[lang] || texts[record.kind]?.fr;
    if (fixed && /^(task|payment|campaign)/.test(record.kind)) return `${fixed} ${title}`;
    return fixed || title || "Nouvelle notification";
  };

  // Un échec d'un canal n'empêche pas l'autre.
  const jobs: Promise<void>[] = [];
  // Un message urgent ignore les réglages de réception.
  const urgent = record.data?.urgent === true;
  if (urgent || member.notify_push) jobs.push(sendPush(record, text));
  if ((urgent || member.notify_email) && emailKinds.includes(record.kind)) {
    const date = record.data?.date ? ` (${record.data.date})` : "";
    jobs.push(sendEmail(member.email, text(member.lang) + date));
  }
  for (const r of await Promise.allSettled(jobs)) {
    if (r.status === "rejected") console.error(r.reason);
  }
  return new Response("ok");
});
