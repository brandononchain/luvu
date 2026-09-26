# Local + Supabase setup

## Requirements

- Xcode 26+
- Swift 6.2+
- XcodeGen
- dedicated Supabase project
- OpenAI API key stored only as a Supabase Edge Function secret

## iOS configuration

Provide these Xcode build settings:

```
SUPABASE_URL=https://<project-ref>.supabase.co
SUPABASE_ANON_KEY=<publishable-or-legacy-anon-key>
```

Do not add a Supabase secret/service-role key to the app.

Generate the Xcode project:

```bash
cd ios
xcodegen generate
```

## Database

Apply, in order:

1. `supabase/migrations/0001_initial.sql`
2. `supabase/migrations/0002_pairing_realtime.sql`
3. `supabase/migrations/0003_m2_hardening.sql`

Then verify:
- RLS is enabled on all public luvu tables
- authenticated has the intended table grants
- `shared_items` and `household_members` are in the Realtime publication
- two users from different households cannot read each other's rows

## Edge Function

Deploy:

`supabase/functions/extract-shared-items/index.ts`

JWT verification must remain enabled.

Set:

```
OPENAI_API_KEY=...
OPENAI_EXTRACTION_MODEL=gpt-5.6-luna
```

## Two-device smoke test

1. Device A creates an account.
2. Device A creates a luvu household and shares its invite code.
3. Device B creates a separate account.
4. Device B accepts the code.
5. Both screens transition to the shared home.
6. Device A captures: “Pick up Ava at 4 and grab groceries after.”
7. Verify proposal review appears before creation.
8. Confirm the proposals.
9. Verify Device B receives the shared items via Realtime.
10. Complete one item on Device B.
11. Verify Device A reflects the completion.
