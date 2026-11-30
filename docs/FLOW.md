# Pausie: flow and logic (as built)

This is the behavior the app implements today. It started from the *Pausie MVP Spec* and the
*MVP Implementation Guide*; every place where it intentionally differs from them is recorded, with
the date and reason, in [DECISIONS.md](DECISIONS.md). When behavior changes, update this file and add
a decision entry in the same commit.

Source of truth in code:

| What | Where | Tested in |
| --- | --- | --- |
| States, events, transitions | `Pausie/Core/SessionMachine.swift` (pure reducer) | `SessionMachineTests` (one test per row) |
| Timers, sleep/lock, saving, break lengths | `Pausie/Core/SessionController.swift` | `SessionControllerTests` |
| Fixed durations and break length choices | `SessionRules` in `Pausie/Core/SessionState.swift` | |
| Menu bar title, menu header and rows | `Pausie/UI/StatusItem/MenuPresentation.swift` | `MenuPresentationTests` |
| Break-over sounds, settings decoding | `Pausie/Data/BreakSound.swift`, `Pausie/System/ChimePlayer.swift` | `SoundTests` |
| Todo editor rules | `Pausie/UI/NoteEditor/TodoEditorModel.swift`, `TodoTextField.swift` | `TodoEditorModelTests`, `WindowTests` |

## Core loop

**Work → time up → break screen: "Take a break" (or "5 more minutes" once) → note ("Skip notes" /
"Save notes") → "How long?" → break → "Let's go!" → see and copy the note → new cycle.**

Nothing asks for anything during work; at 1:00 left a small "1 min left!" bubble shows under the menu
bar icon for a few seconds. The break timer starts only when a length is picked.

## States

| State | When | On screen |
| --- | --- | --- |
| `idle` | App open, no timer | Menu bar icon only |
| `working` | A cycle is running | Countdown in the menu bar; the resume panel if you just came back |
| `extraTime` | "5 more minutes" was picked on the break screen | Countdown of the 5 min; the menu says "5 more minutes" |
| `breakChoice` | Work time is up | Dimmed screen, step 1: "Take a break" / "5 more minutes"; the break timer has not started |
| `breakNote` | "Take a break", the 5 extra min ended, or "Take a break now" | Dimmed screen, step 2: the note; the break timer has not started |
| `breakLength` | The note was saved or skipped | Dimmed screen, step 3: "How long do you need?"; the break timer has not started |
| `onBreak` | Break timer running | Break card with the timer ring; "Let's go!" disabled |
| `breakOver` | Break time is up | "Break's over" card, the break sound for at most 1 min, "Let's go!" enabled |

**Paused** is not a state: "Pause" in the menu freezes the work timer in `working` or `extraTime`, and
the state stays as it is until "Resume" (T14, T15).

## Transitions

Renumbered T1–T15 in D21; T1 and T10–T13 keep their old meaning. Decisions before D21 use the old numbers.
T16 came with D22.

| # | From | Event (trigger) | To | Effects |
| --- | --- | --- | --- | --- |
| T1 | idle | start ("Start focus session", ⌘S) | working | new cycle: settings snapshot, empty draft, work deadline |
| T2 | working | work time up | breakChoice | close the reminder and the resume panel, show the break screen (step 1) |
| T3 | breakChoice | "Take a break" | breakNote | show step 2 |
| T4 | breakChoice | "5 more minutes" | extraTime | hide the break layer; 5 min of work |
| T5 | extraTime | work time up | breakNote | close the reminder, show the break screen at step 2 (no second choice) |
| T6 | working, extraTime | "Take a break now" (menu) | breakNote | close the reminder and the resume panel, show the break screen at step 2 |
| T7 | breakNote | "Save notes" (⌘Return) | breakLength | save the note, show step 3 |
| T8 | breakNote | "Skip notes" | breakLength | show step 3; nothing is saved |
| T9 | breakLength | a length (Return = the usual one) | onBreak | show the break card, start the break timer with that length |
| T10 | onBreak | break time up | breakOver | break-over card, chime |
| T11 | breakOver | "Let's go!" | working | stop chime, hide break layer, show resume panel, new cycle |
| T12 | onBreak | "Skip break…" (menu) → confirm "Skip break" | working | hide break layer, show resume panel, new cycle |
| T13 | working, extraTime | "Stop session" (menu) | idle | stop timers (a pause ends too), close the reminder |
| T14 | working, extraTime | "Pause" (menu) | same state | freeze the work timer |
| T15 | working, extraTime, paused | "Resume" (menu) | same state | new work end time from the time left |
| T16 | working, extraTime | 1:00 of work left, once per work block, not while paused | same state | show the "1 min left!" bubble under the menu bar icon |

