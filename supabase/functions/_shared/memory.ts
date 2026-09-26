import { createClient, SupabaseClient } from "npm:@supabase/supabase-js@2";

export type MemoryMatch = {
  id: string;
  source_type: string;
  source_id: string | null;
  title: string | null;
  content: string;
  visibility: "shared" | "privateToCreator";
  confidence: number;
  importance: number;
  usefulness_score: number;
  similarity: number;
  hybrid_score: number;
  metadata: Record<string, unknown>;
};

export type MemoryContext = {
  matches: MemoryMatch[];
  text: string;
};

export function userSupabase(
  authorization: string
): SupabaseClient {
  const url = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_ANON_KEY");

  if (!url || !key) {
    throw new Error("supabase_not_configured");
  }

  return createClient(url, key, {
    global: {
      headers: {
        Authorization: authorization
      }
    }
  });
}

export async function embedText(
  text: string
): Promise<number[]> {
  const apiKey = Deno.env.get("OPENAI_API_KEY");
  if (!apiKey) {
    throw new Error("ai_not_configured");
  }

  const model =
    Deno.env.get("OPENAI_EMBEDDING_MODEL")
    ?? "text-embedding-3-small";

  const response = await fetch(
    "https://api.openai.com/v1/embeddings",
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        model,
        input: text,
        encoding_format: "float"
      })
    }
  );

  if (!response.ok) {
    console.error(
      "OpenAI embedding error",
      response.status,
      await response.text()
    );
    throw new Error("embedding_provider_error");
  }

  const payload = await response.json();
  const embedding = payload?.data?.[0]?.embedding;

  if (!Array.isArray(embedding)) {
    throw new Error("empty_embedding");
  }

  return embedding;
}

export async function retrieveMemoryContext(
  supabase: SupabaseClient,
  householdID: string,
  query: string,
  feature: string,
  options?: {
    threshold?: number;
    count?: number;
  }
): Promise<MemoryContext> {
  const clean = query.trim();
  if (!clean) {
    return { matches: [], text: "" };
  }

  const queryEmbedding = await embedText(clean);

  const { data, error } = await supabase.rpc(
    "match_luvu_memories",
    {
      target_household: householdID,
      query_embedding: queryEmbedding,
      match_threshold: options?.threshold ?? 0.62,
      match_count: options?.count ?? 10
    }
  );

  if (error) {
    console.error("Memory retrieval error", error);
    return { matches: [], text: "" };
  }

  const matches = (data ?? []) as MemoryMatch[];
  const fingerprint = await sha256(clean);

  await Promise.allSettled(
    matches.map((match, index) =>
      supabase.rpc("record_memory_retrieval", {
        target_memory: match.id,
        query_hash: fingerprint,
        feature_name: feature,
        similarity_score: match.similarity,
        result_rank: index + 1
      })
    )
  );

  const text = matches.length === 0
    ? ""
    : [
        "Relevant approved luvu memory:",
        ...matches.map((match, index) => {
          const label = match.title
            ? `${match.title}: `
            : "";
          return `${index + 1}. [${match.source_type}] ${label}${match.content}`;
        })
      ].join("\n");

  return { matches, text };
}

export async function upsertMemoryDocument(
  supabase: SupabaseClient,
  input: {
    householdID: string;
    ownerUserID?: string | null;
    visibility: "shared" | "privateToCreator";
    sourceType: string;
    sourceID: string;
    title?: string | null;
    content: string;
    confidence?: number;
    importance?: number;
    metadata?: Record<string, unknown>;
  }
): Promise<string> {
  const embedding = await embedText(input.content);
  const model =
    Deno.env.get("OPENAI_EMBEDDING_MODEL")
    ?? "text-embedding-3-small";

  const { data, error } = await supabase
    .from("memory_documents")
    .upsert(
      {
        household_id: input.householdID,
        owner_user_id: input.ownerUserID ?? null,
        visibility: input.visibility,
        source_type: input.sourceType,
        source_id: input.sourceID,
        title: input.title ?? null,
        content: input.content,
        embedding,
        embedding_model: model,
        confidence: input.confidence ?? 1,
        importance: input.importance ?? 0.5,
        metadata: input.metadata ?? {}
      },
      {
        onConflict: "household_id,source_type,source_id"
      }
    )
    .select("id")
    .single();

  if (error || !data?.id) {
    console.error("Memory index error", error);
    throw new Error("memory_index_failed");
  }

  return data.id;
}

async function sha256(value: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(value)
  );

  return Array.from(new Uint8Array(digest))
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}
