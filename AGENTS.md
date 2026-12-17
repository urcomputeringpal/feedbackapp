# AGENTS.md

Read `README.md` first: it says how a repro and its report are organized, built and merged.

- This repository is public, and so are the reports in it. Write repros and reports in Apple's terms only: no names, code, issue numbers or links from the app where the bug was found.
- One bug per branch and pull request. Keep `main` an empty app.
- The project is in Xcode's JSON format (`FeedbackApp.xcodeproj/project.xcproj`). Its trailing commas stop `jq` and `plutil` from reading it. After editing it, run `xcrun xcprojformatter --update FeedbackApp.xcodeproj`.
- Build with `xcodebuild` as `README.md` shows, and read the console for the repro's `BUG:` or `OK:` line before saying whether it reproduces.
