import Foundation
import Testing

@testable import FeedbackApp

/// The bug needs Siri on Apple HomeView, which a test can't drive. These check
/// the verdicts the app shows after someone asks Siri.
@MainActor struct ReproLogTests {
  let start = Date(timeIntervalSinceReferenceDate: 0)

  @Test func snippetRequestedSoonAfterIsOK() {
    let verdicts = ReproLog.verdicts(for: [
      .init(date: start, event: .showCardReturnedSnippetIntent),
      .init(date: start.addingTimeInterval(0.2), event: .snippetIntentPerformed),
    ])
    #expect(verdicts.count == 1)
    #expect(verdicts.first?.hasPrefix("OK:") == true)
  }

  @Test func snippetNeverRequestedIsTheBug() {
    let verdicts = ReproLog.verdicts(for: [
      .init(date: start, event: .showCardReturnedSnippetIntent),
      .init(date: start.addingTimeInterval(40), event: .readCounterReturnedDialog),
      .init(date: start.addingTimeInterval(60), event: .snippetIntentPerformed),
    ])
    #expect(verdicts.count == 1)
    #expect(verdicts.first?.hasPrefix("BUG:") == true)
  }

  @Test func snippetNotRequestedYetIsWaiting() {
    let card = ReproLog.Entry(date: start, event: .showCardReturnedSnippetIntent)
    let waiting = ReproLog.verdicts(for: [card], now: start.addingTimeInterval(2))
    #expect(waiting.first?.hasPrefix("WAIT:") == true)
    let late = ReproLog.verdicts(for: [card], now: start.addingTimeInterval(11))
    #expect(late.first?.hasPrefix("BUG:") == true)
  }

  @Test func everySnippetIntentResultGetsAVerdict() {
    let verdicts = ReproLog.verdicts(for: [
      .init(date: start, event: .showDetailsReturnedSnippetIntent, voiceOnly: true),
      .init(date: start.addingTimeInterval(0.3), event: .snippetIntentPerformed),
      .init(date: start.addingTimeInterval(20), event: .showCardReturnedSnippetIntent),
    ], now: start.addingTimeInterval(60))
    #expect(verdicts.count == 2)
    #expect(verdicts.first?.hasPrefix("OK:") == true)
    #expect(verdicts.first?.contains("Show Counter Details") == true)
    #expect(verdicts.last?.hasPrefix("BUG:") == true)
    #expect(verdicts.last?.contains("Show Counter Card") == true)
  }

  @Test func otherIntentsHaveNoVerdict() {
    #expect(
      ReproLog.verdicts(for: [
        .init(date: start, event: .readCounterReturnedDialog),
        .init(date: start, event: .showSummaryReturnedView),
      ]).isEmpty)
  }
}
