import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { userSupabase } from "../_shared/memory.ts";

type Input = {
  householdID: string;
  sourceType: "shared_item" | "plan" | "ask" | "moment";
  sourceID: string;
  label: string;
  scheduledAt?: string | null;
  observedAt?: string | null;
  preparationMinutes?: number | null;
  travelMinutes?: number | null;
  timeZone: string;
};

const WEEKDAYS = ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"];

function signatureFor(label: string): string {
  return label
    .toLowerCase()
    .normalize("NFKD")
    .replace(/[^a-z0-9\s]/g, " ")
    .replace(/\b(the|a|an|to|at|for|our|my|your)\b/g, " ")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, 120);
}

function localParts(date: Date, timeZone: string) {
  const formatter = new Intl.DateTimeFormat("en-US", {
    timeZone,
    weekday: "short",
    hour: "2-digit",
    minute: "2-digit",
    hourCycle: "h23"
  });

  const parts = Object.fromEntries(
    formatter.formatToParts(date).map((part) => [part.type, part.value])
  );

  const weekday = WEEKDAYS.indexOf(parts.weekday);
  const hour = Number(parts.hour);
  const minute = Number(parts.minute);

  return {
    weekday: weekday < 0 ? date.getUTCDay() : weekday,
    localMinute: hour * 60 + minute
  };
}

Deno.serve(async (request) => {
  try {
    if (request.method !== "POST") {
      return Response.json({ error: "method_not_allowed" }, { status: 405 });
    }

    const authorization = request.headers.get("Authorization");
    if (!authorization?.startsWith("Bearer ")) {
      return Response.json({ error: "unauthorized" }, { status: 401 });
    }

    const input = await request.json() as Input;
    if (!input.householdID || !input.sourceID || !input.label?.trim() || !input.timeZone) {
      return Response.json({ error: "invalid_request" }, { status: 400 });
    }

    const supabase = userSupabase(authorization);
    const { data: userData, error: userError } = await supabase.auth.getUser();

    if (userError || !userData.user) {
      return Response.json({ error: "unauthorized" }, { status: 401 });
    }

    const { data: allowed } = await supabase.rpc(
      "is_household_member",
      { target_household: input.householdID }
    );

    if (allowed !== true) {
      return Response.json({ error: "forbidden" }, { status: 403 });
    }

    const observedAt = input.observedAt ? new Date(input.observedAt) : new Date();
    const scheduledAt = input.scheduledAt ? new Date(input.scheduledAt) : null;
    const local = localParts(scheduledAt ?? observedAt, input.timeZone);
    const signature = signatureFor(input.label);

    if (!signature) {
      return Response.json({ error: "empty_signature" }, { status: 400 });
    }

    const completionOffsetMinutes = scheduledAt
      ? Math.round((observedAt.getTime() - scheduledAt.getTime()) / 60000)
      : null;

    const { error: insertError } = await supabase
      .from("routine_observations")
      .upsert(
        {
          household_id: input.householdID,
          user_id: userData.user.id,
          source_type: input.sourceType,
          source_id: input.sourceID,
          signature,
          label: input.label.trim(),
          observed_at: observedAt.toISOString(),
          scheduled_at: scheduledAt?.toISOString() ?? null,
          local_weekday: local.weekday,
          local_minute: local.localMinute,
          completion_offset_minutes: completionOffsetMinutes,
          preparation_minutes: input.preparationMinutes ?? null,
          travel_minutes: input.travelMinutes ?? null,
          metadata: {
            time_zone: input.timeZone
          }
        },
        {
          onConflict: "household_id,source_type,source_id,signature"
        }
      );

    if (insertError) throw insertError;

    const { data: profile, error: profileError } = await supabase.rpc(
      "refresh_routine_profile",
      {
        target_household: input.householdID,
        target_signature: signature,
        target_weekday: local.weekday
      }
    );

    if (profileError) throw profileError;

    let candidateCreated = false;

    if (profile?.status === "candidate" && profile.confidence >= 0.70) {
      const day = WEEKDAYS[profile.local_weekday] ?? "weekly";
      const minute = profile.typical_local_minute;
      const hour24 = Math.floor(minute / 60);
      const mins = minute % 60;
      const hour12 = ((hour24 + 11) % 12) + 1;
      const meridiem = hour24 >= 12 ? "PM" : "AM";
      const time = `${hour12}:${String(mins).padStart(2, "0")} ${meridiem}`;

      const { error: candidateError } = await supabase
        .from("memory_candidates")
        .upsert(
          {
            household_id: input.householdID,
            proposed_for_user_id: null,
            kind: "routine",
            key: profile.label,
            value: `Usually ${day} around ${time}`,
            visibility: "shared",
            source_label: `Observed ${profile.occurrence_count} matching outcomes over time`,
            source_type: "routine",
            source_id: profile.id,
            confidence: profile.confidence,
            importance: Math.min(0.85, 0.55 + profile.occurrence_count * 0.04),
            status: "pending"
          },
          {
            onConflict: "household_id,source_type,source_id,key,value",
            ignoreDuplicates: true
          }
        );

      if (!candidateError) candidateCreated = true;
    }

    return Response.json({
      observed: true,
      profile,
      candidateCreated
    });
  } catch (error) {
    console.error(error);
    return Response.json({ error: "internal_error" }, { status: 500 });
  }
});
