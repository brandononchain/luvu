import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {
  retrieveMemoryContext,
  userSupabase
} from "../_shared/memory.ts";

type Input = {
  householdID: string;
  timeZone: string;
};

const outputSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    suggestions: {
      type: "array",
      maxItems: 6,
      items: {
        type: "object",
        additionalProperties: false,
        properties: {
          id: { type: ["string", "null"] },
          householdID: { type: "string" },
          kind: {
            type: "string",
            enum: [
              "leaveSoon",
              "openLoop",
              "planTemplate",
              "weeklyPreview",
              "littleMoment",
              "clarification"
            ]
          },
          title: { type: "string" },
          reason: { type: "string" },
          proposedAction: { type: ["string", "null"] },
          createdAt: { type: "string" },
          expiresAt: { type: ["string", "null"] }
        },
        required: [
          "id", "householdID", "kind", "title", "reason",
          "proposedAction", "createdAt", "expiresAt"
        ]
      }
    }
  },
  required: ["suggestions"]
};

function responseText(result: any): string | null {
  if (
    typeof result?.output_text === "string"
    && result.output_text
  ) {
    return result.output_text;
  }

  for (const output of result?.output ?? []) {
    for (const content of output?.content ?? []) {
      if (
        content?.type === "output_text"
        && typeof content.text === "string"
      ) {
        return content.text;
      }
    }
  }

  return null;
}

