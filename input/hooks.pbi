; ============================================================================
;  Talos.pb - low level hooks and macro recording
; ============================================================================

Procedure MacroAppend(eventType, button, vk, scan, x, y, info)
  If Not gMacroRecording Or Not gMacroBuffer
    ProcedureReturn
  EndIf

  If gMacroMutex
    LockMutex(gMacroMutex)
  EndIf

  If gMacroCount < gMacroCapacity
    Protected *event.TalosMacroEvent = gMacroBuffer + gMacroCount * SizeOf(TalosMacroEvent)
    *event\time = NowMs() - gMacroStart
    *event\type = eventType
    *event\button = button
    *event\vk = vk
    *event\scan = scan
    *event\x = x
    *event\y = y
    *event\info = info
    *event\reserved = 0
    gMacroCount + 1
  EndIf

  If gMacroMutex
    UnlockMutex(gMacroMutex)
  EndIf
EndProcedure

Procedure.i MacroButtonFromMessage(message)
  Select message
    Case #WM_LBUTTONDOWN, #WM_LBUTTONUP, #WM_LBUTTONDBLCLK : ProcedureReturn #MOUSE_LEFT
    Case #WM_RBUTTONDOWN, #WM_RBUTTONUP, #WM_RBUTTONDBLCLK : ProcedureReturn #MOUSE_RIGHT
    Case #WM_MBUTTONDOWN, #WM_MBUTTONUP, #WM_MBUTTONDBLCLK : ProcedureReturn #MOUSE_MIDDLE
  EndSelect
  ProcedureReturn -1
EndProcedure

