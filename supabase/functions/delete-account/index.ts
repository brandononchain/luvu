import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

Deno.serve(async (request) => {
  if (request.method !== "POST") {
    return Response.json({ error: "method_not_allowed" }, { status: 405 });
  }

  const authHeader = request.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    return Response.json({ error: "unauthorized" }, { status: 401 });
  }

  const url = Deno.env.get("SUPABASE_URL");
  const publishable = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRole = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!url || !publishable || !serviceRole) {
    return Response.json({ error: "server_not_configured" }, { status: 503 });
  }

  const userClient = createClient(url, publishable, {
    global: { headers: { Authorization: authHeader } }
  });

  const token = authHeader.replace("Bearer ", "");
  const { data: userData, error: userError } = await userClient.auth.getUser(token);
  if (userError || !userData.user) {
    return Response.json({ error: "unauthorized" }, { status: 401 });
  }

  const userID = userData.user.id;
  const admin = createClient(url, serviceRole, {
    auth: { autoRefreshToken: false, persistSession: false }
  });

  const { data: membership, error: membershipError } = await admin
    .from("household_members")
    .select("household_id")
    .eq("user_id", userID)
    .maybeSingle();

  if (membershipError) {
    console.error(membershipError);
    return Response.json({ error: "membership_lookup_failed" }, { status: 500 });
  }

  if (membership?.household_id) {
    const householdID = membership.household_id;

    const { count, error: countError } = await admin
      .from("household_members")
      .select("*", { count: "exact", head: true })
      .eq("household_id", householdID)
      .neq("user_id", userID);

    if (countError) {
      console.error(countError);
      return Response.json({ error: "household_lookup_failed" }, { status: 500 });
    }

    // Private memories belong only to their creator and should not survive deletion.
    const { error: privateMemoryError } = await admin
      .from("shared_memories")
      .delete()
      .eq("household_id", householdID)
      .eq("created_by", userID)
      .eq("visibility", "privateToCreator");

    if (privateMemoryError) {
      console.error(privateMemoryError);
      return Response.json({ error: "private_memory_cleanup_failed" }, { status: 500 });
    }

    const { error: privateSemanticMemoryError } = await admin
      .from("memory_documents")
      .delete()
      .eq("household_id", householdID)
      .eq("owner_user_id", userID)
      .eq("visibility", "privateToCreator");

    if (privateSemanticMemoryError) {
      console.error(privateSemanticMemoryError);
      return Response.json(
        { error: "private_semantic_memory_cleanup_failed" },
        { status: 500 }
      );
    }

    if ((count ?? 0) === 0) {
      // No partner remains. Delete the household so all shared data cascades cleanly.
      const { error: householdDeleteError } = await admin
        .from("households")
        .delete()
        .eq("id", householdID);

      if (householdDeleteError) {
        console.error(householdDeleteError);
        return Response.json({ error: "household_cleanup_failed" }, { status: 500 });
      }
    } else {
      // Preserve shared content for the remaining partner. Creator FKs are ON DELETE SET NULL.
      await admin.from("audit_events").insert({
        household_id: householdID,
        actor_user_id: userID,
        event_type: "account_deleted"
      });
    }
  }

  const { error: deleteError } = await admin.auth.admin.deleteUser(userID);
  if (deleteError) {
    console.error(deleteError);
    return Response.json({ error: "delete_failed" }, { status: 500 });
  }

  return Response.json({ deleted: true });
});
