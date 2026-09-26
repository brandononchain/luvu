# luvu product specification

## Positioning

**luvu is the memory and coordination layer for two people building a life together.**

It is not a generic task manager and should not expose project-management language by default.

## Core jobs

### Capture
Turn a natural-language thought into shared structure in seconds.

### Coordinate
Make ownership, timing, dependencies, and open loops obvious to both partners.

### Remember
Preserve useful context that would otherwise disappear into message history.

### Arrive
Help the pair be where they need to be, when they need to be there.

## Five primitives

| Primitive | Meaning | Examples |
| --- | --- | --- |
| Do | Something to complete | groceries, call dentist |
| Be | Somewhere to be | school pickup, dinner reservation |
| Plan | Multi-step outcome | vacation, birthday, move |
| Remember | Durable context | gate code, preference, detail |
| Ask | Open loop | waiting on partner decision |

## Primary UX flow

1. User opens luvu inside Messages.
2. User types or intentionally hands luvu a thought.
3. luvu extracts one or more structured objects.
4. High-confidence fields are prefilled.
5. Ambiguous fields are highlighted for confirmation.
6. User taps **Add to us**.
7. Both partners see the synchronized object.
8. Updates happen from Messages or the companion app.
9. Upcoming commitments roll into **Today** automatically.

## Main surfaces

### Messages compact
- Capture input
- Quick actions: Do, Plan, Be
- Today count
- Latest shared object

### Messages expanded
- Today
- Coming up
- Active plans
- Open asks
- Add to us

### Companion app
- Us
- Today
- Plans
- Memory
- Profile / pairing / preferences

## Smart behaviors

### Ambiguity
The agent must ask for confirmation when a material field is uncertain.

Examples:
- "tomorrow" with timezone ambiguity
- "I'll do it" with unclear antecedent
- "around 6" when a hard event starts at 7
- unrecognized person or place

### Time coordination
A Be object may contain:
- event start
- target arrival
- travel buffer
- preparation buffer
- leave-by time

Leave-by should be a derived field, never silently overwrite a user-entered commitment.

### Shared ownership
Every actionable item has one of:
- me
- partner
- together
- unassigned

## Non-goals for V0.1

- therapy
- relationship scoring
- passive surveillance
- unrestricted reading of native Messages history
- workplace-style project management
- autonomous commitments without confirmation

## Product principles

- Shared state beats chat history.
- Relationship context should feel human, not operational.
- The smallest useful shared object wins.
- AI inference is reversible.
- Sensitive context must be explicit and private by default.
