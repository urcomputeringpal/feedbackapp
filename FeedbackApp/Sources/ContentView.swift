import SwiftUI

/// Walks through what to ask Siri, and where, and checks off each step when
/// the system runs the intent, with whether a snippet was ever requested.
struct ContentView: View {
  @Environment(\.scenePhase) private var scenePhase
  @State private var entries = ReproLog.entries
  @State private var counter = Counter.value
  @State private var now = Date.now
  @State private var printed: Set<String> = []
  @State private var workaround = Workaround.leavesOutSnippetWhenVoiceOnly

  var body: some View {
    NavigationStack {
      List {
        let progress = Plan.progress(entries)
        let current = Plan.steps.first { progress[$0.id] == nil }?.id
        Section {
          Text("Say each phrase on the device it's under, in order. A step checks itself off when the system runs the intent.")
            .font(.callout)
        }
        ForEach(Plan.places) { place in
          Section {
            Text(place.instructions)
              .font(.callout)
              .foregroundStyle(.secondary)
            if place.usesWorkaround {
              Toggle("Leave out the snippet when isVoiceOnly", isOn: $workaround)
            }
            ForEach(place.steps) { step in
              let index = progress[step.id]
              StepRow(
                step: step,
                entry: index.map { entries[$0] },
                verdict: index.flatMap { ReproLog.verdict(at: $0, in: entries, now: now) },
                isCurrent: step.id == current)
            }
          } header: {
            Text(place.id)
          } footer: {
            if let then = place.then { Text(then) }
          }
        }
        if current == nil {
          Section { Text("That's every step.") }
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
        Button("Start Over") {
          ReproLog.entries = []
          Counter.value = 0
          reload()
        }
      }
      .refreshable { reload() }
      .onChange(of: workaround) { Workaround.leavesOutSnippetWhenVoiceOnly = workaround }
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

/// One phrase to say: done, with what happened, next, or later.
private struct StepRow: View {
  let step: Plan.Step
  /// The log entry that completed the step.
  let entry: ReproLog.Entry?
  let verdict: String?
  let isCurrent: Bool

  var body: some View {
    HStack(alignment: .firstTextBaseline) {
      Image(systemName: symbol)
        .foregroundStyle(tint)
      VStack(alignment: .leading, spacing: 2) {
        if isCurrent {
          Text("Say this next")
            .font(.caption.bold())
            .foregroundStyle(.tint)
        }
        Text("\(step.id). “\(step.phrase)”")
          .fontWeight(isCurrent ? .semibold : .regular)
          .foregroundStyle(entry == nil && !isCurrent ? .secondary : .primary)
        if let verdict {
          Text(verdict)
            .font(.caption)
        }
        if let entry {
          Text(entry.caption)
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
    }
  }

  private var symbol: String {
    if isCurrent { return "arrow.right.circle.fill" }
    guard entry != nil else { return "circle" }
    if verdict?.hasPrefix("BUG") == true { return "xmark.circle.fill" }
    if verdict?.hasPrefix("WAIT") == true { return "clock" }
    return "checkmark.circle.fill"
  }

  private var tint: Color {
    if isCurrent { return .accentColor }
    guard entry != nil else { return .secondary }
    if verdict?.hasPrefix("BUG") == true { return .red }
    if verdict?.hasPrefix("WAIT") == true { return .orange }
    return .green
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
