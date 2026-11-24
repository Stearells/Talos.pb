# Macros

The macro system records keyboard and mouse events through low-level Windows
hooks and replays them through `SendInput`.

## Recording

```purebasic
If Not MacroRecordStart()
  Debug "could not start: " + LastErrorString()   ; #ERR_BUSY or #ERR_HOOK
  End
EndIf

; ... the user works normally ...

If MacroRecordStop("session.bin")
  Debug MacroEventCount()      ; events captured by the recording
EndIf
```

`MacroRecordStart()` installs a `WH_KEYBOARD_LL` and a `WH_MOUSE_LL` hook on a
dedicated thread. Only one recording can run at a time; a second start
returns `#ERR_BUSY`. If a hook cannot be installed, the error is `#ERR_HOOK`.

By default only real user input is recorded. Two switches control the
details:

```purebasic
SetMacroRecordInjected(#True)    ; also record events injected by Talos
SetMacroRecordMouseMove(#True)   ; record mouse movement (larger files)
```

Recording injected events is mostly useful for demos and self-tests. Leave it
off in production so that playback does not re-record itself.

`MacroRecordStop(path)` writes the file and uninstalls the hooks. Calling it
without an active recording returns `#False`.

## Playback

```purebasic
If Not MacroPlay("session.bin")
  Debug "playback failed: " + LastErrorString()
EndIf

; Play at double speed.
MacroPlay("session.bin", 2.0)
```

`speedFactor` greater than `1.0` plays faster, less than `1.0` slower, and
exactly `1.0` reproduces the recorded timing. A value `<= 0` is rejected with
`#ERR_INVALID_PARAM`. Playback is synchronous and abortable: `RequestAbort()`
stops it with `#ERR_ABORTED` at the next event.

Playback does not activate any window. Bring the target into focus before
calling `MacroPlay()`, or record a macro that starts with a click on the
target.

## State queries

```purebasic
If MacroIsRecording()
  Debug "recording, events so far: " + Str(MacroEventCount())
EndIf
```

`MacroEventCount()` reports the number of events in the current or last
recording.

## Binary format

The file starts with a 16-byte header:

| Offset | Size | Field |
| --- | --- | --- |
| 0 | 4 | Magic `$534F4C54` (`"TLOS"`) |
| 4 | 4 | Version (currently `1`) |
| 8 | 4 | Event count |
| 12 | 4 | Reserved, `0` |

Each event is a `TalosMacroEvent`:

| Field | Type | Meaning |
| --- | --- | --- |
| `time` | `.q` | Milliseconds since recording started |
| `type` | `.l` | `#MACRO_EVENT_*` |
| `button` | `.l` | Mouse button, `0` when unused |
| `vk` | `.l` | Virtual key code |
| `scan` | `.l` | Scan code or Unicode code unit |
| `x`, `y` | `.l` | Screen coordinates for mouse events |
| `info` | `.l` | Wheel delta or key flags |
| `reserved` | `.l` | Always `0` |

Event types: `#MACRO_EVENT_KEY_DOWN`, `#MACRO_EVENT_KEY_UP`,
`#MACRO_EVENT_MOUSE_DOWN`, `#MACRO_EVENT_MOUSE_UP`,
`#MACRO_EVENT_MOUSE_MOVE`, `#MACRO_EVENT_MOUSE_WHEEL`.

`MacroPlay()` validates the magic, the version and the file length before
reading any record. A truncated file is rejected with `#ERR_FILE`; an unknown
version with `#ERR_NOT_SUPPORTED`.

## Limitations

- Hooks receive input globally. Events aimed at other applications are
  recorded too.
- Windows blocks low-level hooks from observing elevated processes unless
  Talos runs elevated as well.
- The recorder captures raw input events, not application actions. Replaying
  a macro into a different window size or layout may produce different
  results; record coordinates that are stable for the target.
- `SendInput` playback requires the same integrity level as the target for
  many games and protected applications.
- Only keyboard, mouse buttons, wheel and optional movement are recorded;
  window changes and clipboard operations are not.
