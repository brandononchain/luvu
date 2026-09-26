import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {
  upsertMemoryDocument,
  userSupabase
} from "../_shared/memory.ts";

type Input = {
  householdID: string;
  sourceType: string;
  sourceID: string;
  title?: string | null;
  content: string;
  visibility?: "shared" | "privateToCreator";
  confidence?: number;
  importance?: number;
  metadata?: Record<string, unknown>;
};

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
      || !input.content?.trim()
    ) {
      return Response.json(
        { error: "invalid_request" },
        { status: 400 }
      );
    }

    const supabase = userSupabase(authorization);

    const { data: allowed, error: membershipError } =
      await supabase.rpc("is_household_member", {
        target_household: input.householdID
      });

    if (membershipError || allowed !== true) {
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
          feature_name: "embedding",
          daily_limit: 1000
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

    const visibility = input.visibility ?? "shared";

    const id = await upsertMemoryDocument(
      supabase,
      {
        householdID: input.householdID,
        ownerUserID:
          visibility === "privateToCreator"
            ? userData.user.id
            : null,
        visibility,
        sourceType: input.sourceType,
        sourceID: input.sourceID,
        title: input.title ?? null,
        content: input.content.trim(),
        confidence: input.confidence ?? 1,
        importance: input.importance ?? 0.5,
        metadata: input.metadata ?? {}
      }
    );

    return Response.json({
      indexed: true,
      memoryDocumentID: id
    });
  } catch (error) {
    console.error(error);
    return Response.json(
      { error: "internal_error" },
      { status: 500 }
    );
  }
});
