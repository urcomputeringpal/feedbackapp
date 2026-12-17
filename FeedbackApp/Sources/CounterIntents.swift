import AppIntents
import SwiftUI

// Three tools Siri can call, which differ only in what their result includes:
// a dialog, a dialog and a snippet intent, or a dialog and a static view.

/// Control: returns a dialog and no snippet.
struct ReadCounterAloudIntent: AppIntent {
  static let title: LocalizedStringResource = "Read Counter Aloud"
  static let description = IntentDescription("Says the counter's current value.")

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
    ReproLog.record(.readCounterReturnedDialog)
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
    ReproLog.record(.showCardReturnedSnippetIntent)
    return .result(
      dialog: "The counter is at \(Counter.value).", snippetIntent: CounterSnippetIntent())
  }
}

/// Returns a dialog and a static view, to compare with ShowCounterCardIntent.
struct ShowCounterSummaryIntent: AppIntent {
  static let title: LocalizedStringResource = "Show Counter Summary"
  static let description = IntentDescription(
    "Shows the counter's current value as a picture, with no buttons.")

  @MainActor func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
    ReproLog.record(.showSummaryReturnedView)
    return .result(
      dialog: "The counter is at \(Counter.value).", view: CounterView(value: Counter.value))
  }
}

extension ReadCounterAloudIntent: ToolIntent {}
extension ShowCounterCardIntent: ToolIntent {}
extension ShowCounterSummaryIntent: ToolIntent {}

/// The interactive snippet Show Counter Card returns. The system runs it to
/// draw the card, and again after each button.
struct CounterSnippetIntent: SnippetIntent {
  static let title: LocalizedStringResource = "Counter Card"

  @MainActor func perform() async throws -> some IntentResult & ShowsSnippetView {
    ReproLog.record(.snippetIntentPerformed)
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
    ReproLog.record(.adjusted)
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
