; ============================================================================
;  Talos.pb - global hotkeys
;
;  Two mechanisms share one table:
;
;    #HOTKEY_SOFT  RegisterHotKey: the combination is routed to this process
;                  and never reaches the focused application.
;    #HOTKEY_HARD  WH_KEYBOARD_LL: the combination is swallowed before any
;                  application sees it. Use it when RegisterHotKey reports
;                  that the combination is taken, or to consume the key.
;
;  A dedicated pump thread owns the message-only window and the low level
;  hook, so presses are counted even while the calling thread is busy. The
;  consumer polls with HotkeyPressed() or blocks in HotkeyWait().
;
;  RegisterHotKey() only accepts a window owned by the calling thread, so
;  registrations are executed on the pump thread through a small command
;  handshake.
; ============================================================================

CompilerIf Not Defined(HWND_MESSAGE, #PB_Constant)
  #HWND_MESSAGE = -3
CompilerEndIf

#TALOS_WM_HOTKEY_COMMAND = #WM_APP + 1

#TALOS_HOTKEY_CMD_NONE           = 0
#TALOS_HOTKEY_CMD_REGISTER       = 1
#TALOS_HOTKEY_CMD_UNREGISTER     = 2
#TALOS_HOTKEY_CMD_UNREGISTER_ALL = 3

; Returns the slot for an ID, or 0 when the ID is not registered.
Procedure.i HotkeyFind(id, includeInactive = #False)
  If Not gHotkeyBase Or id <= 0
    ProcedureReturn 0
  EndIf

  Protected index
  Protected *slot.TalosHotkey
  For index = 0 To #HOTKEY_MAX - 1
    *slot = gHotkeyBase + index * SizeOf(TalosHotkey)
    If *slot\id = id And (includeInactive Or *slot\active)
      ProcedureReturn *slot
    EndIf
  Next
  ProcedureReturn 0
EndProcedure

; Finds a free slot and claims it for the given ID.
Procedure.i HotkeyAllocSlot(id)
  Protected index
  Protected *slot.TalosHotkey
  For index = 0 To #HOTKEY_MAX - 1
    *slot = gHotkeyBase + index * SizeOf(TalosHotkey)
    If Not *slot\active And *slot\id = 0
      *slot\id = id
      *slot\mode = -1
      *slot\modifiers = 0
      *slot\vKey = 0
      *slot\pressCount = 0
      *slot\acked = 0
      *slot\swallowUp = 0
      ProcedureReturn *slot
    EndIf
  Next
  ProcedureReturn 0
EndProcedure

; Runs on the pump thread: performs the pending clipboard-style command and
; publishes the result.
Procedure HotkeyRunCommand()
  Select gHotkeyCmd
    Case #TALOS_HOTKEY_CMD_REGISTER
      SetLastError_(0)
      gHotkeyCmdResult = RegisterHotKey_(gHotkeyWindow, gHotkeyCmdId,
                                         gHotkeyCmdMods, gHotkeyCmdVk)
      gHotkeyCmdError = GetLastError_()

    Case #TALOS_HOTKEY_CMD_UNREGISTER
      gHotkeyCmdResult = UnregisterHotKey_(gHotkeyWindow, gHotkeyCmdId)
      gHotkeyCmdError = GetLastError_()

    Case #TALOS_HOTKEY_CMD_UNREGISTER_ALL
      Protected index
      Protected *slot.TalosHotkey
      Protected unregistered = 1
      If gHotkeyBase
        For index = 0 To #HOTKEY_MAX - 1
          *slot = gHotkeyBase + index * SizeOf(TalosHotkey)
          If *slot\active And *slot\mode = #HOTKEY_SOFT
            If Not UnregisterHotKey_(gHotkeyWindow, *slot\id)
              unregistered = 0
            EndIf
          EndIf
        Next
      EndIf
      gHotkeyCmdResult = unregistered
  EndSelect

  gHotkeyCmd = #TALOS_HOTKEY_CMD_NONE
  gHotkeyCmdDone = 1
EndProcedure

; Sends a command to the pump thread and waits until it has been executed.
; Only one command may be in flight, so concurrent callers are serialized; the
; parameters and the result are read and written while the mutex is held.
Procedure.i HotkeyCommand(command, id = 0, modifiers = 0, vKey = 0, *outResult.Integer = 0, *outError.Integer = 0)
  If gHotkeyThreadId = 0
    ProcedureReturn SetError(#ERR_HOOK)
  EndIf

  LockMutex(gHotkeyCmdMutex)

  Select command
    Case #TALOS_HOTKEY_CMD_REGISTER
      gHotkeyCmdId = id
      gHotkeyCmdMods = modifiers
      gHotkeyCmdVk = vKey
    Case #TALOS_HOTKEY_CMD_UNREGISTER
      gHotkeyCmdId = id
  EndSelect

  gHotkeyCmdResult = 0
  gHotkeyCmdError = 0
  gHotkeyCmdDone = 0
  gHotkeyCmd = command

  If Not PostThreadMessage_(gHotkeyThreadId, #TALOS_WM_HOTKEY_COMMAND, 0, 0)
    gHotkeyCmd = #TALOS_HOTKEY_CMD_NONE
    UnlockMutex(gHotkeyCmdMutex)
    ProcedureReturn SetError(#ERR_HOOK)
  EndIf

  Protected deadline.q = NowMs() + 3000
  While gHotkeyCmdDone = 0 And NowMs() < deadline
    If Not Sleep(1)
      UnlockMutex(gHotkeyCmdMutex)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  Wend

  If gHotkeyCmdDone = 0
    UnlockMutex(gHotkeyCmdMutex)
    ProcedureReturn SetError(#ERR_TIMEOUT)
  EndIf

  If *outResult
    *outResult\i = gHotkeyCmdResult
  EndIf
  If *outError
    *outError\i = gHotkeyCmdError
  EndIf

  UnlockMutex(gHotkeyCmdMutex)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i HotkeyWndProc(hWnd, message, wParam, lParam)
  If message = #WM_HOTKEY
    Protected *slot.TalosHotkey = HotkeyFind(wParam)
    If *slot
      ; Only the pump thread writes pressCount, so a plain increment is safe.
      *slot\pressCount + 1
    EndIf
    ProcedureReturn 0
  EndIf
  ProcedureReturn DefWindowProc_(hWnd, message, wParam, lParam)
EndProcedure

; Tracks the modifier state from the hook stream. GetAsyncKeyState() is not
; reliable inside a low level hook, because the hook runs before the key state
; is updated.
Procedure HotkeyTrackModifiers(vKey, down)
  Select vKey
    Case #VK_LSHIFT, #VK_RSHIFT, #VK_SHIFT
      If down
        gHotkeyMods | #HK_SHIFT
      Else
        gHotkeyMods & (~#HK_SHIFT)
      EndIf
    Case #VK_LCONTROL, #VK_RCONTROL, #VK_CONTROL
      If down
        gHotkeyMods | #HK_CTRL
      Else
        gHotkeyMods & (~#HK_CTRL)
      EndIf
    Case #VK_LMENU, #VK_RMENU, #VK_MENU
      If down
        gHotkeyMods | #HK_ALT
      Else
        gHotkeyMods & (~#HK_ALT)
      EndIf
    Case #VK_LWIN, #VK_RWIN
      If down
        gHotkeyMods | #HK_WIN
      Else
        gHotkeyMods & (~#HK_WIN)
      EndIf
  EndSelect
EndProcedure

; Returns #True when the event must be swallowed.
Procedure.i HotkeyHandleKey(vKey, down, up)
  HotkeyTrackModifiers(vKey, down)

  If vKey = #VK_LSHIFT Or vKey = #VK_RSHIFT Or vKey = #VK_SHIFT Or
     vKey = #VK_LCONTROL Or vKey = #VK_RCONTROL Or vKey = #VK_CONTROL Or
     vKey = #VK_LMENU Or vKey = #VK_RMENU Or vKey = #VK_MENU Or
     vKey = #VK_LWIN Or vKey = #VK_RWIN
    ProcedureReturn #False
  EndIf

  If Not gHotkeyBase
    ProcedureReturn #False
  EndIf

  Protected index
  Protected *slot.TalosHotkey
  For index = 0 To #HOTKEY_MAX - 1
    *slot = gHotkeyBase + index * SizeOf(TalosHotkey)
    If *slot\active And *slot\mode = #HOTKEY_HARD And *slot\vKey = vKey
      If down
        If *slot\modifiers = gHotkeyMods
          *slot\pressCount + 1
          *slot\swallowUp = 1
          ProcedureReturn #True
        EndIf
      ElseIf up
        If *slot\swallowUp
          *slot\swallowUp = 0
          ProcedureReturn #True
        EndIf
      EndIf
    EndIf
  Next

  ProcedureReturn #False
EndProcedure

Procedure.i HotkeyKeyboardProc(nCode, wParam, lParam)
  If nCode = #HC_ACTION
    Protected *data.KBDLLHOOKSTRUCT = lParam
    Protected isDown = Bool(wParam = #WM_KEYDOWN Or wParam = #WM_SYSKEYDOWN)
    Protected isUp = Bool(wParam = #WM_KEYUP Or wParam = #WM_SYSKEYUP)
    If isDown Or isUp
      If HotkeyHandleKey(*data\vkCode, isDown, isUp)
        ProcedureReturn 1
      EndIf
    EndIf
  EndIf
  ProcedureReturn CallNextHookEx_(gHotkeyHook, nCode, wParam, lParam)
EndProcedure

Procedure.i HotkeyPumpThread(parameter)
  gHotkeyWindow = CreateWindowEx_(0, "STATIC", "", 0, 0, 0, 0, 0,
                                  #HWND_MESSAGE, 0, GetModuleHandle_(0), 0)
  If Not gHotkeyWindow
    gHotkeyState = -1
    ProcedureReturn 0
  EndIf

  SetWindowLongPtr_(gHotkeyWindow, -4, @HotkeyWndProc())   ; GWLP_WNDPROC
  gHotkeyHook = SetWindowsHookEx_(#WH_KEYBOARD_LL, @HotkeyKeyboardProc(),
                                  GetModuleHandle_(0), 0)
  gHotkeyThreadId = GetCurrentThreadId_()
  gHotkeyState = 1

  Protected message.MSG
  While gHotkeyStop = 0
    While PeekMessage_(@message, 0, 0, 0, #PM_REMOVE)
      If message\message = #TALOS_WM_HOTKEY_COMMAND
        HotkeyRunCommand()
      Else
        TranslateMessage_(@message)
        DispatchMessage_(@message)
      EndIf
    Wend
    Delay(2)
  Wend

  If gHotkeyHook
    UnhookWindowsHookEx_(gHotkeyHook)
    gHotkeyHook = 0
  EndIf
  If gHotkeyWindow
    DestroyWindow_(gHotkeyWindow)
    gHotkeyWindow = 0
  EndIf

  ProcedureReturn 0
EndProcedure

; Starts the pump thread on first use and waits until it is ready.
Procedure.i HotkeyEnsureStarted()
  If gHotkeyState = 1
    ProcedureReturn #True
  EndIf
  If gHotkeyState = -1
    ProcedureReturn SetError(#ERR_HOOK)
  EndIf

  If gHotkeyState = 0
    If gHotkeyBase = 0
      gHotkeyBase = AllocateMemory(#HOTKEY_MAX * SizeOf(TalosHotkey))
      If Not gHotkeyBase
        gHotkeyState = -1
        ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
      EndIf
    EndIf
    If gHotkeyMutex = 0
      gHotkeyMutex = CreateMutex()
      If Not gHotkeyMutex
        gHotkeyState = -1
        ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
      EndIf
    EndIf
    If gHotkeyCmdMutex = 0
      gHotkeyCmdMutex = CreateMutex()
      If Not gHotkeyCmdMutex
        gHotkeyState = -1
        ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
      EndIf
    EndIf

    gHotkeyStop = 0
    gHotkeyCmd = #TALOS_HOTKEY_CMD_NONE
    gHotkeyCmdDone = 1
    gHotkeyState = 2
    gHotkeyThread = CreateThread(@HotkeyPumpThread(), 0)
    If Not gHotkeyThread
      gHotkeyState = -1
      ProcedureReturn SetError(#ERR_HOOK)
    EndIf
  EndIf

  ; Wait until the thread has created its window and installed the hook.
  Protected deadline.q = NowMs() + 3000
  While gHotkeyState = 2 And NowMs() < deadline
    If Not Sleep(2)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  Wend

  If gHotkeyState <> 1
    gHotkeyState = -1
    ProcedureReturn SetError(#ERR_HOOK)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

; Registers a combination. mode is #HOTKEY_SOFT, #HOTKEY_HARD or
; #HOTKEY_AUTO (soft first, hard when the combination is already taken).
; Returns #True, or #False with #ERR_BUSY (ID or combination in use),
; #ERR_INVALID_PARAM or #ERR_HOOK (hard mode unavailable).
Procedure.i HotkeyRegister(id, modifiers, vKey, mode = #HOTKEY_SOFT)
  If id <= 0 Or id > $BFFF
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If vKey <= 0 Or vKey > 255
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  ; A modifier on its own cannot be a combination: it is tracked as state by
  ; the hook and rejected by RegisterHotKey as well.
  If vKey = #VK_SHIFT Or vKey = #VK_CONTROL Or vKey = #VK_MENU Or
     vKey = #VK_LSHIFT Or vKey = #VK_RSHIFT Or
     vKey = #VK_LCONTROL Or vKey = #VK_RCONTROL Or
     vKey = #VK_LMENU Or vKey = #VK_RMENU Or vKey = #VK_LWIN Or vKey = #VK_RWIN
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If modifiers < 0 Or modifiers > (#HK_ALT | #HK_CTRL | #HK_SHIFT | #HK_WIN)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If mode < #HOTKEY_SOFT Or mode > #HOTKEY_AUTO
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not HotkeyEnsureStarted()
    ProcedureReturn #False
  EndIf

  LockMutex(gHotkeyMutex)
  Protected *slot.TalosHotkey = HotkeyFind(id, #True)
  If *slot
    UnlockMutex(gHotkeyMutex)
    ProcedureReturn SetError(#ERR_BUSY)
  EndIf
  *slot = HotkeyAllocSlot(id)
  If Not *slot
    UnlockMutex(gHotkeyMutex)
    ProcedureReturn SetError(#ERR_BUSY)
  EndIf

  ; The same combination under a second ID would compete with itself: a hard
  ; registration swallows the key before RegisterHotKey can see it.
  Protected index
  Protected *other.TalosHotkey
  For index = 0 To #HOTKEY_MAX - 1
    *other = gHotkeyBase + index * SizeOf(TalosHotkey)
    If *other\id <> 0 And *other\id <> id
      If *other\modifiers = modifiers And *other\vKey = vKey
        *slot\id = 0
        UnlockMutex(gHotkeyMutex)
        ProcedureReturn SetError(#ERR_BUSY)
      EndIf
    EndIf
  Next

  *slot\modifiers = modifiers
  *slot\vKey = vKey
  UnlockMutex(gHotkeyMutex)

  Protected registered = #False
  Protected softError = 0
  Protected apiResult = 0

  If mode = #HOTKEY_SOFT Or mode = #HOTKEY_AUTO
    If HotkeyCommand(#TALOS_HOTKEY_CMD_REGISTER, id, modifiers, vKey, @apiResult, @softError) And apiResult
      *slot\mode = #HOTKEY_SOFT
      *slot\active = 1
      registered = #True
    EndIf
  EndIf

  If Not registered And (mode = #HOTKEY_HARD Or mode = #HOTKEY_AUTO)
    If gHotkeyHook
      *slot\mode = #HOTKEY_HARD
      *slot\active = 1
      registered = #True
    EndIf
  EndIf

  If Not registered
    *slot\id = 0
    *slot\active = 0
    *slot\mode = -1
    *slot\modifiers = 0
    *slot\vKey = 0
    If mode <> #HOTKEY_HARD And softError <> 1409   ; ERROR_HOTKEY_ALREADY_REGISTERED
      ProcedureReturn SetError(#ERR_NOT_SUPPORTED)
    EndIf
    ProcedureReturn SetError(#ERR_BUSY)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

; Removes a registration.
Procedure.i HotkeyUnregister(id)
  If Not gHotkeyBase Or gHotkeyState <> 1
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf

  LockMutex(gHotkeyMutex)
  Protected *slot.TalosHotkey = HotkeyFind(id)
  If Not *slot
    UnlockMutex(gHotkeyMutex)
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf
  Protected mode = *slot\mode
  UnlockMutex(gHotkeyMutex)

  ; Ask Windows first. When the command fails the slot stays registered, so a
  ; later call can retry instead of leaving a live combination behind.
  If mode = #HOTKEY_SOFT
    Protected apiResult = 0
    If Not HotkeyCommand(#TALOS_HOTKEY_CMD_UNREGISTER, id, 0, 0, @apiResult)
      ProcedureReturn #False
    EndIf
    If Not apiResult
      ProcedureReturn SetError(#ERR_BUSY)
    EndIf
  EndIf

  LockMutex(gHotkeyMutex)
  ; Release the ID so it can be registered again. A WM_HOTKEY that is still
  ; queued for the old registration is dropped because the slot is empty.
  *slot\active = 0
  *slot\id = 0
  *slot\mode = -1
  *slot\modifiers = 0
  *slot\vKey = 0
  *slot\pressCount = 0
  *slot\acked = 0
  *slot\swallowUp = 0
  UnlockMutex(gHotkeyMutex)

  ClearError()
  ProcedureReturn #True
EndProcedure

; Removes every registration.
Procedure.i HotkeyUnregisterAll()
  If Not gHotkeyBase
    ClearError()
    ProcedureReturn #True
  EndIf

  ; Keep the table intact when the pump thread did not confirm the release,
  ; otherwise Windows would still own the combinations while Talos forgot them.
  If gHotkeyState = 1
    Protected apiResult = 0
    If Not HotkeyCommand(#TALOS_HOTKEY_CMD_UNREGISTER_ALL, 0, 0, 0, @apiResult)
      ProcedureReturn #False
    EndIf
    If Not apiResult
      ProcedureReturn SetError(#ERR_BUSY)
    EndIf
  EndIf

  LockMutex(gHotkeyMutex)
  Protected index
  Protected *slot.TalosHotkey
  For index = 0 To #HOTKEY_MAX - 1
    *slot = gHotkeyBase + index * SizeOf(TalosHotkey)
    *slot\active = 0
    *slot\id = 0
    *slot\mode = -1
    *slot\modifiers = 0
    *slot\vKey = 0
    *slot\pressCount = 0
    *slot\acked = 0
    *slot\swallowUp = 0
  Next
  UnlockMutex(gHotkeyMutex)

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i HotkeyIsRegistered(id)
  ProcedureReturn Bool(HotkeyFind(id) <> 0)
EndProcedure

; Returns the effective mechanism (#HOTKEY_SOFT or #HOTKEY_HARD), or -1.
Procedure.i HotkeyGetMode(id)
  Protected *slot.TalosHotkey = HotkeyFind(id)
  If Not *slot
    SetError(#ERR_NOT_FOUND)
    ProcedureReturn -1
  EndIf
  ProcedureReturn *slot\mode
EndProcedure

; Returns #True when the combination was pressed since the previous call.
; Pending presses collapse into a single #True.
Procedure.i HotkeyPressed(id)
  Protected *slot.TalosHotkey = HotkeyFind(id)
  If Not *slot
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf

  If *slot\pressCount <> *slot\acked
    *slot\acked = *slot\pressCount
    ClearError()
    ProcedureReturn #True
  EndIf

  ClearError()
  ProcedureReturn #False
EndProcedure

; Waits until the combination is pressed.
Procedure.i HotkeyWait(id, timeout = -1)
  If Not HotkeyIsRegistered(id)
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf

  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait
  Protected *slot.TalosHotkey = HotkeyFind(id)

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If *slot\pressCount <> *slot\acked
      *slot\acked = *slot\pressCount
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

; Stops the pump thread, unregisters everything and releases the table.
Procedure HotkeyShutdown()
  If gHotkeyBase And gHotkeyState = 1
    HotkeyUnregisterAll()
  EndIf

  If gHotkeyThread
    gHotkeyStop = 1
    If IsThread(gHotkeyThread)
      WaitThread(gHotkeyThread)
    EndIf
    gHotkeyThread = 0
  EndIf

  gHotkeyState = 0
  gHotkeyMods = 0
  gHotkeyWindow = 0
  gHotkeyThreadId = 0

  If gHotkeyMutex
    FreeMutex(gHotkeyMutex)
    gHotkeyMutex = 0
  EndIf

  If gHotkeyCmdMutex
    FreeMutex(gHotkeyCmdMutex)
    gHotkeyCmdMutex = 0
  EndIf

  If gHotkeyBase
    FreeMemory(gHotkeyBase)
    gHotkeyBase = 0
  EndIf
EndProcedure
