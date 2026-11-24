; ============================================================================
;  Talos.pb - module state
;
;  Every global lives here so that implementation fragments can be included
;  in any order. This file is private to "Module Talos".
; ============================================================================

; Internal signatures.
#TALOS_IMAGE_SIG    = $544C494D   ; "MILT"
#TALOS_TEMPLATE_SIG = $504D4C54   ; "TLMP"

; ---------------------------------------------------------------------------
;  Core state
; ---------------------------------------------------------------------------
Global gInitialized.i      = #False
Global gCoordMode.i        = #COORD_SCREEN
Global gTargetWindow.i     = 0
Global gMouseDelay.i       = 0
Global gKeyDelay.i         = 0
Global gDefaultTimeout.i   = 5000
Global gMoveFps.i          = 60
Global gAbort.i            = #False

; ---------------------------------------------------------------------------
;  Thread-local error slot
;
;  -1 = not allocated yet, -2 = TLS unavailable (falls back to a global slot).
; ---------------------------------------------------------------------------
Global gTlsErrorSlot.i     = -1
Global gLastErrorFallback.i = #ERR_OK

; ---------------------------------------------------------------------------
;  DPI awareness
; ---------------------------------------------------------------------------
Global gDpiAuto.i          = #True
Global gDpiAwareness.i     = #DPI_AWARENESS_NONE
Global gDpiSetCtxFn.i      = 0
Global gDpiGetWindowFn.i   = 0
Global gDpiGetSystemFn.i   = 0
Global gDpiGetMonitorFn.i  = 0
Global gDpiGetThreadCtxFn.i = 0
Global gDpiGetAwarenessFn.i = 0
Global gDpiSystemAwareFn.i = 0
Global gDpiSetAwarenessFn.i = 0
Global gLibShcore.i        = 0

Prototype.i TalosProtoDpiContext(ctx)
Prototype.i TalosProtoDpiWindow(hWnd)
Prototype.i TalosProtoDpiMonitor(hMon, dpiType, *dpiX, *dpiY)
Prototype.i TalosProtoDpiThreadContext()
Prototype.i TalosProtoDpiAwareness(ctx)
Prototype.i TalosProtoDpiSetAwareness(awareness)
Prototype.i TalosProtoVoid()

; ---------------------------------------------------------------------------
;  Process helpers
; ---------------------------------------------------------------------------
Global gLibKernel.i        = 0
Global gQueryProcessNameFn.i = 0

Prototype.i TalosProtoQueryProcessName(hProcess, flags, *buffer, *size)

; ---------------------------------------------------------------------------
;  Global hotkeys
; ---------------------------------------------------------------------------
Structure TalosHotkey
  id.l
  modifiers.l
  vKey.l
  mode.l        ; #HOTKEY_SOFT or #HOTKEY_HARD (AUTO resolves to one of them).
  active.l
  pressCount.l  ; Incremented by the pump thread, compared by the consumer.
  acked.l       ; Last pressCount value the consumer has seen.
  swallowUp.l   ; Hard mode: the matching key-up must be swallowed too.
EndStructure

Global gHotkeyBase.i       = 0   ; Array of TalosHotkey, #HOTKEY_MAX entries.
Global gHotkeyWindow.i     = 0   ; Message-only window that receives WM_HOTKEY.
Global gHotkeyThread.i     = 0
Global gHotkeyThreadId.i   = 0
Global gHotkeyStop.i       = 0
Global gHotkeyState.i      = 0   ; 0 = idle, 1 = ready, 2 = starting, -1 = failed.
Global gHotkeyHook.i       = 0
Global gHotkeyMods.i       = 0   ; Modifier state tracked by the hard hook.
Global gHotkeyMutex.i      = 0   ; Guards the slot table.
Global gHotkeyCmdMutex.i   = 0   ; Serializes commands to the pump thread.

; Command handshake with the pump thread (RegisterHotKey must run there).
Global gHotkeyCmd.i        = 0
Global gHotkeyCmdId.i      = 0
Global gHotkeyCmdMods.i    = 0
Global gHotkeyCmdVk.i      = 0
Global gHotkeyCmdResult.i  = 0
Global gHotkeyCmdError.i   = 0
Global gHotkeyCmdDone.i    = 1

; ---------------------------------------------------------------------------
;  Timing
; ---------------------------------------------------------------------------
Global gTimingReady.i      = #False
Global gQpcFrequency.q     = 0
Global gQpcStart.q         = 0

; ---------------------------------------------------------------------------
;  Logger
; ---------------------------------------------------------------------------
Global gLogLevel.i         = #LOG_WARN
Global gLogTarget.i        = #LOG_TO_CONSOLE
Global gLogFile.s          = ""
Global gLogMutex.i         = 0
Global gLogWindow.i        = 0
Global gLogGadget.i        = 0

