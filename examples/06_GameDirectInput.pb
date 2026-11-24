; ============================================================================
;  Talos.pb - example 06: DirectInput-style input
;
;  Demonstrates the primitives that games and DirectInput-based software
;  usually need:
;
;    * relative mouse movement (MouseMoveRelative)
;    * smooth, human-like movement (MouseMoveBezier)
;    * scan-code key presses (KeyboardPressDirect)
;    * held keys (KeyboardDown / KeyboardUp)
;    * key combinations (KeyboardHotKey)
;
;  The demo window keeps the input harmless; nothing outside it is changed.
;
;  Build: task examples
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

Global gWindow.i = 0

Procedure Pump(ms)
  Protected deadline.q = NowMs() + ms
  Repeat
    WindowEvent()
    PreciseSleep(10)
  Until NowMs() >= deadline
EndProcedure

OpenConsole()

Define title.s = "Talos DirectInput Demo"
gWindow = OpenWindow(#PB_Any, 230, 250, 420, 220, title,
                     #PB_Window_SystemMenu | #PB_Window_TitleBar)
If Not gWindow
  PrintN("Could not create the demo window.")
  Input()
  End
EndIf

Define hWnd = WindowID(gWindow)
WinForceForeground(hWnd)
Pump(200)

; Remember the cursor so the demo can put it back.
Define saved.TalosPoint
MousePos(@saved)

PrintN("Sending relative mouse movement...")
Define index
For index = 1 To 12
  If Not MouseMoveRelative(6, 2)
    PrintN("MouseMoveRelative failed: " + LastErrorString())
    Break
  EndIf
  PreciseSleep(15)
Next

PrintN("Sending a bezier movement back...")
MouseMoveBezier(saved\x, saved\y, 24, 1)

PrintN("Sending scan-code keys (F13 and Space)...")
KeyboardPressDirect(#VK_F13)
KeyboardPressDirect(#VK_SPACE)

PrintN("Holding F14 for 120 ms...")
KeyboardDown(#VK_F14)
PrintN("  KeyboardIsPressed(F14) = " + Str(KeyboardIsPressed(#VK_F14)))
PreciseSleep(120)
KeyboardUp(#VK_F14)

PrintN("Sending Ctrl+F15...")
KeyboardHotKey(#VK_CONTROL, #VK_F15)

MouseJump(saved\x, saved\y)

PrintN("Done. Closing in 1 second...")
Pump(1000)

CloseWindow(gWindow)
CloseConsole()
End
