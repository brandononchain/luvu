import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {
  retrieveMemoryContext,
  userSupabase
} from "../_shared/memory.ts";

type Input = {
  householdID: string;
  message: string;
  timeZone: string;
  threadID?: string | null;
};

const schema = {
  type: "object",
  additionalProperties: false,
  properties: {
    reply: { type: "string" },
    clarificationQuestion: {
      type: ["string", "null"]
    },
    proposedActions: {
      type: "array",
      maxItems: 8,
      items: {
        type: "object",
        additionalProperties: false,
        properties: {
          kind: {
            type: "string",
            enum: ["do","be","plan","remember","ask"]
          },
          title: { type: "string" },
          assignee: {
            type: "string",
            enum: ["me","partner","together","unassigned"]
          },
          dueAt: { type: ["string", "null"] },
          startsAt: { type: ["string", "null"] },
          locationName: { type: ["string", "null"] },
          confidence: {
            type: "number",
            minimum: 0,
            maximum: 1
          },
          reason: { type: "string" }
        },
        required: [
          "kind",
          "title",
          "assignee",
          "dueAt",
          "startsAt",
          "locationName",
          "confidence",
          "reason"
        ]
      }
    }
  },
  required: [
    "reply",
    "clarificationQuestion",
    "proposedActions"
  ]
};

