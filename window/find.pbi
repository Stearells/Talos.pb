; ============================================================================
;  Talos.pb - window discovery and management
; ============================================================================

Procedure.s WindowTitleOf(hWnd)
  Protected length = GetWindowTextLength_(hWnd)
  If length <= 0
    ProcedureReturn ""
  EndIf
  Protected buffer.s = Space(length + 1)
  GetWindowText_(hWnd, @buffer, length + 1)
  ProcedureReturn PeekS(@buffer, -1, #PB_Unicode)
EndProcedure

Procedure.s WindowClassOf(hWnd)
  Protected buffer.s = Space(256)
  Protected length = GetClassName_(hWnd, @buffer, 255)
  If length <= 0
    ProcedureReturn ""
  EndIf
  ProcedureReturn PeekS(@buffer, length, #PB_Unicode)
EndProcedure

Procedure ReleaseRegex()
  If gRegex <> -1
    FreeRegularExpression(gRegex)
    gRegex = -1
    gRegexPattern = ""
  EndIf
EndProcedure

Procedure.i MatchesPattern(value.s, pattern.s)
  If pattern = ""
    ProcedureReturn #True
  EndIf

  Select gTitleMatchMode
    Case #MATCH_EXACT
      If gTitleMatchCase
        ProcedureReturn Bool(value = pattern)
      EndIf
      ProcedureReturn Bool(LCase(value) = LCase(pattern))

    Case #MATCH_STARTS_WITH
      If gTitleMatchCase
        ProcedureReturn Bool(Left(value, Len(pattern)) = pattern)
      EndIf
      ProcedureReturn Bool(LCase(Left(value, Len(pattern))) = LCase(pattern))

    Case #MATCH_REGEX
      If gRegexPattern <> pattern
        ReleaseRegex()
        Protected flags = 0
        If Not gTitleMatchCase
          flags = #PB_RegularExpression_NoCase
        EndIf
        gRegex = CreateRegularExpression(#PB_Any, pattern, flags)
        If gRegex = 0
          gRegex = -1
          SetError(#ERR_INVALID_PARAM)
          ProcedureReturn #False
        EndIf
        gRegexPattern = pattern
      EndIf
      If gRegex = -1
        ProcedureReturn #False
      EndIf
      ProcedureReturn Bool(MatchRegularExpression(gRegex, value) <> 0)

    Default ; #MATCH_CONTAINS
      If gTitleMatchCase
        ProcedureReturn Bool(FindString(value, pattern) > 0)
      EndIf
      ProcedureReturn Bool(FindString(LCase(value), LCase(pattern)) > 0)
  EndSelect
EndProcedure

Procedure.i SetTitleMatchMode(mode, caseSensitive = #False)
  If mode < #MATCH_CONTAINS Or mode > #MATCH_REGEX
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  Protected previous = gTitleMatchMode
  gTitleMatchMode = mode
  gTitleMatchCase = Bool(caseSensitive <> 0)
  ReleaseRegex()
  ClearError()
  ProcedureReturn previous
EndProcedure

Procedure.i GetTitleMatchMode()
  ProcedureReturn gTitleMatchMode
EndProcedure

Procedure.i GetTitleMatchCaseSensitive()
  ProcedureReturn gTitleMatchCase
EndProcedure

Procedure.i WindowHasText(hWnd, pattern.s)
  ; WinExist(title, text) searches every descendant for a matching caption,
  ; like the WinText parameter of AutoHotkey.
  Protected child = FindWindowEx_(hWnd, 0, 0, 0)
  While child
    If MatchesPattern(WindowTitleOf(child), pattern)
      ProcedureReturn #True
    EndIf
    If WindowHasText(child, pattern)
      ProcedureReturn #True
    EndIf
    child = FindWindowEx_(hWnd, child, 0, 0)
  Wend
  ProcedureReturn #False
EndProcedure

Procedure.i WindowEnumCallback(hWnd, lParam)
  If gEnumNeedPid
    Protected pid = 0
    GetWindowThreadProcessId_(hWnd, @pid)
    If pid <> gEnumPid
      ProcedureReturn #True
    EndIf
  EndIf

  If gEnumNeedClass
    If LCase(WindowClassOf(hWnd)) <> LCase(gEnumClass)
      ProcedureReturn #True
    EndIf
  EndIf

  If Not MatchesPattern(WindowTitleOf(hWnd), gEnumPattern)
    ProcedureReturn #True
  EndIf

  If gEnumNeedText
    If Not WindowHasText(hWnd, gEnumText)
      ProcedureReturn #True
    EndIf
  EndIf

  gEnumFound = hWnd
  ProcedureReturn #False
EndProcedure

Procedure.i EnumerateTopWindow(title.s, text.s, needClass, className.s, needPid, pid)
  gEnumFound = 0
  ClearError()
  gEnumPattern = title
  gEnumText = text
  gEnumNeedText = Bool(text <> "")
  gEnumNeedClass = Bool(needClass <> 0)
  gEnumClass = className
  gEnumNeedPid = Bool(needPid <> 0)
  gEnumPid = pid

  EnumWindows_(@WindowEnumCallback(), 0)
  ProcedureReturn gEnumFound
EndProcedure

Procedure.i WinExist(title.s, text.s = "")
  Protected hWnd = EnumerateTopWindow(title, text, #False, "", #False, 0)
  If Not hWnd
    If LastError() = #ERR_INVALID_PARAM
      ProcedureReturn 0
    EndIf
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ClearError()
  ProcedureReturn hWnd
EndProcedure

Procedure.i WinActive(title.s, text.s = "")
  Protected hWnd = GetForegroundWindow_()
  If Not hWnd
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  If Not MatchesPattern(WindowTitleOf(hWnd), title)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If text <> ""
    If Not WindowHasText(hWnd, text)
      ProcedureReturn SetError(#ERR_NO_WINDOW)
    EndIf
  EndIf

  ClearError()
  ProcedureReturn hWnd
EndProcedure

Procedure.i WinFindByClass(className.s, text.s = "")
  Protected hWnd = EnumerateTopWindow("", text, #True, className, #False, 0)
  If Not hWnd
    If LastError() = #ERR_INVALID_PARAM
      ProcedureReturn 0
    EndIf
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ClearError()
  ProcedureReturn hWnd
EndProcedure

Procedure.i WinFindByPID(pid)
  If pid <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  Protected hWnd = EnumerateTopWindow("", "", #False, "", #True, pid)
  If Not hWnd
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ClearError()
  ProcedureReturn hWnd
EndProcedure

Procedure.i WinFindByHwnd(hWnd)
  If hWnd And IsWindow_(hWnd)
    ClearError()
    ProcedureReturn hWnd
  EndIf
  ProcedureReturn SetError(#ERR_NO_WINDOW)
EndProcedure

Procedure.s WinGetTitle(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    SetError(#ERR_NO_WINDOW)
    ProcedureReturn ""
  EndIf
  ClearError()
  ProcedureReturn WindowTitleOf(hWnd)
EndProcedure

Procedure.s WinGetClass(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    SetError(#ERR_NO_WINDOW)
    ProcedureReturn ""
  EndIf
  ClearError()
  ProcedureReturn WindowClassOf(hWnd)
EndProcedure

Procedure.i WinGetPID(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  Protected pid = 0
  GetWindowThreadProcessId_(hWnd, @pid)
  ClearError()
  ProcedureReturn pid
EndProcedure

Procedure.i WinIsVisible(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ClearError()
  ProcedureReturn Bool(IsWindowVisible_(hWnd) <> 0)
EndProcedure

Procedure.i WinIsMinimized(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ClearError()
  ProcedureReturn Bool(IsIconic_(hWnd) <> 0)
EndProcedure

Procedure.i WinIsMaximized(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ClearError()
  ProcedureReturn Bool(IsZoomed_(hWnd) <> 0)
EndProcedure

Procedure.i WinForceForeground(hWnd)
  TalosInit()

  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  If IsIconic_(hWnd)
    ShowWindow_(hWnd, #SW_RESTORE)
  EndIf

  Protected foreground = GetForegroundWindow_()
  Protected foregroundThread = 0
  Protected ownThread = GetCurrentThreadId_()
  Protected attached = #False

  If foreground
    foregroundThread = GetWindowThreadProcessId_(foreground, 0)
  EndIf

  If foregroundThread <> 0 And foregroundThread <> ownThread
    If AttachThreadInput_(ownThread, foregroundThread, #True)
      attached = #True
    EndIf
  EndIf

  BringWindowToTop_(hWnd)
  SetForegroundWindow_(hWnd)
  SetActiveWindow_(hWnd)
  SetFocus_(hWnd)

  If attached
    AttachThreadInput_(ownThread, foregroundThread, #False)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i WinActivate(hWnd)
  ProcedureReturn WinForceForeground(hWnd)
EndProcedure

Procedure.i WinMove(hWnd, x = #PB_Ignore, y = #PB_Ignore, width = #PB_Ignore, height = #PB_Ignore)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  Protected rect.RECT
  If Not GetWindowRect_(hWnd, @rect)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  Protected newX = x
  Protected newY = y
  Protected newWidth = width
  Protected newHeight = height

  If newX = #PB_Ignore
    newX = rect\left
  EndIf
  If newY = #PB_Ignore
    newY = rect\top
  EndIf
  If newWidth = #PB_Ignore
    newWidth = rect\right - rect\left
  EndIf
  If newHeight = #PB_Ignore
    newHeight = rect\bottom - rect\top
  EndIf

  If Not SetWindowPos_(hWnd, 0, newX, newY, newWidth, newHeight, #SWP_NOZORDER | #SWP_NOACTIVATE)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i WinClose(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  If Not PostMessage_(hWnd, #WM_CLOSE, 0, 0)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i WinMinimize(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ShowWindow_(hWnd, #SW_MINIMIZE)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i WinMaximize(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ShowWindow_(hWnd, #SW_MAXIMIZE)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i WinRestore(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  ShowWindow_(hWnd, #SW_RESTORE)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i WinGetPos(hWnd, *rect.TalosRect)
  If Not *rect
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  Protected native.RECT
  If Not GetWindowRect_(hWnd, @native)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  *rect\x = native\left
  *rect\y = native\top
  *rect\width = native\right - native\left
  *rect\height = native\bottom - native\top

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i WinGetClientRect(hWnd, *rect.TalosRect)
  If Not *rect
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  Protected client.RECT
  If Not GetClientRect_(hWnd, @client)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  Protected origin.POINT
  ClientToScreen_(hWnd, @origin)

  *rect\x = origin\x
  *rect\y = origin\y
  *rect\width = client\right - client\left
  *rect\height = client\bottom - client\top

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i WinGetRect(hWnd, *rect.TalosRect)
  ProcedureReturn WinGetPos(hWnd, *rect)
EndProcedure
