import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {
  upsertMemoryDocument,
  userSupabase
} from "../_shared/memory.ts";

type Input = {
  householdID: string;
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
    if (!input.householdID) {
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

    const [
      memoriesResult,
      plansResult,
      momentsResult,
      decisionsResult
    ] = await Promise.all([
      supabase
        .from("shared_memories")
        .select(
          "id,household_id,kind,key,value,visibility,source_label,confidence,created_by"
        )
        .eq("household_id", input.householdID)
        .limit(300),

      supabase
        .from("plans")
        .select(
          "id,household_id,title,notes,location_name,status,created_by"
        )
        .eq("household_id", input.householdID)
        .limit(200),

      supabase
        .from("moments")
        .select(
          "id,household_id,kind,title,body,created_by"
        )
        .eq("household_id", input.householdID)
        .limit(300),

      supabase
        .from("plan_decisions")
        .select(
          "id,household_id,question,decision,plan_id,created_by"
        )
        .eq("household_id", input.householdID)
        .not("decision", "is", null)
        .limit(200)
    ]);

    if (
      memoriesResult.error
      || plansResult.error
      || momentsResult.error
      || decisionsResult.error
    ) {
      console.error(
        memoriesResult.error,
        plansResult.error,
        momentsResult.error,
        decisionsResult.error
      );
      return Response.json(
        { error: "backfill_query_failed" },
        { status: 500 }
      );
    }

    let indexedMemories = 0;
    let indexedPlans = 0;
    let indexedMoments = 0;
    let indexedDecisions = 0;

    for (const memory of memoriesResult.data ?? []) {
      try {
        await upsertMemoryDocument(
          supabase,
          {
            householdID: memory.household_id,
            ownerUserID:
              memory.visibility === "privateToCreator"
                ? memory.created_by
                : null,
            visibility: memory.visibility,
            sourceType: "explicit_memory",
            sourceID: memory.id,
            title: memory.key,
            content: `${memory.key}: ${memory.value}`,
            confidence: memory.confidence ?? 1,
            importance: 0.75,
            metadata: {
              memory_kind: memory.kind,
              provenance: memory.source_label ?? "explicit"
            }
          }
        );
        indexedMemories += 1;
      } catch (error) {
        console.error("memory backfill row failed", memory.id, error);
      }
    }

    for (const plan of plansResult.data ?? []) {
      const content = [
        plan.title,
        plan.notes,
        plan.location_name
      ]
        .filter(Boolean)
        .join(". ");

      if (!content) continue;

      try {
        await upsertMemoryDocument(
          supabase,
          {
            householdID: plan.household_id,
            visibility: "shared",
            sourceType: "plan",
            sourceID: plan.id,
            title: plan.title,
            content,
            confidence: 1,
            importance: 0.62,
            metadata: {
              status: plan.status
            }
          }
        );
        indexedPlans += 1;
      } catch (error) {
        console.error("plan backfill row failed", plan.id, error);
      }
    }

    for (const moment of momentsResult.data ?? []) {
      const content = [
        moment.title,
        moment.body
      ]
        .filter(Boolean)
        .join(". ");

      if (!content) continue;

      try {
        await upsertMemoryDocument(
          supabase,
          {
            householdID: moment.household_id,
            visibility: "shared",
            sourceType: "moment",
            sourceID: moment.id,
            title: moment.title,
            content,
            confidence: 1,
            importance:
              moment.kind === "milestone"
                ? 0.72
                : 0.48,
            metadata: {
              moment_kind: moment.kind
            }
          }
        );
        indexedMoments += 1;
      } catch (error) {
        console.error("moment backfill row failed", moment.id, error);
      }
    }

    for (const decision of decisionsResult.data ?? []) {
      const content =
        `${decision.question}: ${decision.decision}`;

      try {
        await upsertMemoryDocument(
          supabase,
          {
            householdID: decision.household_id,
            visibility: "shared",
            sourceType: "plan_decision",
            sourceID: decision.id,
            title: decision.question,
            content,
            confidence: 1,
            importance: 0.72,
            metadata: {
              plan_id: decision.plan_id
            }
          }
        );
        indexedDecisions += 1;
      } catch (error) {
        console.error(
          "decision backfill row failed",
          decision.id,
          error
        );
      }
    }

    return Response.json({
      indexed: {
        memories: indexedMemories,
        plans: indexedPlans,
        moments: indexedMoments,
        decisions: indexedDecisions
      }
    });
  } catch (error) {
    console.error(error);
    return Response.json(
      { error: "internal_error" },
      { status: 500 }
    );
  }
});
