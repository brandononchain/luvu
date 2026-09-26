# luvu roadmap

## M0 — Product foundation ✅
Product thesis, shared-life primitives, architecture, first schema, shared Swift domain.

## M1 — Native shell + Messages extension ✅
SwiftUI shell, Messages target, design system, branded product direction.

## M2 — Real shared state ✅
Auth, pairing, persistent household data, RLS, Realtime, AI proposals, confirmation-before-write.

## M3 — iMessage becomes the product ✅
- protected App Group session bridge
- authenticated Messages extension
- intentional capture inside Messages
- AI proposal review inside Messages
- Add to us
- first-class Plan/Memory promotion
- tappable luvu message cards
- deep links
- main-app fallback

**Exit condition:** a paired couple can capture and commit a shared item from their iMessage conversation.

## M4 — Shared plans + time intelligence ✅
- first-class plans
- persisted subtasks
- plan notes/dates/location
- target arrival
- preparation + travel buffers
- leave-by and get-ready-by derivation
- EventKit calendar write
- local timing notifications
- persisted calendar linkage
- MapKit travel-time provider

**Exit condition:** luvu can coordinate an appointment, date, trip, or family plan with shared timing.

## M5 — Shared memory graph ✅
- person/place/preference/routine/decision/fact memory types
- shared vs private-to-creator visibility
- provenance: “Why luvu knows this”
- confidence
- manual memory creation
- editing + deletion
- approved shared memories available to suggestion context

**Exit condition:** memory is explicit, reversible, explainable, and useful to future coordination.

## M6 — Moments + relationship layer ✅
- notes
- private household photo storage
- PhotosPicker upload
- short-lived signed photo URLs
- milestones / recaps
- plan→moment transition
- optional little-moment suggestions controlled by household setting

**Exit condition:** luvu contains a shared story as well as shared work.

## M7 — Reliability + privacy hardening ✅ code foundation
- protected offline mutation queue
- offline task-completion replay
- idempotency receipts
- canonical database reconciliation
- household leave flow
- export
- account deletion
- safe account-deletion FK semantics
- raw AI source retention off by default
- persisted privacy preferences
- audit/device tables
- SECURITY DEFINER execution lockdown
- privacy data map

**Live gate:** run Supabase security/performance advisors and two-household RLS tests after the dedicated project is provisioned.

## M8 — App Store production ✅ code/config
- native Sign in with Apple + nonce
- App Group entitlement
- Messages extension entitlement
- push entitlement + APNs registration
- device token persistence
- URL scheme
- calendar/photo permission descriptions
- Apple privacy manifest
- AI request limits
- App Store review notes
- release smoke-test checklist

**External gate:** Apple Developer identifiers/profiles, final icon binaries, APNs production credentials, TestFlight/App Store Connect upload, luvu.my legal/support URLs.

## M9 — Intelligence expansion ✅ foundation
- explainable suggestion engine
- open-loop detection
- leave-soon/timing suggestions
- clarification suggestions
- weekly preview
- little-moment prompts
- plan-template suggestions
- approved shared-memory context
- dismissed-suggestion feedback
- household preference enforcement
- accepted suggestion → normal luvu proposal → human confirmation
- cost guardrails

**Invariant:** proactive intelligence never silently creates or changes shared commitments.

## M11 — Agent + Memory Engine ✅ core foundation

- Supabase pgvector semantic memory
- household-scoped hybrid retrieval
- structured + semantic RAG
- extraction RAG
- suggestion RAG
- retrieval telemetry
- suggestion → memory usefulness feedback
- approval-first memory candidates
- explicit-memory / Plan / Moment indexing
- historical household backfill
- private-memory retrieval isolation

**Invariant:** luvu improves retrieval and household context without silently training shared model weights on private couple data.

---

## Next operational phase

The next work is deployment + real-device validation:

`Dedicated Supabase → migrations/functions → Apple capabilities → two iPhones → TestFlight → real couples`
