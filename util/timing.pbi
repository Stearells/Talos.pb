; ============================================================================
;  Talos.pb - timing primitives
; ============================================================================

Procedure InitTiming()
  If Not gTimingReady
    QueryPerformanceFrequency_(@gQpcFrequency)
    If gQpcFrequency <= 0
      gQpcFrequency = 1000
    EndIf
    QueryPerformanceCounter_(@gQpcStart)
    gTimingReady = #True
  EndIf
EndProcedure

Procedure.q NowMs()
  Protected counter.q
  InitTiming()
  QueryPerformanceCounter_(@counter)
  ProcedureReturn (counter - gQpcStart) * 1000 / gQpcFrequency
EndProcedure

Procedure.i PreciseSleep(ms)
  If ms <= 0
    ProcedureReturn Bool(gAbort = #False)
  EndIf

  Protected deadline.q = NowMs() + ms
  Protected remaining.q

  Repeat
    If gAbort
      ProcedureReturn #False
    EndIf
    remaining = deadline - NowMs()
    If remaining <= 0
      Break
    EndIf
    If remaining > 4
      Delay(1)
    Else
      Delay(0)
    EndIf
  ForEver

  ProcedureReturn #True
EndProcedure
