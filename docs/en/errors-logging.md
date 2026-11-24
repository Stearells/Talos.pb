# Errors and logging

## Error model

Every fallible function returns `#False` (or `0` for handles and pointers)
and stores a code in a global slot. No function fails silently.

```purebasic
If Not WinMove(hWnd, 100, 100, 800, 600)
  Debug ErrorName(LastError()) + ": " + LastErrorString()
EndIf
```

| Function | Purpose |
| --- | --- |
| `LastError()` | Current code, `#ERR_OK` when clean |
| `LastErrorString()` | Human-readable text for the current code |
| `ErrorString(code)` | Text for an explicit code |
| `ErrorName(code)` | Symbolic name such as `"ERR_TIMEOUT"` |
| `ClearError()` | Reset the slot to `#ERR_OK` |
| `SetError(code)` | Set the slot and return `#False` |

Successful calls clear the error, so a stale value never survives a
successful operation.

## Error codes

| Constant | Meaning |
| --- | --- |
| `#ERR_OK` | No error |
| `#ERR_UNKNOWN` | Unclassified failure |
| `#ERR_INVALID_PARAM` | Parameter outside its valid range |
| `#ERR_OUT_OF_MEMORY` | Allocation failed |
| `#ERR_GDI` | A GDI call failed |
| `#ERR_CAPTURE` | Screen or window capture failed |
| `#ERR_NO_WINDOW` | Window handle or pattern did not resolve |
| `#ERR_NOT_FOUND` | Pixel, image or control not found |
| `#ERR_TIMEOUT` | A wait condition expired |
| `#ERR_ABORTED` | Operation interrupted by `RequestAbort()` |
| `#ERR_FILE` | Macro or template file could not be read or written |
| `#ERR_TEMPLATE` | Template pointer is invalid or incompatible |
| `#ERR_HOOK` | A low-level hook could not be installed |
| `#ERR_NOT_SUPPORTED` | Operation not available (for example a newer macro version) |
| `#ERR_BUSY` | Resource already in use (recording, clipboard lock, hotkey ID) |
| `#ERR_ACCESS` | The process exists but the security context denies the operation |

`LastError()` is stored per thread: `TlsAlloc`/`TlsSetValue` keep worker
threads from overwriting the caller's code. On a thread where a slot cannot be
allocated (for example after many short-lived threads), the code falls back to
a shared slot.

## Writing your own functions

Mirror the framework style so callers get consistent behaviour:

```purebasic
Procedure.i SaveReport(path.s, text.s)
  If path = ""
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected file = CreateFile(#PB_Any, path)
  If Not file
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  WriteString(file, text)
  CloseFile(file)
  ClearError()
  ProcedureReturn #True
EndProcedure
```

Inside procedures, `AG_CHECK()` makes nested failure propagation short:

```purebasic
Procedure.i PrepareWindow(hWnd)
  AG_CHECK(WinActivate(hWnd))       ; returns #False, error already set
  AG_CHECK(WinMove(hWnd, 100, 100))
  ProcedureReturn #True
EndProcedure
```

## Logging

```purebasic
SetLoggerLevel(#LOG_DEBUG)                     ; DEBUG..ERROR, or #LOG_OFF
SetLoggerTarget(#LOG_TO_FILE | #LOG_TO_CONSOLE)
SetLogFile(GetTemporaryDirectory() + "app.log")

LogDebug("raw values")
LogInfo("started")
LogWarn("retrying")
LogError("giving up")
```

Levels: `#LOG_DEBUG`, `#LOG_INFO`, `#LOG_WARN`, `#LOG_ERROR`, `#LOG_OFF`.
The level is a minimum: with `#LOG_WARN`, debug and info records are dropped.
`#LOG_OFF` disables all output.

Targets are bits and can be combined:

| Target | Output |
| --- | --- |
| `#LOG_TO_FILE` | Appends UTF-8 lines to the file set by `SetLogFile()` |
| `#LOG_TO_CONSOLE` | Writes to the attached console, when one exists |
| `#LOG_TO_DEBUG` | Sends the line to the PureBasic debugger |
| `#LOG_TO_WINDOW` | Creates a read-only log window on first use |

```purebasic
SetLogFile("")                     ; disable file output
SetLoggerTarget(0)                 ; disable every target
SetLoggerLevel(#LOG_OFF)           ; keep the code but write nothing
```

`SetLogFile(path)` verifies that the file can be created. Passing a directory
fails with `#ERR_FILE`. An empty path removes the file target bit.

The log window is created lazily and stays open until `Shutdown()`. It is
useful for GUI tools that have no console; messages are appended and the
buffer is trimmed when it grows too large.

`LogMessage(level, text)` is the general entry point behind the four
convenience wrappers:

```purebasic
LogMessage(#LOG_INFO, "custom message")
```

All targets share a mutex, so logging is safe from worker threads that use
the rest of the framework. Shut the framework down with `Shutdown()` before
the process exits if you want the log window closed cleanly.
