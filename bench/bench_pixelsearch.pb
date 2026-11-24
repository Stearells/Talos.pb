; ============================================================================
;  Benchmark: PixelSearch over the primary monitor
;
;  1000 iterations on a static 1920x1080 (or current) capture. The color is
;  chosen so that it is absent from the capture, which forces a full scan.
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

XIncludeFile "common.pbi"

OpenConsole("Talos bench: PixelSearch")
TalosInit()
BenchEnvironment()

Define width = ScreenGetWidth()
Define height = ScreenGetHeight()
Define *screen.TalosImage = CaptureScreen(0, 0, width, height)
If Not *screen
  PrintN("capture failed: " + LastErrorString())
  End 1
EndIf
PrintN("surface: " + Str(width) + "x" + Str(height))

; Pick a color that is not present, so every iteration scans the whole surface.
Define color = $FF00FF
Define candidates = 4
Define attempt, hitX, hitY
For attempt = 1 To candidates
  If Not PixelSearch(*screen, color, 0, @hitX, @hitY)
    Break
  EndIf
  color = color ! $000101
Next
PrintN("color: " + RSet(Hex(color), 6, "0") +
       " (absent: " + Str(Bool(Not PixelSearch(*screen, color, 0, @hitX, @hitY))) + ")")

Define iterations = 1000
BenchInit("PixelSearch " + Str(width) + "x" + Str(height), iterations)
Define frequency.d = BenchFrequency()
Define index, started.d
For index = 1 To iterations
  started = BenchClock()
  PixelSearch(*screen, color, 0, @hitX, @hitY)
  BenchAdd(started, frequency)
Next

BenchReport()
FreeCapture(*screen)
