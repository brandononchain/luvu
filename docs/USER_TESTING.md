# luvu — two-iPhone user test

This is the recommended first real-couple test for Brandon + spouse.

## Expo Go

**Do not use Expo Go.**

luvu is a native Swift iOS app with:

- an iMessage / Messages app extension
- App Groups
- Sign in with Apple
- APNs
- EventKit
- Photos
- `MSMessageLiveLayout`

Expo Go cannot load or sign these native targets.

## Fastest path for tomorrow: install directly from Xcode

This avoids waiting for TestFlight processing or external beta review.

### You need

- a Mac
- current Xcode
- XcodeGen
- both physical iPhones
- both iPhones signed into iMessage
- an Apple Developer team selected in Xcode
- the production `OPENAI_API_KEY` saved in Supabase Edge Function secrets

The repo already contains the live **public** Supabase URL + publishable client key in:

`ios/Config/Luvu.xcconfig`

No service-role key or OpenAI key is stored in the app.

## 1. Get the code

```bash
git clone https://github.com/brandononchain/luvu.git
cd luvu/ios
```

Install XcodeGen if needed:

```bash
brew install xcodegen
```

Generate the Xcode project:

```bash
xcodegen generate
open Luvu.xcodeproj
```

## 2. Configure Apple signing

In Xcode:

1. Select the **Luvu** project.
2. Select the **Luvu** target.
3. Open **Signing & Capabilities**.
4. Enable **Automatically manage signing**.
5. Select your Apple Developer Team.
6. Repeat for the **LuvuMessages** target.

Required identifiers:

- host app: `my.luvu.app`
- Messages extension: `my.luvu.app.messages`
- App Group: `group.my.luvu.shared`

Required host capabilities:

- App Groups
- Sign in with Apple
- Push Notifications

Required Messages extension capability:

- App Groups

Both targets must belong to the same Apple Developer Team and both must include `group.my.luvu.shared`.

If Xcode cannot create/attach the App Group automatically, create it in Apple Developer → Certificates, Identifiers & Profiles → App Groups, then attach it to both App IDs.

## 3. Prepare both iPhones

For each phone:

1. Connect it to the Mac by cable initially.
2. Trust the Mac if prompted.
3. In Xcode, allow the device to finish preparing.
4. If iOS asks for **Developer Mode**, enable it under Settings → Privacy & Security → Developer Mode, restart, and confirm.
5. Make sure iMessage is enabled.

You can switch to wireless debugging later.

## 4. Install Phone A

1. In Xcode, choose the **Luvu** scheme.
2. Choose Phone A as the run destination.
3. Press **Run**.
4. Open luvu once after installation.

The host app install includes the embedded Messages extension.

## 5. Install Phone B

Repeat the same process with Phone B selected as the run destination.

## 6. Sign in

For the first test, use **email/password** on both phones. This removes Apple OAuth configuration as a variable.

Use two real email accounts that you can access.

If Supabase email confirmation is enabled, confirm each account from the email before continuing.

## 7. Pair the household

Phone A:

1. Create the luvu household.
2. Generate the invite code.

Phone B:

1. Choose the join flow.
2. Enter the invite code.
3. Confirm that both apps automatically transition into the same household.

Expected:

- each phone sees the other person's display name
- shared items synchronize in both directions

## 8. Enable luvu in Messages

On both phones:

1. Open the existing iMessage conversation between you.
2. Tap **+** beside the Messages composer.
3. Find **luvu**. If it is not immediately visible, open the Messages apps / More list and enable it.
4. Open luvu once in the conversation.

Expected compact state:

`luvu ♡   Add to us…`

It should not immediately take over the whole Messages UI.

---

# Test pass A — basic shared state

From Phone A in the main luvu app, add:

> Pick up Ava at 4.

Confirm it.

Expected:

- Phone A shows it.
- Phone B receives the Realtime update.
- Phone B can mark it complete.
- Phone A sees the completion.

Then repeat with Phone B creating the item.

---

# Test pass B — iMessage capture

Inside your iMessage conversation on Phone A:

1. Tap luvu.
2. Stay on **Add**.
3. Enter:

> Pick Ava up at 4 and grab groceries after.

Expected:

- luvu parses the input.
- nothing is committed immediately.
- review appears first.
- after **Add to us**, a luvu live message is inserted into the conversation.
- both main apps receive canonical shared state.

---

# Test pass C — live transcript bubble

On the luvu message in the conversation:

- tap **Done**
- tap **Edit**
- tap **Open**

Expected:

- Done updates the canonical item.
- Edit expands luvu with the existing title already filled in.
- editing updates the same item rather than creating a duplicate.
- Open launches the correct shared item / Plan.

