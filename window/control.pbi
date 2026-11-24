; ============================================================================
;  Talos.pb - background control automation
; ============================================================================

Procedure.i ControlEnumCallback(hWnd, lParam)
  If Not gEnumNeedClass
    ; any class accepted
  Else
    If LCase(WindowClassOf(hWnd)) <> LCase(gEnumClass)
      ProcedureReturn #True
    EndIf
  EndIf

  If gEnumNeedText
    If Not MatchesPattern(WindowTitleOf(hWnd), gEnumText)
      ProcedureReturn #True
    EndIf
  EndIf

  gEnumFound = hWnd
  ProcedureReturn #False
EndProcedure

Procedure.i ControlGetHandle(hWnd, className.s, ctrlText.s = "")
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If className = "" And ctrlText = ""
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  ; Fast path: exact class and exact text.
  If className <> "" And ctrlText <> ""
    Protected direct = FindWindowEx_(hWnd, 0, className, ctrlText)
    If direct
      ClearError()
      ProcedureReturn direct
    EndIf
  EndIf

  gEnumFound = 0
  gEnumClass = className
  gEnumNeedClass = Bool(className <> "")
  gEnumText = ctrlText
  gEnumNeedText = Bool(ctrlText <> "")

  EnumChildWindows_(hWnd, @ControlEnumCallback(), 0)

  If Not gEnumFound
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf
  ClearError()
  ProcedureReturn gEnumFound
EndProcedure

Procedure.i MakeMessagePoint(x, y)
  ProcedureReturn ((y & $FFFF) << 16) | (x & $FFFF)
EndProcedure

Procedure.i ControlClick(hWnd, ctrlHwnd, button = #MOUSE_LEFT, x = -1, y = -1, clicks = 1)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If Not ctrlHwnd Or Not IsWindow_(ctrlHwnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If clicks < 1
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  If x = -1 Or y = -1
    Protected client.RECT
    GetClientRect_(ctrlHwnd, @client)
    x = (client\right - client\left) / 2
    y = (client\bottom - client\top) / 2
  EndIf

  Protected messageDown, messageUp, messageDouble, keyState
  Select button
    Case #MOUSE_LEFT
      messageDown = #WM_LBUTTONDOWN
      messageUp = #WM_LBUTTONUP
      messageDouble = #WM_LBUTTONDBLCLK
      keyState = #MK_LBUTTON
    Case #MOUSE_RIGHT
      messageDown = #WM_RBUTTONDOWN
      messageUp = #WM_RBUTTONUP
      messageDouble = #WM_RBUTTONDBLCLK
      keyState = #MK_RBUTTON
    Case #MOUSE_MIDDLE
      messageDown = #WM_MBUTTONDOWN
      messageUp = #WM_MBUTTONUP
      messageDouble = #WM_MBUTTONDBLCLK
      keyState = #MK_MBUTTON
    Default
      ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndSelect

  Protected position = MakeMessagePoint(x, y)
  Protected index
  For index = 1 To clicks
    If Not PostMessage_(ctrlHwnd, messageDown, keyState, position)
      ProcedureReturn SetError(#ERR_UNKNOWN)
    EndIf
    If clicks > 1
      PostMessage_(ctrlHwnd, messageDouble, keyState, position)
    EndIf
    If Not PostMessage_(ctrlHwnd, messageUp, 0, position)
      ProcedureReturn SetError(#ERR_UNKNOWN)
    EndIf
    If index < clicks
      Delay(10)
    EndIf
  Next

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i ControlSend(hWnd, ctrlHwnd, text.s, charDelay = 0)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If Not ctrlHwnd Or Not IsWindow_(ctrlHwnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If charDelay < 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected index, code
  For index = 1 To Len(text)
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
    code = Asc(Mid(text, index, 1))
    If Not PostMessage_(ctrlHwnd, #WM_CHAR, code, 0)
      ProcedureReturn SetError(#ERR_UNKNOWN)
    EndIf
    If charDelay > 0
      If Not Sleep(charDelay)
        ProcedureReturn SetError(#ERR_ABORTED)
      EndIf
    EndIf
  Next

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.s ControlGetText(hWnd, ctrlHwnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    SetError(#ERR_NO_WINDOW)
    ProcedureReturn ""
  EndIf
  If Not ctrlHwnd Or Not IsWindow_(ctrlHwnd)
    SetError(#ERR_NO_WINDOW)
    ProcedureReturn ""
  EndIf

  Protected length = SendMessage_(ctrlHwnd, #WM_GETTEXTLENGTH, 0, 0)
  If length < 0
    length = 0
  EndIf
  If length > 1048576
    length = 1048576
  EndIf

  Protected buffer.s = Space(length + 1)
  Protected copied = SendMessage_(ctrlHwnd, #WM_GETTEXT, length + 1, @buffer)
  If copied <= 0
    GetWindowText_(ctrlHwnd, @buffer, length + 1)
  EndIf

  ClearError()
  ProcedureReturn PeekS(@buffer, -1, #PB_Unicode)
EndProcedure

Procedure.i ControlSetText(hWnd, ctrlHwnd, text.s)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If Not ctrlHwnd Or Not IsWindow_(ctrlHwnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  If SendMessage_(ctrlHwnd, #WM_SETTEXT, 0, @text) = 0
    ; WM_SETTEXT returns 1 on success for most controls; 0 can also mean
    ; that the control rejected the message. Verify the resulting text.
    Protected current.s = ControlGetText(hWnd, ctrlHwnd)
    If current <> text
      ProcedureReturn SetError(#ERR_UNKNOWN)
    EndIf
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i ControlGetRect(hWnd, ctrlHwnd, *rect.TalosRect)
  If Not *rect
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If Not ctrlHwnd Or Not IsWindow_(ctrlHwnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  Protected native.RECT
  If Not GetWindowRect_(ctrlHwnd, @native)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  *rect\x = native\left
  *rect\y = native\top
  *rect\width = native\right - native\left
  *rect\height = native\bottom - native\top

  ClearError()
  ProcedureReturn #True
EndProcedure
