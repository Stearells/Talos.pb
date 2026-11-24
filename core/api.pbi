; ============================================================================
;  Talos.pb - core public API
;
;  Errors, coordinate configuration, execution control, timing and logging.
;  Included inside "DeclareModule Talos".
; ============================================================================

; ---------------------------------------------------------------------------
;  Errors
; ---------------------------------------------------------------------------

; Returns the code of the last error (#ERR_OK when none).
Declare.i LastError()

; Returns a human readable description of the last error.
Declare.s LastErrorString()

; Returns a description for an explicit error code.
Declare.s ErrorString(code)

; Clears the last error.
Declare ClearError()

; Sets the last error explicitly and returns #False, which makes it easy to
; use as "ProcedureReturn SetError(#ERR_INVALID_PARAM)". Pass #ERR_OK to
; clear the error.
Declare.i SetError(code)

; Converts an error code to its symbolic name, e.g. "ERR_TIMEOUT".
Declare.s ErrorName(code)

; ---------------------------------------------------------------------------
;  Configuration
; ---------------------------------------------------------------------------

; Sets the global coordinate mode (#COORD_SCREEN, #COORD_WINDOW,
; #COORD_CLIENT). Returns #True on success, #False on an invalid mode.
Declare.i SetCoordMode(mode)

; Returns the active coordinate mode.
Declare.i GetCoordMode()

; Sets the window used by #COORD_WINDOW/#COORD_CLIENT. Pass 0 to follow the
; foreground window (default).
Declare.i SetTargetWindow(hWnd)

; Returns the explicit target window (0 means "foreground window").
Declare.i GetTargetWindow()

; Sets the delay in milliseconds applied between mouse actions.
Declare.i SetMouseDelay(ms)

; Returns the mouse delay.
Declare.i GetMouseDelay()

; Sets the delay in milliseconds applied between keystrokes.
Declare.i SetKeyDelay(ms)

; Returns the key delay.
Declare.i GetKeyDelay()

; Sets the default timeout for Wait* functions, in milliseconds.
Declare.i SetDefaultTimeout(ms)

; Returns the default wait timeout.
Declare.i GetDefaultTimeout()

; Sets the target frame rate used by smooth mouse movement (1..1000 Hz).
Declare.i SetMoveFps(fps)

; Returns the movement frame rate.
Declare.i GetMoveFps()

; ---------------------------------------------------------------------------
;  Execution control
; ---------------------------------------------------------------------------

; Requests cancellation. Every long-running operation checks the flag and
; returns #False with #ERR_ABORTED.
Declare RequestAbort()

; Returns #True when cancellation has been requested.
Declare.i AbortRequested()

; Clears the cancellation flag.
Declare ResetAbort()

; Sleeps for the given number of milliseconds in small abortable slices.
; Returns #True when the full delay elapsed, #False when aborted.
Declare.i Sleep(ms)

; ---------------------------------------------------------------------------
;  Logger
; ---------------------------------------------------------------------------

; Sets the minimum level written (#LOG_DEBUG .. #LOG_OFF).
Declare.i SetLoggerLevel(level)

; Returns the minimum level.
Declare.i GetLoggerLevel()

; Sets the destination bit mask (#LOG_TO_FILE, #LOG_TO_CONSOLE,
; #LOG_TO_DEBUG, #LOG_TO_WINDOW). Returns the new mask.
Declare.i SetLoggerTarget(target)

; Returns the destination mask.
Declare.i GetLoggerTarget()

; Redirects file logging to "path". An empty string disables file output.
; Returns #True when the file could be opened.
Declare.i SetLogFile(path.s)

; Returns the current log file path ("" when disabled).
Declare.s GetLogFile()

; Writes one record at the given level.
Declare LogMessage(level, message.s)

; Writes a debug record.
Declare LogDebug(message.s)

; Writes an informational record.
Declare LogInfo(message.s)

; Writes a warning record.
Declare LogWarn(message.s)

; Writes an error record.
Declare LogError(message.s)

; Initializes timing, the logger mutex and the dynamically loaded WinAPI
; entry points. Optional: the first API call does this automatically.
Declare TalosInit()

; Releases every framework resource: capture pool, hooks, log window, cached
; regular expression and dynamically loaded libraries. Safe to call more than
; once.
Declare Shutdown()