Any other (state, event) pair is ignored and logged.

## Rules

1. **The break timer starts only when a length is picked**, after the note was saved or skipped. Time
   spent on the break screen never comes out of the break.
2. **"Let's go!" is disabled until the break ends.** The only early exit from a running break is
   "Skip break…" in the menu, which asks for confirmation ("Keep resting" is the default).
3. **The break-over sound** is the one picked in Settings (default: the macOS "Glass" chime). A chime
   repeats every 10 s; a music clip (55 s) plays once. Both stop after 60 s, or when "Let's go!" is
   pressed. The break-over screen stays until the user comes back.
4. **"5 more minutes" works once per cycle.** It hides the break layer for 5 min of work; when they are
   up the break screen opens at the note step, as if "Take a break" was pressed. "Take a break now"
   from the menu also goes straight to the note step.
5. **The picked length applies to this break only.** The tiles are 5, 10, 15, 20 and 30 min plus the
   usual length from Settings when it isn't one of them (in order). The usual one has a thin outline.
6. **Sleep and screen lock** pause the work timer (the 5 extra minutes too); the break timer keeps
   running, and if it ended while away, "Break's over" opens on wake. The break screen waits while away.
7. **Settings:** durations apply from the next cycle; the break sound and appearance (System / Light /
   Dark) apply at once. Work is 5–180 min (5 min steps), break 1–60 min (1 min steps).
8. **The break layer** dims every display below the menu bar (the menu bar stays usable); the card shows
   on the main display. Esc does nothing on it.
9. **Pausie lives only in the menu bar** (no Dock icon). After quitting, it starts in `idle`; notes are kept.
10. **Pause** (menu) is offered only while working (and during the 5 extra minutes). It freezes the work
    timer, the reminder and time up until "Resume"; sleep and lock don't end it, and the timer runs again
    only when nothing else (sleep, lock) holds it. A pause ends with its work block: taking a break or
    "Stop session" clears it, so the next cycle starts running. A running break can't be paused.
11. **"1 min left!"** shows once per work block (the focus session, and the 5 extra minutes) when 1:00 is
    left. It stays 6 s, longer while the pointer is over it; a click closes it, and so does leaving
    work. It plays no sound and never takes the keyboard. VoiceOver announces it.

## Notes

- **Draft:** one per cycle, written on the break screen's note step. It is reset when a new cycle starts.
- **Saving:** empty todo lines are dropped wherever they are; a note with no text is saved as empty.
- **Skipping:** a skipped cycle saves nothing, so Recent notes is unchanged and no "Welcome back!"
  panel opens after its break.
- **History:** the last 5 notes, newest first, in `~/Library/Application Support/Pausie/notes.json`.
  The sixth removes the oldest. "Recent notes" in the menu lists them with their save time.

## Screens

### Menu bar

| State | Title next to the icon |
| --- | --- |
| idle | none (icon only) |
| working, extraTime | work time left, `mm:ss`; paused: a pause sign before it |
| breakChoice, breakNote, breakLength | "Break" |
| onBreak | break time left, `mm:ss` |
| breakOver | "Ready!" |

SF Pro Text Regular 12, monospaced digits; changed characters slide in at their exact size.

### Menu

The header shows a pose, a title and a subtitle; work states also show a progress bar (for the 5 extra
minutes it fills over those 5 min). Every row has an SF Symbol icon (`Icon.Menu` in `Metrics.swift`). In
work states the first row is **Pause** (⌘P), or **Resume** while paused, in the place where idle shows
"Start focus session".

