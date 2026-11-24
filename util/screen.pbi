; ============================================================================
;  Talos.pb - screen information and coordinate helpers
; ============================================================================

Procedure.i ScreenCount()
  Protected count = ExamineDesktops()
  If count < 1
    count = 1
  EndIf
  ProcedureReturn count
EndProcedure

Procedure.i ScreenLocate(*pos.TalosPoint, screen = 0)
  If screen < 0 Or screen >= ScreenCount()
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  *pos\x = DesktopX(screen)
  *pos\y = DesktopY(screen)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i ScreenSize(*size.TalosSize, screen = 0)
  If screen < 0 Or screen >= ScreenCount()
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  *size\width = DesktopWidth(screen)
  *size\height = DesktopHeight(screen)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i ScreenGetRect(*rect.TalosRect)
  If Not *rect
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  *rect\x = GetSystemMetrics_(#SM_XVIRTUALSCREEN)
  *rect\y = GetSystemMetrics_(#SM_YVIRTUALSCREEN)
  *rect\width = GetSystemMetrics_(#SM_CXVIRTUALSCREEN)
  *rect\height = GetSystemMetrics_(#SM_CYVIRTUALSCREEN)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i ScreenGetWidth()
  ExamineDesktops()
  ProcedureReturn DesktopWidth(0)
EndProcedure

Procedure.i ScreenGetHeight()
  ExamineDesktops()
  ProcedureReturn DesktopHeight(0)
EndProcedure

; ---------------------------------------------------------------------------
;  Internal coordinate helpers
; ---------------------------------------------------------------------------

Procedure.i TargetWindowHandle()
  If gTargetWindow <> 0 And IsWindow_(gTargetWindow)
    ProcedureReturn gTargetWindow
  EndIf
  ProcedureReturn GetForegroundWindow_()
EndProcedure

Procedure.i CoordOrigin(*offsetX.Integer, *offsetY.Integer)
  If gCoordMode = #COORD_SCREEN
    *offsetX\i = 0
    *offsetY\i = 0
    ProcedureReturn #True
  EndIf

  Protected hWnd = TargetWindowHandle()
  If Not hWnd
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  If gCoordMode = #COORD_CLIENT
    Protected pt.POINT
    ClientToScreen_(hWnd, @pt)
    *offsetX\i = pt\x
    *offsetY\i = pt\y
  Else
    Protected rc.RECT
    GetWindowRect_(hWnd, @rc)
    *offsetX\i = rc\left
    *offsetY\i = rc\top
  EndIf

  ProcedureReturn #True
EndProcedure

Procedure.i ToScreenPoint(x, y, *out.TalosPoint)
  Protected offsetX, offsetY
  If Not CoordOrigin(@offsetX, @offsetY)
    ProcedureReturn #False
  EndIf
  *out\x = x + offsetX
  *out\y = y + offsetY
  ProcedureReturn #True
EndProcedure

Procedure.i FromScreenPoint(screenX, screenY, *out.TalosPoint)
  Protected offsetX, offsetY
  If Not CoordOrigin(@offsetX, @offsetY)
    ProcedureReturn #False
  EndIf
  *out\x = screenX - offsetX
  *out\y = screenY - offsetY
  ProcedureReturn #True
EndProcedure

Procedure.i GetScreenPixelRGB(x, y)
  Protected hdc = GetDC_(0)
  If Not hdc
    SetError(#ERR_GDI)
    ProcedureReturn -1
  EndIf

  Protected color = GetPixel_(hdc, x, y)
  ReleaseDC_(0, hdc)

  If color = -1
    ProcedureReturn -1
  EndIf

  Protected r = color & $FF
  Protected g = (color >> 8) & $FF
  Protected b = (color >> 16) & $FF
  ProcedureReturn (r << 16) | (g << 8) | b
EndProcedure
