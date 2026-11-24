; ============================================================================
;  Talos.pb - lifecycle test suite (runs last)
; ============================================================================

Test(ShutdownAndReinitialize)
  ; Allocate framework resources first so shutdown has something to release.
  Define *img.TalosImage = CaptureScreen(0, 0, 16, 16)
  AssertNotNull(*img)
  Define *tpl.TalosTemplate = CreateTemplate(*img)
  AssertNotNull(*tpl)
  FreeTemplate(*tpl)
  FreeCapture(*img)

  Assert(SetLogFile(GetTemporaryDirectory() + "talos_shutdown.log"))
  LogWarn("shutdown-test")

  ; Window logging creates the log window on demand and Shutdown closes it.
  AssertEqual(SetLoggerTarget(#LOG_TO_WINDOW), #LOG_TO_WINDOW)
  Assert(SetLoggerLevel(#LOG_INFO))
  LogInfo("window-test")

  Shutdown()
  Shutdown()
  AssertEqual(LastError(), #ERR_OK)
  AssertStrEqual(GetLogFile(), "")

  ; The framework transparently initializes itself again.
  AssertEqual(GetCoordMode(), #COORD_SCREEN)
  Assert(Sleep(1))
  *img = CaptureCreate(4, 4)
  AssertNotNull(*img, "capture works after shutdown")
  Assert(CaptureFill(*img, $010203))
  AssertEqual(GetPixelAt(*img, 1, 1), $010203)
  FreeCapture(*img)

  DeleteFile(GetTemporaryDirectory() + "talos_shutdown.log")
EndTest(ShutdownAndReinitialize)
