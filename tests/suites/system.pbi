; ============================================================================
;  Talos.pb - system test suite
;
;  Clipboard, DPI awareness, process control, thread-local errors and global
;  hotkeys.
; ============================================================================

; ---------------------------------------------------------------------------
;  Thread-local error isolation
; ---------------------------------------------------------------------------
Global gTlsWorkerSaw.i   = 0
Global gTlsWorkerFinal.i = 0
Global gTlsWorkerReady.i = 0

Procedure.i TlsErrorWorker(parameter)
  SetError(#ERR_TIMEOUT)
  gTlsWorkerSaw = LastError()
  gTlsWorkerReady = 1

  ; Give the main thread time to overwrite its own slot.
  Delay(150)

  gTlsWorkerFinal = LastError()
  ProcedureReturn 0
EndProcedure

Test(ThreadLocalErrors)
  TalosInit()
  ResetAbort()

  SetError(#ERR_INVALID_PARAM)
  gTlsWorkerReady = 0
  Define worker = CreateThread(@TlsErrorWorker(), 0)
  Assert(worker, "worker thread started")

  Protected deadline.q = NowMs() + 2000
  While gTlsWorkerReady = 0 And NowMs() < deadline
    Delay(1)
  Wend
  AssertEqual(gTlsWorkerReady, 1, "worker reached the barrier")

  ; The main thread still owns its own error code.
  AssertEqual(LastError(), #ERR_INVALID_PARAM, "main error is untouched")
  AssertEqual(gTlsWorkerSaw, #ERR_TIMEOUT, "worker saw its own error")

  SetError(#ERR_FILE)
  WaitThread(worker)
  AssertEqual(gTlsWorkerFinal, #ERR_TIMEOUT, "worker error survived the main writes")
  AssertEqual(LastError(), #ERR_FILE, "main error survived the worker writes")

  ClearError()
  AssertEqual(LastError(), #ERR_OK)
EndTest(ThreadLocalErrors)

; ---------------------------------------------------------------------------
;  Clipboard
; ---------------------------------------------------------------------------
Test(ClipboardTextAndChange)
  ResetAbort()

  Assert(ClipboardClear())
  AssertStrEqual(ClipboardGetText(), "", "cleared clipboard holds no text")

  Assert(ClipboardSetText("talos-clipboard"), "text written")
  AssertStrEqual(ClipboardGetText(), "talos-clipboard")

  ; Unicode must survive the round trip.
  Assert(ClipboardSetText("Тест Δ 42"))
  AssertStrEqual(ClipboardGetText(), "Тест Δ 42")

  ; A change that happens after the sampled sequence number is observed.
  Define before = ClipboardSequence()
  Assert(ClipboardSetText("talos-changed"))
  Define observed
  Assert(ClipboardWaitChange(2000, before, @observed))
  Assert(observed, "new sequence number reported")
  AssertNotEqual(observed, before)

  ; No change: the wait must time out and report it.
  Define stable = ClipboardSequence()
  Assert(ClipboardSetText("talos-stable"))
  stable = ClipboardSequence()
  Assert(Not ClipboardWaitChange(120, stable), "no change means timeout")
  AssertEqual(LastError(), #ERR_TIMEOUT)

  ; Abort is honoured inside the wait.
  RequestAbort()
  Assert(Not ClipboardWaitChange(2000, stable))
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()

  Assert(ClipboardClear())
  AssertStrEqual(ClipboardGetText(), "")
EndTest(ClipboardTextAndChange)

Test(ClipboardImages)
  Define *source.TalosImage = CaptureCreate(9, 7)
  AssertNotNull(*source)
  Assert(CaptureFill(*source, $204060))
  Assert(SetPixelAt(*source, 0, 0, $FF0000))
  Assert(SetPixelAt(*source, 8, 6, $00FF00))
  Assert(SetPixelAt(*source, 4, 3, $0000FF))

  Assert(ClipboardClear())
  Assert(ClipboardSetImage(*source), "image written to the clipboard")

  Define *back.TalosImage = ClipboardGetImage()
  AssertNotNull(*back, "image read back")
  AssertEqual(CaptureWidth(*back), 9)
  AssertEqual(CaptureHeight(*back), 7)
  AssertEqual(GetPixelAt(*back, 0, 0), $FF0000)
  AssertEqual(GetPixelAt(*back, 8, 6), $00FF00)
  AssertEqual(GetPixelAt(*back, 4, 3), $0000FF)
  AssertEqual(GetPixelAt(*back, 2, 2), $204060)
  FreeCapture(*back)

  ; Invalid input is rejected explicitly.
  Assert(Not ClipboardSetImage(0))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  ; Without an image on the clipboard the getter reports it.
  Assert(ClipboardClear())
  AssertEqual(ClipboardGetImage(), 0)
  AssertEqual(LastError(), #ERR_NOT_FOUND)

  FreeCapture(*source)
EndTest(ClipboardImages)

; ---------------------------------------------------------------------------
;  DPI
; ---------------------------------------------------------------------------
Test(DpiFunctions)
  TalosInit()
  Assert(TestWindowCreate())

  Define awareness = GetDpiAwareness()
  AssertInRange(awareness, #DPI_AWARENESS_PER_MONITOR, #DPI_AWARENESS_NONE,
                "awareness is a known value")

  Assert(GetDpiAuto(), "automatic awareness is on by default")

  Define scale.f = GetDpiScale()
  Assert(scale > 0.0, "cursor monitor has a positive scale")
  Define windowScale.f = GetDpiScale(gTestHwnd)
  Assert(windowScale > 0.0, "test window has a positive scale")

  Define physicalX, physicalY, logicalX, logicalY
  Assert(LogicalToPhysical(120, 80, @physicalX, @physicalY, gTestHwnd))
  Assert(PhysicalToLogical(physicalX, physicalY, @logicalX, @logicalY, gTestHwnd))
  AssertInRange(logicalX, 122, 118, "logical x round trip")
  AssertInRange(logicalY, 82, 78, "logical y round trip")

  ; Optional outputs may be omitted.
  Assert(LogicalToPhysical(10, 10, 0, @physicalY, gTestHwnd))
  Assert(PhysicalToLogical(10, 10, @physicalX, 0, gTestHwnd))

  Assert(Not LogicalToPhysical(10, 10, @physicalX, @physicalY, $7FFFFFF0))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not PhysicalToLogical(10, 10, @physicalX, @physicalY, $7FFFFFF0))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  Assert(SetDpiAuto(#False))
  Assert(Not GetDpiAuto())
  Assert(SetDpiAuto(#True))
  Assert(GetDpiAuto())
EndTest(DpiFunctions)

; ---------------------------------------------------------------------------
;  Processes
; ---------------------------------------------------------------------------
Test(ProcessLaunchAndExitCodes)
  ResetAbort()

  ; A non-zero exit code is data, not an error.
  AssertEqual(RunWait("cmd.exe", "/c exit 7"), 7)
  AssertEqual(LastError(), #ERR_OK)

  AssertEqual(RunWait("cmd.exe", "/c exit 0"), 0)
  AssertEqual(LastError(), #ERR_OK)

  AssertEqual(RunWait("definitely-not-a-real-program-77.exe", ""), 0)
  AssertEqual(LastError(), #ERR_FILE)

  ; "Run" is also the name of a Lib/Testing.pb macro, so the test suite uses
  ; the module-qualified form.
  AssertEqual(Talos::Run(""), 0)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  ; Timeout kills the process and reports #ERR_TIMEOUT.
  AssertEqual(RunWait("cmd.exe", "/c ping -n 20 127.0.0.1 >nul", 300), 0)
  AssertEqual(LastError(), #ERR_TIMEOUT)

  ; Abort is checked before and during the wait.
  RequestAbort()
  AssertEqual(RunWait("cmd.exe", "/c exit 0"), 0)
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()
EndTest(ProcessLaunchAndExitCodes)

Test(ProcessInspection)
  ResetAbort()

  Define self = GetCurrentProcessId_()
  Assert(ProcessExists(self))
  AssertStrEqual(LCase(ProcessGetName(self)), LCase(GetFilePart(ProgramFilename())))
  AssertStrEqual(LCase(ProcessGetPath(self)), LCase(ProgramFilename()))

  AssertEqual(ProcessExists(0), #False)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertEqual(ProcessExists(999999), #False, "missing process is not an error")
  AssertEqual(LastError(), #ERR_OK)

  AssertStrEqual(ProcessGetName(0), "")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertStrEqual(ProcessGetPath(999999), "")
  AssertEqual(LastError(), #ERR_NOT_FOUND)

  ; WaitProcessClose succeeds immediately for a PID that is already gone.
  Assert(WaitProcessClose(999999, 200))
  AssertEqual(LastError(), #ERR_OK)

  ; Start, inspect, terminate and wait for it.
  Define pid = Talos::Run("cmd.exe", "/c ping -n 10 127.0.0.1 >nul")
  Assert(pid > 0, "process started")
  Assert(ProcessExists(pid))
  AssertStrEqual(LCase(ProcessGetName(pid)), "cmd.exe")

  AssertEqual(ProcessClose(0), #False)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertEqual(ProcessClose(self), #False, "the test cannot kill itself")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  Assert(ProcessClose(pid), "process terminated")
  Assert(WaitProcessClose(pid, 3000))
  AssertEqual(ProcessExists(pid), #False)

  AssertEqual(ProcessClose(pid), #False, "second close finds nothing")
  AssertEqual(LastError(), #ERR_NOT_FOUND)
EndTest(ProcessInspection)

; ---------------------------------------------------------------------------
;  Global hotkeys
; ---------------------------------------------------------------------------
Test(HotkeyRegistration)
  ResetAbort()
  Assert(HotkeyUnregisterAll())

  ; Invalid parameters.
  AssertEqual(HotkeyRegister(0, #HK_CTRL, #VK_F24), #False)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertEqual(HotkeyRegister(1, #HK_CTRL, 0), #False)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertEqual(HotkeyRegister(1, 16, #VK_F24), #False)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertEqual(HotkeyRegister(1, #HK_CTRL, #VK_F24, 9), #False)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertEqual(HotkeyRegister(1, #HK_CTRL, #VK_CONTROL), #False,
              "a modifier alone is not a combination")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  Assert(Not HotkeyIsRegistered(1))
  AssertEqual(HotkeyPressed(1), #False)
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  AssertEqual(HotkeyWait(1, 10), #False)
  AssertEqual(LastError(), #ERR_NOT_FOUND)

  ; Soft registration uses RegisterHotKey.
  Assert(HotkeyRegister(1, #HK_CTRL, #VK_F24, #HOTKEY_SOFT), "soft hotkey registered")
  Assert(HotkeyIsRegistered(1))
  AssertEqual(HotkeyGetMode(1), #HOTKEY_SOFT)
  AssertEqual(HotkeyRegister(1, #HK_CTRL, #VK_F23), #False, "duplicate ID rejected")
  AssertEqual(LastError(), #ERR_BUSY)
  AssertEqual(HotkeyPressed(1), #False, "nothing pressed yet")

  Assert(KeyboardHotKey(#VK_CONTROL, #VK_F24))
  Assert(HotkeyWait(1, 2000), "soft hotkey fires")
  AssertEqual(HotkeyPressed(1), #False, "the press was consumed")

  ; AUTO prefers the cheap mechanism when the combination is free.
  Assert(HotkeyRegister(2, #HK_CTRL, #VK_F23, #HOTKEY_AUTO), "auto registration")
  AssertEqual(HotkeyGetMode(2), #HOTKEY_SOFT)

  ; The same combination under a second ID would fight with the first one.
  AssertEqual(HotkeyRegister(4, #HK_CTRL, #VK_F23), #False,
              "the same combination cannot be registered twice")
  AssertEqual(LastError(), #ERR_BUSY)

  Assert(HotkeyUnregister(2))
  AssertEqual(HotkeyUnregister(2), #False)
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  Assert(HotkeyUnregister(1))
  Assert(Not HotkeyIsRegistered(1))
  AssertEqual(HotkeyIsRegistered(2), #False)

  ; Re-registering the same ID works.
  Assert(HotkeyRegister(1, #HK_CTRL, #VK_F24, #HOTKEY_SOFT))
  Assert(HotkeyIsRegistered(1))
  Assert(KeyboardHotKey(#VK_CONTROL, #VK_F24))
  Assert(HotkeyPressed(1))

  ; Timeout and abort paths.
  Assert(HotkeyRegister(3, #HK_ALT | #HK_SHIFT, #VK_F23, #HOTKEY_HARD))
  AssertEqual(HotkeyWait(3, 120), #False)
  AssertEqual(LastError(), #ERR_TIMEOUT)

  RequestAbort()
  AssertEqual(HotkeyWait(3, 2000), #False)
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()

  ; AUTO must fall back to the hook when the combination is already taken.
  ; The test reserves the combination through the plain WinAPI, which is what
  ; another application would do.
  Define reservedId = 9001
  Assert(RegisterHotKey_(gTestHwnd, reservedId, #HK_CTRL | #HK_SHIFT, #VK_F22),
         "the test reserves the combination")
  Assert(HotkeyRegister(5, #HK_CTRL | #HK_SHIFT, #VK_F22, #HOTKEY_AUTO),
         "auto falls back to hard mode")
  AssertEqual(HotkeyGetMode(5), #HOTKEY_HARD)
  Assert(HotkeyUnregister(5))
  UnregisterHotKey_(gTestHwnd, reservedId)

  Assert(HotkeyUnregisterAll())
  Assert(Not HotkeyIsRegistered(1))
  Assert(Not HotkeyIsRegistered(3))
EndTest(HotkeyRegistration)