| State | Header | Rows (between separators) |
| --- | --- | --- |
| idle | Sleepy · "Pausie is resting" | Start focus session · Recent notes, Settings… · Quit Pausie |
| working | Focused · "Focus session", "mm:ss left · break at HH:mm" | Pause, Take a break now · Recent notes, Settings… · Stop session · Quit Pausie |
| extraTime | Focused · "5 more minutes", "mm:ss left · break at HH:mm" | same as working |
| working or extraTime, paused | Sleepy · "Paused", "mm:ss left · resume when ready" | same rows with **Resume** instead of Pause |
| breakChoice | Break time · "Time for a break", "Take a break or work 5 more minutes" | Recent notes, Settings… · Quit Pausie |
| breakNote | Taking notes · "Before your break", "Jot down where you left off" | Recent notes, Settings… · Quit Pausie |
| breakLength | Thinking · "Before your break", "Pick a length to start your break" | Recent notes, Settings… · Quit Pausie |
| onBreak | Break time · "On a break", "mm:ss left · ends at HH:mm" | Skip break… · Recent notes, Settings… · Quit Pausie |
| breakOver | Back to work · "Break's over" | Recent notes, Settings… · Quit Pausie |

### "1 min left!" bubble

A small panel under the menu bar icon (Figma v2.1 · Compact): the Break time pose and "1 min left!" on
`surface/window` with a 1pt `border/subtle` edge and the system window shadow. Its arrow points at the
icon, 3 pt below the menu bar; near a screen edge the bubble moves inward and the arrow stays on the icon.
With the menu bar hidden by a full-screen app it shows at the top right of the screen without an arrow.
It fades in while sliding down 4 pt, and fades out (0.2 s each).

### Break layer

| State | Card |
| --- | --- |
| breakChoice | "{N} minutes done, nice!" · "Take your break now, or finish your thought first." · two figure cards: **Take a break** ("Rest now") and **5 more minutes** ("Once per session"). Hover grows a card about 6% with a spring, a 2pt edge and a shadow |
| breakNote | Taking-notes pose · "Where did you leave off?" · todo editor (focused) · **Skip notes** (quiet, left) and **Save notes** (filled, right, ⌘Return) |
| breakLength | Thinking pose · "How long do you need?" · "Pick a length and your break starts." · length tiles; the usual one has a thin outline, hover fills a tile, Return picks the usual |
| onBreak | Relaxed pose in a ring showing the time left, a speech bubble, timer, "Break ends at HH:mm", disabled "Let's go!" |
| onBreak + "Skip break…" | Confirmation on top: "Skip break" / "Keep resting" (default) |
| breakOver | "Break's over!", sound chip, "Let's go!" (default), "Starts your next N min session" |

The sound chip reads "{sound} · stops after 1 min" and opens Settings (above the break layer) to change
the sound. After a skipped note the bubble says "Nothing to remember this time" and the break-over text
"Ready for a fresh start?" instead of mentioning the note.

Todo editor: each todo is a row; long todos wrap and the row grows. Return adds a todo below (not from
an empty one); Backspace in an empty todo removes it; ↑/↓ move through a todo's wrapped lines, then to
the todo above (caret at its end) or below (caret at its start). Pasted markdown is split into rows.
Clicking the empty part of the editor continues the last todo.

### Note panel ("Welcome back!" / "Recent note")

Opens after T11 / T12 with the cycle's note (not after a skipped note), or when a note is picked from
Recent notes. The header depends on where it was opened:

| Opened by | Pose | Title | Subtitle |
| --- | --- | --- | --- |
| "Let's go!" or "Skip break" (T11, T12) | Happy | "Welcome back!" | "Here is where you left off." |
| A note in Recent notes | Thinking | "Recent note" | "Picked from your last 5 notes." |

Read-only todos; Copy puts the raw markdown on the pasteboard and shows "Copied!" for 1.5 s. It closes
itself after 15 s (paused while the pointer is over it), on "Close", or when the next break screen opens.

### Settings

Work and break steppers (apply on Save, from the next cycle; the break length is the usual one the
"How long?" step outlines); break sound; appearance picker (applies at once).

**Break sound** is a menu with two sections: *Music* (Morning Marimba, Ukulele Bounce, Rise & Shine,
Happy Groove: upbeat tracks written for Pausie and bundled in the app, see [SOUNDS.md](SOUNDS.md)) and *macOS sounds*
(Glass, Hero, Ping, Purr, Submarine, Tink, Bottle, Blow). Picking one saves it at once and plays a
preview (music: at most 15 s, then a 1 s fade). The ▶ / ■ button next to it plays or stops the
preview. A preview stops the break-over sound if it is playing, and stops when Settings closes.
