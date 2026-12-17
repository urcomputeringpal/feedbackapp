import Foundation
import os

/// A number the intents read and change. It's kept in a file rather than
/// UserDefaults because the system may run the intents in another process
/// than the one showing the app, and a file is read fresh each time.
enum Counter {
  private static let url = URL.documentsDirectory.appending(path: "counter.json")

  static var value: Int {
    get { (try? JSONDecoder().decode(Int.self, from: Data(contentsOf: url))) ?? 0 }
    set { try? JSONEncoder().encode(newValue).write(to: url, options: .atomic) }
  }
}

/// Whether Show Counter Card and Show Counter Details leave out their snippet intent when the
/// request is voice only, as a workaround: they return `EmptySnippetIntent` instead. Off
/// unless turned on in the app. In a file, like Counter.
enum Workaround {
  private static let url = URL.documentsDirectory.appending(path: "workaround.json")

  static var leavesOutSnippetWhenVoiceOnly: Bool {
    get { (try? JSONDecoder().decode(Bool.self, from: Data(contentsOf: url))) ?? false }
    set { try? JSONEncoder().encode(newValue).write(to: url, options: .atomic) }
  }
}

/// What the system asked the app to do, newest last, so the app can show
/// whether a result's snippet was ever requested. In a file, like Counter.
enum ReproLog {
  enum Event: String, Codable, CaseIterable {
    case readCounterReturnedDialog = "Read Counter Aloud returned a dialog"
    case showCardReturnedSnippetIntent =
      "Show Counter Card returned a dialog and CounterSnippetIntent"
    case showDetailsReturnedSnippetIntent =
      "Show Counter Details returned a value, a full and supporting dialog, and CounterSnippetIntent"
    case snippetIntentPerformed = "CounterSnippetIntent.perform() ran"
    case showSummaryReturnedView = "Show Counter Summary returned a dialog and a static view"
    case showCardLeftOutSnippet = "Show Counter Card returned a dialog and EmptySnippetIntent"
    case showDetailsLeftOutSnippet =
      "Show Counter Details returned a value, a full and supporting dialog, and EmptySnippetIntent"
    case adjusted = "AdjustCounterIntent.perform() ran"

    /// The tool, for results that include a snippet intent.
    var snippetTool: String? {
      switch self {
      case .showCardReturnedSnippetIntent: "Show Counter Card"
      case .showDetailsReturnedSnippetIntent: "Show Counter Details"
      default: nil
      }
    }
  }

  struct Entry: Codable, Hashable {
    var date: Date
    var event: Event
    /// `systemContext.isVoiceOnly` when the intent ran.
    var voiceOnly: Bool? = nil
  }

  /// How long after a tool returns its snippet intent the snippet intent must run.
  static let snippetDeadline: TimeInterval = 10

  private static let url = URL.documentsDirectory.appending(path: "repro-log.json")
  private static let logger = Logger(
    subsystem: "com.urcomputeringpal.FeedbackApp", category: "repro")

  static var entries: [Entry] {
    get { (try? JSONDecoder().decode([Entry].self, from: Data(contentsOf: url))) ?? [] }
    set { try? JSONEncoder().encode(newValue).write(to: url, options: .atomic) }
  }

  static func record(_ event: Event, voiceOnly: Bool? = nil, at date: Date = .now) {
    entries.append(Entry(date: date, event: event, voiceOnly: voiceOnly))
    let context = voiceOnly.map { " (isVoiceOnly: \($0))" } ?? ""
    logger.notice("\(event.rawValue, privacy: .public)\(context, privacy: .public)")
    print(event.rawValue + context)
  }

  /// One line per result that includes a snippet intent: `OK` when the system
  /// ran the snippet intent soon after, `BUG` when it didn't within the
  /// deadline, and `WAIT` until then.
  static func verdicts(for entries: [Entry], now: Date = .now) -> [String] {
    entries.indices.compactMap { verdict(at: $0, in: entries, now: now) }
  }

