# Release gates

## Code-complete milestones

- M0 Product foundation
- M1 Native shell
- M2 Auth/pairing/persistence
- M3 iMessage-first capture
- M4 Plans + time intelligence
- M5 Shared memory
- M6 Moments
- M7 Reliability/privacy foundations
- M8 App Store production code/config
- M9 Explainable intelligence

## External provisioning gates

These cannot be completed by repository code alone:

- create/select dedicated luvu Supabase project
- apply migrations 0001–0008
- deploy Edge Functions:
  - extract-shared-items
  - delete-account
  - shared-life-suggestions
- set OpenAI secrets
- configure Supabase Apple Auth provider
- configure Apple Developer App ID/App Group/Messages capability
- configure APNs
- install final signed app icon assets
- upload archive to App Store Connect / TestFlight
- provide luvu.my privacy/support URLs

## Smoke test

1. Install on two iPhones.
2. Create two accounts using Apple or email.
3. Pair with one invite.
4. Open the Messages extension in the pair's conversation.
5. Capture: “Pick up Ava at 4 and grab groceries after.”
6. Review extraction before writing.
7. Confirm.
8. Verify luvu message card is inserted.
9. Verify both companion apps show the new items.
10. Complete from the second device.
11. Verify Realtime reconciliation.
12. Create a plan with a start time.
13. Add it to Calendar and verify prepare/leave reminders.
14. Add a memory and confirm provenance is visible.
15. Add a Moment.
16. Generate Next suggestions and confirm they explain their source.
17. Export household data.
18. Sign out and verify extension session is cleared.
