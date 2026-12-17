import SwiftUI

/// The skeleton each repro branch starts from. Replace this view with the
/// smallest code that shows the bug, on a branch of its own.
struct ContentView: View {
  var body: some View {
    Text("FeedbackApp")
      .task { print("OK: launched") }
  }
}

#Preview {
  ContentView()
}
