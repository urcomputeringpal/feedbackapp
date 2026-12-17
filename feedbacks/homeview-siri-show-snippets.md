# Show App Intents snippets on Apple HomeView's screen

|  |  |
|------------------|-------------|
| Status | Draft |

---

Apple HomeView has a screen, but Siri on HomeView treats every request as voice only: `systemContext.isVoiceOnly` is `true`, and it doesn't show the snippet a tool returns. A static view (`ShowsSnippetView`) is spoken without its picture, and an interactive snippet (`ShowsSnippetIntent`) isn't shown at all. On iPhone, Siri shows the same tool's snippet with its buttons.

Interactive snippets suit HomeView: a person across the kitchen can see a result at a glance and tap a follow-up, like turning something up again, without reaching for their iPhone. Please show App Intents snippets on HomeView's screen.

## Environment

- Xcode 27.3 (27C47)
- iPhone 17 Pro, iOS 27.3 (24C69), with Apple Intelligence and Siri on
- Apple HomeView (HomeAccessory17,1), 27.3.0, set up with that iPhone's Apple Account

## Steps to Reproduce

1. Build and run Counter Lab, the repro app, on the iPhone that HomeView is set up with. Its intents are `ToolIntent`s.
2. Ask Siri on HomeView: "Show the counter summary in Counter Lab". Its result has a dialog and a static view.
3. Turn on Counter Lab's "Leave out the snippet when isVoiceOnly", then ask Siri on HomeView: "Show the counter card in Counter Lab". With the switch on, its result has a dialog and `EmptySnippetIntent` when the request is voice only. With it off, HomeView never answers (the Feedback for that is linked below).
4. Hold the iPhone's side button and ask: "Show the counter card in Counter Lab". Its result has a dialog and an interactive snippet intent.
5. Look at Counter Lab on the iPhone, which lists each intent the system ran and the `isVoiceOnly` it saw.

Full reproduction case: https://github.com/urcomputeringpal/feedbackapp/tree/d28b3fb310c75ab80e63530d67179d98d44eae2e

## Expected Result

On HomeView, Siri speaks "The counter is at 0." and shows the counter summary's view for step 2, and the counter card with its buttons for step 3, as it does on the iPhone for step 4. `isVoiceOnly` is `false` for HomeView requests that can show a snippet.

## Actual Result

- Step 2: HomeView speaks "The counter is at 0." and shows no picture. `isVoiceOnly` is `true`.
- Step 3: HomeView speaks "The counter is at 0." and shows no card. `isVoiceOnly` is `true`, so the app returned `EmptySnippetIntent`.
- Step 4: the iPhone shows the counter card with its buttons. `isVoiceOnly` is `false`, and the system runs the card's snippet intent 0.2 seconds after the tool returns.

In another app, entity card snippets (`SnippetRepresentableEntity` with a `CardSnippet`) didn't show on HomeView either.

## Impact

Apps that adopt snippets for Siri on iPhone get only their dialog on HomeView, a device with a screen made for glanceable controls. People have to pick up their iPhone to see a result or change it again.

## What Would Help

- Show `ShowsSnippetView` views and `ShowsSnippetIntent` snippets on HomeView's screen, with interactive snippets' buttons running their intents.
- Report `isVoiceOnly` as `false` when HomeView can show a snippet.
- If HomeView needs a size of its own, a `CardSnippetFamily` or environment value apps can lay out for.

## Related Feedbacks

- Siri on Apple HomeView never answers when a tool's result includes a snippet intent: https://github.com/urcomputeringpal/feedbackapp/blob/d28b3fb310c75ab80e63530d67179d98d44eae2e/feedbacks/homeview-siri-snippet-result-never-completes.md