---

# Test pass D — Ask bubble

Capture something like:

> Ask if Sunday at 2 works.

Send the luvu card.

On Phone B, answer directly from the live bubble:

- Yes
- No
- Later

Expected:

- response saves canonically
- the other phone receives the new state
- the bubble refreshes while visible

---

# Test pass E — conversational Agent

From the main app, tap **Ask luvu**.

Try:

> What do we need to figure out this weekend?

Then follow with:

> What about Sunday?

Then:

> Add the one that still needs a decision.

Expected:

- follow-ups remain in the same private Agent thread
- luvu uses current shared items / Plans
- luvu may use approved memory and routines
- luvu does **not** claim it acted before confirmation
- proposed actions show **Add to us**
- only tapping **Add to us** creates canonical state

Repeat inside iMessage using the **Ask** mode.

---

# Test pass F — RAG memory

In Memories, manually add a shared memory:

**Key**

> Travel seats

**Value**

> We prefer aisle seats.

Then ask luvu:

> What do you remember about how we like to fly?

Expected:

- luvu should retrieve the approved memory naturally
- it should not expose implementation language like “vector”, “embedding”, or “RAG”

Now edit the memory to:

> We prefer window seats on flights under two hours.

Ask again.

Expected:

- the answer follows the updated canonical memory
- stale semantic context should not override the edit

---

# Test pass G — private memory isolation

On Phone A create a Memory with visibility:

**Private to me**

On Phone B:

- open Memories
- ask luvu about that subject

Expected:

- Phone B cannot see or semantically retrieve Phone A's private memory

This is a hard privacy gate.

---

# Test pass H — routine learning

M11.2 deliberately requires repeated evidence.

For a test simulation, create and complete the same-named item five times on the same phone, for example:

> School pickup

Use a scheduled time where possible.

Expected after enough matching observations:

- luvu builds a `routine_profile`
- confidence rises from observation rather than from one AI guess
- a candidate can appear under **luvu noticed**
- the routine is **not** durable memory until one of you taps **Remember this**

---

# Test pass I — memory supersession

When luvu proposes a learned memory whose key already exists but whose value has changed:

1. approve the newer candidate
2. inspect Memories

Expected:

- new approved memory becomes active
- earlier version becomes superseded
- old semantic representation is removed from active retrieval
- history remains auditable in the database

---

# Test pass J — Plan + time intelligence

Create a Plan with:

- date/time
- location
- subtasks
- preparation minutes
- travel minutes

Expected:

- live bubble shows Plan progress
- after timing is saved, the bubble can show:
  - Leave in N min
  - Leave now
  - Time to go
- Calendar add works only after you approve the iOS permission prompt

---

# Test pass K — Moments

Add:

- a text Moment
- a photo Moment

Expected:

- partner can view the shared Moment
- unrelated users cannot access the asset
- meaningful text Moments enter semantic memory
- photo-only content is not automatically interpreted as durable relationship memory

---

# Test pass L — failure cases

Test these intentionally:

- turn off Wi-Fi/cellular, complete an item, reconnect
- use an expired/old invite code
- sign out then open the Messages extension
- enter vague text: “that thing tomorrow”
- ask luvu to make a commitment without enough information
- dismiss a suggestion, then refresh suggestions

Expected:

- offline completion replays
- invalid invites fail safely
- signed-out Messages extension asks to open luvu
- ambiguity causes clarification rather than guessing
- luvu proposes instead of claiming autonomous action
- dismissed exact suggestions are not immediately repeated

---

# What to write down during the test

For every moment that feels wrong, capture:

1. screenshot
2. which phone
3. app or iMessage
4. exact text you entered
5. what you expected
6. what happened instead

Do **not** sanitize awkward wording. Real couple language is what the Agent needs to be evaluated against.

## Tomorrow's success bar

Do not judge luvu by feature count.

The first test is successful if:

- pairing is reliable
- shared state stays synchronized
- iMessage activation feels low-friction
- live bubbles behave correctly
- Agent follow-ups make sense
- memory improves answers
- private memory stays private
- luvu asks instead of guessing
- no hidden commitment is created
- you both naturally want to use it again during the day

## TestFlight after direct-device validation

Once the direct Xcode build passes:

1. create the app record in App Store Connect
2. Archive the **Luvu** scheme in Xcode
3. Distribute App → App Store Connect
4. upload the build
5. wait for processing
6. create a TestFlight group
7. add testers

For the two of you, direct Xcode installation is faster for the first session. Move to TestFlight after the first build is stable.
