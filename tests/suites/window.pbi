; ============================================================================
;  Talos.pb - window and control test suite
; ============================================================================

Test(WindowDiscovery)
  Assert(TestWindowCreate(), "test window must exist")
  AssertEqual(SetTitleMatchMode(#MATCH_EXACT), #MATCH_CONTAINS)
  AssertEqual(GetTitleMatchMode(), #MATCH_EXACT)
  AssertEqual(GetTitleMatchCaseSensitive(), #False)
  Assert(Not SetTitleMatchMode(99))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  AssertEqual(WinExist(gTestTitle$), gTestHwnd)
  AssertEqual(WinExist("Talos"), 0, "exact mode does not match a prefix")

  AssertEqual(SetTitleMatchMode(#MATCH_EXACT, #True), #MATCH_EXACT)
  AssertEqual(GetTitleMatchCaseSensitive(), #True)
  AssertEqual(WinExist(LCase(gTestTitle$)), 0, "case sensitive mode")
  AssertEqual(SetTitleMatchMode(#MATCH_EXACT, #False), #MATCH_EXACT)
  AssertEqual(WinExist(LCase(gTestTitle$)), gTestHwnd)

  AssertEqual(SetTitleMatchMode(#MATCH_STARTS_WITH), #MATCH_EXACT)
  AssertEqual(WinExist("Talos Unit"), gTestHwnd)

  AssertEqual(SetTitleMatchMode(#MATCH_CONTAINS), #MATCH_STARTS_WITH)
  AssertEqual(WinExist("Unit Test"), gTestHwnd)

  AssertEqual(SetTitleMatchMode(#MATCH_REGEX), #MATCH_CONTAINS)
  AssertEqual(WinExist("^Talos Unit Test Window$"), gTestHwnd)
  AssertEqual(WinExist("^[malformed"), 0, "invalid regex is reported")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertEqual(WinExist("^Talos Unit Test Window$", "^[malformed"), 0, "invalid control regex is reported")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  AssertEqual(SetTitleMatchMode(#MATCH_EXACT), #MATCH_REGEX)
  AssertEqual(WinExist("definitely no such window 42"), 0)
  AssertEqual(LastError(), #ERR_NO_WINDOW)

  Define className.s = WinGetClass(gTestHwnd)
  AssertStrNotEqual(className, "")
  AssertEqual(WinFindByClass(className, "Talos Button"), gTestHwnd)
  AssertEqual(WinFindByClass("NoSuchClassTalos"), 0)
  AssertEqual(LastError(), #ERR_NO_WINDOW)

  AssertEqual(WinExist(gTestTitle$, "Talos Button"), gTestHwnd)
  AssertEqual(WinExist(gTestTitle$, "no such child control"), 0)
  AssertEqual(LastError(), #ERR_NO_WINDOW)

  AssertEqual(WinFindByHwnd(gTestHwnd), gTestHwnd)
  AssertEqual(WinFindByHwnd(0), 0)
  AssertEqual(LastError(), #ERR_NO_WINDOW)

  Define pid = WinGetPID(gTestHwnd)
  Assert(pid > 0)
  AssertEqual(pid, GetCurrentProcessId_())
  Define found = WinFindByPID(pid)
  Assert(found <> 0)
  AssertEqual(WinGetPID(found), pid)
  AssertEqual(WinFindByPID(-1), 0)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  AssertStrEqual(WinGetTitle(gTestHwnd), gTestTitle$)
  AssertStrEqual(WinGetClass(gTestHwnd), className)
  AssertStrEqual(WinGetTitle(0), "")
  AssertStrEqual(WinGetClass(0), "")
  AssertEqual(WinGetPID(0), 0)
  AssertEqual(LastError(), #ERR_NO_WINDOW)

  Assert(WinIsVisible(gTestHwnd))
  AssertEqual(LastError(), #ERR_OK)
  Assert(Not WinIsVisible(0))
  AssertEqual(LastError(), #ERR_NO_WINDOW)
  Assert(Not WinIsMinimized(0))
  AssertEqual(LastError(), #ERR_NO_WINDOW)
  Assert(Not WinIsMaximized(0))
  AssertEqual(LastError(), #ERR_NO_WINDOW)
EndTest(WindowDiscovery)

Test(WindowManagement)
  Assert(TestWindowCreate())
  Assert(WinActivate(gTestHwnd))
  Assert(WinForceForeground(gTestHwnd))
  TestWindowPump(150)
  Assert(WaitActive(gTestTitle$, 1000), "window became foreground")
  AssertEqual(WinActive(gTestTitle$, "Talos Button"), gTestHwnd)
  AssertEqual(WinActive(gTestTitle$, "no such child control"), 0)
  AssertEqual(LastError(), #ERR_NO_WINDOW)
  AssertEqual(WinActive("no such window"), 0)

  Assert(WinMove(gTestHwnd, 160, 160, 520, 340))
  Define rect.TalosRect
  Assert(WinGetPos(gTestHwnd, @rect))
  AssertEqual(rect\x, 160)
  AssertEqual(rect\y, 160)
  AssertEqual(rect\width, 520)
  AssertEqual(rect\height, 340)

  Assert(WinGetRect(gTestHwnd, @rect))
  AssertEqual(rect\width, 520)

  Define client.TalosRect
  Assert(WinGetClientRect(gTestHwnd, @client))
  AssertBigger(client\width, 0)
  AssertBigger(client\height, 0)

  Assert(WinGetPos(0, @rect) = #False)
  Assert(WinGetPos(gTestHwnd, 0) = #False)
  Assert(WinGetClientRect(0, @client) = #False)

  Assert(WinMinimize(gTestHwnd))
  TestWindowPump(100)
  Assert(WinIsMinimized(gTestHwnd))
  Assert(WinRestore(gTestHwnd))
  TestWindowPump(100)
  Assert(Not WinIsMinimized(gTestHwnd))

  Assert(WinMaximize(gTestHwnd))
  TestWindowPump(100)
  Assert(WinIsMaximized(gTestHwnd))
  Assert(WinRestore(gTestHwnd))
  TestWindowPump(100)
  Assert(Not WinIsMaximized(gTestHwnd))

  Assert(WinMove(gTestHwnd, 140, 140, 480, 320))
  TestWindowPump(80)
  Assert(WinMove(0, 0, 0) = #False)
  Assert(WinClose(0) = #False)
  Assert(WinMinimize(0) = #False)
  Assert(WinMaximize(0) = #False)
  Assert(WinRestore(0) = #False)

  ; WinClose on a disposable window.
  Define closeWindow = OpenWindow(#PB_Any, 60, 60, 220, 140, "Talos Closable Window")
  Assert(closeWindow)
  If closeWindow
    Define closeHwnd = WindowID(closeWindow)
    TestWindowPump(120)
    AssertEqual(WinExist("Talos Closable Window"), closeHwnd)
    Assert(WinClose(closeHwnd))
    TestWindowPump(300)
    AssertEqual(WinExist("Talos Closable Window"), 0, "WM_CLOSE destroyed the window")
    Assert(WaitWindowClose("Talos Closable Window", 500))
    If IsWindow_(closeHwnd)
      CloseWindow(closeWindow)
    EndIf
  EndIf
EndTest(WindowManagement)

Test(ControlAutomation)
  Assert(TestWindowCreate())
  Assert(WinForceForeground(gTestHwnd))
  TestWindowPump(100)

  Define editHwnd = ControlGetHandle(gTestHwnd, "Edit")
  Assert(editHwnd <> 0)
  AssertEqual(editHwnd, gTestEditHwnd)
  AssertEqual(ControlGetHandle(gTestHwnd, ""), 0)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertEqual(ControlGetHandle(gTestHwnd, "NoSuchClassTalos"), 0)
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  AssertEqual(ControlGetHandle(0, "Edit"), 0)

  Assert(ControlSetText(gTestHwnd, editHwnd, "control text"))
  TestWindowPump(60)
  AssertStrEqual(ControlGetText(gTestHwnd, editHwnd), "control text")

  Assert(ControlSetText(gTestHwnd, editHwnd, ""))
  Assert(ControlSend(gTestHwnd, editHwnd, "XYZ", 1))
  TestWindowPump(150)
  AssertStrEqual(ControlGetText(gTestHwnd, editHwnd), "XYZ")
  Assert(ControlSend(gTestHwnd, editHwnd, "", 0))

  Define rect.TalosRect
  Assert(ControlGetRect(gTestHwnd, editHwnd, @rect))
  AssertBigger(rect\width, 0)
  AssertBigger(rect\height, 0)

  Assert(ControlClick(gTestHwnd, gTestButtonHwnd, #MOUSE_LEFT))
  Assert(ControlClick(gTestHwnd, gTestButtonHwnd, #MOUSE_LEFT, 5, 5, 2))
  Assert(ControlClick(gTestHwnd, gTestButtonHwnd, #MOUSE_RIGHT))
  Assert(ControlClick(gTestHwnd, gTestButtonHwnd, #MOUSE_MIDDLE))
  Assert(Not ControlClick(gTestHwnd, gTestButtonHwnd, 99))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not ControlClick(gTestHwnd, gTestButtonHwnd, #MOUSE_LEFT, -1, -1, 0))
  Assert(Not ControlClick(gTestHwnd, 0))
  Assert(Not ControlClick(0, gTestButtonHwnd))
  TestWindowPump(100)

  AssertStrEqual(ControlGetText(0, editHwnd), "")
  AssertStrEqual(ControlGetText(gTestHwnd, 0), "")
  AssertEqual(LastError(), #ERR_NO_WINDOW)
  Assert(Not ControlSetText(0, editHwnd, "x"))
  Assert(Not ControlSetText(gTestHwnd, 0, "x"))
  Assert(Not ControlSend(0, editHwnd, "x", 0))
  Assert(Not ControlSend(gTestHwnd, 0, "x", 0))
  Assert(Not ControlSend(gTestHwnd, editHwnd, "x", -1))
  Assert(Not ControlGetRect(0, editHwnd, @rect))
  Assert(Not ControlGetRect(gTestHwnd, 0, @rect))
  Assert(Not ControlGetRect(gTestHwnd, editHwnd, 0))
EndTest(ControlAutomation)

Test(WaitConditions)
  Assert(TestWindowCreate())
  AssertEqual(SetTitleMatchMode(#MATCH_EXACT), #MATCH_CONTAINS)
  Assert(WinForceForeground(gTestHwnd))
  TestWindowPump(120)

  AssertEqual(WaitWindow(gTestTitle$, 500), gTestHwnd)
  AssertEqual(WaitWindow(gTestTitle$, 500, "Talos Button"), gTestHwnd)
  AssertEqual(WaitWindow(gTestTitle$, 100, "no such child control"), 0)
  AssertEqual(LastError(), #ERR_TIMEOUT)
  AssertEqual(WaitWindow(gTestTitle$, 50, ""), gTestHwnd)
  AssertEqual(WaitWindow("no such window 77", 60), 0)
  AssertEqual(LastError(), #ERR_TIMEOUT)
  Assert(WaitWindowClose("no such window 77", 60))
  Assert(WaitActive(gTestTitle$, 1000))

  RequestAbort()
  AssertEqual(WaitWindow(gTestTitle$, 100), 0)
  AssertEqual(LastError(), #ERR_ABORTED)
  AssertEqual(WaitWindowClose("no such window 77", 100), 0)
  AssertEqual(LastError(), #ERR_ABORTED)
  AssertEqual(WaitActive(gTestTitle$, 100), 0)
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()

  ; WaitPixel against the image gadget.
  Define rect.TalosRect
  Assert(WinGetPos(gTestImageHwnd, @rect))
  Define sampleX = rect\x + rect\width / 2
  Define sampleY = rect\y + rect\height / 2
  Define *sample.TalosImage = CaptureScreen(sampleX, sampleY, 1, 1)
  AssertNotNull(*sample)
  Define color = GetPixelAt(*sample, 0, 0)
  FreeCapture(*sample)
  Assert(WaitPixel(sampleX, sampleY, color, 2, 700))
  Assert(Not WaitPixel(sampleX, sampleY, (color ! $FFFFFF), 0, 60))
  AssertEqual(LastError(), #ERR_TIMEOUT)

  ; WaitImage finds the gadget image on screen.
  Define *region.TalosImage = CaptureScreen(rect\x, rect\y, rect\width, rect\height)
  AssertNotNull(*region)
  Define *tpl.TalosTemplate = CreateTemplate(*region)
  AssertNotNull(*tpl)
  Define foundX, foundY
  Assert(WaitImage(*tpl, 2, 2000, @foundX, @foundY))
  AssertInRange(foundX, rect\x + 3, rect\x - 3, "image search x")
  AssertInRange(foundY, rect\y + 3, rect\y - 3, "image search y")

  ; The same wait can hand the successful frame to the caller, so a follow-up
  ; search does not capture the screen again.
  Define *frame.TalosImage = 0
  Assert(WaitImage(*tpl, 2, 2000, @foundX, @foundY, @*frame))
  AssertNotNull(*frame, "matching frame returned")
  Define desktop.TalosRect
  Assert(ScreenGetRect(@desktop))
  AssertEqual(CaptureWidth(*frame), desktop\width, "frame covers the virtual desktop")
  AssertEqual(GetPixelAt(*frame, foundX - desktop\x, foundY - desktop\y),
              GetPixelAt(*region, 0, 0), "template pixel is present in the frame")
  FreeCapture(*frame)

  ; On failure the output pointer is cleared, never left dangling.
  Define *noFrame.TalosImage = *frame
  RequestAbort()
  Assert(Not WaitImage(*tpl, 2, 2000, @foundX, @foundY, @*noFrame))
  AssertEqual(LastError(), #ERR_ABORTED)
  AssertNull(*noFrame, "no frame on abort")
  ResetAbort()

  FreeTemplate(*tpl)
  FreeCapture(*region)

  ; WaitKey with an injected F13 key.
  Assert(KeyboardDown(#VK_F13))
  Define keySeen = WaitKey(#VK_F13, 800)
  KeyboardUp(#VK_F13)
  Assert(keySeen, "injected key state is observable")

  AssertEqual(WaitKey(0, 10), 0)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
EndTest(WaitConditions)
