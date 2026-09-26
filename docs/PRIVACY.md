# luvu privacy model

luvu handles relationship and household context as sensitive product data even when a specific field is not legally classified as sensitive.

## Principles

1. **Intentional capture only.** The Messages extension does not claim access to arbitrary native iMessage history.
2. **Shared means explicit.** Canonical household objects are created only after a user confirms them.
3. **AI proposes; people decide.** AI output is never itself a commitment.
4. **Raw capture retention is off by default.**
5. **Private memory stays private to its creator.**
6. **No advertising or cross-app tracking.**
7. **No relationship scoring, blame, inferred relationship quality, or emotional surveillance.**
8. **Export and account deletion are first-class product controls.**

## Data map

### Supabase Auth
- user ID
- email or Apple-auth identity/session

### Household
- pairing membership
- display names

### Shared life
- shared items
- plans and plan items
- timing/buffer choices
- approved shared memories
- moments/notes/photo asset paths
- suggestion feedback

### AI
The extraction and suggestion Edge Functions send only the context necessary for the requested feature to OpenAI.

Raw source text is not persisted by default. The household setting may explicitly opt into retention.

### Photos
Moment photos are stored in a private Supabase Storage bucket organized by household ID. RLS-backed storage policies limit access to household members.

## Extension session

The companion app writes the minimum session snapshot required by the Messages extension into the shared App Group container with iOS file protection enabled. It is cleared when the user signs out or leaves the household.

## Telemetry

Product analytics must never include raw conversation capture, memory values, note bodies, or photo contents. Analytics should be limited to event names and coarse product-state metadata.

## Deletion

Account deletion is performed server-side through an authenticated Edge Function. Household data that belongs to the remaining paired member may remain available to that member; user-owned Auth records are deleted.


## Semantic memory

M11 stores vector embeddings derived from authorized household content in the same household-scoped Supabase/Postgres security boundary.

Embeddings are used for semantic retrieval only.

- no cross-household vector search
- private-to-creator memory is filtered inside retrieval
- inferred durable memory requires human approval
- household embeddings are not a global training corpus
- deleting/updating explicit memory also updates its semantic representation
