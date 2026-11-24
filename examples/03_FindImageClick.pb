; ============================================================================
;  Talos.pb - example 03: find an image and click it
;
;  Creates a colorful reference image, shows it in a window, builds a
;  template from it and searches the captured window client area with
;  ImageSearch(). On success the found position is clicked.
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

Define title.s = "Talos Image Demo"
gWindow = OpenWindow(#PB_Any, 170, 190, 420, 260, title,
                     #PB_Window_SystemMenu | #PB_Window_TitleBar)
If Not gWindow
  PrintN("Could not create the demo window.")
  Input()
  End
EndIf

Define hWnd = WindowID(gWindow)

; A deterministic pattern with many distinct colors.
Define image = CreateImage(#PB_Any, 64, 48, 24)
If Not image
  PrintN("Could not create the demo image.")
  Input()
  End
EndIf

Define x, y
StartDrawing(ImageOutput(image))
Box(0, 0, 64, 48, RGB(20, 24, 30))
For y = 0 To 47
  For x = 0 To 63
    Plot(x, y, RGB((x * 5 + 17) & $FF, (y * 9 + 31) & $FF, ((x + y) * 7 + 11) & $FF))
  Next
Next
StopDrawing()

ImageGadget(#PB_Any, 60, 70, 64, 48, ImageID(image))

Define *template.TalosTemplate = LoadTemplateFromImage(image)
If Not *template
  PrintN("LoadTemplateFromImage failed: " + LastErrorString())
  Input()
  End
EndIf

WinForceForeground(hWnd)
Pump(400)

Define client.TalosRect
If Not WinGetClientRect(hWnd, @client)
  PrintN("WinGetClientRect failed: " + LastErrorString())
  Input()
  End
EndIf

Define *grab.TalosImage = CaptureWindowClient(hWnd)
If Not *grab
  PrintN("CaptureWindowClient failed: " + LastErrorString())
  FreeTemplate(*template)
  Input()
  End
EndIf

Define foundX, foundY
Define score.f
If ImageSearch(*grab, *template, 8, @foundX, @foundY, 100.0, @score)
  PrintN("Image found at " + Str(foundX) + ", " + Str(foundY) +
         " (score " + StrF(score, 1) + "%)")

  Define screenX = client\x + foundX + 32
  Define screenY = client\y + foundY + 24
  If MouseClickAt(screenX, screenY, #MOUSE_LEFT, #CLICK_JUMP)
    PrintN("Clicked " + Str(screenX) + ", " + Str(screenY) + ".")
  Else
    PrintN("MouseClickAt failed: " + LastErrorString())
  EndIf
Else
  PrintN("ImageSearch failed: " + LastErrorString())
EndIf

FreeCapture(*grab)
FreeTemplate(*template)

PrintN("Closing in 1.5 seconds...")
Pump(1500)

CloseWindow(gWindow)
CloseConsole()
End
