; ============================================================================
;  Talos.pb - core test suite
; ============================================================================

Test(ErrorsAndCodes)
  TalosInit()
  TalosInit()                     ; idempotent
  AssertEqual(LastError(), #ERR_OK, "fresh error state")
  Assert(Not SetError(#ERR_INVALID_PARAM), "SetError returns #False")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  AssertStrEqual(ErrorName(#ERR_INVALID_PARAM), "ERR_INVALID_PARAM")
  AssertStrEqual(ErrorName(#ERR_TIMEOUT), "ERR_TIMEOUT")
  AssertStrEqual(ErrorName(12345), "ERR_UNKNOWN")
  AssertStrEqual(ErrorString(#ERR_TIMEOUT), "Operation timed out")
  AssertStrEqual(ErrorString(12345), "Unclassified error")
  AssertStrEqual(LastErrorString(), "Invalid parameter")
  ClearError()
  AssertEqual(LastError(), #ERR_OK)
  AssertStrEqual(LastErrorString(), "No error")

  ; Every public error code must survive a name/string round trip.
  Define code
  For code = #ERR_OK To #ERR_ACCESS
    AssertStrNotEqual(ErrorName(code), "")
    AssertStrNotEqual(ErrorString(code), "")
  Next
EndTest(ErrorsAndCodes)

Test(Configuration)
  AssertEqual(GetCoordMode(), #COORD_SCREEN)
  Assert(SetCoordMode(#COORD_CLIENT))
  AssertEqual(GetCoordMode(), #COORD_CLIENT)
  Assert(SetCoordMode(#COORD_WINDOW))
  AssertEqual(GetCoordMode(), #COORD_WINDOW)
  Assert(Not SetCoordMode(-1))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not SetCoordMode(99))

  AssertEqual(GetTargetWindow(), 0)
  Assert(SetTargetWindow(gTestHwnd))
  AssertEqual(GetTargetWindow(), gTestHwnd)
  Assert(SetTargetWindow(0))
  Assert(Not SetTargetWindow($7FFFFFF0), "invalid window handle rejected")

  Assert(SetMouseDelay(25))
  AssertEqual(GetMouseDelay(), 25)
  Assert(Not SetMouseDelay(-1))
  Assert(SetMouseDelay(0))

  Assert(SetKeyDelay(15))
  AssertEqual(GetKeyDelay(), 15)
  Assert(Not SetKeyDelay(-1))
  Assert(SetKeyDelay(0))

  Assert(SetDefaultTimeout(1234))
  AssertEqual(GetDefaultTimeout(), 1234)
  Assert(Not SetDefaultTimeout(-5))
  Assert(SetDefaultTimeout(5000))

  Assert(SetMoveFps(120))
  AssertEqual(GetMoveFps(), 120)
  Assert(Not SetMoveFps(0))
  Assert(Not SetMoveFps(1001))
  Assert(SetMoveFps(60))
EndTest(Configuration)

Test(AbortControl)
  ResetAbort()
  Assert(Not AbortRequested(), "abort flag starts clear")
  RequestAbort()
  Assert(AbortRequested())
  Assert(Not Sleep(10), "Sleep reports the abort")
  Assert(Not Sleep(0), "zero sleep also reports the abort")
  Assert(Not PreciseSleep(5), "PreciseSleep reports the abort")
  ResetAbort()
  Assert(Not AbortRequested())
  Assert(Sleep(1))
  Assert(Sleep(0))
  Assert(PreciseSleep(2))
EndTest(AbortControl)

Test(LoggerBasics)
  Assert(SetLoggerLevel(#LOG_DEBUG))
  AssertEqual(GetLoggerLevel(), #LOG_DEBUG)
  Assert(Not SetLoggerLevel(99))
  Assert(SetLoggerTarget(#LOG_TO_FILE))
  AssertEqual(GetLoggerTarget(), #LOG_TO_FILE)
  Assert(Not SetLoggerTarget(99))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)

  Define logPath.s = GetTemporaryDirectory() + "talos_unit_test.log"
  DeleteFile(logPath)
  Assert(SetLogFile(logPath), "log file created")
  AssertStrEqual(GetLogFile(), logPath)

  LogDebug("debug-message")
  LogInfo("info-message")
  LogWarn("warn-message")
  LogError("error-message")
  LogMessage(#LOG_INFO, "explicit-message")

  AssertBigger(FileSize(logPath), 0, "log file is not empty")

  Define handle = ReadFile(#PB_Any, logPath)
  Assert(handle, "log file can be read back")
  Define content.s = ReadString(handle, #PB_File_IgnoreEOL)
  CloseFile(handle)
  AssertStrContains(content, "debug-message")
  AssertStrContains(content, "info-message")
  AssertStrContains(content, "warn-message")
  AssertStrContains(content, "error-message")
  AssertStrContains(content, "explicit-message")
  AssertStrContains(content, "DEBUG")

  ; #LOG_OFF suppresses everything.
  Define sizeBefore = FileSize(logPath)
  Assert(SetLoggerLevel(#LOG_OFF))
  LogError("suppressed-message")
  AssertEqual(FileSize(logPath), sizeBefore, "LOG_OFF writes nothing")

  Assert(SetLoggerLevel(#LOG_DEBUG))
  Assert(SetLogFile(""))
  AssertStrEqual(GetLogFile(), "")
  Assert(Not SetLogFile(GetTemporaryDirectory()), "directory as log file fails")
  AssertEqual(LastError(), #ERR_FILE)

  DeleteFile(logPath)
EndTest(LoggerBasics)

Test(ScreenInformation)
  AssertBigger(ScreenCount(), 0)
  AssertBigger(ScreenGetWidth(), 0)
  AssertBigger(ScreenGetHeight(), 0)

  Define pos.TalosPoint
  Assert(ScreenLocate(@pos, 0))
  Assert(Not ScreenLocate(@pos, 999), "invalid monitor index rejected")

  Define size.TalosSize
  Assert(ScreenSize(@size, 0))
  AssertBigger(size\width, 0)
  AssertBigger(size\height, 0)
  Assert(Not ScreenSize(@size, 999))

  Define rect.TalosRect
  Assert(ScreenGetRect(@rect))
  AssertBigger(rect\width, 0)
  AssertBigger(rect\height, 0)
  Assert(ScreenGetRect(0) = #False, "null rectangle rejected")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
EndTest(ScreenInformation)

Test(TimingPrimitives)
  Define first.q = NowMs()
  Assert(first >= 0)
  Assert(PreciseSleep(6))
  Define second.q = NowMs()
  Assert(second >= first, "time is monotonic")
  AssertBigger(second - first, 0, "sleep actually sleeps")
EndTest(TimingPrimitives)