Procedure.i MacroKeyboardProc(nCode, wParam, lParam)
  If nCode = #HC_ACTION
    Protected *hookData.KBDLLHOOKSTRUCT = lParam
    Protected injected = Bool((*hookData\flags & #LLKHF_INJECTED) <> 0)

    If gMacroInjected Or Not injected
      Select wParam
        Case #WM_KEYDOWN, #WM_SYSKEYDOWN
          MacroAppend(#MACRO_EVENT_KEY_DOWN, 0, *hookData\vkCode, *hookData\scanCode, 0, 0, *hookData\flags)
        Case #WM_KEYUP, #WM_SYSKEYUP
          MacroAppend(#MACRO_EVENT_KEY_UP, 0, *hookData\vkCode, *hookData\scanCode, 0, 0, *hookData\flags)
      EndSelect
    EndIf
  EndIf

  ProcedureReturn CallNextHookEx_(gMacroKbHook, nCode, wParam, lParam)
EndProcedure

Procedure.i MacroMouseProc(nCode, wParam, lParam)
  If nCode = #HC_ACTION
    Protected *hookData.TalosMouseHookData = lParam
    Protected injected = Bool((*hookData\flags & #TALOS_LLMHF_INJECTED) <> 0)

    If gMacroInjected Or Not injected
      Protected button = MacroButtonFromMessage(wParam)

      If button >= 0
        Select wParam
          Case #WM_LBUTTONDOWN, #WM_RBUTTONDOWN, #WM_MBUTTONDOWN
            MacroAppend(#MACRO_EVENT_MOUSE_DOWN, button, 0, 0, *hookData\pt\x, *hookData\pt\y, 0)
          Case #WM_LBUTTONUP, #WM_RBUTTONUP, #WM_MBUTTONUP
            MacroAppend(#MACRO_EVENT_MOUSE_UP, button, 0, 0, *hookData\pt\x, *hookData\pt\y, 0)
        EndSelect
      ElseIf wParam = #WM_MOUSEWHEEL Or wParam = #WM_MOUSEHWHEEL
        Protected delta = *hookData\mouseData >> 16
        If delta > 32767
          delta - 65536
        EndIf
        MacroAppend(#MACRO_EVENT_MOUSE_WHEEL, 0, 0, 0, *hookData\pt\x, *hookData\pt\y, delta)
      ElseIf wParam = #WM_MOUSEMOVE And gMacroRecordMoves
        MacroAppend(#MACRO_EVENT_MOUSE_MOVE, 0, 0, 0, *hookData\pt\x, *hookData\pt\y, 0)
      EndIf
    EndIf
  EndIf

  ProcedureReturn CallNextHookEx_(gMacroMouseHook, nCode, wParam, lParam)
EndProcedure

Procedure.i MacroRecordThread(parameter)
  gMacroKbHook = SetWindowsHookEx_(#WH_KEYBOARD_LL, @MacroKeyboardProc(), GetModuleHandle_(0), 0)
  gMacroMouseHook = SetWindowsHookEx_(#WH_MOUSE_LL, @MacroMouseProc(), GetModuleHandle_(0), 0)

  If Not gMacroKbHook Or Not gMacroMouseHook
    If gMacroKbHook
      UnhookWindowsHookEx_(gMacroKbHook)
      gMacroKbHook = 0
    EndIf
    If gMacroMouseHook
      UnhookWindowsHookEx_(gMacroMouseHook)
      gMacroMouseHook = 0
    EndIf
    gMacroHookFailed = #True
    ProcedureReturn 0
  EndIf

  gMacroHookReady = #True

  Protected message.MSG
  While gMacroStop = 0
    While PeekMessage_(@message, 0, 0, 0, #PM_REMOVE)
      TranslateMessage_(@message)
      DispatchMessage_(@message)
    Wend
    Delay(2)
  Wend

  UnhookWindowsHookEx_(gMacroKbHook)
  UnhookWindowsHookEx_(gMacroMouseHook)
  gMacroKbHook = 0
  gMacroMouseHook = 0

  ProcedureReturn 0
EndProcedure

Procedure.i MacroRecordStart()
  If gMacroRecording
    ProcedureReturn SetError(#ERR_BUSY)
  EndIf

  TalosInit()

  If gMacroBuffer = 0
    gMacroBuffer = AllocateMemory(gMacroCapacity * SizeOf(TalosMacroEvent))
    If Not gMacroBuffer
      ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
    EndIf
  EndIf

  If gMacroMutex = 0
    gMacroMutex = CreateMutex()
    If Not gMacroMutex
      ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
    EndIf
  EndIf

  gMacroCount = 0
  gMacroStop = #False
  gMacroHookReady = #False
  gMacroHookFailed = #False
  gMacroStart = NowMs()
  gMacroRecording = #True

  gMacroThread = CreateThread(@MacroRecordThread(), 0)
  If Not gMacroThread
    gMacroRecording = #False
    ProcedureReturn SetError(#ERR_HOOK)
  EndIf

  Protected deadline.q = NowMs() + 3000
  While Not gMacroHookReady And Not gMacroHookFailed And NowMs() < deadline
    Delay(5)
  Wend

  If gMacroHookFailed Or Not gMacroHookReady
    gMacroStop = #True
    If IsThread(gMacroThread)
      WaitThread(gMacroThread)
    EndIf
    gMacroThread = 0
    gMacroRecording = #False
    ProcedureReturn SetError(#ERR_HOOK)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MacroWriteFile(file.s)
  If file = ""
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  Protected handle = CreateFile(#PB_Any, file)
  If Not handle
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  WriteLong(handle, #MACRO_MAGIC)
  WriteLong(handle, #MACRO_FILE_VERSION)
  WriteLong(handle, gMacroCount)
  WriteLong(handle, 0)

  If gMacroCount > 0
    WriteData(handle, gMacroBuffer, gMacroCount * SizeOf(TalosMacroEvent))
  EndIf

  CloseFile(handle)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MacroRecordStop(file.s)
  If Not gMacroRecording
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  gMacroStop = #True
  If gMacroThread
    If IsThread(gMacroThread)
      WaitThread(gMacroThread)
    EndIf
    gMacroThread = 0
  EndIf
  gMacroRecording = #False

  ProcedureReturn MacroWriteFile(file)
EndProcedure

Procedure.i MacroIsRecording()
  ProcedureReturn gMacroRecording
EndProcedure

Procedure.i MacroEventCount()
  ProcedureReturn gMacroCount
EndProcedure

Procedure.i SetMacroRecordInjected(enabled)
  gMacroInjected = Bool(enabled <> 0)
  ProcedureReturn gMacroInjected
EndProcedure

Procedure.i SetMacroRecordMouseMove(enabled)
  gMacroRecordMoves = Bool(enabled <> 0)
  ProcedureReturn gMacroRecordMoves
EndProcedure

Procedure.i MacroInjectEvent(*event.TalosMacroEvent)
  Select *event\type
    Case #MACRO_EVENT_KEY_DOWN, #MACRO_EVENT_KEY_UP
      Protected isUp = Bool(*event\type = #MACRO_EVENT_KEY_UP)
      Protected flags = 0

      If *event\vk = #VK_PACKET
        flags = #KEYEVENTF_UNICODE
        If isUp
          flags = flags | #KEYEVENTF_KEYUP
        EndIf
        ProcedureReturn SendKeyboardInput(0, *event\scan, flags)
      EndIf

      If *event\scan <> 0
        flags = #KEYEVENTF_SCANCODE
        If *event\info & 1
          flags = flags | #KEYEVENTF_EXTENDEDKEY
        EndIf
        If isUp
          flags = flags | #KEYEVENTF_KEYUP
        EndIf
        ProcedureReturn SendKeyboardInput(0, *event\scan, flags)
      EndIf

      If isUp
        flags = #KEYEVENTF_KEYUP
      EndIf
      ProcedureReturn SendKeyboardInput(*event\vk, 0, flags)

    Case #MACRO_EVENT_MOUSE_DOWN, #MACRO_EVENT_MOUSE_UP
      SetCursorPos_(*event\x, *event\y)
      Protected isUpMouse = Bool(*event\type = #MACRO_EVENT_MOUSE_UP)
      Protected buttonFlags
      If isUpMouse
        buttonFlags = MouseUpFlag(*event\button)
      Else
        buttonFlags = MouseDownFlag(*event\button)
      EndIf
      If buttonFlags = -1
        ProcedureReturn #False
      EndIf
      ProcedureReturn SendMouseInput(buttonFlags, MouseButtonData(*event\button))

    Case #MACRO_EVENT_MOUSE_MOVE
      ProcedureReturn Bool(SetCursorPos_(*event\x, *event\y))

    Case #MACRO_EVENT_MOUSE_WHEEL
      ProcedureReturn SendMouseInput(#MOUSEEVENTF_WHEEL, *event\info)
  EndSelect

  ProcedureReturn #False
EndProcedure

Procedure.i MacroPlay(file.s, speedFactor.f = 1.0)
  If speedFactor <= 0.0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If file = "" Or FileSize(file) < 0
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  Protected handle = ReadFile(#PB_Any, file)
  If Not handle
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  If Lof(handle) < 16
    CloseFile(handle)
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  Protected magic = ReadLong(handle)
  Protected version = ReadLong(handle)
  Protected count = ReadLong(handle)
  ReadLong(handle) ; reserved

  If magic <> #MACRO_MAGIC Or version <> #MACRO_FILE_VERSION Or count < 0
    CloseFile(handle)
    ProcedureReturn SetError(#ERR_NOT_SUPPORTED)
  EndIf

  Protected bytes = count * SizeOf(TalosMacroEvent)
  If Lof(handle) - Loc(handle) < bytes
    CloseFile(handle)
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  Protected *buffer = 0
  If count > 0
    *buffer = AllocateMemory(bytes)
    If Not *buffer
      CloseFile(handle)
      ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
    EndIf
    ReadData(handle, *buffer, bytes)
  EndIf
  CloseFile(handle)

  Protected start.q = NowMs()
  Protected index
  Protected *event.TalosMacroEvent
  Protected target.q
  Protected remaining.q

  For index = 0 To count - 1
    *event = *buffer + index * SizeOf(TalosMacroEvent)

    target = start + Int(*event\time / speedFactor)
    remaining = target - NowMs()
    If remaining > 0
      If Not PreciseSleep(remaining)
        FreeMemory(*buffer)
        ProcedureReturn SetError(#ERR_ABORTED)
      EndIf
    EndIf

    If gAbort
      FreeMemory(*buffer)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If Not MacroInjectEvent(*event)
      FreeMemory(*buffer)
      ProcedureReturn SetError(#ERR_UNKNOWN)
    EndIf
  Next

  If *buffer
    FreeMemory(*buffer)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure MacroShutdown()
  If gMacroRecording
    gMacroStop = #True
    If gMacroThread
      If IsThread(gMacroThread)
        WaitThread(gMacroThread)
      EndIf
      gMacroThread = 0
    EndIf
    gMacroRecording = #False
  EndIf

  If gMacroBuffer
    FreeMemory(gMacroBuffer)
    gMacroBuffer = 0
  EndIf

  If gMacroMutex
    FreeMutex(gMacroMutex)
    gMacroMutex = 0
  EndIf
EndProcedure
