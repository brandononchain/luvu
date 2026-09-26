# App Store handoff

## Product name

**luvu**

Tagline: **less managing. more us.**

Category direction: Lifestyle / Productivity.

## Review notes

luvu includes an iMessage extension. The extension does not read arbitrary Messages conversation history. Users intentionally type or hand off information to luvu. luvu converts that input into proposed shared tasks/plans/memories and requires confirmation before saving.

The containing iOS app is required for:
- account authentication
- partner pairing
- full plan/memory/moment views
- privacy and account controls

The Messages extension supports:
- intentional capture
- AI proposal review
- confirmed shared-item creation
- inserting a tappable luvu card into the conversation

## Required capabilities

- App Groups: `group.my.luvu.shared`
- Sign in with Apple
- Push Notifications
- Messages extension
- Calendars (user-authorized)
- Photos (user-authorized)

## App Store privacy direction

- Data linked to user: email, user content
- Tracking: no
- Advertising: no
- User content is used for app functionality
- AI processing must be disclosed in privacy policy and onboarding

## Before TestFlight

- replace development push entitlement through signing/provisioning
- configure Apple provider in dedicated luvu Supabase project
- verify App Group entitlement under the production Apple team
- add final production app icon PNG set
- add screenshots based on locked luvu visual system
- configure support/privacy URLs on luvu.my
- run two-device + Messages-extension smoke test
