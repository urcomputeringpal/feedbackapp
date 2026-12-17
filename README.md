# FeedbackApp

Small apps that reproduce bugs in Apple's frameworks, and the reports we filed about them with Feedback Assistant. Open source so we can all learn from each other's experience.

[Submitted feedback](./feedbacks)

## How it's organized

`main` is an empty SwiftUI app. Each bug gets a branch off `main` and a draft pull request with the smallest code that shows it, and its report in `feedbacks/<branch>.md`. Once the report is filed, it's renamed to its Feedback number, like `feedbacks/FB21627918.md`, and the pull request is merged.

- `FeedbackApp/Sources`: the app.
- `FeedbackApp/Resources`: its asset catalog.
- `FeedbackApp/Tests`: unit tests, with Swift Testing.
- `FeedbackApp.xcodeproj`: the project, in Xcode's JSON project format (`project.xcproj`). It needs Xcode 27.3 or later.

The folders are synchronized with the project, so a new file in one builds without changing the project. For a new target, capability or Info.plist key, edit `FeedbackApp.xcodeproj/project.xcproj` in Xcode or by hand, then run `xcrun xcprojformatter --update FeedbackApp.xcodeproj`.

## Writing a repro

1. Branch off `main`.
2. Write the smallest code that shows the bug, from scratch.
3. Make it run by itself: a `.task`, a timer or launch arguments change the state, so it reproduces with no taps. Print one line that says what happened, like `BUG: popover still visible after invalidate` or `OK: ...`, so the console alone answers it.
4. When the bug can be measured, add a test that fails while the bug exists. The same test later shows which build fixed it.
5. If there's a workaround, put it behind a launch argument, so the report can show the bug and the workaround side by side.
6. Add `feedbacks/<branch>.md` in the shape of the reports already there: Status, a summary, Environment, Steps to Reproduce, Example Code, Expected Result, Actual Result, Impact, What Would Help and Related Feedbacks.

Build it from the command line with:

```sh
xcodebuild build -project FeedbackApp.xcodeproj -scheme FeedbackApp \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' CODE_SIGNING_ALLOWED=NO -quiet
```

## Merging

`main` stays an empty app, so merging a report doesn't bring its repro along. Before merging:

1. Point the report's Example Code link at the repro's last commit, like `https://github.com/urcomputeringpal/feedbackapp/blob/<sha>/FeedbackApp/Sources/ContentView.swift`, so the link keeps working after the branch is deleted.
2. Add a last commit that puts the app back the way `main` has it: `git checkout origin/main -- FeedbackApp FeedbackApp.xcodeproj`.

The pull request then merges only the report.
