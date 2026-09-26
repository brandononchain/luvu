import "jsr:@supabase/functions-js/edge-runtime.d.ts";

type Input = {
  householdID: string;
  sourceText: string;
  timeZone: string;
};

const schema = {
  type: "object",
  additionalProperties: false,
  properties: {
    proposals: {
      type: "array",
      items: {
        type: "object",
        additionalProperties: false,
        properties: {
          id: { type: "string" },
          kind: { $ref: "#/$defs/kindField" },
          title: { $ref: "#/$defs/stringField" },
          assignee: { $ref: "#/$defs/assigneeField" },
          dueAt: { $ref: "#/$defs/dateField" },
          startsAt: { $ref: "#/$defs/dateField" },
          locationName: { $ref: "#/$defs/stringField" },
          sourceText: { type: "string" }
        },
        required: [
          "id", "kind", "title", "assignee", "dueAt",
          "startsAt", "locationName", "sourceText"
        ]
      }
    }
  },
  required: ["proposals"],
  $defs: {
    kindField: {
      type: "object",
      additionalProperties: false,
      properties: {
        value: { type: ["string", "null"], enum: ["do", "be", "plan", "remember", "ask", null] },
        confidence: { type: "number", minimum: 0, maximum: 1 },
        requiresConfirmation: { type: "boolean" }
      },
      required: ["value", "confidence", "requiresConfirmation"]
    },
    assigneeField: {
      type: "object",
      additionalProperties: false,
      properties: {
        value: { type: ["string", "null"], enum: ["me", "partner", "together", "unassigned", null] },
        confidence: { type: "number", minimum: 0, maximum: 1 },
        requiresConfirmation: { type: "boolean" }
      },
      required: ["value", "confidence", "requiresConfirmation"]
    },
    stringField: {
      type: "object",
      additionalProperties: false,
      properties: {
        value: { type: ["string", "null"] },
        confidence: { type: "number", minimum: 0, maximum: 1 },
        requiresConfirmation: { type: "boolean" }
      },
      required: ["value", "confidence", "requiresConfirmation"]
    },
    dateField: {
      type: "object",
      additionalProperties: false,
      properties: {
        value: { type: ["string", "null"] },
        confidence: { type: "number", minimum: 0, maximum: 1 },
        requiresConfirmation: { type: "boolean" }
      },
      required: ["value", "confidence", "requiresConfirmation"]
    }
  }
};

function responseText(result: any): string | null {
  if (typeof result?.output_text === "string" && result.output_text.length > 0) {
    return result.output_text;
  }

  for (const item of result?.output ?? []) {
    for (const content of item?.content ?? []) {
      if (content?.type === "output_text" && typeof content?.text === "string") {
        return content.text;
      }
    }
  }

  return null;
}

Deno.serve(async (request) => {
  try {
    if (request.method !== "POST") {
      return Response.json({ error: "method_not_allowed" }, { status: 405 });
    }

    const authHeader = request.headers.get("Authorization");
    if (!authHeader?.startsWith("Bearer ")) {
      return Response.json({ error: "unauthorized" }, { status: 401 });
    }

    const input = (await request.json()) as Input;
    if (!input.householdID || !input.sourceText?.trim()) {
      return Response.json({ error: "invalid_request" }, { status: 400 });
    }

    const supabaseURL = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!supabaseURL || !anonKey) {
      return Response.json({ error: "supabase_not_configured" }, { status: 503 });
    }

    // Verify this authenticated user is actually a member of the supplied household.
    const membership = await fetch(
      `${supabaseURL}/rest/v1/rpc/is_household_member`,
      {
        method: "POST",
        headers: {
          Authorization: authHeader,
          apikey: anonKey,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({ target_household: input.householdID })
      }
    );

    if (!membership.ok || (await membership.json()) !== true) {
      return Response.json({ error: "forbidden" }, { status: 403 });
    }

    const quota = await fetch(
      `${supabaseURL}/rest/v1/rpc/consume_ai_request`,
      {
        method: "POST",
        headers: {
          Authorization: authHeader,
          apikey: anonKey,
          "Content-Type": "application/json"
        },
        body: JSON.stringify({
          target_household: input.householdID,
          feature_name: "extract",
          daily_limit: 200
        })
      }
    );

    if (!quota.ok || (await quota.json()) !== true) {
      return Response.json({ error: "daily_ai_limit_reached" }, { status: 429 });
    }

    const apiKey = Deno.env.get("OPENAI_API_KEY");
    if (!apiKey) {
      return Response.json({ error: "ai_not_configured" }, { status: 503 });
    }

    const model = Deno.env.get("OPENAI_EXTRACTION_MODEL") ?? "gpt-5.6-luna";

    const upstream = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        model,
        instructions: [
          "You are luvu's shared-life extraction engine.",
          "Convert intentional user text into the smallest useful set of shared objects.",
          "Allowed kinds: do, be, plan, remember, ask.",
          "Never invent a person, date, time, place, or commitment.",
          "If a material field is ambiguous, set requiresConfirmation=true.",
          "Use the supplied timezone when interpreting relative dates.",
          "Return ISO-8601 timestamps for dates.",
          "The user must confirm proposals before anything becomes canonical."
        ].join("\n"),
        input: `Timezone: ${input.timeZone}\nText: ${input.sourceText}`,
        text: {
          format: {
            type: "json_schema",
            name: "luvu_shared_item_proposals",
            strict: true,
            schema
          }
        }
      })
    });

    if (!upstream.ok) {
      console.error("OpenAI error", upstream.status, await upstream.text());
      return Response.json({ error: "ai_provider_error" }, { status: 502 });
    }

    const result = await upstream.json();
    const outputText = responseText(result);
    if (!outputText) {
      return Response.json({ error: "empty_ai_response" }, { status: 502 });
    }

    const parsed = JSON.parse(outputText);
    for (const proposal of parsed.proposals ?? []) {
      if (!proposal.id) proposal.id = crypto.randomUUID();
      proposal.sourceText = input.sourceText;
    }

    const extractionLog = await fetch(
      `${supabaseURL}/rest/v1/ai_extractions`,
      {
        method: "POST",
        headers: {
          Authorization: authHeader,
          apikey: anonKey,
          "Content-Type": "application/json",
          Prefer: "return=minimal"
        },
        body: JSON.stringify({
          household_id: input.householdID,
          source_text: input.sourceText,
          proposal: parsed,
          model
        })
      }
    );

    if (!extractionLog.ok) {
      console.error("Extraction log failed", extractionLog.status, await extractionLog.text());
    }

    return Response.json(parsed);
  } catch (error) {
    console.error(error);
    return Response.json({ error: "internal_error" }, { status: 500 });
  }
});
