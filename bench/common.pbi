; ============================================================================
;  Talos.pb - benchmark helpers
;
;  Included by every bench/ program. Samples are collected in milliseconds and
;  reported as min / p50 / p95 / p99 / max / mean.
; ============================================================================

Global gBenchTitle.s = ""
Global gBenchCount.i = 0
Global Dim gBenchSamples.d(0)

Procedure BenchInit(title.s, expectedCount)
  gBenchTitle = title
  gBenchCount = 0
  If expectedCount < 1
    expectedCount = 1
  EndIf
  ReDim gBenchSamples(expectedCount)
EndProcedure

; Returns a high resolution timestamp in seconds.
Procedure.d BenchClock()
  Protected counter.q
  QueryPerformanceCounter_(@counter)
  ProcedureReturn counter
EndProcedure

Procedure.d BenchFrequency()
  Protected frequency.q
  QueryPerformanceFrequency_(@frequency)
  If frequency <= 0
    frequency = 1000
  EndIf
  ProcedureReturn frequency
EndProcedure

; Measures one call of the code between BenchClock() samples.
Procedure BenchAdd(started.d, frequency.d)
  Protected elapsed.d = (BenchClock() - started) / frequency * 1000.0
  If gBenchCount <= ArraySize(gBenchSamples())
    gBenchSamples(gBenchCount) = elapsed
    gBenchCount + 1
  EndIf
EndProcedure

Procedure.d BenchPercentile(percent.d)
  If gBenchCount <= 0
    ProcedureReturn 0.0
  EndIf

  SortArray(gBenchSamples(), #PB_Sort_Ascending, 0, gBenchCount - 1)
  Protected index = Int((gBenchCount - 1) * percent + 0.5)
  If index < 0
    index = 0
  EndIf
  If index >= gBenchCount
    index = gBenchCount - 1
  EndIf
  ProcedureReturn gBenchSamples(index)
EndProcedure

Procedure BenchReport()
  If gBenchCount <= 0
    PrintN(gBenchTitle + ": no samples")
    ProcedureReturn
  EndIf

  Protected total.d
  Protected index
  Protected minimum.d = gBenchSamples(0)
  Protected maximum.d = gBenchSamples(0)
  For index = 0 To gBenchCount - 1
    total + gBenchSamples(index)
    If gBenchSamples(index) < minimum
      minimum = gBenchSamples(index)
    EndIf
    If gBenchSamples(index) > maximum
      maximum = gBenchSamples(index)
    EndIf
  Next

  Protected mean.d = total / gBenchCount
  Protected p50.d = BenchPercentile(0.50)
  Protected p95.d = BenchPercentile(0.95)
  Protected p99.d = BenchPercentile(0.99)

  PrintN(RSet(gBenchTitle, 38) +
         " n=" + Str(gBenchCount) +
         "  min=" + RSet(StrD(minimum, 3), 8) +
         "  p50=" + RSet(StrD(p50, 3), 8) +
         "  p95=" + RSet(StrD(p95, 3), 8) +
         "  p99=" + RSet(StrD(p99, 3), 8) +
         "  max=" + RSet(StrD(maximum, 3), 8) +
         "  mean=" + RSet(StrD(mean, 3), 8) + " ms")
EndProcedure

; Prints the environment every benchmark depends on, so results stay meaningful
; when they are compared across machines.
Procedure BenchEnvironment()
  PrintN("environment: desktop " + Str(ScreenGetWidth()) + "x" + Str(ScreenGetHeight()) +
         ", monitors " + Str(ScreenCount()) +
         ", dpi scale " + StrD(GetDpiScale(), 2) +
         ", awareness " + Str(GetDpiAwareness()) +
         ", pb " + Str(#PB_Compiler_Version))
EndProcedure
