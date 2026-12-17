import Foundation
import os

/// A number the intents read and change, kept in UserDefaults so the app and
/// every intent run see the same value.
enum Counter {
  private static let key = "counter"

  static var value: Int {
    get { UserDefaults.standard.integer(forKey: key) }
    set { UserDefaults.standard.set(newValue, forKey: key) }
  }
}

/// What the system asked the app to do, newest last, so the app can show
/// whether a result's snippet was ever requested.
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

  private static let key = "reproLog"
  private static let logger = Logger(
    subsystem: "com.urcomputeringpal.FeedbackApp", category: "repro")

  static var entries: [Entry] {
    get {
      guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
      return (try? JSONDecoder().decode([Entry].self, from: data)) ?? []
    }
    set {
      UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: key)
    }
  }

  static func record(_ event: Event, at date: Date = .now) {
    entries.append(Entry(date: date, event: event))
    logger.notice("\(event.rawValue, privacy: .public)")
    print(event.rawValue)
  }

  /// One line per Show Counter Card result: `OK` when the system ran the
  /// snippet intent soon after, `BUG` when it never did.
  static func verdicts(for entries: [Entry]) -> [String] {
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
      return "BUG: \(time) Show Counter Card's snippet was never requested"
    }
  }
}
