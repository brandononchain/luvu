# luvu roadmap

## M0 — Product foundation ✅

Product thesis, shared-life primitives, architecture, first schema, shared Swift domain.

## M1 — Native shell + Messages extension ✅

SwiftUI shell, initial Messages extension, shared domain package, branded product direction.

## M2 — Real shared state ✅

Auth, pairing, persistent household data, Realtime, AI proposals, confirmation-before-write.

---

## M3 — iMessage becomes the product

**Goal:** make luvu useful without leaving the conversation.

### Build
- App Group shared session/bootstrap state
- authenticated Messages extension
- compact and expanded extension states
- text → proposal directly inside Messages
- proposal confirmation inside Messages
- luvu-generated message card with deep-link payload
- open existing shared item from a sent card
- complete / edit from Messages
- partner-visible state updates
- graceful “Open luvu” fallback when an action requires the companion app
- proper Messages presentation transitions

### Exit criteria
A paired couple can coordinate one full task or plan from inside their existing iMessage conversation.

---

## M4 — Shared plans + time intelligence

**Goal:** graduate from isolated tasks into coordinated life planning.

### Build
- first-class Plan model
- plan membership / subtasks
- notes and decisions
- due dates / target dates
- event start + target arrival
- preparation buffer
- travel buffer
- derived leave-by time
- EventKit calendar integration
- conflict awareness
- notification scheduler
- Today / Upcoming sections

### Exit criteria
luvu can reliably manage a dinner, appointment, weekend plan, or trip with timing and ownership.

---

## M5 — Shared memory graph

**Goal:** make luvu more useful the longer a couple uses it.

### Build
- Remember objects
- people / places / recurring context
- routines
- preference memory
- decision history
- lightweight entity resolution
- privacy controls per memory
- “Why luvu thinks this” provenance
- reversible memory edits
- semantic retrieval for active plans

### Exit criteria
luvu can use approved shared context to make future captures faster without silently inventing facts.

---

## M6 — Moments + relationship layer

**Goal:** make the app emotionally valuable, not just operationally valuable.

### Build
- Moments / Memories feed
- notes to each other
- photos
- milestone moments
- shared recap
- optional “little moment” prompts
- plan → memory transition after an event
- editorial Fraunces-led surfaces from the locked visual system

### Exit criteria
Opening luvu feels like opening a shared life space, not a task manager.

---

## M7 — Reliability + privacy hardening

**Goal:** production-grade trust.

### Build
- offline queue
- retry/idempotency
- realtime reconnect validation
- conflict resolution
- structured error states
- account deletion
- household dissolution / re-pairing
- export shared data
- raw-source retention controls
- privacy policy + data map
- telemetry without conversation-content leakage
- database advisor pass
- security tests for RLS/RPC boundaries

### Exit criteria
No common network, session, pairing, or sync failure can corrupt shared state or expose another household’s data.

---

## M8 — App Store production

**Goal:** ship the first public version.

### Build
- final app icon + launch experience
- onboarding polish
- Sign in with Apple
- push notification entitlements
- production Supabase environment
- production OpenAI limits / spend controls
- TestFlight
- accessibility pass
- analytics funnels
- crash reporting
- App Store screenshots
- privacy nutrition labels
- review notes explaining Messages-extension behavior
- support / legal pages on luvu.my

### Exit criteria
A new couple can install from TestFlight/App Store, pair, use iMessage capture, plan their life, and stay synced without developer intervention.

---

## M9 — Intelligence expansion

**Goal:** move from capture to proactive coordination while preserving agency.

### Potential scope
- calendar-aware suggestions
- travel-time providers
- itinerary parsing
- reservation/email import
- recurring routines
- open-loop detection
- “You both said…” clarification
- weekly shared preview
- plan templates generated from natural language

Every proactive action remains explainable and user-confirmed.

---

## Suggested sequence

`M3 → M4 → M5 → M6 → M7 → M8 → M9`

The product should reach private TestFlight during M4/M5 rather than waiting for every long-term feature.
