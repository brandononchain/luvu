import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {
  upsertMemoryDocument,
  userSupabase
} from "../_shared/memory.ts";

type Input = {
  candidateID: string;
  accept: boolean;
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
    if (!input.candidateID) {
      return Response.json(
        { error: "invalid_request" },
        { status: 400 }
      );
    }

    const supabase = userSupabase(authorization);

    const { data: candidate, error } = await supabase
      .from("memory_candidates")
      .select("*")
      .eq("id", input.candidateID)
      .eq("status", "pending")
      .single();

    if (error || !candidate) {
      return Response.json(
        { error: "candidate_not_found" },
        { status: 404 }
      );
    }

    if (!input.accept) {
      await supabase
        .from("memory_candidates")
        .update({
          status: "rejected",
          resolved_at: new Date().toISOString()
        })
        .eq("id", input.candidateID);

      return Response.json({
        accepted: false
      });
    }

    const { data: userData, error: userError } =
      await supabase.auth.getUser();

    if (userError || !userData.user) {
      return Response.json(
        { error: "unauthorized" },
        { status: 401 }
      );
    }

    const { data: memory, error: memoryError } = await supabase
      .from("shared_memories")
      .insert({
        household_id: candidate.household_id,
        kind: candidate.kind,
        key: candidate.key,
        value: candidate.value,
        visibility: candidate.visibility,
        source_label: candidate.source_label
          ?? "Learned with your approval",
        confidence: candidate.confidence,
        created_by: userData.user.id
      })
      .select()
      .single();

    if (memoryError || !memory) {
      console.error(memoryError);
      return Response.json(
        { error: "memory_write_failed" },
        { status: 500 }
      );
    }

    await upsertMemoryDocument(
      supabase,
      {
        householdID: candidate.household_id,
        ownerUserID:
          candidate.visibility === "privateToCreator"
            ? userData.user.id
            : null,
        visibility: candidate.visibility,
        sourceType: "explicit_memory",
        sourceID: memory.id,
        title: memory.key,
        content: `${memory.key}: ${memory.value}`,
        confidence: memory.confidence,
        importance: candidate.importance ?? 0.7,
        metadata: {
          memory_kind: memory.kind,
          learned_from: candidate.source_type,
          learned_source_id: candidate.source_id
        }
      }
    );

    await supabase
      .from("memory_candidates")
      .update({
        status: "accepted",
        resolved_at: new Date().toISOString()
      })
      .eq("id", input.candidateID);

    return Response.json({
      accepted: true,
      memory
    });
  } catch (error) {
    console.error(error);
    return Response.json(
      { error: "internal_error" },
      { status: 500 }
    );
  }
});