  /// The verdict for the entry at `index`, if its result included a snippet intent.
  static func verdict(at index: Int, in entries: [Entry], now: Date = .now) -> String? {
    let entry = entries[index]
    guard let tool = entry.event.snippetTool else { return nil }
    let time = entry.date.formatted(date: .omitted, time: .standard)
    let snippet = entries[(index + 1)...].first {
      $0.event == .snippetIntentPerformed
        && $0.date.timeIntervalSince(entry.date) <= snippetDeadline
    }
    if let snippet {
      let delay = snippet.date.timeIntervalSince(entry.date)
        .formatted(.number.precision(.fractionLength(1)))
      return "OK: \(time) \(tool)'s snippet was requested after \(delay) s"
    }
    if now.timeIntervalSince(entry.date) < snippetDeadline {
      return "WAIT: \(time) \(tool)'s snippet hasn't been requested yet"
    }
    return "BUG: \(time) \(tool)'s snippet was never requested"
  }
}

/// What to ask Siri, where, and in what order. The app can't tell where a
/// request came from, so it matches the steps to the log in order.
enum Plan {
  struct Place: Identifiable {
    let id: String
    let instructions: String
    let steps: [Step]
    var then: String? = nil
    /// Whether the steps need the workaround on.
    var usesWorkaround = false
  }

  struct Step: Identifiable {
    let id: Int
    let phrase: String
    let event: ReproLog.Event
  }

  static let places: [Place] = [
    Place(
      id: "Apple HomeView",
      instructions: "Wait for an answer, or about 30 seconds of tones, before the next.",
      steps: [
        Step(id: 1, phrase: "Show the counter card in Counter Lab", event: .showCardReturnedSnippetIntent),
        Step(id: 2, phrase: "Show the counter details in Counter Lab", event: .showDetailsReturnedSnippetIntent),
        Step(id: 3, phrase: "Show the counter summary in Counter Lab", event: .showSummaryReturnedView),
        Step(id: 4, phrase: "Read the counter aloud in Counter Lab", event: .readCounterReturnedDialog),
      ]),
    Place(
      id: "iPhone, in your hand",
      instructions: "Hold the side button, so HomeView doesn't answer.",
      steps: [
        Step(id: 5, phrase: "Show the counter card in Counter Lab", event: .showCardReturnedSnippetIntent)
      ]),
    Place(
      id: "AirPods, iPhone locked in a pocket",
      instructions: "Lock the iPhone and put it away first.",
      steps: [
        Step(id: 6, phrase: "Show the counter card in Counter Lab", event: .showCardReturnedSnippetIntent),
        Step(id: 7, phrase: "Show the counter details in Counter Lab", event: .showDetailsReturnedSnippetIntent),
      ],
      then: "Then, once any tones stop, start a sysdiagnose: press both volume buttons and the side button together, once."),
    Place(
      id: "Apple HomeView, leaving out the snippet",
      instructions: "Turn on the workaround first. Then wait for an answer, or about 30 seconds of tones, before the next.",
      steps: [
        Step(id: 8, phrase: "Show the counter card in Counter Lab", event: .showCardLeftOutSnippet),
        Step(id: 9, phrase: "Show the counter details in Counter Lab", event: .showDetailsLeftOutSnippet),
      ],
      then: "If HomeView plays tones instead of answering, start a sysdiagnose once they stop.",
      usesWorkaround: true),
    Place(
      id: "CarPlay (optional)",
      instructions: "Through the car's microphone, with the workaround off.",
      steps: [
        Step(id: 10, phrase: "Show the counter card in Counter Lab", event: .showCardReturnedSnippetIntent),
        Step(id: 11, phrase: "Show the counter details in Counter Lab", event: .showDetailsReturnedSnippetIntent),
      ]),
  ]

  static var steps: [Step] { places.flatMap(\.steps) }

  /// For each step, the index of the log entry that completed it, matching
  /// steps to entries in order.
  static func progress(_ entries: [ReproLog.Entry]) -> [Int: Int] {
    var matched: [Int: Int] = [:]
    var next = entries.startIndex
    for step in steps {
      guard let index = entries[next...].firstIndex(where: { $0.event == step.event }) else {
        break
      }
      matched[step.id] = index
      next = index + 1
    }
    return matched
  }
}
