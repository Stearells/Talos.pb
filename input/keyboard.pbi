; ============================================================================
;  Talos.pb - keyboard input
; ============================================================================

Procedure.i SendKeyboardInput(vk, scan, flags)
  Protected event.TalosInput
  event\type = #INPUT_KEYBOARD
  event\ki\wVk = vk
  event\ki\wScan = scan
  event\ki\dwFlags = flags
  ProcedureReturn Bool(SendInput_(1, @event, SizeOf(TalosInput)) = 1)
EndProcedure

Procedure.i IsExtendedKey(vk)
  Select vk
    Case #VK_RMENU, #VK_RCONTROL, #VK_INSERT, #VK_DELETE, #VK_HOME, #VK_END
      ProcedureReturn #True
    Case #VK_PRIOR, #VK_NEXT, #VK_LEFT, #VK_RIGHT, #VK_UP, #VK_DOWN
      ProcedureReturn #True
    Case #VK_NUMLOCK, #VK_DIVIDE, #VK_RWIN, #VK_LWIN, #VK_APPS, #VK_SNAPSHOT
      ProcedureReturn #True
  EndSelect
  ProcedureReturn #False
EndProcedure

Procedure.i SendUnicodeUnit(code)
  If Not SendKeyboardInput(0, code, #KEYEVENTF_UNICODE)
    ProcedureReturn #False
  EndIf
  If Not SendKeyboardInput(0, code, #KEYEVENTF_UNICODE | #KEYEVENTF_KEYUP)
    ProcedureReturn #False
  EndIf
  ProcedureReturn #True
EndProcedure

Procedure.i KeyboardWriteUnicode(text.s, interval = -1)
  If interval < 0
    interval = gKeyDelay
  EndIf

  Protected length = Len(text)
  Protected index, code

  For index = 1 To length
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    code = Asc(Mid(text, index, 1))
    If Not SendUnicodeUnit(code)
      ProcedureReturn SetError(#ERR_UNKNOWN)
    EndIf

    If interval > 0 And index < length
      If Not Sleep(interval)
        ProcedureReturn SetError(#ERR_ABORTED)
      EndIf
    EndIf
  Next

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i KeyboardWrite(text.s, interval = -1)
  ProcedureReturn KeyboardWriteUnicode(text, interval)
EndProcedure

Procedure.i KeyboardDown(vKey)
  If vKey <= 0 Or vKey > 255
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not SendKeyboardInput(vKey, MapVirtualKey_(vKey, #MAPVK_VK_TO_VSC), 0)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i KeyboardUp(vKey)
  If vKey <= 0 Or vKey > 255
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not SendKeyboardInput(vKey, MapVirtualKey_(vKey, #MAPVK_VK_TO_VSC), #KEYEVENTF_KEYUP)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i KeyboardPressDirect(vKey, interval = -1)
  If vKey <= 0 Or vKey > 255
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If interval < 0
    interval = gKeyDelay
  EndIf

  Protected scan = MapVirtualKey_(vKey, #MAPVK_VK_TO_VSC)
  If scan = 0
    ProcedureReturn SetError(#ERR_NOT_SUPPORTED)
  EndIf

  Protected flags = #KEYEVENTF_SCANCODE
  If IsExtendedKey(vKey)
    flags = flags | #KEYEVENTF_EXTENDEDKEY
  EndIf

  If Not SendKeyboardInput(0, scan, flags)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  If interval > 0
    If Not Sleep(interval)
      SendKeyboardInput(0, scan, flags | #KEYEVENTF_KEYUP)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  EndIf

  If Not SendKeyboardInput(0, scan, flags | #KEYEVENTF_KEYUP)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i KeyboardPress(vKey, interval = -1)
  If interval < 0
    interval = gKeyDelay
  EndIf

  If Not KeyboardDown(vKey)
    ProcedureReturn #False
  EndIf

  If interval > 0
    If Not Sleep(interval)
      KeyboardUp(vKey)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  EndIf

  ProcedureReturn KeyboardUp(vKey)
EndProcedure

Procedure.i KeyboardHotKey(vKey1, vKey2, vKey3 = #PB_Ignore, interval = -1)
  If interval < 0
    interval = gKeyDelay
  EndIf

  If Not KeyboardDown(vKey1)
    ProcedureReturn #False
  EndIf
  If Not KeyboardDown(vKey2)
    KeyboardUp(vKey1)
    ProcedureReturn #False
  EndIf
  If vKey3 <> #PB_Ignore
    If Not KeyboardDown(vKey3)
      KeyboardUp(vKey2)
      KeyboardUp(vKey1)
      ProcedureReturn #False
    EndIf
  EndIf

  If interval > 0
    If Not Sleep(interval)
      If vKey3 <> #PB_Ignore : KeyboardUp(vKey3) : EndIf
      KeyboardUp(vKey2)
      KeyboardUp(vKey1)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  EndIf

  If vKey3 <> #PB_Ignore
    KeyboardUp(vKey3)
  EndIf
  KeyboardUp(vKey2)
  KeyboardUp(vKey1)

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i ModifierVirtualKey(modifierBit)
  Select modifierBit
    Case #MODKEY_CTRL  : ProcedureReturn #VK_CONTROL
    Case #MODKEY_SHIFT : ProcedureReturn #VK_SHIFT
    Case #MODKEY_ALT   : ProcedureReturn #VK_MENU
    Case #MODKEY_WIN   : ProcedureReturn #VK_LWIN
  EndSelect
  ProcedureReturn 0
EndProcedure

Procedure.i KeyboardHotKeyUnicode(modifiers, char.s, interval = -1)
  If Len(char) <> 1
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If modifiers < 0 Or modifiers > 15
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If interval < 0
    interval = gKeyDelay
  EndIf

  Protected code = Asc(char)
  Protected scanResult = VkKeyScanEx_(code, GetKeyboardLayout_(0))

  ; Unmappable characters (Cyrillic, CJK, emoji halves) use the Unicode path.
  If scanResult = -1
    Protected Dim fallbackMods.i(3)
    Protected fallbackCount = 0
    Protected bit
    For bit = 0 To 3
      Protected vk = ModifierVirtualKey(1 << bit)
      If vk And (modifiers & (1 << bit))
        If Not KeyboardDown(vk)
          ProcedureReturn #False
        EndIf
        fallbackMods(fallbackCount) = vk
        fallbackCount + 1
      EndIf
    Next

    Protected ok = SendUnicodeUnit(code)
    Protected index
    For index = fallbackCount - 1 To 0 Step -1
      KeyboardUp(fallbackMods(index))
    Next

    If Not ok
      ProcedureReturn SetError(#ERR_UNKNOWN)
    EndIf
    ClearError()
    ProcedureReturn #True
  EndIf

  Protected virtualKey = scanResult & $FF
  Protected shiftState = (scanResult >> 8) & $FF
  Protected effective = modifiers
  If shiftState & 1
    effective = effective | #MODKEY_SHIFT
  EndIf
  If shiftState & 2
    effective = effective | #MODKEY_CTRL
  EndIf
  If shiftState & 4
    effective = effective | #MODKEY_ALT
  EndIf

  Protected Dim pressed.i(3)
  Protected pressedCount = 0
  Protected bitIndex
  For bitIndex = 0 To 3
    Protected modifierVk = ModifierVirtualKey(1 << bitIndex)
    If modifierVk And (effective & (1 << bitIndex))
      If Not KeyboardDown(modifierVk)
        Protected undo
        For undo = pressedCount - 1 To 0 Step -1
          KeyboardUp(pressed(undo))
        Next
        ProcedureReturn #False
      EndIf
      pressed(pressedCount) = modifierVk
      pressedCount + 1
    EndIf
  Next

  Protected pressedOk = KeyboardPress(virtualKey, interval)

  Protected release
  For release = pressedCount - 1 To 0 Step -1
    KeyboardUp(pressed(release))
  Next

  If Not pressedOk
    ProcedureReturn #False
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i KeyboardIsPressed(vKey)
  If vKey <= 0 Or vKey > 255
    ProcedureReturn #False
  EndIf
  ProcedureReturn Bool((GetAsyncKeyState_(vKey) & $8000) <> 0)
EndProcedure
