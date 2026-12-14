import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

// Called by the shared_items insert trigger. No caller secret is needed:
// it only acts on items created in the last few minutes and marks each
// item so it is sent at most once.
//
// Secrets (Supabase → Edge Functions → Secrets):
//   APNS_KEY_ID, APNS_TEAM_ID, APNS_PRIVATE_KEY (.p8 contents)
//   APNS_ENVIRONMENT = production (default) | sandbox
//   APNS_TOPIC = my.luvu.app (default)

const KIND_LABEL: Record<string, string> = {
  do: "a to-do",
  be: "somewhere to be",
  plan: "a plan",
  remember: "something to remember",
  ask: "a question",
};

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return Response.json({ error: "method_not_allowed" }, { status: 405 });
  }

  let itemID: string | undefined;
  try {
    ({ item_id: itemID } = await request.json());
  } catch {
    return Response.json({ error: "bad_request" }, { status: 400 });
  }
  if (!itemID || !/^[0-9a-f-]{36}$/i.test(itemID)) {
    return Response.json({ error: "bad_request" }, { status: 400 });
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { autoRefreshToken: false, persistSession: false } },
  );

  // Claim the item atomically (once, and only while fresh).
  const freshSince = new Date(Date.now() - 5 * 60 * 1000).toISOString();
  const { data: item, error: claimError } = await admin
    .from("shared_items")
    .update({ partner_notified_at: new Date().toISOString() })
    .eq("id", itemID)
    .is("partner_notified_at", null)
    .gte("created_at", freshSince)
    .select("id, household_id, kind, title, created_by")
    .maybeSingle();

  if (claimError) {
    console.error("claim failed", claimError);
    return Response.json({ error: "claim_failed" }, { status: 500 });
  }
  if (!item) {
    return Response.json({ skipped: "not_fresh_or_already_sent" }, { status: 200 });
  }

  const [{ data: members }, { data: devices }] = await Promise.all([
    admin.from("household_members").select("user_id, display_name").eq("household_id", item.household_id),
    admin.from("device_registrations").select("id, push_token, user_id")
      .eq("household_id", item.household_id)
      .neq("user_id", item.created_by),
  ]);

  if (!devices?.length) {
    return Response.json({ skipped: "no_partner_devices" }, { status: 200 });
  }

  const keyID = Deno.env.get("APNS_KEY_ID");
  const teamID = Deno.env.get("APNS_TEAM_ID");
  const privateKey = Deno.env.get("APNS_PRIVATE_KEY");
  if (!keyID || !teamID || !privateKey) {
    console.warn("APNs not configured; skipping push");
    return Response.json({ skipped: "apns_not_configured" }, { status: 202 });
  }

  const sender = members?.find((m) => m.user_id === item.created_by)?.display_name ?? "Your person";
  const host = (Deno.env.get("APNS_ENVIRONMENT") ?? "production") === "sandbox"
    ? "api.sandbox.push.apple.com"
    : "api.push.apple.com";
  const topic = Deno.env.get("APNS_TOPIC") ?? "my.luvu.app";
  const jwt = await apnsJWT(keyID, teamID, privateKey);

  const payload = JSON.stringify({
    aps: {
      alert: {
        title: `${sender} added ${KIND_LABEL[item.kind] ?? "something"}`,
        body: item.title,
      },
      sound: "default",
      "content-available": 1,
      "thread-id": `household-${item.household_id}`,
    },
    item_id: item.id,
  });

  const results = await Promise.all(devices.map(async (device) => {
    const response = await fetch(`https://${host}/3/device/${device.push_token}`, {
      method: "POST",
      headers: {
        authorization: `bearer ${jwt}`,
        "apns-topic": topic,
        "apns-push-type": "alert",
        "apns-priority": "10",
        "content-type": "application/json",
      },
      body: payload,
    });

    if (response.status === 410 || response.status === 400) {
      const reason = await response.text();
      if (response.status === 410 || reason.includes("BadDeviceToken")) {
        await admin.from("device_registrations").delete().eq("id", device.id);
      }
      return { status: response.status, reason };
    }
    return { status: response.status };
  }));

  return Response.json({ sent: results.filter((r) => r.status === 200).length, results });
});

async function apnsJWT(keyID: string, teamID: string, pem: string): Promise<string> {
  const der = Uint8Array.from(
    atob(pem.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "")),
    (c) => c.charCodeAt(0),
  );
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );

  const encode = (value: object | Uint8Array) => {
    const bytes = value instanceof Uint8Array
      ? value
      : new TextEncoder().encode(JSON.stringify(value));
    return btoa(String.fromCharCode(...bytes))
      .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
  };

  const unsigned = `${encode({ alg: "ES256", kid: keyID })}.${
    encode({ iss: teamID, iat: Math.floor(Date.now() / 1000) })
  }`;
  const signature = new Uint8Array(
    await crypto.subtle.sign(
      { name: "ECDSA", hash: "SHA-256" },
      key,
      new TextEncoder().encode(unsigned),
    ),
  );
  return `${unsigned}.${encode(signature)}`;
}
