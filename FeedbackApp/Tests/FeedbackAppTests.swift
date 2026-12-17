import Testing

@testable import FeedbackApp

/// When a bug can be measured, a repro branch adds a test here that fails
/// while the bug exists, so the same test later shows which build fixed it.
struct FeedbackAppTests {
  @Test func launches() {
    _ = ContentView()
  }
}
