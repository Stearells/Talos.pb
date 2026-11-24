; ============================================================================
;  Talos.pb - test window support
;
;  Creates a real top-level window with controls so that window, control,
;  capture and input tests can run against a window owned by the test process.
; ============================================================================

Global gTestTitle$        = "Talos Unit Test Window"
Global gTestWindow.i      = 0
Global gTestHwnd.i        = 0
Global gTestEdit.i        = 0
Global gTestEditHwnd.i    = 0
Global gTestButton.i      = 0
Global gTestButtonHwnd.i  = 0
Global gTestImage.i       = 0
Global gTestImageGadget.i = 0
Global gTestImageHwnd.i   = 0
Global gCursorSaved.i     = #False
Global gSavedCursor.TalosPoint

Declare TestWindowCreate()
Declare TestWindowPump(ms)
Declare TestCursorSave()
Declare TestCursorRestore()
Declare TestFocusEdit()
Declare TestClearEdit()

Procedure TestWindowCreate()
  If gTestWindow <> 0
    ProcedureReturn #True
  EndIf

  gTestWindow = OpenWindow(#PB_Any, 140, 140, 480, 320, gTestTitle$,
                           #PB_Window_SystemMenu | #PB_Window_TitleBar)
  If Not gTestWindow
    ProcedureReturn #False
  EndIf

  gTestHwnd = WindowID(gTestWindow)

  gTestEdit = StringGadget(#PB_Any, 20, 20, 300, 26, "")
  If gTestEdit
    gTestEditHwnd = GadgetID(gTestEdit)
  EndIf

  gTestButton = ButtonGadget(#PB_Any, 20, 70, 140, 32, "Talos Button")
  If gTestButton
    gTestButtonHwnd = GadgetID(gTestButton)
  EndIf

  ; A static, colorful image used as a template for WaitImage().
  gTestImage = CreateImage(#PB_Any, 48, 36, 32)
  If gTestImage
    StartDrawing(ImageOutput(gTestImage))
    Define px, py
    For py = 0 To 35
      For px = 0 To 47
        Plot(px, py, RGB((px * 7 + 13) & $FF, (py * 11 + 29) & $FF, (px * py + 41) & $FF))
      Next
    Next
    StopDrawing()

    gTestImageGadget = ImageGadget(#PB_Any, 220, 150, 48, 36, ImageID(gTestImage))
    If gTestImageGadget
      gTestImageHwnd = GadgetID(gTestImageGadget)
    EndIf
  EndIf

  TestWindowPump(150)
  ProcedureReturn #True
EndProcedure

Procedure TestWindowPump(ms)
  Protected deadline.q = NowMs() + ms
  Repeat
    Protected event = WindowEvent()
    If event = 0
      Delay(1)
    ElseIf event = #PB_Event_CloseWindow
      ; WinClose() posts WM_CLOSE; finish the close for the test window.
      CloseWindow(EventWindow())
    EndIf
  Until NowMs() >= deadline
EndProcedure

Procedure TestCursorSave()
  If MousePos(@gSavedCursor)
    gCursorSaved = #True
  Else
    gCursorSaved = #False
  EndIf
EndProcedure

Procedure TestCursorRestore()
  If gCursorSaved
    MouseJump(gSavedCursor\x, gSavedCursor\y)
    gCursorSaved = #False
  EndIf
EndProcedure

Procedure TestFocusEdit()
  WinForceForeground(gTestHwnd)
  TestWindowPump(200)
  SetFocus_(gTestEditHwnd)
  TestWindowPump(80)
EndProcedure

Procedure TestClearEdit()
  ControlSetText(gTestHwnd, gTestEditHwnd, "")
  TestWindowPump(40)
EndProcedure
