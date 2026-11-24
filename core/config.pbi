; ============================================================================
;  Talos.pb - global configuration and execution control
; ============================================================================

Procedure.i SetCoordMode(mode)
  If mode < #COORD_SCREEN Or mode > #COORD_CLIENT
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  gCoordMode = mode
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetCoordMode()
  ProcedureReturn gCoordMode
EndProcedure

Procedure.i SetTargetWindow(hWnd)
  If hWnd <> 0 And Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  gTargetWindow = hWnd
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetTargetWindow()
  ProcedureReturn gTargetWindow
EndProcedure

Procedure.i SetMouseDelay(ms)
  If ms < 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  gMouseDelay = ms
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetMouseDelay()
  ProcedureReturn gMouseDelay
EndProcedure

Procedure.i SetKeyDelay(ms)
  If ms < 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  gKeyDelay = ms
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetKeyDelay()
  ProcedureReturn gKeyDelay
EndProcedure

Procedure.i SetDefaultTimeout(ms)
  If ms < 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  gDefaultTimeout = ms
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetDefaultTimeout()
  ProcedureReturn gDefaultTimeout
EndProcedure

Procedure.i SetMoveFps(fps)
  If fps < 1 Or fps > 1000
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  gMoveFps = fps
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetMoveFps()
  ProcedureReturn gMoveFps
EndProcedure

Procedure RequestAbort()
  gAbort = #True
EndProcedure

Procedure.i AbortRequested()
  ProcedureReturn gAbort
EndProcedure

Procedure ResetAbort()
  gAbort = #False
EndProcedure

Procedure.i Sleep(ms)
  If ms <= 0
    ProcedureReturn Bool(gAbort = #False)
  EndIf
  ProcedureReturn PreciseSleep(ms)
EndProcedure
