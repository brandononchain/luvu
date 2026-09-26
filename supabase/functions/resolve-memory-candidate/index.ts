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

    const { data: existingMemories, error: existingError } =
      await supabase
        .from("shared_memories")
        .select("*")
        .eq("household_id", candidate.household_id)
        .eq("kind", candidate.kind)
        .eq("state", "active")
        .ilike("key", candidate.key)
        .limit(1);

    if (existingError) {
      console.error(existingError);
      return Response.json(
        { error: "memory_conflict_lookup_failed" },
        { status: 500 }
      );
    }

    const existing = existingMemories?.[0] ?? null;

    if (
      existing
      && String(existing.value).trim().toLowerCase()
        === String(candidate.value).trim().toLowerCase()
    ) {
      await supabase
        .from("memory_candidates")
        .update({
          status: "accepted",
          resolved_at: new Date().toISOString()
        })
        .eq("id", input.candidateID);

      return Response.json({
        accepted: true,
        memory: existing,
        deduplicated: true
      });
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

    if (existing && existing.id !== memory.id) {
      const { error: conflictError } = await supabase
        .from("memory_conflicts")
        .insert({
          household_id: candidate.household_id,
          existing_memory_id: existing.id,
          candidate_id: candidate.id,
          proposed_kind: candidate.kind,
          proposed_key: candidate.key,
          proposed_value: candidate.value,
          status: "replace_existing",
          resolved_by: userData.user.id,
          resolved_at: new Date().toISOString()
        });

      if (conflictError) {
        console.error("Memory conflict audit failed", conflictError);
      }

      const { error: supersedeError } = await supabase.rpc(
        "supersede_memory",
        {
          old_memory: existing.id,
          new_memory: memory.id
        }
      );

      if (supersedeError) {
        console.error("Memory supersession failed", supersedeError);
      }
    }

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
