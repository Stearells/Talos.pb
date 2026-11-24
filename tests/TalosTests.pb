; ============================================================================
;  Talos.pb - complete unit test suite
;
;  Compile as a console program and run:
;
;      pbcompiler tests\TalosTests.pb /OUTPUT tests\TalosTests.exe /CONSOLE
;      tests\TalosTests.exe
; ============================================================================

EnableExplicit

IncludeFile "../Lib/Testing.pb/Testing.pbi"
XIncludeFile "../Talos.pbi"

UseModule Talos

XIncludeFile "support/window.pbi"
XIncludeFile "suites/core.pbi"
XIncludeFile "suites/vision.pbi"
XIncludeFile "suites/input.pbi"
XIncludeFile "suites/system.pbi"
XIncludeFile "suites/window.pbi"
XIncludeFile "suites/lifecycle.pbi"

BeforeEach()
  ResetAbort()
  SetCoordMode(#COORD_SCREEN)
  SetTargetWindow(0)
  SetTitleMatchMode(#MATCH_CONTAINS)
  SetLoggerLevel(#LOG_WARN)
  SetLoggerTarget(#LOG_TO_CONSOLE)
  TestWindowCreate()
EndBeforeEach()

AfterEach()
  ResetAbort()
  TestCursorRestore()
  SetCoordMode(#COORD_SCREEN)
  SetTargetWindow(0)
  SetTitleMatchMode(#MATCH_CONTAINS)
EndAfterEach()

Suite("Talos framework")
RunAll()
