; ============================================================================
;  Talos.pb - one time initialization and shutdown
; ============================================================================

Procedure TalosInit()
  If gInitialized
    ProcedureReturn
  EndIf

  InitTiming()

  ; Allocate the thread-local error slot before anything can report an error.
  ErrorSlot()

  If gLogMutex = 0
    gLogMutex = CreateMutex()
  EndIf

  ; Opens user32 and resolves PrintWindow and the DPI entry points. The
  ; library stays open for the process lifetime.
  DpiResolve()

  ; Ask for per-monitor DPI awareness while no window exists yet.
  InitDpiAwareness()

  gInitialized = #True
EndProcedure

Procedure.i TalosIsInitialized()
  ProcedureReturn gInitialized
EndProcedure

Procedure Shutdown()
  ; Stop the recorder without writing a file.
  MacroShutdown()

  ; Release hotkey registrations and stop the pump thread.
  HotkeyShutdown()

  ; Close the optional log window.
  CloseLogWindow()

  ; Release every pooled surface.
  ForEach gPool()
    SurfaceDestroy(@gPool())
  Next
  ClearList(gPool())

  ; Release the cached regular expression.
  ReleaseRegex()

  If gLibUser32
    CloseLibrary(gLibUser32)
    gLibUser32 = 0
  EndIf
  gPrintWindowFn = 0

  ; DPI and process entry points are resolved again on the next init.
  If gLibShcore
    CloseLibrary(gLibShcore)
    gLibShcore = 0
  EndIf
  If gLibKernel
    CloseLibrary(gLibKernel)
    gLibKernel = 0
  EndIf
  gDpiSetCtxFn = 0
  gDpiGetWindowFn = 0
  gDpiGetSystemFn = 0
  gDpiGetMonitorFn = 0
  gDpiGetThreadCtxFn = 0
  gDpiGetAwarenessFn = 0
  gDpiSystemAwareFn = 0
  gDpiSetAwarenessFn = 0
  gQueryProcessNameFn = 0

  If gLogMutex
    FreeMutex(gLogMutex)
    gLogMutex = 0
  EndIf

  gLogFile = ""
  gLogTarget = gLogTarget & (~#LOG_TO_FILE)
  gInitialized = #False
EndProcedure
