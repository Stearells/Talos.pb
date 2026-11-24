; ============================================================================
;  Talos.pb - example 05: record and replay a macro
;
;  Records synthetic keystrokes into a binary macro file, then replays them
;  into the same edit control. SetMacroRecordInjected(#True) is used here
;  because the demo types programmatically; for real user input the default
;  (#False) is what you want.
;
;  Build: task examples
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

Global gWindow.i = 0
Global gEdit.i = 0
Global gEditHwnd.i = 0

Procedure Pump(ms)
  Protected deadline.q = NowMs() + ms
  Repeat
    WindowEvent()
    PreciseSleep(10)
  Until NowMs() >= deadline
EndProcedure

OpenConsole()

Define title.s = "Talos Macro Demo"
gWindow = OpenWindow(#PB_Any, 210, 230, 420, 180, title,
                     #PB_Window_SystemMenu | #PB_Window_TitleBar)
If Not gWindow
  PrintN("Could not create the demo window.")
  Input()
  End
EndIf

Define hWnd = WindowID(gWindow)
gEdit = StringGadget(#PB_Any, 24, 48, 360, 28, "")
If gEdit
  gEditHwnd = GadgetID(gEdit)
EndIf

WinForceForeground(hWnd)
Pump(200)
SetFocus_(gEditHwnd)
Pump(100)

Define path.s = GetTemporaryDirectory() + "talos_example_macro.bin"
DeleteFile(path)

; Record the synthetic input produced below.
SetMacroRecordInjected(#True)

If Not MacroRecordStart()
  PrintN("MacroRecordStart failed: " + LastErrorString())
  Input()
  End
EndIf

PrintN("Recording...")
PreciseSleep(120)
KeyboardWrite("Talos macro")

; Let the edit control process every queued key message. Clearing it earlier
; would leave half-typed characters in the input queue.
Define deadline.q = NowMs() + 2000
While NowMs() < deadline And Len(ControlGetText(hWnd, gEditHwnd)) < 11
  WindowEvent()
  PreciseSleep(10)
Wend
PreciseSleep(80)

If Not MacroRecordStop(path)
  PrintN("MacroRecordStop failed: " + LastErrorString())
  Input()
  End
EndIf

PrintN("Recorded " + Str(MacroEventCount()) + " events into:")
PrintN("  " + path)

; Clear the control, then replay.
ControlSetText(hWnd, gEditHwnd, "")
deadline = NowMs() + 1000
While NowMs() < deadline And Len(ControlGetText(hWnd, gEditHwnd)) > 0
  WindowEvent()
  PreciseSleep(10)
Wend

If Not MacroPlay(path)
  PrintN("MacroPlay failed: " + LastErrorString())
Else
  ; Playback is synchronous, but the target still has to process the queued
  ; key messages before the control text is complete.
  Pump(1500)
  PrintN("Replayed text: " + ControlGetText(hWnd, gEditHwnd))
EndIf

; The binary format is versioned; MacroPlay() rejects unknown versions.
DeleteFile(path)
SetMacroRecordInjected(#False)

PrintN("")
PrintN("Press Enter to exit.")
Input()

CloseWindow(gWindow)
CloseConsole()
End
