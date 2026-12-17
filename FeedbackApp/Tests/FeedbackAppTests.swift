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

/// The app checks off the steps it asks for in order, from the log.
@MainActor struct PlanTests {
  let start = Date(timeIntervalSinceReferenceDate: 0)

  @Test func stepsMatchTheLogInOrder() {
    let entries: [ReproLog.Entry] = [
      .init(date: start, event: .showCardReturnedSnippetIntent),
      // Not a step: the snippet intent the card returned.
      .init(date: start.addingTimeInterval(0.2), event: .snippetIntentPerformed),
      // Out of order: step 4 before step 2, so it doesn't count as step 4.
      .init(date: start.addingTimeInterval(30), event: .readCounterReturnedDialog),
      .init(date: start.addingTimeInterval(60), event: .showDetailsReturnedSnippetIntent),
    ]
    let progress = Plan.progress(entries)
    #expect(progress == [1: 0, 2: 3])
    #expect(Plan.steps.first { progress[$0.id] == nil }?.id == 3)
  }

  @Test func theSamePhraseCompletesItsNextStep() {
    let card = ReproLog.Entry(date: start, event: .showCardReturnedSnippetIntent)
    let entries = [
      card,
      .init(date: start, event: .showDetailsReturnedSnippetIntent),
      .init(date: start, event: .showSummaryReturnedView),
      .init(date: start, event: .readCounterReturnedDialog),
      card,
      card,
    ]
    #expect(Plan.progress(entries) == [1: 0, 2: 1, 3: 2, 4: 3, 5: 4, 6: 5])
  }

  @Test func theWorkaroundStepsNeedTheWorkaroundsEvents() {
    let card = ReproLog.Entry(date: start, event: .showCardReturnedSnippetIntent)
    let details = ReproLog.Entry(date: start, event: .showDetailsReturnedSnippetIntent)
    let firstSeven = [
      card, details,
      .init(date: start, event: .showSummaryReturnedView),
      .init(date: start, event: .readCounterReturnedDialog),
      card, card, details,
    ]
    // Without the workaround, HomeView's card and details complete CarPlay's steps instead.
    #expect(Plan.progress(firstSeven + [card])[8] == nil)
    let withWorkaround = firstSeven + [
      .init(date: start, event: .showCardLeftOutSnippet),
      .init(date: start, event: .showDetailsLeftOutSnippet),
    ]
    #expect(Plan.progress(withWorkaround)[8] == 7)
    #expect(Plan.progress(withWorkaround)[9] == 8)
    // Results without a snippet intent get no verdict.
    #expect(
      ReproLog.verdicts(for: withWorkaround, now: start)
        == ReproLog.verdicts(for: firstSeven, now: start))
  }

  @Test func stepIDsAreUniqueAndInOrder() {
    #expect(Plan.steps.map(\.id) == Array(1...Plan.steps.count))
  }
}
