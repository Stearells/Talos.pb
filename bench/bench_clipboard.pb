; ============================================================================
;  Benchmark: ClipboardSetImage + ClipboardGetImage
;
;  100 round trips of a 320x200 surface. Both calls are measured together,
;  because the interesting cost is the full hand-off to the Windows clipboard
;  and back. The clipboard is cleared at the end.
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

XIncludeFile "common.pbi"

OpenConsole("Talos bench: Clipboard image")
TalosInit()
BenchEnvironment()

Define width = 320
Define height = 200
Define *image.TalosImage = CaptureCreate(width, height)
If Not *image
  PrintN("surface failed: " + LastErrorString())
  End 1
EndIf
CaptureFill(*image, $336699)
SetPixelAt(*image, 0, 0, $FF0000)

Define iterations = 100
BenchInit("Clipboard image 320x200", iterations)
Define frequency.d = BenchFrequency()
Define index, started.d
Define *back.TalosImage

For index = 1 To iterations
  started = BenchClock()
  ClipboardSetImage(*image)
  *back = ClipboardGetImage()
  BenchAdd(started, frequency)

  If Not *back
    PrintN("round trip failed at iteration " + Str(index) + ": " + LastErrorString())
    Break
  EndIf
  If index = 1
    If CaptureWidth(*back) <> width Or CaptureHeight(*back) <> height
      PrintN("unexpected size after round trip")
    EndIf
  EndIf
  FreeCapture(*back)
Next

BenchReport()

ClipboardClear()
FreeCapture(*image)
