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

/// What the system asked the app to do, newest last, so the app can show
/// whether a result's snippet was ever requested. In a file, like Counter.
enum ReproLog {
  enum Event: String, Codable, CaseIterable {
    case readCounterReturnedDialog = "Read Counter Aloud returned a dialog"
    case showCardReturnedSnippetIntent =
      "Show Counter Card returned a dialog and CounterSnippetIntent"
    case snippetIntentPerformed = "CounterSnippetIntent.perform() ran"
    case showSummaryReturnedView = "Show Counter Summary returned a dialog and a static view"
    case adjusted = "AdjustCounterIntent.perform() ran"
  }

  struct Entry: Codable, Hashable {
    var date: Date
    var event: Event
  }

  /// How long after Show Counter Card returns the snippet intent must run.
  static let snippetDeadline: TimeInterval = 10

  private static let url = URL.documentsDirectory.appending(path: "repro-log.json")
  private static let logger = Logger(
    subsystem: "com.urcomputeringpal.FeedbackApp", category: "repro")

  static var entries: [Entry] {
    get { (try? JSONDecoder().decode([Entry].self, from: Data(contentsOf: url))) ?? [] }
    set { try? JSONEncoder().encode(newValue).write(to: url, options: .atomic) }
  }

  static func record(_ event: Event, at date: Date = .now) {
    entries.append(Entry(date: date, event: event))
    logger.notice("\(event.rawValue, privacy: .public)")
    print(event.rawValue)
  }

  /// One line per Show Counter Card result: `OK` when the system ran the
  /// snippet intent soon after, `BUG` when it didn't within the deadline, and
  /// `WAIT` until then.
  static func verdicts(for entries: [Entry], now: Date = .now) -> [String] {
    entries.enumerated().compactMap { index, entry in
      guard entry.event == .showCardReturnedSnippetIntent else { return nil }
      let time = entry.date.formatted(date: .omitted, time: .standard)
      let snippet = entries[(index + 1)...].first {
        $0.event == .snippetIntentPerformed
          && $0.date.timeIntervalSince(entry.date) <= snippetDeadline
      }
      if let snippet {
        let delay = snippet.date.timeIntervalSince(entry.date)
          .formatted(.number.precision(.fractionLength(1)))
        return "OK: \(time) Show Counter Card's snippet was requested after \(delay) s"
      }
      if now.timeIntervalSince(entry.date) < snippetDeadline {
        return "WAIT: \(time) Show Counter Card's snippet hasn't been requested yet"
      }
      return "BUG: \(time) Show Counter Card's snippet was never requested"
    }
  }
}
