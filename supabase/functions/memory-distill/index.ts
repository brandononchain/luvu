import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { userSupabase } from "../_shared/memory.ts";

type Input = {
  householdID: string;
  sourceType: string;
  sourceID: string;
  sourceText: string;
};

const schema = {
  type: "object",
  additionalProperties: false,
  properties: {
    candidates: {
      type: "array",
      maxItems: 5,
      items: {
        type: "object",
        additionalProperties: false,
        properties: {
          kind: {
            type: "string",
            enum: [
              "person",
              "place",
              "preference",
              "routine",
              "decision",
              "fact"
            ]
          },
          key: { type: "string" },
          value: { type: "string" },
          visibility: {
            type: "string",
            enum: ["shared", "privateToCreator"]
          },
          confidence: {
            type: "number",
            minimum: 0,
            maximum: 1
          },
          importance: {
            type: "number",
            minimum: 0,
            maximum: 1
          },
          reason: { type: "string" }
        },
        required: [
          "kind",
          "key",
          "value",
          "visibility",
          "confidence",
          "importance",
          "reason"
        ]
      }
    }
  },
  required: ["candidates"]
};

function responseText(result: any): string | null {
  if (typeof result?.output_text === "string") {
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
    if (
      !input.householdID
      || !input.sourceType
      || !input.sourceID
      || !input.sourceText?.trim()
    ) {
      return Response.json(
        { error: "invalid_request" },
        { status: 400 }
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

    const { data: quotaAllowed } =
      await supabase.rpc(
        "consume_ai_request",
        {
          target_household: input.householdID,
          feature_name: "memory",
          daily_limit: 100
        }
      );

    if (quotaAllowed !== true) {
      return Response.json(
        { error: "daily_ai_limit_reached" },
        { status: 429 }
      );
    }

    const { data: userData, error: userError } =
      await supabase.auth.getUser();

    if (userError || !userData.user) {
      return Response.json(
        { error: "unauthorized" },
        { status: 401 }
      );
    }

    const apiKey = Deno.env.get("OPENAI_API_KEY");
    if (!apiKey) {
      return Response.json(
        { error: "ai_not_configured" },
        { status: 503 }
      );
    }

    const model =
      Deno.env.get("OPENAI_MEMORY_MODEL")
      ?? "gpt-5.6-luna";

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
            "You are luvu's memory distillation engine.",
            "Extract only durable shared-life memory that could help future coordination.",
            "Good candidates include stable preferences, recurring routines, named places, durable facts, and confirmed decisions.",
            "Do not infer emotions, relationship quality, blame, motives, health conditions, or intimate traits.",
            "Do not turn one-off tasks into routines unless the source explicitly establishes recurrence.",
            "Do not store passwords, financial account data, government IDs, secrets, or private message content that is not needed as a durable memory.",
            "Prefer no candidate over a weak candidate.",
            "Every candidate will require human approval before becoming durable memory."
          ].join("\n"),
          input: [
            `Source type: ${input.sourceType}`,
            `Source ID: ${input.sourceID}`,
            `Source text: ${input.sourceText}`
          ].join("\n"),
          text: {
            format: {
              type: "json_schema",
              name: "luvu_memory_candidates",
              strict: true,
              schema
            }
          }
        })
      }
    );

    if (!upstream.ok) {
      console.error(
        "OpenAI memory distill error",
        upstream.status,
        await upstream.text()
      );
      return Response.json(
        { error: "ai_provider_error" },
        { status: 502 }
      );
    }

    const result = await upstream.json();
    const output = responseText(result);

    if (!output) {
      return Response.json(
        { error: "empty_ai_response" },
        { status: 502 }
      );
    }

    const parsed = JSON.parse(output);
    const candidates = parsed.candidates ?? [];

    if (candidates.length === 0) {
      return Response.json({ candidates: [] });
    }

    const rows = candidates.map((candidate: any) => ({
      household_id: input.householdID,
      proposed_for_user_id:
        candidate.visibility === "privateToCreator"
          ? userData.user.id
          : null,
      kind: candidate.kind,
      key: candidate.key,
      value: candidate.value,
      visibility: candidate.visibility,
      source_label: candidate.reason,
      source_type: input.sourceType,
      source_id: input.sourceID,
      confidence: candidate.confidence,
      importance: candidate.importance,
      status: "pending"
    }));

    const { data, error } = await supabase
      .from("memory_candidates")
      .upsert(
        rows,
        {
          onConflict:
            "household_id,source_type,source_id,key,value",
          ignoreDuplicates: true
        }
      )
      .select();

    if (error) {
      console.error(error);
      return Response.json(
        { error: "candidate_write_failed" },
        { status: 500 }
      );
    }

    return Response.json({
      candidates: data ?? []
    });
  } catch (error) {
    console.error(error);
    return Response.json(
      { error: "internal_error" },
      { status: 500 }
    );
  }
});
