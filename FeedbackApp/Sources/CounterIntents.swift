import AppIntents
import SwiftUI

// Four tools Siri can call, which differ only in what their result includes:
// a dialog, a dialog and a snippet intent, a dialog and a static view, or
// a value, a full and supporting dialog, and a snippet intent, as Apple's
// "Displaying static and interactive snippets" sample does. Each records
// systemContext.isVoiceOnly.

/// Control: returns a dialog and no snippet.
struct ReadCounterAloudIntent: AppIntent {
  static let title: LocalizedStringResource = "Read Counter Aloud"
  static let description = IntentDescription("Says the counter's current value.")

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
    ReproLog.record(.readCounterReturnedDialog, voiceOnly: systemContext.isVoiceOnly)
    return .result(dialog: "The counter is at \(Counter.value).")
  }
}

/// The bug: returns a dialog and an interactive snippet. On Apple HomeView,
/// neither is shown, CounterSnippetIntent.perform() never runs, and Siri
/// cancels the request about 30 seconds later.
struct ShowCounterCardIntent: AppIntent {
  static let title: LocalizedStringResource = "Show Counter Card"
  static let description = IntentDescription(
    "Shows the counter's current value in a card with buttons that change it.")

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetIntent {
    let voiceOnly = systemContext.isVoiceOnly
    let dialog: IntentDialog = "The counter is at \(Counter.value)."
    // The workaround: the same result type, with the empty snippet intent the API defaults to.
    if Workaround.leavesOutSnippetWhenVoiceOnly && voiceOnly {
      ReproLog.record(.showCardLeftOutSnippet, voiceOnly: voiceOnly)
      return .result(dialog: dialog, snippetIntent: EmptySnippetIntent())
    }
    ReproLog.record(.showCardReturnedSnippetIntent, voiceOnly: voiceOnly)
    return .result(dialog: dialog, snippetIntent: CounterSnippetIntent())
  }
}

/// Returns a dialog and a static view, to compare with ShowCounterCardIntent.
struct ShowCounterSummaryIntent: AppIntent {
  static let title: LocalizedStringResource = "Show Counter Summary"
  static let description = IntentDescription(
    "Shows the counter's current value as a picture, with no buttons.")

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
    ReproLog.record(.showSummaryReturnedView, voiceOnly: systemContext.isVoiceOnly)
    return .result(
      dialog: "The counter is at \(Counter.value).", view: CounterView(value: Counter.value))
  }
}

/// Returns what Apple's sample returns: a value, a dialog with full text to
/// speak when the snippet can't be shown and supporting text for when it is,
/// and a snippet intent.
struct ShowCounterDetailsIntent: AppIntent {
  static let title: LocalizedStringResource = "Show Counter Details"
  static let description = IntentDescription(
    "Returns the counter's current value, and shows its details in a card with buttons that change it.")

  @MainActor func perform() async throws
    -> some ReturnsValue<Int> & ProvidesDialog & ShowsSnippetIntent
  {
    let voiceOnly = systemContext.isVoiceOnly
    let value = Counter.value
    let dialog = IntentDialog(
      full: "The counter is at \(value).",
      supporting: "Here are the counter's details.")
    if Workaround.leavesOutSnippetWhenVoiceOnly && voiceOnly {
      ReproLog.record(.showDetailsLeftOutSnippet, voiceOnly: voiceOnly)
      return .result(value: value, dialog: dialog, snippetIntent: EmptySnippetIntent())
    }
    ReproLog.record(.showDetailsReturnedSnippetIntent, voiceOnly: voiceOnly)
    return .result(value: value, dialog: dialog, snippetIntent: CounterSnippetIntent())
  }
}

extension ReadCounterAloudIntent: ToolIntent {}
extension ShowCounterCardIntent: ToolIntent {}
extension ShowCounterSummaryIntent: ToolIntent {}
extension ShowCounterDetailsIntent: ToolIntent {}

/// The interactive snippet Show Counter Card returns. The system runs it to
/// draw the card, and again after each button.
struct CounterSnippetIntent: SnippetIntent {
  static let title: LocalizedStringResource = "Counter Card"

  @MainActor func perform() async throws -> some IntentResult & ShowsSnippetView {
    ReproLog.record(.snippetIntentPerformed, voiceOnly: systemContext.isVoiceOnly)
    return .result(view: CounterView(value: Counter.value, interactive: true))
  }
}

struct AdjustCounterIntent: AppIntent {
  static let title: LocalizedStringResource = "Adjust Counter"
  static let isDiscoverable = false

  @Parameter(title: "Change") var delta: Int

  init() {}
  init(delta: Int) { self.delta = delta }

  @MainActor func perform() async throws -> some IntentResult {
    Counter.value += delta
    ReproLog.record(.adjusted, voiceOnly: systemContext.isVoiceOnly)
    return .result()
  }
}

struct CounterView: View {
  let value: Int
  var interactive = false

  var body: some View {
    HStack {
      if interactive {
        Button(intent: AdjustCounterIntent(delta: -1)) { Image(systemName: "minus") }
      }
      Text(value, format: .number)
        .font(.largeTitle.monospacedDigit())
        .frame(maxWidth: .infinity)
      if interactive {
        Button(intent: AdjustCounterIntent(delta: 1)) { Image(systemName: "plus") }
      }
    }
    .buttonStyle(.bordered)
    .padding()
  }
}
