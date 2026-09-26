# Release gates

## Code shipped

- ✅ M0 Product foundation
- ✅ M1 Native shell
- ✅ M2 Auth / pairing / persistence
- ✅ M3 iMessage-first capture
- ✅ M4 Plans + time intelligence
- ✅ M5 Shared memory
- ✅ M6 Moments
- ✅ M7 Reliability/privacy
- ✅ M8 App Store production code/config
- ✅ M9 Explainable intelligence
- ✅ M10 live iMessage bubbles
- ✅ M11 RAG + semantic memory
- ✅ M11.2 temporal/routine intelligence
- ✅ M11.3 memory supersession/conflict handling
- ✅ M12 conversational luvu Agent
- ✅ M12.5 Agent inside iMessage
- ✅ M13 telemetry + golden eval harness
- ✅ M14 two-iPhone beta configuration/runbook

## Live backend

The dedicated luvu Supabase project is provisioned and migrations `0001` through `0026` are applied.

Production Edge Functions are deployed with JWT verification:

- `extract-shared-items`
- `shared-life-suggestions`
- `delete-account`
- `memory-index`
- `memory-retrieve`
- `memory-distill`
- `resolve-memory-candidate`
- `memory-backfill`
- `luvu-agent`
- `observe-outcome`

A real three-user Auth/RLS integration test passed household pairing, partner access, outsider isolation, private-memory isolation, and partner mutation synchronization.

## Remaining external gates

Before the first real AI test:

- set `OPENAI_API_KEY` in Supabase Edge Function secrets

Before running on iPhone:

- select the Apple Developer Team for both Xcode targets
- register/attach App Group `group.my.luvu.shared`
- ensure the app + Messages extension provisioning profiles match
- enable Developer Mode on test iPhones if prompted
- compile on macOS/Xcode

Before TestFlight:

- create the App Store Connect app record
- archive with current supported Xcode
- validate signing + privacy report
- upload the archive
- configure internal/external testing as desired

## Validation limitation

Backend/database validation has been run live.

This environment does not provide macOS/Xcode, so no claim is made that the current Swift source has been compiled into a signed iOS archive here.

The next source-of-truth validation is a local Xcode build followed by the two-device flow in `docs/USER_TESTING.md`.
