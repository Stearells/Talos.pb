; ============================================================================
;  Talos.pb - example 04: wait for windows
;
;  Shows the two most common waits:
;
;    * WaitWindow()      - blocks until a matching window exists (or times out)
;    * WaitWindowClose() - blocks until no matching window exists
;
;  Every wait is interruptible through RequestAbort().
;
;  Build: task examples
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

OpenConsole()

Define title.s = "Talos Wait Demo"
Define window = OpenWindow(#PB_Any, 190, 210, 360, 180, title,
                           #PB_Window_SystemMenu | #PB_Window_TitleBar)
If Not window
  PrintN("Could not create the demo window.")
  Input()
  End
EndIf

Define hWnd = WindowID(window)
PrintN("Demo window created (handle " + Hex(hWnd) + ").")

; WaitWindow() returns the handle as soon as the window matches.
Define found = WaitWindow(title, 2000)
If found
  PrintN("WaitWindow found the window.")
Else
  PrintN("WaitWindow failed: " + LastErrorString())
EndIf

; A timeout is reported through the unified error state.
PrintN("Waiting 300 ms for a window that does not exist...")
If WaitWindow("Talos window that never appears", 300) = 0
  PrintN("Expected timeout: " + LastErrorString())
EndIf

; Close the window and wait until it is really gone. The close is posted,
; so the message queue has to be pumped while we wait.
PrintN("Closing the window and waiting for it to disappear...")
WinClose(hWnd)

Define deadline.q = NowMs() + 2000
Repeat
  If WindowEvent() = #PB_Event_CloseWindow
    CloseWindow(EventWindow())
  EndIf
  PreciseSleep(10)
Until NowMs() >= deadline

If WaitWindowClose(title, 1500)
  PrintN("WaitWindowClose succeeded.")
Else
  PrintN("WaitWindowClose failed: " + LastErrorString())
EndIf

If IsWindow_(hWnd)
  CloseWindow(window)
EndIf

PrintN("")
PrintN("Press Enter to exit.")
Input()

CloseConsole()
End
