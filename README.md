# Padel Score (Forerunner 165 Music)

Connect IQ watch app that keeps the padel score. Spec: `Padel score app for Forerunner 165 Music – agent handoff.md`.

## Controls during a match

| Input | Action |
| --- | --- |
| UP / tap top half | Point for Them |
| DOWN / tap bottom half | Point for Us |
| BACK | Undo last point (never exits during a match) |
| START | Pause menu: Resume, End match (then Save / Discard) |

## Project layout

- `source/MatchScore.mc`: scoring engine with no UI or device calls
- `source/MatchScoreTests.mc`: unit tests
- `source/PadelApp.mc`: app entry and controller (storage, vibration, view flow)
- `source/MatchView.mc`: score screen, dimmed always-on drawing, scoring input
- `source/SetupView.mc`: setup screen and one-time Always On note
- `source/OtherViews.mc`: resume prompt, final score, pause and save menus
- `source/Recorder.mc`: activity recording (Padel sport) and FIT score fields

## Build, test, run

The scripts use the SDK selected in the SDK Manager and the developer key at `~/.garmin/developer_key.der` (keep that file: the same key is needed to update the app on the watch).

```sh
./scripts/test.sh    # unit tests in the simulator
./scripts/run.sh     # run the app in the simulator (fr165m)
./scripts/build.sh   # release build -> bin/PadelScore.prg
```

In VS Code: install the Monkey C extension, set "Monkey C: Developer Key Path" to `~/.garmin/developer_key.der`, open this folder, and use Run / "Monkey C: Build for Device".

## Sideload to the watch

1. `./scripts/build.sh`
2. Connect the watch by USB. On a Mac, open it with OpenMTP (Garmin watches use MTP).
3. Copy `bin/PadelScore.prg` into `GARMIN/APPS` on the watch.
4. Disconnect. "Padel Score" appears in the watch's app list.

Before the first match, set the watch to Settings > System > Display > During Activity > Always On (verify the path on the watch).
