; ============================================================================
;  Talos.pb - DPI awareness and DPI converters
;
;  PureBasic only asks for system DPI awareness, which is not enough for
;  multi-monitor setups with different scaling factors. TalosInit() requests
;  per-monitor v2 awareness before any window is created and silently falls
;  back to system awareness when the call is unavailable or rejected.
;
;  The public API always works in physical pixels (what GetCursorPos and
;  SetCursorPos use inside a DPI-aware process). The converters exist for
;  coordinates copied from tools that report logical pixels.
; ============================================================================

#TALOS_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = -4
#TALOS_PROCESS_PER_MONITOR_DPI_AWARE               = 2
#TALOS_MDT_EFFECTIVE_DPI                           = 0
#TALOS_MONITOR_DEFAULTTONEAREST                    = 2

; Opens the libraries and resolves the entry points that PureBasic does not
; expose. Safe to call repeatedly; survives Shutdown().
Procedure DpiResolve()
  If gLibUser32 = 0
    gLibUser32 = OpenLibrary(#PB_Any, "user32.dll")
  EndIf

  If gLibUser32
    If gPrintWindowFn = 0
      gPrintWindowFn = GetFunction(gLibUser32, "PrintWindow")
    EndIf
    If gDpiSetCtxFn = 0
      gDpiSetCtxFn = GetFunction(gLibUser32, "SetProcessDpiAwarenessContext")
    EndIf
    If gDpiGetWindowFn = 0
      gDpiGetWindowFn = GetFunction(gLibUser32, "GetDpiForWindow")
    EndIf
    If gDpiGetSystemFn = 0
      gDpiGetSystemFn = GetFunction(gLibUser32, "GetDpiForSystem")
    EndIf
    If gDpiGetThreadCtxFn = 0
      gDpiGetThreadCtxFn = GetFunction(gLibUser32, "GetThreadDpiAwarenessContext")
    EndIf
    If gDpiGetAwarenessFn = 0
      gDpiGetAwarenessFn = GetFunction(gLibUser32, "GetAwarenessFromDpiAwarenessContext")
    EndIf
    If gDpiSystemAwareFn = 0
      gDpiSystemAwareFn = GetFunction(gLibUser32, "SetProcessDPIAware")
    EndIf
  EndIf

  If gLibShcore = 0
    gLibShcore = OpenLibrary(#PB_Any, "shcore.dll")
  EndIf
  If gLibShcore
    If gDpiGetMonitorFn = 0
      gDpiGetMonitorFn = GetFunction(gLibShcore, "GetDpiForMonitor")
    EndIf
    If gDpiSetAwarenessFn = 0
      gDpiSetAwarenessFn = GetFunction(gLibShcore, "SetProcessDpiAwareness")
    EndIf
  EndIf
EndProcedure

; Reads the awareness Windows currently assigns to this thread.
Procedure.i DpiAwarenessOf()
  Protected threadContext.TalosProtoDpiThreadContext = gDpiGetThreadCtxFn
  Protected awarenessOf.TalosProtoDpiAwareness = gDpiGetAwarenessFn
  If Not threadContext Or Not awarenessOf
    ProcedureReturn #DPI_AWARENESS_NONE
  EndIf

  Select awarenessOf(threadContext())
    Case 2                       ; DPI_AWARENESS_PER_MONITOR_AWARE
      ProcedureReturn #DPI_AWARENESS_PER_MONITOR
    Case 1                       ; DPI_AWARENESS_SYSTEM_AWARE
      ProcedureReturn #DPI_AWARENESS_SYSTEM
  EndSelect
  ProcedureReturn #DPI_AWARENESS_NONE
EndProcedure

; Requests the best awareness the system supports. Called once from
; TalosInit(); the result is cached in gDpiAwareness.
Procedure InitDpiAwareness()
  If Not gDpiAuto Or gDpiAwareness <> #DPI_AWARENESS_NONE
    ProcedureReturn
  EndIf

  DpiResolve()

  Protected setContext.TalosProtoDpiContext = gDpiSetCtxFn
  If setContext
    If setContext(#TALOS_DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2)
      gDpiAwareness = #DPI_AWARENESS_PER_MONITOR
      ProcedureReturn
    EndIf
  EndIf

  ; The process may already be aware because of a manifest or an earlier
  ; call. Keep that setting instead of downgrading it.
  Protected reported = DpiAwarenessOf()
  If reported <> #DPI_AWARENESS_NONE
    gDpiAwareness = reported
    ProcedureReturn
  EndIf

  ; Windows 8.1 fallback, still per monitor.
  Protected setAwareness.TalosProtoDpiSetAwareness = gDpiSetAwarenessFn
  If setAwareness
    If setAwareness(#TALOS_PROCESS_PER_MONITOR_DPI_AWARE) = 0
      gDpiAwareness = #DPI_AWARENESS_PER_MONITOR
      ProcedureReturn
    EndIf
  EndIf

  ; Last resort: the same system awareness PureBasic would have requested.
  Protected systemAware.TalosProtoVoid = gDpiSystemAwareFn
  If systemAware
    If systemAware()
      gDpiAwareness = #DPI_AWARENESS_SYSTEM
      ProcedureReturn
    EndIf
  EndIf

  gDpiAwareness = DpiAwarenessOf()
EndProcedure

; Enables or disables the automatic awareness request. Call it before the
; first Talos function when the host program manages its own DPI scaling.
Procedure.i SetDpiAuto(enabled)
  gDpiAuto = Bool(enabled)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetDpiAuto()
  ProcedureReturn gDpiAuto
EndProcedure

Procedure.i GetDpiAwareness()
  If gDpiAwareness = #DPI_AWARENESS_NONE
    DpiResolve()
    gDpiAwareness = DpiAwarenessOf()
  EndIf
  ProcedureReturn gDpiAwareness
EndProcedure

; Returns the scale of the monitor that owns hWnd, or of the monitor under
; the cursor when hWnd is 0. 1.0 means 96 DPI (100%).
Procedure.f GetDpiScale(hWnd = 0)
  DpiResolve()

  Protected dpi = 96
  Protected monitor = 0
  Protected getMonitor.TalosProtoDpiMonitor = gDpiGetMonitorFn
  Protected getWindow.TalosProtoDpiWindow = gDpiGetWindowFn

  If hWnd And IsWindow_(hWnd)
    monitor = MonitorFromWindow_(hWnd, #TALOS_MONITOR_DEFAULTTONEAREST)
    If getWindow
      Protected windowDpi = getWindow(hWnd)
      If windowDpi > 0
        dpi = windowDpi
      EndIf
    EndIf
  Else
    Protected cursor.POINT
    If GetCursorPos_(@cursor)
      monitor = MonitorFromPoint_(cursor, #TALOS_MONITOR_DEFAULTTONEAREST)
      If getWindow
        Protected under = WindowFromPoint_(cursor)
        If under
          Protected underDpi = getWindow(under)
          If underDpi > 0
            dpi = underDpi
          EndIf
        EndIf
      EndIf
    EndIf
  EndIf

  If getMonitor And monitor
    Protected dpiX, dpiY
    If getMonitor(monitor, #TALOS_MDT_EFFECTIVE_DPI, @dpiX, @dpiY) = 0 And dpiX > 0
      dpi = dpiX
    EndIf
  EndIf

  If dpi <= 0
    dpi = 96
  EndIf
  ProcedureReturn dpi / 96.0
EndProcedure

Procedure.i ValidateDpiWindow(hWnd)
  If hWnd <> 0 And Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  ProcedureReturn #True
EndProcedure

; Converts logical (96 DPI) pixels to physical pixels for the monitor that
; owns hWnd (or the cursor monitor when hWnd is 0).
Procedure.i LogicalToPhysical(x, y, *outX.Integer, *outY.Integer, hWnd = 0)
  If Not ValidateDpiWindow(hWnd)
    ProcedureReturn #False
  EndIf

  Protected scale.f = GetDpiScale(hWnd)
  If *outX
    *outX\i = Round(x * scale, #PB_Round_Nearest)
  EndIf
  If *outY
    *outY\i = Round(y * scale, #PB_Round_Nearest)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

; Converts physical pixels back to logical (96 DPI) pixels.
Procedure.i PhysicalToLogical(x, y, *outX.Integer, *outY.Integer, hWnd = 0)
  If Not ValidateDpiWindow(hWnd)
    ProcedureReturn #False
  EndIf

  Protected scale.f = GetDpiScale(hWnd)
  If *outX
    *outX\i = Round(x / scale, #PB_Round_Nearest)
  EndIf
  If *outY
    *outY\i = Round(y / scale, #PB_Round_Nearest)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure
