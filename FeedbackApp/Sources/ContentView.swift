import SwiftUI

/// Shows what the system asked the app to do after each Siri request, and
/// whether Show Counter Card's snippet was ever requested.
struct ContentView: View {
  @Environment(\.scenePhase) private var scenePhase
  @State private var entries = ReproLog.entries

  var body: some View {
    NavigationStack {
      List {
        Section("Ask Siri on Apple HomeView") {
          Text("“Read the counter aloud in Counter Lab”")
          Text("“Show the counter card in Counter Lab”")
          Text("“Show the counter summary in Counter Lab”")
        }
        Section("Verdicts") {
          let verdicts = ReproLog.verdicts(for: entries)
          if verdicts.isEmpty {
            Text("Nothing yet")
          }
          ForEach(verdicts, id: \.self) { Text($0) }
        }
        Section("What the system ran, newest first") {
          ForEach(entries.reversed(), id: \.self) { entry in
            LabeledContent(
              entry.event.rawValue,
              value: entry.date.formatted(date: .omitted, time: .standard))
          }
        }
      }
      .navigationTitle("Counter: \(Counter.value)")
      .toolbar {
        Button("Clear") {
          ReproLog.entries = []
          entries = []
        }
      }
      .refreshable { entries = ReproLog.entries }
    }
    .onChange(of: scenePhase) {
      guard scenePhase == .active else { return }
      entries = ReproLog.entries
      for verdict in ReproLog.verdicts(for: entries) { print(verdict) }
    }
  }
}

#Preview {
  ContentView()
}
