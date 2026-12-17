# Siri on Apple HomeView never answers when a tool's result includes a snippet intent

|  |  |
|------------------|-------------|
| Status | Draft |

---

When Siri on Apple HomeView calls an app's `ToolIntent` and the intent's result includes a snippet intent (`ShowsSnippetIntent`), HomeView never speaks the dialog or shows the snippet. The intent's `perform()` runs on the paired iPhone and returns, but the system never calls the snippet intent's `perform()`. HomeView plays a tone again and again until Siri cancels the request, 30 seconds later. This happens with a plain dialog and with a value and a full and supporting dialog shaped like the example in "Displaying static and interactive snippets".

The same results are spoken through AirPods and shown on the iPhone, where the system runs the snippet intent within 0.2 seconds. On HomeView, results with only a dialog, or with a dialog and a static view (`ShowsSnippetView`), are spoken right away. `systemContext.isVoiceOnly` is `true` for every request from HomeView.

Whatever the tool changed still happens, so people hear nothing after Siri has changed something for them.

## Environment

- Xcode 27.3 (27C47)
- iPhone 17 Pro, iOS 27.3 (24C69), with Apple Intelligence and Siri on
- Apple HomeView (HomeAccessory17,1), 27.3.0, set up with that iPhone's Apple Account
- AirPods paired with that iPhone

## Steps to Reproduce

1. Build and run the repro app, Counter Lab, on the iPhone that HomeView is set up with. Its deployment target is iOS 27.3, and its four intents are `ToolIntent`s. Its screen lists what to say on each device, in order, and checks off each step when the system runs the intent.
2. Ask Siri on HomeView each of these, waiting for an answer or for the tones to stop before the next:
   1. "Show the counter card in Counter Lab". The result has a dialog and a snippet intent.
   2. "Show the counter details in Counter Lab". The result has a value, a full and supporting dialog, and a snippet intent.
   3. "Show the counter summary in Counter Lab". The result has a dialog and a static view.
   4. "Read the counter aloud in Counter Lab". The result has only a dialog.
3. Hold the iPhone's side button and ask: "Show the counter card in Counter Lab".
4. Lock the iPhone and put it in a pocket. Through AirPods, ask "Show the counter card in Counter Lab", then "Show the counter details in Counter Lab".
5. Look at Counter Lab. For each result with a snippet intent, it shows whether the system ran the snippet intent within 10 seconds (`OK: … snippet was requested after 0.2 s` or `BUG: … snippet was never requested`), and the `isVoiceOnly` each intent saw.

## Example Code

```swift
/// Never answers on HomeView.
struct ShowCounterCardIntent: AppIntent {
  static let title: LocalizedStringResource = "Show Counter Card"

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetIntent {
    .result(dialog: "The counter is at \(Counter.value).", snippetIntent: CounterSnippetIntent())
  }
}

/// Shaped like ClosestLandmarkIntent in "Displaying static and interactive snippets".
/// Also never answers on HomeView.
struct ShowCounterDetailsIntent: AppIntent {
  static let title: LocalizedStringResource = "Show Counter Details"

  @MainActor func perform() async throws -> some ReturnsValue<Int> & ProvidesDialog & ShowsSnippetIntent {
    let value = Counter.value
    return .result(
      value: value,
      dialog: IntentDialog(full: "The counter is at \(value).", supporting: "Here are the counter's details."),
      snippetIntent: CounterSnippetIntent())
  }
}

/// Spoken on HomeView.
struct ReadCounterAloudIntent: AppIntent {
  static let title: LocalizedStringResource = "Read Counter Aloud"

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
    .result(dialog: "The counter is at \(Counter.value).")
  }
}

extension ShowCounterCardIntent: ToolIntent {}
extension ShowCounterDetailsIntent: ToolIntent {}
extension ReadCounterAloudIntent: ToolIntent {}

struct CounterSnippetIntent: SnippetIntent {
  static let title: LocalizedStringResource = "Counter Card"

  // Never called when Siri on HomeView asked for the result.
  @MainActor func perform() async throws -> some IntentResult & ShowsSnippetView {
    .result(view: CounterView(value: Counter.value, interactive: true))
  }
}
```