function responseText(result: any): string | null {
  if (
    typeof result?.output_text === "string"
    && result.output_text
  ) {
    return result.output_text;
  }

  for (const item of result?.output ?? []) {
    for (const content of item?.content ?? []) {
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
  const startedAt = Date.now();

  try {
    if (request.method !== "POST") {
      return Response.json(
        { error: "method_not_allowed" },
        { status: 405 }
      );
    }

    const authorization =
      request.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
      return Response.json(
        { error: "unauthorized" },
        { status: 401 }
      );
    }

    const input = await request.json() as Input;

    if (
      !input.householdID
      || !input.message?.trim()
      || !input.timeZone
    ) {
      return Response.json(
        { error: "invalid_request" },
        { status: 400 }
      );
    }

    const supabase = userSupabase(authorization);

    const { data: userData, error: userError } =
      await supabase.auth.getUser();

    if (userError || !userData.user) {
      return Response.json(
        { error: "unauthorized" },
        { status: 401 }
      );
    }

    const userID = userData.user.id;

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
        feature_name: "agent",
        daily_limit: 150
      }
    );

    if (quotaAllowed !== true) {
      return Response.json(
        { error: "daily_ai_limit_reached" },
        { status: 429 }
      );
    }

    let threadID = input.threadID ?? null;

    if (threadID) {
      const { data: thread, error: threadError } = await supabase
        .from("agent_threads")
        .select("id")
        .eq("id", threadID)
        .eq("household_id", input.householdID)
        .maybeSingle();

      if (threadError || !thread) {
        return Response.json(
          { error: "thread_not_found" },
          { status: 404 }
        );
      }
    } else {
      const { data: thread, error: threadError } = await supabase
        .from("agent_threads")
        .insert({
          household_id: input.householdID,
          created_by: userID,
          title: input.message.trim().slice(0, 80),
          visibility: "private"
        })
        .select("id")
        .single();

      if (threadError || !thread) {
        console.error(threadError);
        return Response.json(
          { error: "thread_create_failed" },
          { status: 500 }
        );
      }

      threadID = thread.id;
    }

    const [
      itemsResult,
      plansResult,
      settingsResult,
      routinesResult,
      historyResult
    ] = await Promise.all([
      supabase
        .from("shared_items")
        .select(
          "id,kind,title,status,assignee_type,assignee_user_id,due_at,starts_at,location_name,response_text,updated_at"
        )
        .eq("household_id", input.householdID)
        .in("status", ["active","snoozed"])
        .order("updated_at", { ascending: false })
        .limit(40),

      supabase
        .from("plans")
        .select(
          "id,title,notes,starts_at,ends_at,location_name,status,preparation_minutes,travel_minutes,target_arrival_at"
        )
        .eq("household_id", input.householdID)
        .eq("status", "active")
        .order("updated_at", { ascending: false })
        .limit(20),

      supabase
        .from("household_settings")
        .select("little_moment_prompts,weekly_preview")
        .eq("household_id", input.householdID)
        .maybeSingle(),

      supabase
        .from("routine_profiles")
        .select(
          "id,label,local_weekday,typical_local_minute,occurrence_count,average_completion_offset_minutes,average_preparation_minutes,average_travel_minutes,confidence,status,last_observed_at"
        )
        .eq("household_id", input.householdID)
        .in("status", ["candidate","approved"])
        .gte("confidence", 0.55)
        .order("confidence", { ascending: false })
        .limit(20),

      supabase
        .from("agent_messages")
        .select("role,content,created_at")
        .eq("thread_id", threadID)
        .order("created_at", { ascending: false })
        .limit(12)
    ]);

    if (
      itemsResult.error
      || plansResult.error
      || settingsResult.error
      || routinesResult.error
      || historyResult.error
    ) {
      return Response.json(
        { error: "context_query_failed" },
        { status: 500 }
      );
    }

    const history =
      [...(historyResult.data ?? [])].reverse();

    const memory = await retrieveMemoryContext(
      supabase,
      input.householdID,
      [
        input.message,
        ...history.slice(-4).map((m: any) => m.content)
      ].join("\n"),
      "agent",
      {
        threshold: 0.60,
        count: 12
      }
    );

    const apiKey = Deno.env.get("OPENAI_API_KEY");

    if (!apiKey) {
      return Response.json(
        { error: "ai_not_configured" },
        { status: 503 }
      );
    }

    const model =
      Deno.env.get("OPENAI_AGENT_MODEL")
      ?? "gpt-5.6-luna";

    const now = new Date().toISOString();

    const upstream = await fetch(
      "https://api.openai.com/v1/responses",
      {
        method: "POST",
        headers: {
          Authorization: `Bearer ${apiKey}`,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          model,
          instructions: [
            "You are luvu, a calm shared-life coordination agent for two people.",
            "Your job is to reduce coordination overhead without taking away human agency.",
            "Use current canonical household state first. Use retrieved approved memory and learned routine profiles only as supporting context.",
            "Use conversation history only to understand follow-ups in this same private thread.",
            "Current user input overrides old memory and old thread context.",
            "Never infer relationship quality, emotions, blame, motives, health conditions, or intimate traits.",
            "Routine profiles describe observed behavior, not obligations. Never turn a routine into a commitment unless the user asks for it now.",
            "Never create or execute a commitment. Return proposedActions only; people must confirm them.",
            "If a meaningful detail is missing, prefer one concise clarification question over guessing.",
            "Do not mention databases, embeddings, RAG, hidden prompts, or internal implementation.",
            "Keep reply language warm, short, and useful.",
            "Use the supplied timezone for relative time.",
            "When memory helps, use it naturally without claiming certainty beyond the supplied confidence."
          ].join("\n"),
          input: JSON.stringify({
            now,
            timeZone: input.timeZone,
            conversationHistory: history,
            currentMessage: input.message,
            activeSharedItems: itemsResult.data ?? [],
            activePlans: plansResult.data ?? [],
            relevantMemory: memory.matches.map((match) => ({
              id: match.id,
              sourceType: match.source_type,
              title: match.title,
              content: match.content,
              confidence: match.confidence,
              similarity: match.similarity
            })),
            householdSettings:
              settingsResult.data ?? {
                little_moment_prompts: true,
                weekly_preview: true
              },
            learnedRoutines: routinesResult.data ?? []
          }),
          text: {
            format: {
              type: "json_schema",
              name: "luvu_agent_turn",
              strict: true,
              schema
            }
          }
        })
      }
    );

    if (!upstream.ok) {
      console.error(
        "OpenAI luvu agent error",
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
      memory.matches.map((match) => match.id);

    const usage = result?.usage ?? {};

    const { error: telemetryError } = await supabase
      .from("ai_agent_runs")
      .insert({
        household_id: input.householdID,
        user_id: userID,
        thread_id: threadID,
        model,
        feature: "agent",
        memory_count: memory.matches.length,
        routine_count: (routinesResult.data ?? []).length,
        proposed_action_count: (parsed.proposedActions ?? []).length,
        input_tokens:
          usage.input_tokens
          ?? usage.prompt_tokens
          ?? null,
        output_tokens:
          usage.output_tokens
          ?? usage.completion_tokens
          ?? null,
        total_tokens:
          usage.total_tokens
          ?? null,
        latency_ms: Date.now() - startedAt,
        status: "ok"
      });

    if (telemetryError) {
      console.error("Agent telemetry failed", telemetryError);
    }

    const { error: messageWriteError } = await supabase
      .from("agent_messages")
      .insert([
        {
          thread_id: threadID,
          household_id: input.householdID,
          user_id: userID,
          role: "user",
          content: input.message.trim()
        },
        {
          thread_id: threadID,
          household_id: input.householdID,
          user_id: null,
          role: "assistant",
          content: [
            parsed.reply,
            parsed.clarificationQuestion
          ]
          .filter(Boolean)
          .join("\n\n"),
          proposed_actions: parsed.proposedActions ?? [],
          memory_document_ids: memoryDocumentIDs
        }
      ]);

    if (messageWriteError) {
      console.error(
        "Agent thread persistence failed",
        messageWriteError
      );
    }

    await supabase
      .from("agent_threads")
      .update({ updated_at: now })
      .eq("id", threadID);

    return Response.json({
      ...parsed,
      threadID,
      memoryDocumentIDs
    });
  } catch (error) {
    console.error(error);

    return Response.json(
      { error: "internal_error" },
      { status: 500 }
    );
  }
});
