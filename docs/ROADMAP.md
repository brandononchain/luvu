# luvu roadmap

## M0–M10 ✅

Product foundation, native Swift/iMessage shell, shared state, Plans/time intelligence, explicit memory, Moments, reliability/privacy, App Store code/config, proactive intelligence, and interactive `MSMessageLiveLayout` transcript bubbles are shipped.

## M11 — Agent + Memory Engine ✅

- Supabase pgvector semantic memory
- household-scoped hybrid RAG
- approved-memory retrieval
- retrieval telemetry / usefulness feedback
- approval-first learned memory
- Plan / Memory / Moment indexing
- historical backfill
- household/private isolation

**Invariant:** luvu improves retrieval without silently training shared model weights on private couple data.

## M11.2 — Temporal + Routine Intelligence ✅

- deterministic outcome observations
- weekday / local-time profiles
- preparation/travel/completion-offset learning
- evidence-count confidence
- five-observation routine-candidate threshold
- main-app + live-iMessage completion observation
- routine context for Agent + proactive suggestions
- human approval before routine becomes durable memory

## M11.3 — Memory Quality + Supersession ✅

- active/superseded/archived memory lifecycle
- duplicate learned-memory detection
- changed-value supersession
- stale semantic vector removal
- conflict audit records
- only active durable memory enters normal UI/backfill

## M12 — Conversational luvu Agent ✅

- first-class **Ask luvu** main-app surface
- household-aware Agent
- semantic memory + current state + routine context
- clarification questions
- typed proposed actions
- human confirmation before write
- private persistent Agent threads

## M12.5 — Agent inside iMessage ✅

- Add / Ask modes inside expanded Messages extension
- private Agent thread continuity
- proposed Agent actions become normal confirmed live luvu messages
- no `@luvu` or slash-command syntax

## M13 — Production Intelligence / Evals ✅ foundation

- per-turn Agent telemetry
- latency
- token usage when returned by provider
- memory/routine context counts
- proposed-action count
- luvu-specific golden scenarios
- repeatable Deno eval runner

## M14 — Real-Couple Beta Readiness ✅ code/config

- live Supabase client config
- Messages extension embedded in host target
- production bundle IDs/App Group locked
- Xcode automatic-signing-compatible project
- exact two-iPhone test runbook
- TestFlight path documented

**External gate:** Apple signing + Xcode compilation + physical-device validation.

---

## Tomorrow

`Mac/Xcode → Phone A + Phone B → pair household → iMessage → live bubbles → Ask luvu → memory/RAG → routines → failures → iterate`

See `docs/USER_TESTING.md`.
