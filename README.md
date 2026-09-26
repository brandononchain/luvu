# luvu ♡

> **less managing. more us.**

**luvu** is an iMessage-first shared-life app for couples. It turns intentional conversation into shared plans, tasks, timing, memories, moments, and explainable next steps — without making a relationship feel like project management.

### A softer way to share life together.

Same conversations. A deeper us.

---

## Product

Couples coordinate constantly in Messages:

- “Can you pick Ava up at 4?”
- “We need groceries after.”
- “Let’s book the Miami hotel tonight.”
- “Remind me about Mom on Sunday.”

luvu turns that intentional input into five durable primitives:

- **Do** — tasks and chores
- **Be** — appointments, pickups, reservations, places to be
- **Plan** — trips, dates, events, and multi-step outcomes
- **Remember** — approved shared context
- **Ask** — open loops waiting on the other person

The Messages extension is the fastest capture surface. The companion iOS app is the complete shared-life space.

## Brand

**Positioning**  
iMessage-first shared life for couples.

**Primary line**  
A softer way to share life together.

**Tagline**  
less managing. more us.

**Tone**  
Warm. Calm. Intimate. Reassuring. Modern.

### Theme

| Token | Hex | Role |
| --- | --- | --- |
| Ivory | `#FCF9F4` | primary background |
| Oat | `#EADFD4` | warm secondary surface |
| Dusty Rose | `#DDA7A3` | primary emotional accent |
| Mauve | `#B7908F` | secondary accent |
| Sage | `#A7B29B` | calm/supportive state |
| Cocoa | `#5C3E3A` | primary text + CTA |

Typography direction: **Inter** for functional UI and **Fraunces** for editorial moments.

## Architecture

```
iMessage Extension ─┐
                    ├── LuvuCore ── Supabase
Companion iOS App ──┘              │
                                   ├── Auth + Apple Sign In
                                   ├── Pairing + Postgres + RLS
                                   ├── Realtime
                                   ├── Private Storage
                                   ├── Edge Functions
                                   ├── OpenAI Responses API
                                   ├── APNs registration
                                   └── EventKit / MapKit
```

The Messages extension does **not** claim access to arbitrary native iMessage history. Users intentionally capture something into luvu.

## Product invariant

AI creates a **proposal**, never a hidden commitment.

```
intentional capture
      ↓
structured extraction
      ↓
confidence + ambiguity
      ↓
human review
      ↓
Add to us
      ↓
canonical shared state
```

The same rule applies to proactive suggestions: luvu may explain a useful next step, but the couple remains in control.

## Repository

```
docs/
  BRAND.md
  PRODUCT.md
  ARCHITECTURE.md
  ROADMAP.md
  PRIVACY.md
  APP_STORE.md
  RELEASE.md
  SETUP.md

ios/
  Luvu/                 Companion SwiftUI app
  LuvuMessages/         Messages extension
  LuvuCore/             Shared Swift domain package

supabase/
  migrations/           Schema, RLS, reliability + privacy
  functions/
    extract-shared-items/
    shared-life-suggestions/
    delete-account/
```

## Milestones

- ✅ **M0** — Product foundation
- ✅ **M1** — Native shell
- ✅ **M2** — Auth, pairing, persistence, Realtime, AI proposals
- ✅ **M3** — Authenticated iMessage capture + confirmation + cards
- ✅ **M4** — Plans, subtasks, calendar + time intelligence
- ✅ **M5** — Shared/private memory graph + provenance + editing
- ✅ **M6** — Moments, notes, private photos + plan→moment flow
- ✅ **M7** — Offline completion replay, idempotency, privacy, export + deletion
- ✅ **M8** — Apple sign-in, APNs registration, privacy/App Store configuration
- ✅ **M9** — Explainable shared-life suggestions + preference feedback
- ✅ **M10** — Native live iMessage bubbles, Ask actions, Plan progress, timing + lightweight edits
- ✅ **M11** — Household RAG, pgvector semantic memory, feedback ranking + approval-first learning
- ✅ **M11.2** — Temporal + routine learning from repeated outcomes
- ✅ **M11.3** — Memory deduplication, conflict audit + supersession
- ✅ **M12** — Conversational luvu Agent with private thread continuity
- ✅ **M12.5** — Ask luvu directly inside iMessage
- ✅ **M13** — Agent telemetry + golden regression evals
- ✅ **M14** — Live backend + two-iPhone beta configuration/runbook

### Deployment status

The dedicated **luvu.my Supabase backend is live** through M14's database/function foundation. The remaining gate is Apple-side: compile/sign the native app and Messages extension in Xcode, install on two physical iPhones, and run the real-couple test plan.

See `docs/RELEASE.md` for the remaining external gates.

---

Built around one idea: **shared life, beautifully organized.**
