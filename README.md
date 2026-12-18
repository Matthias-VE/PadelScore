# Padel Score (Forerunner 165 Music)

Connect IQ watch app that keeps the padel score. Spec: `Padel score app for Forerunner 165 Music – agent handoff.md`.

## Match setup

The setup menu opens on **Start**, with the last used preset pre-selected. **Preset** cycles through:

| Preset | Format | Deuce |
| --- | --- | --- |
| 1 set to 9 · GP | One set to 9 games (2 clear), tiebreak at 8-8 | Golden point |
| 3 sets · deuce | Best of 3 sets, tiebreak at 6-6 in every set | Deuce and advantage |
| 2 sets + STB · GP | Best of 3, super tiebreak to 10 instead of a third set | Golden point |
| Custom | Format, Golden point and Deciding set toggles; remembered | your choice |

## Controls during a match

| Input | Action |
| --- | --- |
| UP / tap top half | Point for Them (top row) |
| DOWN / tap bottom half | Point for Us (bottom row) |
| BACK | Undo last point (never exits during a match) |
| START | Pause menu: Resume, End match (then Save / Discard) |

The first UP / DOWN (or tap) of a match picks who serves first instead of scoring; BACK undoes it.

## Score screen and serve tracker

Them on the top row, Us on the bottom row. Each row reads games | current game score, followed by a yellow dot and R / L on the serving side (court side of the next serve). Finished sets are shown above, and GP / TB / STB on the middle line:

- Serve changes every game. Within a game: even point number from the right, odd from the left (deuce right, advantage left).
- Tiebreak and super tiebreak: first point from the right, then the other side serves two (left, right), then two each.
- After a tiebreak, the side that received first in it serves the next set.
- Golden point: only the dot, no R / L (the receiving team chooses).

## Project layout

- `source/MatchScore.mc`: scoring engine with no UI or device calls
- `source/MatchScoreTests.mc`: unit tests
- `source/PadelApp.mc`: app entry and controller (storage, vibration, view flow)
- `source/MatchView.mc`: score screen, dimmed always-on drawing, scoring input
- `source/SetupView.mc`: presets, setup menu and one-time Always On note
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
