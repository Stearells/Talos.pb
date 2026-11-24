; ============================================================================
;  Benchmark: CaptureScreen of a 640x480 region
;
;  1000 capture + release cycles. Only the capture is measured; releasing the
;  surface happens after the sample is taken.
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

XIncludeFile "common.pbi"

OpenConsole("Talos bench: CaptureScreen")
TalosInit()
BenchEnvironment()

Define width = 640
Define height = 480
If ScreenGetWidth() < width Or ScreenGetHeight() < height
  width = ScreenGetWidth() / 2
  height = ScreenGetHeight() / 2
EndIf
PrintN("region: " + Str(width) + "x" + Str(height))

Define iterations = 1000
BenchInit("CaptureScreen " + Str(width) + "x" + Str(height), iterations)
Define frequency.d = BenchFrequency()
Define index, started.d
Define *capture.TalosImage

For index = 1 To iterations
  started = BenchClock()
  *capture = CaptureScreen(0, 0, width, height)
  BenchAdd(started, frequency)
  If Not *capture
    PrintN("capture failed at iteration " + Str(index) + ": " + LastErrorString())
    Break
  EndIf
  FreeCapture(*capture)
Next

BenchReport()
