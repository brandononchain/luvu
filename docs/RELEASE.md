# Release gates

## Code shipped

- ✅ M0 Product foundation
- ✅ M1 Native shell
- ✅ M2 Auth / pairing / persistence
- ✅ M3 iMessage-first capture
- ✅ M4 Plans + time intelligence
- ✅ M5 Shared memory
- ✅ M6 Moments
- ✅ M7 Reliability/privacy foundation
- ✅ M8 App Store production code/config
- ✅ M9 Explainable intelligence
- ✅ M10 Native live iMessage bubble interaction (code)
- ✅ M11 Agent + semantic memory/RAG foundation (code)

## External provisioning gates

These cannot be completed by repository code alone:

- create/select a dedicated **luvu** Supabase project
- apply migrations `0001` through `0018`
- run Supabase security + performance advisors
- deploy Edge Functions:
  - `extract-shared-items`
  - `shared-life-suggestions`
  - `delete-account`
  - `memory-index`
  - `memory-retrieve`
  - `memory-distill`
  - `resolve-memory-candidate`
  - `memory-backfill`
  - `luvu-agent`
- set OpenAI + embedding + server-side Supabase secrets
- configure Supabase Apple Auth provider
- configure Apple Developer App IDs
- configure App Group `group.my.luvu.shared`
- configure Messages + Sign in with Apple + APNs
- add final production app-icon binaries
- build/archive in Xcode on macOS
- run M11 household backfill + retrieval isolation tests
- validate M10 live transcript layouts on two physical iPhones
- upload archive to App Store Connect / TestFlight
- provide public privacy/support URLs on luvu.my

The connected Supabase account currently exposes only **Roam App**. It has intentionally not been modified.

## Validation limitation

This repository was shipped through the connected GitHub API. The current execution environment cannot clone GitHub over shell DNS and does not provide macOS/Xcode, so no claim is made that a signed iOS archive has been compiled here.

Current Supabase and OpenAI API signatures used in the repository were checked against live documentation during implementation.

## Release smoke test

Use the complete two-device checklist in `docs/SETUP.md` before the first TestFlight build.
