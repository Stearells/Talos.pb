; ============================================================================
;  Talos.pb - PureBasic GUI automation framework
;
;  Single include facade:
;
;      XIncludeFile "Talos.pbi"
;
;  Public API lives in the "Talos" module. Either prefix calls with
;  "Talos::" or add "UseModule Talos" once per source file.
;
;  Stearells
; ============================================================================

DeclareModule Talos
  XIncludeFile "core/types.pbi"
  XIncludeFile "core/api.pbi"
  XIncludeFile "util/api.pbi"
  XIncludeFile "vision/api.pbi"
  XIncludeFile "input/api.pbi"
  XIncludeFile "window/api.pbi"
EndDeclareModule

Module Talos
  XIncludeFile "core/state.pbi"
  XIncludeFile "core/prototypes.pbi"
  XIncludeFile "core/init.pbi"
  XIncludeFile "util/timing.pbi"
  XIncludeFile "core/errors.pbi"
  XIncludeFile "core/config.pbi"
  XIncludeFile "core/logger.pbi"
  XIncludeFile "util/screen.pbi"
  XIncludeFile "util/dpi.pbi"
  XIncludeFile "util/clipboard.pbi"
  XIncludeFile "util/process.pbi"
  XIncludeFile "vision/capture.pbi"
  XIncludeFile "vision/pixel.pbi"
  XIncludeFile "vision/image.pbi"
  XIncludeFile "input/mouse.pbi"
  XIncludeFile "input/keyboard.pbi"
  XIncludeFile "input/hooks.pbi"
  XIncludeFile "input/hotkey.pbi"
  XIncludeFile "window/find.pbi"
  XIncludeFile "window/control.pbi"
  XIncludeFile "window/wait.pbi"
EndModule

; ---------------------------------------------------------------------------
;  Convenience macros (short aliases used in the original API sketch)
; ---------------------------------------------------------------------------

; Returns the last error code.
Macro AG_LastError()
  Talos::LastError()
EndMacro

; Returns the last error description.
Macro AG_LastErrorString()
  Talos::LastErrorString()
EndMacro

; Sets the coordinate mode.
Macro AG_SetCoordMode(mode)
  Talos::SetCoordMode(mode)
EndMacro

; Requests cancellation of long-running operations.
Macro AG_RequestAbort()
  Talos::RequestAbort()
EndMacro

; Returns #True when cancellation was requested.
Macro AG_AbortRequested()
  Talos::AbortRequested()
EndMacro

; Clears the cancellation flag.
Macro AG_ResetAbort()
  Talos::ResetAbort()
EndMacro

; Abortable sleep.
Macro AG_Sleep(milliseconds)
  Talos::Sleep(milliseconds)
EndMacro

; Returns the DPI scale of the target window or cursor monitor (1.0 = 100%).
Macro AG_GetDpiScale(hWnd = 0)
  Talos::GetDpiScale(hWnd)
EndMacro

; Converts logical (96 DPI) pixels to physical pixels.
Macro AG_LogicalToPhysical(x, y, outX, outY, hWnd = 0)
  Talos::LogicalToPhysical(x, y, outX, outY, hWnd)
EndMacro

; Converts physical pixels to logical (96 DPI) pixels.
Macro AG_PhysicalToLogical(x, y, outX, outY, hWnd = 0)
  Talos::PhysicalToLogical(x, y, outX, outY, hWnd)
EndMacro

; Checks an expression inside a procedure and returns #False on failure.
; The error code must already be set by the caller.
Macro AG_CHECK(expression)
  If Not (expression)
    ProcedureReturn #False
  EndIf
EndMacro

; IDE Options = PureBasic 6.41 (Windows - x64)
; Folding = ---
; EnableXP
; DPIAware