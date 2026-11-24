; ============================================================================
;  Talos.pb - interruptible wait conditions
; ============================================================================

Procedure.i ResolveTimeout(timeout)
  If timeout < 0
    ProcedureReturn gDefaultTimeout
  EndIf
  ProcedureReturn timeout
EndProcedure

Procedure.i ColorMatches(colorA, colorB, tolerance)
  Protected rA = (colorA >> 16) & $FF
  Protected gA = (colorA >> 8) & $FF
  Protected bA = colorA & $FF
  Protected rB = (colorB >> 16) & $FF
  Protected gB = (colorB >> 8) & $FF
  Protected bB = colorB & $FF
  ProcedureReturn Bool(Abs(rA - rB) <= tolerance And Abs(gA - gB) <= tolerance And Abs(bA - bB) <= tolerance)
EndProcedure

Procedure.i WaitWindow(title.s, timeout = -1, text.s = "")
  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait
  Protected hWnd

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    hWnd = WinExist(title, text)
    If hWnd
      ClearError()
      ProcedureReturn hWnd
    EndIf

    If NowMs() >= deadline
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    If Not Sleep(10)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  ForEver
EndProcedure

Procedure.i WaitWindowClose(title.s, timeout = -1, text.s = "")
  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If WinExist(title, text) = 0
      ClearError()
      ProcedureReturn #True
    EndIf

    If NowMs() >= deadline
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    If Not Sleep(10)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  ForEver
EndProcedure

Procedure.i WaitActive(title.s, timeout = -1)
  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If WinActive(title) <> 0
      ClearError()
      ProcedureReturn #True
    EndIf

    If NowMs() >= deadline
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    If Not Sleep(10)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  ForEver
EndProcedure

Procedure.i WaitPixel(x, y, color, tolerance, timeout = -1)
  If tolerance < 0 Or tolerance > 255
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait
  Protected point.TalosPoint
  Protected current

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If ToScreenPoint(x, y, @point)
      current = GetScreenPixelRGB(point\x, point\y)
      If current >= 0
        If ColorMatches(current, color, tolerance)
          ClearError()
          ProcedureReturn #True
        EndIf
      EndIf
    EndIf

    If NowMs() >= deadline
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    If Not Sleep(10)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  ForEver
EndProcedure

Procedure.i WaitImage(*needle.TalosTemplate, tolerance, timeout = -1, *outX.Integer = 0, *outY.Integer = 0, *outCapture.TalosImage = 0)
  If Not *needle
    ProcedureReturn SetError(#ERR_TEMPLATE)
  EndIf
  If *needle\signature <> #TALOS_TEMPLATE_SIG
    ProcedureReturn SetError(#ERR_TEMPLATE)
  EndIf
  If tolerance < 0 Or tolerance > 255
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  If *outCapture
    PokeI(*outCapture, 0)
  EndIf

  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait
  Protected region.TalosRect
  Protected *screen.TalosImage
  Protected foundX = 0
  Protected foundY = 0
  Protected found

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If ScreenGetRect(@region)
      *screen = CaptureScreen(0, 0, 0, 0)
      If *screen
        found = ImageSearch(*screen, *needle, tolerance, @foundX, @foundY)

        If found
          If *outX.Integer
            *outX\i = foundX + region\x
          EndIf
          If *outY.Integer
            *outY\i = foundY + region\y
          EndIf
          If *outCapture
            PokeI(*outCapture, *screen)
          Else
            FreeCapture(*screen)
          EndIf
          ClearError()
          ProcedureReturn #True
        EndIf

        FreeCapture(*screen)
      EndIf
    EndIf

    If NowMs() >= deadline
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    If Not Sleep(50)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  ForEver
EndProcedure

Procedure.i WaitKey(vKey, timeout = -1)
  If vKey <= 0 Or vKey > 255
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If GetAsyncKeyState_(vKey) & $8000
      ClearError()
      ProcedureReturn #True
    EndIf

    If NowMs() >= deadline
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    If Not Sleep(10)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  ForEver
EndProcedure
