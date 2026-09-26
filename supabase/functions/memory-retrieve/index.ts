import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import {
  retrieveMemoryContext,
  userSupabase
} from "../_shared/memory.ts";

type Input = {
  householdID: string;
  query: string;
  feature?: string;
  threshold?: number;
  count?: number;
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
    if (!input.householdID || !input.query?.trim()) {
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

    const context = await retrieveMemoryContext(
      supabase,
      input.householdID,
      input.query,
      input.feature ?? "manual_retrieval",
      {
        threshold: input.threshold,
        count: input.count
      }
    );

    return Response.json({
      matches: context.matches,
      context: context.text
    });
  } catch (error) {
    console.error(error);
    return Response.json(
      { error: "internal_error" },
      { status: 500 }
    );
  }
});