Full reproduction case: https://github.com/urcomputeringpal/feedbackapp/blob/d28b3fb310c75ab80e63530d67179d98d44eae2e/FeedbackApp/Sources/CounterIntents.swift

## Expected Result

Siri on HomeView speaks "The counter is at 0." for all four requests.

"Displaying static and interactive snippets" returns a dialog with the snippet intent "to enable the system to speak the result of the intent on devices without a screen or when a person uses AirPods". The documentation for `isVoiceOnly` says "for intents that return structured `IntentDialog` values, the system already handles adaptation between voice and visual contexts automatically". HomeView reports `isVoiceOnly` as `true`, so we expect it to speak the dialog, as it does for a static view, and as AirPods does for these same results.

HomeView has a screen, so ideally it would also show the snippet, as the iPhone does.

The documentation also notes that "when someone performs an action with Siri AI that invokes your app intent, the system might not display `IntentDialog` or `ShowsSnippetView`". We read that as the system choosing how to present a result, not as the request never finishing.

## Actual Result

Counter Lab's log from one round of the steps above:

| Where | Request | `isVoiceOnly` | What happened |
|---|---|---|---|
| HomeView | Show the counter card | `true` | Tones, then nothing. Snippet intent never ran. Cancelled 30.1 s later. |
| HomeView | Show the counter details | `true` | Tones, then nothing. Snippet intent never ran. Cancelled 9.8 s later, just before the next request reached the iPhone. |
| HomeView | Show the counter summary | `true` | Spoke "The counter is at 0." and showed no picture. |
| HomeView | Read the counter aloud | `true` | Spoke "The counter is at 0." |
| iPhone | Show the counter card | `false` | Showed the snippet. Snippet intent ran after 0.17 s. |
| AirPods, iPhone just locked | Show the counter card | `false` | Spoke in the AirPods and showed the snippet on the Lock Screen. Snippet intent ran after 0.18 s. |
| AirPods, iPhone in a pocket | Show the counter details | `true` | Spoke in the AirPods. Snippet intent ran after 0.15 s. |

An earlier round reproduced the HomeView card result the same way twice.

The iPhone's log (sysdiagnose `sysdiagnose_2026.12.17_10-50-17-0600_iPhone-OS_iPhone_24C69.tar.gz` attached, times CST) shows where it stops. The HomeView is named Kitchen.

From Siri on the iPhone, the session's client is `assistantd`. Its snippet service builds the snippet response 30 ms after the response is generated, the response is donated, and the system runs the snippet intent:

```
10:48:50.665 intelligenceflowd Dialog: showResult (snippet: true)
10:48:50.693 intelligenceflowd [SessionCoordinator <…|com.apple.assistant.assistantd|com.apple.siri>] Event ID: 9ADE775B-… is SystemResponseGenerated
10:48:50.696 assistantd [FlowToolsSnippetService] SnippetService: responseFor processing response … dialogCount=1 …
10:48:50.724 intelligenceflowd [SessionCoordinator <…|com.apple.assistant.assistantd|com.apple.siri>] Processing client transaction request with events: [GeneratedSnippetResponse].
10:48:50.730 intelligenceflowd [PersistenceProcessor] Successfully donated response artifactId:7914112C-… for eventId:9ADE775B-…
10:48:50.829 FeedbackApp [PerformAction] Invoking CounterSnippetIntent.perform()
```

From Siri on HomeView, the session's client is `intelligenceflowd` itself, and the phone's snippet service isn't involved. For the static view, a message arrives 19 ms after the response is generated, then the snippet response, and the response is donated and spoken:

```
10:48:12.987 intelligenceflowd route: session=86C99E8F-… tool=com.urcomputeringpal.FeedbackApp.ShowCounterSummaryIntent -> direct
10:48:13.020 intelligenceflowd Dialog: showResult (snippet: true)
10:48:13.040 intelligenceflowd [SessionCoordinator <…|com.apple.intelligenceflow.intelligenceflowd|nil>] Event ID: 054FF28D-… is SystemResponseGenerated
10:48:13.059 intelligenceflowd [com.apple.siri.sirinetwork:MessageCenter] message Center Received message <private> of type <private>
10:48:13.060 intelligenceflowd [SessionCoordinator <…|com.apple.intelligenceflow.intelligenceflowd|nil>] Event ID: A11AE9EB-… is GeneratedSnippetResponse
10:48:13.065 intelligenceflowd [PersistenceProcessor] Successfully donated response artifactId:26EA3C16-… for eventId:054FF28D-…
```

