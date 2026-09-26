# Architecture

## System boundary

luvu is a native iOS product composed of:

1. Companion iOS app
2. Messages app extension
3. Shared Swift domain module
4. API/backend
5. Postgres database
6. AI extraction worker
7. Notification scheduler

The extension and companion app share local state through an App Group. Canonical shared state lives server-side.

## Client

### Companion app
SwiftUI. Owns onboarding, pairing, complete shared-life views, settings, and deep editing.

### Messages extension
SwiftUI hosted by Messages. Optimized for capture, confirmation, lightweight review, and interaction with luvu-authored shared messages.

### LuvuCore
Pure Swift domain types and extraction contracts shared by both targets.

## Backend domains

- households
- household_members
- shared_items
- plans
- plan_items
- memories
- ai_extractions
- activity_events

## AI pipeline

```
input
  ↓
intent classification
  ↓
entity + temporal extraction
  ↓
shared-context resolution
  ↓
confidence scoring
  ↓
ambiguity policy
  ↓
structured proposal
  ↓
human confirmation
  ↓
canonical write
```

The AI worker returns proposals. It does not directly create high-impact shared commitments without client confirmation.

## Privacy baseline

- Minimize message content retained by default.
- Store normalized shared objects separately from raw capture text.
- Make raw-input retention configurable.
- Encrypt data in transit and at rest.
- Never use one partner's private app state as hidden evidence against the other.
- Activity history should reflect shared-object changes, not surveillance.

## Realtime

Household-scoped realtime subscriptions update both clients after any canonical write.

## Future integrations

- EventKit calendar
- location-aware travel estimates
- reminders
- email itinerary import
- reservation/travel providers
