# Local + production setup

## Current backend

The dedicated **luvu.my** Supabase project is live.

Project ref:

`efahmncbcfwqdoruubrl`

The iOS project already contains the public Supabase URL and publishable key in:

`ios/Config/Luvu.xcconfig`

That key is intentionally client-safe. No Supabase secret/service-role key or OpenAI key is stored in the app bundle.

## Requirements

- macOS
- current Xcode
- Swift 6.2-compatible toolchain
- XcodeGen
- Apple Developer team
- two physical iPhones for the first real Messages test
- `OPENAI_API_KEY` stored in Supabase Edge Function secrets

## Generate the iOS project

```bash
cd ios
xcodegen generate
open Luvu.xcodeproj
```

## Database

Production currently includes migrations:

```
0001_initial.sql
0002_pairing_realtime.sql
0003_m2_hardening.sql
0004_shared_life_layers.sql
0005_reliability_privacy.sql
0006_moments_storage.sql
0007_intelligence_feedback.sql
0008_ai_usage_guardrails.sql
0009_account_deletion_semantics.sql
0010_ai_retention_defaults.sql
0011_household_lifecycle.sql
0012_m10_live_bubbles.sql
0013_m11_semantic_memory.sql
0014_m11_memory_feedback.sql
0015_m11_candidate_hardening.sql
0016_m11_agent_quotas.sql
0017_production_rls_hardening.sql
0018_api_surface_hardening.sql
0019_backend_http_runtime.sql
0020_fix_invite_crypto_lookup.sql
0021_m11_2_temporal_routines.sql
0022_m11_3_memory_supersession.sql
0023_m12_agent_threads.sql
0024_m12_agent_thread_privacy.sql
0025_m13_agent_telemetry.sql
0026_m14_query_hardening.sql
```

## Edge Functions

Production functions:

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
observe-outcome
```

`integration-smoke` is deployed in a disabled 410-only state and is not part of the product API.

All product functions require JWT verification.

## Production Edge Function secrets

Required:

```
OPENAI_API_KEY=...
```

Optional overrides; code has defaults:

```
OPENAI_EXTRACTION_MODEL=gpt-5.6-luna
OPENAI_SUGGESTION_MODEL=gpt-5.6-luna
OPENAI_MEMORY_MODEL=gpt-5.6-luna
OPENAI_AGENT_MODEL=gpt-5.6-luna
OPENAI_EMBEDDING_MODEL=text-embedding-3-small
```

Supabase supplies its own URL / publishable / service-role environment variables to hosted Edge Functions.

## Security

Production verification currently confirms:

- RLS enabled on every public luvu application table
- unrelated household reads/writes are blocked
- private memories remain creator-scoped
- private Agent threads remain creator-scoped
- private Moment storage is household-scoped
- anon has no direct public-table grants
- pgvector is enabled
- lifecycle SECURITY DEFINER RPCs are authenticated-only

The remaining Security Advisor warnings are the intentionally authenticated household lifecycle RPCs.

## Apple signing

Targets:

- `my.luvu.app`
- `my.luvu.app.messages`

Shared App Group:

- `group.my.luvu.shared`

Host capabilities:

- App Groups
- Sign in with Apple
- Push Notifications

Messages extension:

- App Groups

The host app now explicitly embeds the Messages extension in `project.yml`.

## Tomorrow

Use:

`docs/USER_TESTING.md`

for the exact two-iPhone test sequence.

Use email/password first. Validate Sign in with Apple after the core shared-state + Messages path works.