For the snippet intent, no snippet response ever arrives. The response is never donated, the snippet intent never runs, and Siri cancels the `com.apple.intelligenceflow.response.dialog.inform` action 30 seconds later:

```
10:47:09.425 rapportd [RPNWPeer] Request from Kitchen:0x…, senderID=…, …
10:47:14.132 intelligenceflowd route: session=86C99E8F-… tool=com.urcomputeringpal.FeedbackApp.ShowCounterCardIntent -> direct
10:47:14.182 FeedbackApp [PerformAction] Invoking ShowCounterCardIntent.perform()
10:47:14.186 FeedbackApp Show Counter Card returned a dialog and CounterSnippetIntent (isVoiceOnly: true)
10:47:14.197 intelligenceflowd Dialog: showResult (snippet: true)
10:47:14.240 intelligenceflowd AuthenticationRequirementEvaluator: Evaluating with provided action (statementId: <private>, toolId: com.apple.intelligenceflow.response.dialog.inform, parameterCount: 4)
10:47:14.245 intelligenceflowd [SessionCoordinator <…|com.apple.intelligenceflow.intelligenceflowd|nil>] Event ID: A7F3C422-… is SystemResponseGenerated
10:47:19.246 assistantd [FlowToolsSnippetService] SnippetService: unregistering all response manifests count=0
10:47:44.287 intelligenceflowd [SessionCoordinator <…|com.apple.intelligenceflow.intelligenceflowd|nil>] Event ID: 6F43C280-… is SiriRequestCanceled
10:47:44.290 intelligenceflowd [Executor] Cancelling ongoing action: com.apple.intelligenceflow.response.dialog.inform
```

Show Counter Details from HomeView, at 10:47:52, logged the same, until it was cancelled at 10:48:01.800, just before the next request reached the iPhone.

We saw the same in another app with three different tools that return a snippet intent: every request from HomeView went silent and was cancelled after 15 to 30 seconds, while tools in the same app that return only a dialog were spoken every time.

## Workaround

Returning `EmptySnippetIntent` in place of the snippet intent when `systemContext.isVoiceOnly` is `true` makes HomeView speak the dialog. Counter Lab has a switch for it, "Leave out the snippet when isVoiceOnly", and with it on, HomeView spoke "The counter is at 0." for both Show Counter Card and Show Counter Details:

```swift
@MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetIntent {
  let dialog: IntentDialog = "The counter is at \(Counter.value)."
  if systemContext.isVoiceOnly {
    return .result(dialog: dialog, snippetIntent: EmptySnippetIntent())
  }
  return .result(dialog: dialog, snippetIntent: CounterSnippetIntent())
}
```

This needs every tool that returns a snippet intent to check `isVoiceOnly`, which the documentation says apps returning `IntentDialog` shouldn't need to, and it also leaves the snippet out of voice-only requests through AirPods, which can show it.

## Impact

- An app can't use one `ToolIntent` for iPhone, AirPods and HomeView: on HomeView, a result with a snippet intent is never spoken, and the person doesn't know whether their request worked, though it did.
- Snippets are how App Intents show a result and offer follow-up controls on iPhone, so apps that adopt them for Siri on iPhone go silent on HomeView.
- Returning a static view (`ShowsSnippetView`) instead is spoken on HomeView, but takes the snippet's buttons away from Siri on iPhone too, since Siri on iPhone calls the same tool.

## What Would Help

- On HomeView, speak the dialog of a result that includes a snippet intent, as it does for a static view, and as AirPods does.
- Show the snippet on HomeView's screen, as on iPhone.
- If the snippet can't be shown, finish the response with the dialog rather than leaving it waiting until Siri cancels it.
- Document which result types Siri on HomeView presents.

## Related Feedbacks

- Show App Intents snippets on Apple HomeView's screen, filed with this one: https://github.com/urcomputeringpal/feedbackapp/blob/d28b3fb310c75ab80e63530d67179d98d44eae2e/feedbacks/homeview-siri-show-snippets.md
