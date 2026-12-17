import SwiftUI

/// Shows what the system asked the app to do after each Siri request, and
/// whether Show Counter Card's snippet was ever requested.
struct ContentView: View {
  @Environment(\.scenePhase) private var scenePhase
  @State private var entries = ReproLog.entries
  @State private var counter = Counter.value
  @State private var now = Date.now
  @State private var printed: Set<String> = []

  var body: some View {
    NavigationStack {
      List {
        Section("Ask Siri on Apple HomeView") {
          Text("“Read the counter aloud in Counter Lab”")
          Text("“Show the counter card in Counter Lab”")
          Text("“Show the counter summary in Counter Lab”")
          Text("“Show the counter details in Counter Lab”")
        }
        Section("Verdicts") {
          let verdicts = ReproLog.verdicts(for: entries, now: now)
          if verdicts.isEmpty {
            Text("Nothing yet")
          }
          ForEach(verdicts, id: \.self) { Text($0) }
        }
        Section("What the system ran, newest first") {
          ForEach(entries.reversed(), id: \.self) { entry in
            VStack(alignment: .leading) {
              Text(entry.event.rawValue)
              Text(entry.caption)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
          }
        }
      }
      .navigationTitle("Counter: \(counter)")
      .toolbar {
        Button("Clear") {
          ReproLog.entries = []
          entries = []
        }
      }
      .refreshable { reload() }
    }
    // Siri runs the intents while the app is in the background, or in another
    // process, so read the log again every second while the app is showing.
    .task(id: scenePhase) {
      guard scenePhase == .active else { return }
      while !Task.isCancelled {
        reload()
        try? await Task.sleep(for: .seconds(1))
      }
    }
  }

  private func reload() {
    now = .now
    counter = Counter.value
    entries = ReproLog.entries
    let verdicts = ReproLog.verdicts(for: entries, now: now)
    for verdict in verdicts where !printed.contains(verdict) { print(verdict) }
    printed = Set(verdicts)
  }
}

extension ReproLog.Entry {
  var caption: String {
    let time = date.formatted(date: .omitted, time: .standard)
    guard let voiceOnly else { return time }
    return "\(time) · isVoiceOnly: \(voiceOnly)"
  }
}

#Preview {
  ContentView()
}
