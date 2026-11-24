; ============================================================================
;  Benchmark: MouseMove over 500 pixels
;
;  100 iterations, each moving the cursor 500 pixels horizontally. The cursor
;  is teleported back to the start before every iteration (not measured) and
;  restored at the end. MouseMove paces itself at the configured frame rate,
;  so the numbers include the pacing delay by design.
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

XIncludeFile "common.pbi"

OpenConsole("Talos bench: MouseMove")
TalosInit()
BenchEnvironment()

Define desktop.TalosRect
ScreenGetRect(@desktop)

Define start.TalosPoint
MousePos(@start)

Define distance = 500
Define leftX = start\x
If leftX + distance > desktop\x + desktop\width - 1
  leftX = desktop\x + desktop\width - 1 - distance
EndIf
If leftX < desktop\x
  leftX = desktop\x
EndIf

Define y = start\y
If y < desktop\y + 1 Or y > desktop\y + desktop\height - 2
  y = desktop\y + desktop\height / 2
EndIf

Define rightX = leftX + distance
PrintN("path: " + Str(leftX) + "," + Str(y) + " -> " + Str(rightX) + "," + Str(y))

Define iterations = 100
BenchInit("MouseMove 500 px", iterations)
Define frequency.d = BenchFrequency()
Define index, started.d

For index = 1 To iterations
  ; Start from the left edge every time, so every sample covers 500 px.
  MouseJump(leftX, y)
  started = BenchClock()
  MouseMove(rightX, y)
  BenchAdd(started, frequency)
Next

BenchReport()

; Leave the desktop as we found it.
MouseJump(start\x, start\y)
