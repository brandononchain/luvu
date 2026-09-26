# Local + production setup

## Requirements

- macOS with current Xcode
- Swift 6.2 compatible toolchain
- XcodeGen
- dedicated Supabase project for luvu
- OpenAI API key stored only as a Supabase Edge Function secret
- Apple Developer account for App Group / Messages / Sign in with Apple / APNs

## iOS configuration

Provide these Xcode build settings:

```
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_ANON_KEY=<sb_publishable_... or supported legacy anon key>
```

Despite the historical setting name, prefer a modern **publishable** Supabase key for the app.

Never put a Supabase secret/service-role key or OpenAI API key in the iOS bundle.

Generate the project:

```bash
cd ios
xcodegen generate
```

## Database

Apply in order:

1. `0001_initial.sql`
2. `0002_pairing_realtime.sql`
3. `0003_m2_hardening.sql`
4. `0004_shared_life_layers.sql`
5. `0005_reliability_privacy.sql`
6. `0006_moments_storage.sql`
7. `0007_intelligence_feedback.sql`
8. `0008_ai_usage_guardrails.sql`
9. `0009_account_deletion_semantics.sql`
10. `0010_ai_retention_defaults.sql`
11. `0011_household_lifecycle.sql`
12. `0012_m10_live_bubbles.sql`
13. `0013_m11_semantic_memory.sql`
14. `0014_m11_memory_feedback.sql`
15. `0015_m11_candidate_hardening.sql`
16. `0016_m11_agent_quotas.sql
17. `0017_production_rls_hardening.sql`
18. `0018_api_surface_hardening.sql
19. `0019_backend_http_runtime.sql`
20. `0020_fix_invite_crypto_lookup.sql```

Then run Supabase security and performance advisors and fix every relevant finding before TestFlight.

Verify:
- RLS enabled on every exposed luvu table
- explicit authenticated grants are present
- unrelated households cannot read or mutate each other
- private memories remain creator-only
- private Moment assets cannot be read by another household
- privileged RPCs are not executable by `anon` / `PUBLIC`
- Realtime publication contains the intended shared-life tables

## Edge Functions

Deploy with JWT verification enabled:

```
extract-shared-items
shared-life-suggestions
delete-account
memory-index
memory-retrieve
memory-distill
resolve-memory-candidate
memory-backfill
luvu-agent
```

Server-side secrets:

```
OPENAI_API_KEY=...
OPENAI_EXTRACTION_MODEL=gpt-5.6-luna
OPENAI_SUGGESTION_MODEL=gpt-5.6-luna
OPENAI_MEMORY_MODEL=gpt-5.6-luna
OPENAI_AGENT_MODEL=gpt-5.6-luna
OPENAI_EMBEDDING_MODEL=text-embedding-3-small
SUPABASE_SERVICE_ROLE_KEY=...   # delete-account only
```

## Supabase Auth

Enable:
- Email/password
- Apple provider

Configure Apple provider credentials in Supabase and the matching Sign in with Apple capability in Apple Developer.

## Apple capabilities

Configure the production bundle identifiers with:
- App Groups: `group.my.luvu.shared`
- Sign in with Apple
- Push Notifications
- Messages extension

The checked-in entitlements are code configuration; they still require matching Apple Developer provisioning.

## Two-device smoke test

1. Install on two physical iPhones.
2. Create two accounts.
3. Pair with one invite.
4. Verify automatic Realtime transition to the shared home.
5. Open luvu inside the pair's iMessage conversation.
6. Capture: “Pick up Ava at 4 and grab groceries after.”
7. Verify proposal review occurs before writing.
8. Confirm and verify the luvu card is inserted.
9. Verify both apps show the shared items.
10. Complete an item on Device B and verify Device A reconciles.
11. Test completion while offline, reconnect, and verify replay/idempotency.
12. Create a Plan from iMessage and verify it appears in Plans.
13. Add plan subtasks and save timing.
14. Add the plan to Calendar and verify get-ready/leave reminders.
15. Add/edit/delete a Memory and verify provenance.
16. Add a note and private photo to Moments; verify signed display on both paired devices.
17. Disable weekly preview/little moments and verify suggestions respect those preferences.
18. Dismiss a suggestion and verify the exact suggestion is not repeated.
19. Export household data.
20. Delete an account and verify the remaining partner retains shared content cleanly.
21. In a live transcript bubble, complete a Do/Be item without opening the app.
22. Send an Ask and answer Yes / No / Later from the other phone; verify both bubbles refresh.
23. Create a Plan, add subtasks, and verify progress updates in the transcript.
24. Save Plan timing and verify the live bubble surfaces leave-by state near the threshold.
25. Tap Edit on a transcript bubble, change its title, and verify no duplicate item is created.
26. Sign out and verify the Messages extension no longer uses the cleared session.

## Release validation

Before TestFlight:
- build app + Messages extension in Xcode
- run unit/UI tests
- archive with production signing
- inspect generated Privacy Report
- validate APNs environment
- validate App Group sharing on physical devices


## M11 semantic memory bootstrap

After migrations and M11 Edge Functions are deployed, call `memory-backfill` once for each existing household while authenticated as a household member.

This embeds historical approved Memories, Plans, Moments, and decisions.

Then verify:

- a private Memory is not retrievable by the other partner
- an unrelated household returns zero semantic matches
- updating an explicit Memory changes its semantic document
- deleting an explicit Memory removes its semantic document
- accepted suggestions slightly increase retrieved memory usefulness
- dismissed suggestions reduce retrieved memory usefulness
- memory candidates appear under **luvu noticed**
- rejecting a candidate does not create durable memory
- accepting a candidate creates + embeds durable memory
