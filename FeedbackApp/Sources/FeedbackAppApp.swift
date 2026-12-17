import SwiftUI

@main
struct FeedbackAppApp: App {
  init() {
    // Launch with `-clearLog YES` to start a new round. Not on every launch:
    // Siri can launch the app in the background between requests, which
    // would erase the earlier ones.
    if UserDefaults.standard.bool(forKey: "clearLog") {
      ReproLog.entries = []
      Counter.value = 0
    }
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
    }
  }
}
