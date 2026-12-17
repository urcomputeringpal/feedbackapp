# Siri on Apple HomeView never answers when a tool's result includes a snippet intent

|  |  |
|------------------|-------------|
| Status | Draft |

---

> **Draft:** the log lines in Actual Result come from another app's tool. Counter Lab's sysdiagnose replaces them next.

When Siri on Apple HomeView calls an app's `ToolIntent` and the intent's result includes a snippet intent (`ProvidesDialog & ShowsSnippetIntent`), HomeView never speaks the dialog or shows the snippet. The intent's `perform()` runs on the paired iPhone and returns, but the system never calls the snippet intent's `perform()`. HomeView plays a tone again and again, and about 30 seconds later Siri cancels the request. A result with only a dialog, or with a dialog and a static view (`ShowsSnippetView`), is spoken on HomeView right away, and the same tool from Siri on the iPhone shows its snippet.

Whatever the tool changed still happens, so people hear nothing after Siri has changed something for them.

## Environment

- Xcode 27.3 (27C47)
- iPhone 17 Pro, iOS 27.3 (24C69), with Apple Intelligence and Siri on
- Apple HomeView (HomeAccessory17,1), 27.3.0, set up with that iPhone's Apple Account

## Steps to Reproduce

1. Build and run the repro app, Counter Lab, on the iPhone that HomeView is set up with. Its deployment target is iOS 27.3, and its three intents are `ToolIntent`s.
2. Ask Siri on HomeView: "Read the counter aloud in Counter Lab". This intent's result has only a dialog.
3. Ask Siri on HomeView: "Show the counter card in Counter Lab". This intent's result has a dialog and a snippet intent.
4. Ask Siri on HomeView: "Show the counter summary in Counter Lab". This intent's result has a dialog and a static view.
5. Ask Siri on the iPhone: "Show the counter card in Counter Lab".
6. Look at Counter Lab on the iPhone. It lists each intent the system ran, and for each Show Counter Card result, whether the system then ran its snippet intent within 10 seconds: `OK: <time> Show Counter Card's snippet was requested after 0.2 s`, or `BUG: <time> Show Counter Card's snippet was never requested`.

## Example Code

```swift
/// Spoken on HomeView.
struct ReadCounterAloudIntent: AppIntent {
  static let title: LocalizedStringResource = "Read Counter Aloud"

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
    .result(dialog: "The counter is at \(Counter.value).")
  }
}

/// Never answers on HomeView.
struct ShowCounterCardIntent: AppIntent {
  static let title: LocalizedStringResource = "Show Counter Card"

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetIntent {
    .result(dialog: "The counter is at \(Counter.value).", snippetIntent: CounterSnippetIntent())
  }
}

extension ReadCounterAloudIntent: ToolIntent {}
extension ShowCounterCardIntent: ToolIntent {}

struct CounterSnippetIntent: SnippetIntent {
  static let title: LocalizedStringResource = "Counter Card"

  // Never called when Siri on HomeView asked for the result.
  @MainActor func perform() async throws -> some IntentResult & ShowsSnippetView {
    .result(view: CounterView(value: Counter.value, interactive: true))
  }
}
```

Full reproduction case: https://github.com/urcomputeringpal/feedbackapp/blob/homeview-siri-snippet-result-never-completes/FeedbackApp/Sources/CounterIntents.swift

## Expected Result

On HomeView, Siri speaks "The counter is at 0." for all three requests, and shows the counter where it can show a snippet. Counter Lab shows `OK` for each Show Counter Card result.

If HomeView can't show this snippet, it speaks the dialog and leaves the snippet out, as it does for a static view.

## Actual Result

- "Read the counter aloud": HomeView speaks "The counter is at 0." within a second.
- "Show the counter card": HomeView plays a tone, then plays it again every few seconds, and never speaks or shows anything. After about 30 seconds it stops. Counter Lab shows that `ShowCounterCardIntent.perform()` returned, that `CounterSnippetIntent.perform()` never ran, and `BUG: … Show Counter Card's snippet was never requested`. This happened both times we asked.
- "Show the counter summary": HomeView speaks "The counter is at 0." and shows no picture.
- From Siri on the iPhone, "Show the counter card" shows the snippet. The system ran `CounterSnippetIntent.perform()` 0.2 seconds after `ShowCounterCardIntent.perform()` returned, and Counter Lab shows `OK`.

In the iPhone's log (sysdiagnose attached), `intelligenceflowd` routes the tool directly, gets the result with its snippet, starts the `com.apple.intelligenceflow.response.dialog.inform` action, and cancels it 30 seconds later:

```
09:25:03.982 [com.apple.shortcuts:ToolKitExecutionHybrid] route: session=FC7C0417-… tool=<app>.<intent> -> direct
09:25:04.042 [com.apple.shortcuts:ToolKitExecutionHybrid] Dialog: showResult (snippet: true)
09:25:04.124 [com.apple.intelligenceflow:Interpreter] AuthenticationRequirementEvaluator: Evaluating with provided action (statementId: <private>, toolId: com.apple.intelligenceflow.response.dialog.inform, …
09:25:34.244 [com.apple.intelligenceflow:Executor] System Turn Canceled - canceling all ongoing actions for turn <private>
09:25:34.244 [com.apple.intelligenceflow:Executor] Cancelling ongoing action: com.apple.intelligenceflow.response.dialog.inform
```

For a result without a snippet, the log shows `Dialog: showResult (snippet: false)`, and the response is donated (`[PersistenceProcessor] Successfully donated response artifactId`) about 30 ms later.

We saw the same in another app with three different tools that return a snippet intent: every request went silent and was cancelled after 15 to 30 seconds, while tools in the same app that return only a dialog were spoken every time.

## Impact

- An app can't use one `ToolIntent` for both iPhone and HomeView: on HomeView, a result with a snippet intent is never spoken, and the person doesn't know whether their request worked, though it did.
- Snippets are how App Intents show a result and offer follow-up controls on iPhone, so apps that adopt them for Siri on iPhone go silent on HomeView.
- Returning a static view (`ShowsSnippetView`) instead of a snippet intent is spoken on HomeView, but takes the snippet's buttons away from Siri on iPhone too, since Siri on iPhone calls the same tool.

## What Would Help

- On HomeView, show the snippet, or speak the dialog without it, rather than dropping the whole response.
- If a tool's result needs to differ on HomeView, a way for the intent to know where Siri will present it, so it can leave the snippet out there.
- Document which result types Siri on HomeView can present.

## Related Feedbacks

None known.
