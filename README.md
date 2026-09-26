# luvu ♡

> **less managing. more us.**

**luvu** is an iMessage-first shared-life app for couples. It turns the conversations you already have into shared plans, tasks, moments, reminders, and memories — without making your relationship feel like project management.

### A softer way to share life together.

Same conversations. A deeper us.

---

## Product

Couples coordinate constantly in Messages:

- “Can you pick Ava up at 4?”
- “We need groceries after.”
- “Let’s book the Miami hotel tonight.”
- “Remind me about Mom on Sunday.”

luvu converts intentional capture into durable shared state:

- **Do** — tasks and chores
- **Be** — appointments, pickups, reservations, places to be
- **Plan** — trips, events, goals, and multi-step outcomes
- **Remember** — useful shared context
- **Ask** — open loops waiting on the other person

The Messages extension is the fastest capture surface. The companion iOS app is the complete shared-life view.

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
| Oat | `#EADFD4` | secondary surface |
| Dusty Rose | `#DDA7A3` | warm action/accent |
| Mauve | `#B7908F` | secondary romantic accent |
| Sage | `#A7B29B` | calm/supportive state |
| Cocoa | `#5C3E3A` | primary text + CTA |

Typography direction: **Inter** for UI and **Fraunces** for editorial moments.

## Architecture

```
Messages Extension ─┐
                    ├── LuvuCore ── Supabase
Companion iOS App ──┘              │
                                   ├── Auth + pairing
                                   ├── Postgres + RLS
                                   ├── Realtime
                                   ├── AI extraction edge function
                                   └── Notifications
```

The Messages extension does **not** assume arbitrary access to native iMessage history. luvu uses explicit capture and luvu-authored interactive messages.

## Product rule

AI creates a **proposal**, never a hidden commitment.

```
message → extract → structured proposal → human confirms → shared state
```

Material ambiguity must be surfaced before creation.

## Repository

```
docs/                  Product, UX, architecture, milestones
ios/
  Luvu/                 Companion SwiftUI app
  LuvuMessages/         Messages extension
  LuvuCore/             Shared domain package
supabase/
  migrations/           Postgres schema + RLS
  functions/            Edge functions
```

## Milestones

- ✅ **M0** — Product foundation
- ✅ **M1** — Native shell + Messages extension scaffold
- 🚧 **M2** — Auth, partner pairing, persistence, realtime, AI proposals

## M2 definition of done

- authenticated user session
- one private paired household
- invite creation + acceptance
- household-scoped RLS
- persistent shared items
- realtime subscription contract
- AI text → structured proposal endpoint
- proposal confirmation before canonical write
- no secrets embedded in the iOS bundle

---

Built around one idea: **shared life, beautifully organized.**
