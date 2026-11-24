; ============================================================================
;  Talos.pb - input test suite
; ============================================================================

Test(MouseMovement)
  Assert(TestWindowCreate(), "test window must exist")
  Assert(SetTargetWindow(gTestHwnd))
  Assert(WinForceForeground(gTestHwnd))
  TestCursorSave()

  Define point.TalosPoint
  Assert(MousePos(@point))
  Assert(MouseJump(220, 200))
  Assert(MousePos(@point))
  AssertEqual(point\x, 220)
  AssertEqual(point\y, 200)
  Assert(MouseIn(220, 200))
  Assert(Not MouseIn(1, 1), "cursor is not at the wrong point")

  Assert(MouseMove(280, 240, 2))
  Assert(MousePos(@point))
  AssertEqual(point\x, 280)
  AssertEqual(point\y, 240)

  Assert(MouseMoveBezier(230, 270, 12, 1))
  Assert(MousePos(@point))
  AssertEqual(point\x, 230)
  AssertEqual(point\y, 270)

  Assert(MouseMoveRelative(6, 4))
  Assert(MousePos(@point))

  Assert(MouseJump(240, 240))
EndTest(MouseMovement)

Test(MouseButtonsAndDrag)
  Assert(SetTargetWindow(gTestHwnd))
  Assert(WinForceForeground(gTestHwnd))
  TestCursorSave()
  Assert(MouseJump(250, 250))

  Assert(MouseDown(#MOUSE_LEFT))
  Assert(MouseUp(#MOUSE_LEFT))
  Assert(MouseClick(#MOUSE_LEFT, 5))
  Assert(MouseClick(#MOUSE_RIGHT, 0))
  Assert(MouseClick(#MOUSE_MIDDLE, 0))

  Assert(MouseClickAt(260, 260, #MOUSE_LEFT, #CLICK_JUMP))
  Assert(MouseClickAt(270, 270, #MOUSE_LEFT, #CLICK_MOVE))
  Assert(MouseClickRandom(260, 260, 8, #MOUSE_LEFT))
  Assert(MouseDoubleClick(#MOUSE_LEFT))

  Assert(Not MouseClick(99), "invalid button rejected")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not MouseDown(99))
  Assert(Not MouseUp(99))
  Assert(Not MouseClickRandom(0, 0, -1))

  Assert(MouseScroll(120))
  Assert(MouseScroll(-120))
  Assert(MouseScroll(0))
  Assert(MouseScroll(120, #True))

  Assert(MouseJump(250, 250))
  Assert(MouseJumpDrag(300, 290, 4))
  Assert(MouseJump(250, 250))
  Assert(MouseMoveDrag(310, 300, 4))
EndTest(MouseButtonsAndDrag)

Test(MouseCoordinateModes)
  Assert(TestWindowCreate())
  Assert(SetTargetWindow(gTestHwnd))
  Assert(WinForceForeground(gTestHwnd))
  TestCursorSave()

  Define point.TalosPoint
  Assert(SetCoordMode(#COORD_WINDOW))
  Assert(MouseJump(12, 14))
  Assert(MousePos(@point))
  AssertEqual(point\x, 12)
  AssertEqual(point\y, 14)
  Assert(MouseIn(12, 14))

  Assert(SetCoordMode(#COORD_CLIENT))
  Assert(MouseJump(16, 18))
  Assert(MousePos(@point))
  AssertEqual(point\x, 16)
  AssertEqual(point\y, 18)

  ; Without an explicit target the foreground window is used.
  Assert(SetTargetWindow(0))
  Assert(MouseJump(20, 22))
  Assert(MousePos(@point))
  AssertEqual(point\x, 20)
  AssertEqual(point\y, 22)

  Assert(SetCoordMode(#COORD_SCREEN))
  Assert(MouseJump(200, 200))
  Assert(MousePos(@point))
  AssertEqual(point\x, 200)
EndTest(MouseCoordinateModes)

Test(KeyboardText)
  Assert(TestWindowCreate())
  TestFocusEdit()
  TestClearEdit()

  Assert(KeyboardWrite("Hello123"))
  TestWindowPump(250)
  AssertStrEqual(ControlGetText(gTestHwnd, gTestEditHwnd), "Hello123")

  TestClearEdit()
  Define cyrillic.s = Chr($041F) + Chr($0440) + Chr($0438) + Chr($0432) + Chr($0435) + Chr($0442)
  Assert(KeyboardWriteUnicode(cyrillic, 1))
  TestWindowPump(250)
  AssertStrEqual(ControlGetText(gTestHwnd, gTestEditHwnd), cyrillic)

  TestClearEdit()
  Assert(KeyboardWrite("line1" + Chr(13) + "line2"))
  TestWindowPump(250)
  AssertBigger(Len(ControlGetText(gTestHwnd, gTestEditHwnd)), 0)

  Assert(KeyboardWrite(""), "empty text is a successful no-op")
EndTest(KeyboardText)

Test(KeyboardKeys)
  Assert(TestWindowCreate())
  TestFocusEdit()
  TestClearEdit()

  Assert(KeyboardPress(#VK_A, 1))
  TestWindowPump(120)
  AssertBigger(Len(ControlGetText(gTestHwnd, gTestEditHwnd)), 0, "a virtual key reached the edit")

  TestClearEdit()
  Assert(KeyboardPressDirect(#VK_B, 1))
  TestWindowPump(120)
  AssertBigger(Len(ControlGetText(gTestHwnd, gTestEditHwnd)), 0, "a scan code reached the edit")

  Assert(KeyboardDown(#VK_C))
  Assert(KeyboardIsPressed(#VK_C), "injected key is reported as down")
  Assert(KeyboardUp(#VK_C))
  Assert(Not KeyboardIsPressed(0))

  Assert(KeyboardHotKey(#VK_CONTROL, #VK_A))
  Assert(KeyboardHotKey(#VK_CONTROL, #VK_SHIFT, #VK_END))
  Assert(KeyboardHotKeyUnicode(#MODKEY_CTRL, "a", 1))
  Assert(KeyboardHotKeyUnicode(#MODKEY_CTRL | #MODKEY_SHIFT, "A", 1))
  Assert(KeyboardHotKeyUnicode(0, "x", 0))

  Assert(Not KeyboardPress(0))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not KeyboardDown(0))
  Assert(Not KeyboardUp(300))
  Assert(Not KeyboardPressDirect(0))
  Assert(Not KeyboardHotKeyUnicode(0, "xy"))
  Assert(Not KeyboardHotKeyUnicode(99, "a"))
  Assert(Not KeyboardHotKeyUnicode(0, ""))
EndTest(KeyboardKeys)

Test(MacroRecording)
  Assert(TestWindowCreate())
  AssertEqual(SetMacroRecordInjected(#True), #True)
  AssertEqual(SetMacroRecordMouseMove(#True), #True)
  AssertEqual(SetMacroRecordMouseMove(#False), #False)

  Define path.s = GetTemporaryDirectory() + "talos_unit_macro.bin"
  DeleteFile(path)

  Assert(MacroRecordStart(), "low level hooks installed")
  Assert(MacroIsRecording())
  Assert(Not MacroRecordStart(), "a second recording is rejected")
  AssertEqual(LastError(), #ERR_BUSY)

  TestFocusEdit()
  TestClearEdit()
  Assert(KeyboardWrite("ab"))
  TestWindowPump(180)

  Assert(MacroRecordStop(path))
  Assert(Not MacroIsRecording())
  AssertBigger(MacroEventCount(), 0, "events were captured")
  AssertBigger(FileSize(path), 16, "macro header and events were written")
  Assert(Not MacroRecordStop(path), "stopping twice is rejected")

  TestClearEdit()
  Assert(MacroPlay(path))
  TestWindowPump(300)
  AssertStrEqual(ControlGetText(gTestHwnd, gTestEditHwnd), "ab", "macro replays the typed text")

  Assert(MacroPlay(path, 2.0))
  TestWindowPump(300)
  AssertStrEqual(ControlGetText(gTestHwnd, gTestEditHwnd), "abab")

  Assert(Not MacroPlay(path, 0.0))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not MacroPlay(GetTemporaryDirectory() + "absent_macro.bin"))
  AssertEqual(LastError(), #ERR_FILE)

  ; Malformed files are rejected.
  Define badPath.s = GetTemporaryDirectory() + "talos_bad_macro.bin"
  DeleteFile(badPath)
  Define handle = CreateFile(#PB_Any, badPath)
  If handle
    WriteLong(handle, 0)
    WriteLong(handle, 0)
    CloseFile(handle)
    Assert(Not MacroPlay(badPath))
    AssertEqual(LastError(), #ERR_FILE)
    DeleteFile(badPath)
  EndIf

  Define headerOnly.s = GetTemporaryDirectory() + "talos_header_macro.bin"
  DeleteFile(headerOnly)
  handle = CreateFile(#PB_Any, headerOnly)
  If handle
    WriteLong(handle, $534F4C54)
    WriteLong(handle, 99)
    WriteLong(handle, 0)
    WriteLong(handle, 0)
    CloseFile(handle)
    Assert(Not MacroPlay(headerOnly))
    AssertEqual(LastError(), #ERR_NOT_SUPPORTED)
    DeleteFile(headerOnly)
  EndIf

  AssertEqual(SetMacroRecordInjected(#False), #False)
  DeleteFile(path)
EndTest(MacroRecording)
