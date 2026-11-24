; ============================================================================
;  Talos.pb - example 02: find a pixel and click it
;
;  Opens a window with a colored image, captures the client area, searches
;  for the green rectangle with PixelSearch() and clicks its center with
;  MouseClickAt(). Coordinates are converted from the capture back to the
;  desktop, which is the usual pattern for automation scripts.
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

Define title.s = "Talos Pixel Demo"
gWindow = OpenWindow(#PB_Any, 150, 170, 380, 230, title,
                     #PB_Window_SystemMenu | #PB_Window_TitleBar)
If Not gWindow
  PrintN("Could not create the demo window.")
  Input()
  End
EndIf

Define hWnd = WindowID(gWindow)

; A calm background with one distinctive green block.
Define image = CreateImage(#PB_Any, 96, 72, 24)
If Not image
  PrintN("Could not create the demo image.")
  Input()
  End
EndIf

StartDrawing(ImageOutput(image))
Box(0, 0, 96, 72, RGB(34, 40, 48))
Box(8, 8, 40, 24, RGB(30, 220, 90))
StopDrawing()

ImageGadget(#PB_Any, 32, 48, 96, 72, ImageID(image))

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
  Input()
  End
EndIf

Define foundX, foundY
Define color = $1EDC5A                       ; RGB(30, 220, 90)
If PixelSearch(*grab, color, 8, @foundX, @foundY)
  PrintN("Pixel found in the capture at " + Str(foundX) + ", " + Str(foundY))

  ; The capture starts at the client area origin, so add that origin back.
  Define screenX = client\x + foundX + 16
  Define screenY = client\y + foundY + 8
  PrintN("Clicking the desktop position " + Str(screenX) + ", " + Str(screenY))

  If MouseClickAt(screenX, screenY, #MOUSE_LEFT, #CLICK_JUMP)
    PrintN("Click sent through SendInput.")
  Else
    PrintN("MouseClickAt failed: " + LastErrorString())
  EndIf
Else
  PrintN("PixelSearch failed: " + LastErrorString())
EndIf

FreeCapture(*grab)

PrintN("Closing in 1.5 seconds...")
Pump(1500)

CloseWindow(gWindow)
CloseConsole()
End