Deno.serve(async (request) => {
  try {
    if (request.method !== "POST") {
      return Response.json(
        { error: "method_not_allowed" },
        { status: 405 }
      );
    }

    const authorization = request.headers.get("Authorization");
    if (!authorization?.startsWith("Bearer ")) {
      return Response.json(
        { error: "unauthorized" },
        { status: 401 }
      );
    }

    const input = await request.json() as Input;
    if (!input.householdID) {
      return Response.json(
        { error: "invalid_request" },
        { status: 400 }
      );
    }

    const openAIKey = Deno.env.get("OPENAI_API_KEY");
    if (!openAIKey) {
      return Response.json(
        { error: "server_not_configured" },
        { status: 503 }
      );
    }

    const supabase = userSupabase(authorization);

    const { data: allowed } = await supabase.rpc(
      "is_household_member",
      { target_household: input.householdID }
    );

    if (allowed !== true) {
      return Response.json(
        { error: "forbidden" },
        { status: 403 }
      );
    }

    const { data: quotaAllowed } = await supabase.rpc(
      "consume_ai_request",
      {
        target_household: input.householdID,
        feature_name: "suggest",
        daily_limit: 100
      }
    );

    if (quotaAllowed !== true) {
      return Response.json(
        { error: "daily_ai_limit_reached" },
        { status: 429 }
      );
    }

    const [
      itemsResult,
      plansResult,
      memoryResult,
      settingsResult,
      feedbackResult,
      routinesResult
    ] = await Promise.all([
      supabase
        .from("shared_items")
        .select(
          "id,kind,title,status,due_at,starts_at,location_name,updated_at"
        )
        .eq("household_id", input.householdID)
        .neq("status", "archived")
        .limit(40),

      supabase
        .from("plans")
        .select(
          "id,title,notes,starts_at,ends_at,location_name,status,preparation_minutes,travel_minutes,target_arrival_at"
        )
        .eq("household_id", input.householdID)
        .eq("status", "active")
        .limit(20),

      supabase
        .from("shared_memories")
        .select("kind,key,value,source_label,confidence")
        .eq("household_id", input.householdID)
        .eq("visibility", "shared")
        .eq("state", "active")
        .limit(40),

      supabase
        .from("household_settings")
        .select("little_moment_prompts,weekly_preview")
        .eq("household_id", input.householdID)
        .maybeSingle(),

      supabase
        .from("suggestion_feedback")
        .select("suggestion_fingerprint,status")
        .eq("household_id", input.householdID)
        .eq("status", "dismissed")
        .limit(50),

      supabase
        .from("routine_profiles")
        .select(
          "id,label,local_weekday,typical_local_minute,occurrence_count,average_completion_offset_minutes,average_preparation_minutes,average_travel_minutes,confidence,status,last_observed_at"
        )
        .eq("household_id", input.householdID)
        .in("status", ["candidate", "approved"])
        .gte("confidence", 0.55)
        .order("confidence", { ascending: false })
        .limit(20)
    ]);

    if (
      itemsResult.error
      || plansResult.error
      || memoryResult.error
      || settingsResult.error
      || feedbackResult.error
      || routinesResult.error
    ) {
      return Response.json(
        { error: "context_query_failed" },
        { status: 500 }
      );
    }

    const activeQuery = [
      ...(itemsResult.data ?? []).map((item: any) => item.title),
      ...(plansResult.data ?? []).map((plan: any) => plan.title),
      "shared routines preferences decisions upcoming coordination"
    ]
      .filter(Boolean)
      .join(" · ");

    const semanticMemory = await retrieveMemoryContext(
      supabase,
      input.householdID,
      activeQuery,
      "suggest",
      {
        threshold: 0.60,
        count: 12
      }
    );

    const model =
      Deno.env.get("OPENAI_SUGGESTION_MODEL")
      ?? "gpt-5.6-luna";

    const now = new Date().toISOString();

    const upstream = await fetch(
      "https://api.openai.com/v1/responses",
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${openAIKey}`,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          model,
          instructions: [
            "You are luvu's coordination suggestion engine for a couple.",
            "Use only supplied household state and approved retrieved memory.",
            "Retrieved memory and learned routine profiles can explain routines, preferences, places, people, and prior decisions but never authorize a new commitment.",
            "A routine profile is observed behavior, not an obligation. Use it only when relevant to current coordination.",
            "Never infer relationship quality, emotions, intent, blame, or private facts.",
            "Never create commitments or take actions.",
            "Suggestions must be optional, calm, concrete, explainable, and grounded in supplied context.",
            "Prioritize open loops, upcoming timing, useful clarification, and lightweight plan templates.",
            "A littleMoment suggestion is a gentle optional prompt to notice or record a positive ordinary moment; never infer emotions or relationship quality.",
            "Honor household settings: never return weeklyPreview if weekly_preview is false, and never return littleMoment if little_moment_prompts is false.",
            "Avoid suggestions whose exact kind/title/reason appears in dismissed feedback.",
            "If retrieved memory conflicts with current canonical state, current canonical state wins.",
            "Do not repeat trivial completed work.",
            "Return no suggestion when nothing useful needs attention.",
            "The reason must explain the concrete source of the suggestion without exposing hidden reasoning."
          ].join("\n"),
          input: JSON.stringify({
            now,
            timeZone: input.timeZone,
            householdID: input.householdID,
            sharedItems: itemsResult.data ?? [],
            activePlans: plansResult.data ?? [],
            explicitSharedMemories: memoryResult.data ?? [],
            semanticMemory: semanticMemory.matches.map((memory) => ({
              id: memory.id,
              sourceType: memory.source_type,
              title: memory.title,
              content: memory.content,
              similarity: memory.similarity,
              confidence: memory.confidence
            })),
            householdSettings: settingsResult.data ?? {
              little_moment_prompts: true,
              weekly_preview: true
            },
            dismissedFeedback: feedbackResult.data ?? [],
            learnedRoutines: routinesResult.data ?? []
          }),
          text: {
            format: {
              type: "json_schema",
              name: "luvu_shared_life_suggestions",
              strict: true,
              schema: outputSchema
            }
          }
        })
      }
    );

    if (!upstream.ok) {
      console.error(
        "OpenAI suggestion error",
        upstream.status,
        await upstream.text()
      );
      return Response.json(
        { error: "ai_provider_error" },
        { status: 502 }
      );
    }

    const result = await upstream.json();
    const text = responseText(result);

    if (!text) {
      return Response.json(
        { error: "empty_ai_response" },
        { status: 502 }
      );
    }

    const parsed = JSON.parse(text);
    const memoryDocumentIDs =
      semanticMemory.matches.map((memory) => memory.id);

    for (const suggestion of parsed.suggestions ?? []) {
      suggestion.householdID = input.householdID;
      suggestion.createdAt = suggestion.createdAt || now;
      suggestion.id = crypto.randomUUID();
      suggestion.memoryDocumentIDs = memoryDocumentIDs;
    }

    return Response.json(parsed);
  } catch (error) {
    console.error(error);
    return Response.json(
      { error: "internal_error" },
      { status: 500 }
    );
  }
});
