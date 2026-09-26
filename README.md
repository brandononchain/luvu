# luvu ♡

**less managing. more us.**

luvu is a shared-life coordination layer for couples and partners. It turns everyday conversation into structured tasks, plans, events, reminders, decisions, and shared context — without making the relationship feel like project management.

## Product thesis

Most couples already coordinate in Messages. The problem is that commitments, plans, dates, errands, and decisions disappear inside conversation history.

luvu converts intentional inputs into durable shared state:

- **Do** — tasks and chores
- **Be** — places to be, appointments, and time-sensitive commitments
- **Plan** — trips, events, projects, and multi-step goals
- **Remember** — durable shared context
- **Ask** — open loops waiting on a partner

The iMessage experience is the lightweight interaction layer. The companion iOS app is the complete shared-life view.

## V0.1

- Pair two partners into one private household
- iMessage app extension
- Natural-language capture
- AI extraction into structured shared objects
- Shared Today view
- Assign to me / you / together
- Due dates and times
- Complete, edit, snooze, and confirm
- Shared plan cards
- Push reminders
- Calendar-ready event model
- Confidence-aware ambiguity confirmation

## Architecture

```
Messages Extension ─┐
                    ├── LuvuCore ── API ── Postgres
Companion iOS App ──┘              │
                                   ├── Realtime sync
                                   ├── AI extraction worker
                                   └── Notifications
```

The Messages extension does **not** assume arbitrary access to native iMessage history. luvu uses explicit user handoff/capture and luvu-authored interactive messages.

## Repository

```
docs/                  Product, UX, architecture
ios/
  LuvuCore/            Shared Swift domain + parsing contracts
supabase/
  migrations/          Initial relational schema
```

## Design principles

1. **Warm, not childish** — ivory, blush, peach, lavender, sage, butter.
2. **Shared, not managerial** — no Jira language, no kanban-by-default.
3. **AI should disappear** — luvu behaves like shared understanding, not a chatbot.
4. **Confirm ambiguity** — never silently invent dates, people, or commitments.
5. **Fast enough for Messages** — capture and update in a few taps.
6. **Private by design** — relationship context is sensitive product data.

## Status

**M0 — Product foundation: in progress**

Next milestone: Xcode workspace, iOS shell, Messages extension target, authentication/pairing, and local mock state.
