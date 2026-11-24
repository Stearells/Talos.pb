; ============================================================================
;  Benchmark: ImageSearch of a 64x64 template over the primary monitor
;
;  100 iterations against a static capture. The template is cropped from the
;  bottom-right corner, so a match is only found after almost the whole
;  surface has been scanned.
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

XIncludeFile "common.pbi"

OpenConsole("Talos bench: ImageSearch")
TalosInit()
BenchEnvironment()

Define width = ScreenGetWidth()
Define height = ScreenGetHeight()
If width < 128 Or height < 128
  PrintN("desktop is too small for a 64x64 template")
  End 1
EndIf

Define *screen.TalosImage = CaptureScreen(0, 0, width, height)
If Not *screen
  PrintN("capture failed: " + LastErrorString())
  End 1
EndIf

Define *region.TalosImage = CaptureCrop(*screen, width - 64, height - 64, 64, 64)
If Not *region
  PrintN("crop failed: " + LastErrorString())
  FreeCapture(*screen)
  End 1
EndIf
Define *template.TalosTemplate = CreateTemplate(*region)
FreeCapture(*region)
If Not *template
  PrintN("template failed: " + LastErrorString())
  FreeCapture(*screen)
  End 1
EndIf

Define foundX, foundY
If Not ImageSearch(*screen, *template, 0, @foundX, @foundY)
  PrintN("the template is not searchable: " + LastErrorString())
  FreeTemplate(*template)
  FreeCapture(*screen)
  End 1
EndIf
PrintN("surface: " + Str(width) + "x" + Str(height) +
       ", template 64x64 at " + Str(foundX) + "," + Str(foundY))

Define iterations = 100
BenchInit("ImageSearch 64x64 on " + Str(width) + "x" + Str(height), iterations)
Define frequency.d = BenchFrequency()
Define index, started.d
For index = 1 To iterations
  started = BenchClock()
  ImageSearch(*screen, *template, 0, @foundX, @foundY)
  BenchAdd(started, frequency)
Next

BenchReport()
FreeTemplate(*template)
FreeCapture(*screen)