; ---------------------------------------------------------------------------
;  Window matching
; ---------------------------------------------------------------------------
Global gTitleMatchMode.i   = #MATCH_CONTAINS
Global gTitleMatchCase.i   = #False
Global gRegex.i            = -1
Global gRegexPattern.s     = ""

; Enumeration state (callbacks cannot receive closures in PureBasic).
Global gEnumPattern.s      = ""
Global gEnumText.s         = ""
Global gEnumClass.s        = ""
Global gEnumPid.i          = 0
Global gEnumFound.i        = 0
Global gEnumNeedClass.i    = #False
Global gEnumNeedPid.i      = #False
Global gEnumNeedText.i     = #False

; ---------------------------------------------------------------------------
;  Capture pool
; ---------------------------------------------------------------------------
Global NewList gPool.TalosImage()
Global gPoolLimit.i        = 8

; ---------------------------------------------------------------------------
;  WinAPI entry points resolved at runtime
; ---------------------------------------------------------------------------
Global gLibUser32.i        = 0
Global gPrintWindowFn.i    = 0
Prototype.i TalosProtoPrintWindow(hWnd.i, hdc.i, flags.i)
Prototype.i TalosProtoGetWindowLongPtr(hWnd.i, index.i)
Global gGetWindowLongPtrFn.i = 0

; ---------------------------------------------------------------------------
;  Templates
; ---------------------------------------------------------------------------
Global gMaskColor.i        = $FF00FF

; ---------------------------------------------------------------------------
;  Macro recorder
; ---------------------------------------------------------------------------
Global gMacroRecording.i   = 0
Global gMacroStop.i        = 0
Global gMacroThread.i      = 0
Global gMacroKbHook.i      = 0
Global gMacroMouseHook.i   = 0
Global gMacroHookReady.i   = 0
Global gMacroHookFailed.i  = 0
Global gMacroStart.q       = 0
Global gMacroCount.i       = 0
Global gMacroCapacity.i    = 262144
Global gMacroBuffer.i      = 0
Global gMacroMutex.i       = 0
Global gMacroInjected.i    = #False
Global gMacroRecordMoves.i = #False
Global gMacroLastWarn.q    = 0

; ---------------------------------------------------------------------------
;  INPUT structure (the Windows SDK one is not exposed by PureBasic)
; ---------------------------------------------------------------------------
Structure TalosInput
  type.l
  CompilerIf #PB_Compiler_Processor = #PB_Processor_x64
    padding.l
  CompilerEndIf
  StructureUnion
    mi.MOUSEINPUT
    ki.KEYBDINPUT
    hi.HARDWAREINPUT
  EndStructureUnion
EndStructure

; Hook structures not exposed by PureBasic.
Structure TalosMouseHookData
  pt.POINT
  mouseData.l
  flags.l
  time.l
  CompilerIf #PB_Compiler_Processor = #PB_Processor_x64
    padding.l
  CompilerEndIf
  dwExtraInfo.i
EndStructure

; Low-level mouse hook flags.
#TALOS_LLMHF_INJECTED = $00000001

; Extra mouse constants that some PureBasic versions do not expose.
CompilerIf Not Defined(MOUSEEVENTF_MOVE_NOCOALESCE, #PB_Constant)
  #MOUSEEVENTF_MOVE_NOCOALESCE = $00002000
CompilerEndIf
CompilerIf Not Defined(MOUSEEVENTF_XDOWN, #PB_Constant)
  #MOUSEEVENTF_XDOWN = $0080
  #MOUSEEVENTF_XUP   = $0100
CompilerEndIf
CompilerIf Not Defined(XBUTTON1, #PB_Constant)
  #XBUTTON1 = $0001
  #XBUTTON2 = $0002
CompilerEndIf
CompilerIf Not Defined(CAPTUREBLT, #PB_Constant)
  #CAPTUREBLT = $40000000
CompilerEndIf
CompilerIf Not Defined(PW_RENDERFULLCONTENT, #PB_Constant)
  #PW_RENDERFULLCONTENT = $00000002
CompilerEndIf
CompilerIf Not Defined(PM_REMOVE, #PB_Constant)
  #PM_REMOVE = $0001
CompilerEndIf
CompilerIf Not Defined(SWP_NOACTIVATE, #PB_Constant)
  #SWP_NOACTIVATE = $0010
  #SWP_NOZORDER   = $0004
CompilerEndIf
CompilerIf Not Defined(SMTO_ABORTIFHUNG, #PB_Constant)
  #SMTO_ABORTIFHUNG = $0002
CompilerEndIf
CompilerIf Not Defined(MK_LBUTTON, #PB_Constant)
  #MK_LBUTTON = $0001
  #MK_RBUTTON = $0002
  #MK_MBUTTON = $0010
CompilerEndIf
CompilerIf Not Defined(WM_MOUSEHWHEEL, #PB_Constant)
  #WM_MOUSEHWHEEL = $020E
CompilerEndIf
