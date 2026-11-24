; ============================================================================
;  Talos.pb - window and control public API
;  Included inside "DeclareModule Talos".
; ============================================================================

; ---------------------------------------------------------------------------
;  Title matching configuration
; ---------------------------------------------------------------------------

; Sets how titles are compared (#MATCH_*). Returns the previous mode.
Declare.i SetTitleMatchMode(mode, caseSensitive = #False)

; Returns the active match mode.
Declare.i GetTitleMatchMode()

; Returns #True when title matching is case sensitive.
Declare.i GetTitleMatchCaseSensitive()

; ---------------------------------------------------------------------------
;  Finding windows
; ---------------------------------------------------------------------------

; Finds the first top-level window whose title matches "title" and that has a
; descendant control whose text matches "text" ("" disables the text check).
; Returns 0 when nothing matches; use LastError() to distinguish
; #ERR_NO_WINDOW from bad input.
Declare.i WinExist(title.s, text.s = "")

; Returns the matching window only when it is the foreground window.
Declare.i WinActive(title.s, text.s = "")

; Finds a top-level window by class name and optional descendant text.
Declare.i WinFindByClass(className.s, text.s = "")

; Finds the first top-level window owned by a process.
Declare.i WinFindByPID(pid)

; Returns hWnd when it is a valid window, otherwise 0.
Declare.i WinFindByHwnd(hWnd)

; ---------------------------------------------------------------------------
;  Window properties
; ---------------------------------------------------------------------------

; Returns the window title ("" on failure).
Declare.s WinGetTitle(hWnd)

; Returns the window class name ("" on failure).
Declare.s WinGetClass(hWnd)

; Returns the process id owning the window (0 on failure).
Declare.i WinGetPID(hWnd)

; Returns #True when the window exists and is visible.
Declare.i WinIsVisible(hWnd)

; Returns #True when the window is minimized.
Declare.i WinIsMinimized(hWnd)

; Returns #True when the window is maximized.
Declare.i WinIsMaximized(hWnd)

; ---------------------------------------------------------------------------
;  Window management
; ---------------------------------------------------------------------------

; Activates and focuses a window, restoring it when minimized.
Declare.i WinActivate(hWnd)

; Moves/resizes a window. Pass #PB_Ignore to keep a value unchanged.
Declare.i WinMove(hWnd, x = #PB_Ignore, y = #PB_Ignore, width = #PB_Ignore, height = #PB_Ignore)

; Posts WM_CLOSE to the window.
Declare.i WinClose(hWnd)

; Minimizes the window.
Declare.i WinMinimize(hWnd)

; Maximizes the window.
Declare.i WinMaximize(hWnd)

; Restores the window from a minimized or maximized state.
Declare.i WinRestore(hWnd)

; Window rectangle in screen coordinates.
Declare.i WinGetPos(hWnd, *rect.TalosRect)

; Client rectangle in screen coordinates (width/height are the client size).
Declare.i WinGetClientRect(hWnd, *rect.TalosRect)

; Alias of WinGetPos().
Declare.i WinGetRect(hWnd, *rect.TalosRect)

; Forces a window to the foreground even when another process owns the
; current foreground window. Useful before sending input.
Declare.i WinForceForeground(hWnd)

; ---------------------------------------------------------------------------
;  Controls (background mode)
; ---------------------------------------------------------------------------

; Finds a child control by class name ("" = any) and text ("" = any).
; Returns 0 with #ERR_NOT_FOUND when no control matches.
Declare.i ControlGetHandle(hWnd, className.s, ctrlText.s = "")

; Posts mouse button messages to a control without activating its window.
; x/y are control-relative client coordinates; -1 clicks the center.
Declare.i ControlClick(hWnd, ctrlHwnd, button = #MOUSE_LEFT, x = -1, y = -1, clicks = 1)

; Posts WM_CHAR messages to a control. charDelay adds a pause between
; characters (milliseconds).
Declare.i ControlSend(hWnd, ctrlHwnd, text.s, charDelay = 0)

; Reads control text through WM_GETTEXT (falls back to GetWindowText).
Declare.s ControlGetText(hWnd, ctrlHwnd)

; Writes control text through WM_SETTEXT.
Declare.i ControlSetText(hWnd, ctrlHwnd, text.s)

; Control rectangle in screen coordinates.
Declare.i ControlGetRect(hWnd, ctrlHwnd, *rect.TalosRect)

; ---------------------------------------------------------------------------
;  Wait conditions (interruptible through RequestAbort)
; ---------------------------------------------------------------------------

; Waits for a window matching the pattern. timeout -1 uses the default;
; 0 performs a single check. Returns hWnd or 0 with #ERR_TIMEOUT/#ERR_ABORTED.
Declare.i WaitWindow(title.s, timeout = -1, text.s = "")

; Waits until no matching window exists. Returns #True on success.
Declare.i WaitWindowClose(title.s, timeout = -1, text.s = "")

; Waits for the pattern to become the foreground window.
Declare.i WaitActive(title.s, timeout = -1)

; Waits until the screen pixel at (x, y) matches color within tolerance.
Declare.i WaitPixel(x, y, color, tolerance, timeout = -1)

; Repeatedly captures the screen and searches for a template. On success
; writes the location to *outX.Integer/*outY.Integer (optional, desktop
; coordinates). When *outCapture.TalosImage is provided it receives the
; successful capture instead of it being released, so follow-up searches reuse
; the same frame; the caller then owns it and frees it with FreeCapture().
Declare.i WaitImage(*needle, tolerance, timeout = -1, *outX.Integer = 0, *outY.Integer = 0, *outCapture.TalosImage = 0)

; Waits until a key is down.
Declare.i WaitKey(vKey, timeout = -1)
