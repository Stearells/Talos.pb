; ============================================================================
;  Talos.pb - pixel search (buffer based)
; ============================================================================

Procedure.i PixelSearchRegion(*img.TalosImage, x, y, width, height, color, tolerance, *outX.Integer, *outY.Integer, stepSize = 1, variation = -1)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  If tolerance < 0 Or tolerance > 255 Or variation < -1 Or variation > 765
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If stepSize < 1
    stepSize = 1
  EndIf
  If width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  ; Clip the window to the surface.
  If x < 0
    width + x
    x = 0
  EndIf
  If y < 0
    height + y
    y = 0
  EndIf
  If x + width > *img\width
    width = *img\width - x
  EndIf
  If y + height > *img\height
    height = *img\height - y
  EndIf
  If width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf

  Protected targetR = (color >> 16) & $FF
  Protected targetG = (color >> 8) & $FF
  Protected targetB = color & $FF
  Protected packedTarget = color & $FFFFFF
  Protected exactOnly = Bool(tolerance = 0 And variation < 0)
  Protected bLow = targetB - tolerance
  Protected bHigh = targetB + tolerance
  Protected gLow = targetG - tolerance
  Protected gHigh = targetG + tolerance
  Protected rLow = targetR - tolerance
  Protected rHigh = targetR + tolerance

  Protected stride = *img\stride
  Protected xEnd = x + width
  Protected row, column
  Protected *pixel.Long
  Protected current.l
  Protected r, g, b

  For row = y To y + height - 1
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
    *pixel = *img\pixels + row * stride + x * 4
    column = x
    While column < xEnd
      current = *pixel\l

      If exactOnly
        If (current & $FFFFFF) = packedTarget
          If *outX.Integer
            *outX\i = column
          EndIf
          If *outY.Integer
            *outY\i = row
          EndIf
          ClearError()
          ProcedureReturn #True
        EndIf
      Else
        b = current & $FF
        If b >= bLow And b <= bHigh
          g = (current >> 8) & $FF
          If g >= gLow And g <= gHigh
            r = (current >> 16) & $FF
            If r >= rLow And r <= rHigh
              If variation < 0 Or (Abs(r - targetR) + Abs(g - targetG) + Abs(b - targetB)) <= variation
                If *outX.Integer
                  *outX\i = column
                EndIf
                If *outY.Integer
                  *outY\i = row
                EndIf
                ClearError()
                ProcedureReturn #True
              EndIf
            EndIf
          EndIf
        EndIf
      EndIf

      *pixel + stepSize * 4
      column + stepSize
    Wend
  Next

  ProcedureReturn SetError(#ERR_NOT_FOUND)
EndProcedure

Procedure.i PixelSearch(*img.TalosImage, color, tolerance, *outX.Integer, *outY.Integer, stepSize = 1, variation = -1)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  ProcedureReturn PixelSearchRegion(*img, 0, 0, *img\width, *img\height, color, tolerance, *outX.Integer, *outY.Integer, stepSize, variation)
EndProcedure

Procedure.i PixelSearchAll(*img.TalosImage, color, tolerance, List hits.TalosHit(), stepSize = 1, variation = -1, maxHits = 0)
  If Not CaptureIsValid(*img)
    ProcedureReturn -1
  EndIf
  If tolerance < 0 Or tolerance > 255 Or variation < -1 Or variation > 765 Or maxHits < 0
    SetError(#ERR_INVALID_PARAM)
    ProcedureReturn -1
  EndIf
  If stepSize < 1
    stepSize = 1
  EndIf

  ClearList(hits())

  Protected targetR = (color >> 16) & $FF
  Protected targetG = (color >> 8) & $FF
  Protected targetB = color & $FF
  Protected packedTarget = color & $FFFFFF
  Protected exactOnly = Bool(tolerance = 0 And variation < 0)
  Protected bLow = targetB - tolerance
  Protected bHigh = targetB + tolerance
  Protected gLow = targetG - tolerance
  Protected gHigh = targetG + tolerance
  Protected rLow = targetR - tolerance
  Protected rHigh = targetR + tolerance
  Protected stride = *img\stride
  Protected row, column
  Protected *pixel.Long
  Protected current.l
  Protected r, g, b
  Protected count = 0

  For row = 0 To *img\height - 1
    If gAbort
      SetError(#ERR_ABORTED)
      ProcedureReturn -1
    EndIf

    *pixel = *img\pixels + row * stride
    column = 0
    While column < *img\width
      current = *pixel\l

      If exactOnly
        If (current & $FFFFFF) = packedTarget
          AddElement(hits())
          hits()\x = column
          hits()\y = row
          hits()\width = 1
          hits()\height = 1
          hits()\score = 100.0
          hits()\index = 0
          count + 1
          If maxHits > 0 And count >= maxHits
            ClearError()
            ProcedureReturn count
          EndIf
        EndIf
      Else
        b = current & $FF
        If b >= bLow And b <= bHigh
          g = (current >> 8) & $FF
          If g >= gLow And g <= gHigh
            r = (current >> 16) & $FF
            If r >= rLow And r <= rHigh
              If variation < 0 Or (Abs(r - targetR) + Abs(g - targetG) + Abs(b - targetB)) <= variation
                AddElement(hits())
                hits()\x = column
                hits()\y = row
                hits()\width = 1
                hits()\height = 1
                hits()\score = 100.0
                hits()\index = 0
                count + 1
                If maxHits > 0 And count >= maxHits
                  ClearError()
                  ProcedureReturn count
                EndIf
              EndIf
            EndIf
          EndIf
        EndIf
      EndIf

      *pixel + stepSize * 4
      column + stepSize
    Wend
  Next

  If count = 0
    SetError(#ERR_NOT_FOUND)
  Else
    ClearError()
  EndIf
  ProcedureReturn count
EndProcedure

Procedure.i PixelSearchAny(*img.TalosImage, Array colors.l(1), tolerance, *outX.Integer, *outY.Integer, *outColorIndex.Integer = 0, stepSize = 1, variation = -1)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  If tolerance < 0 Or tolerance > 255 Or variation < -1 Or variation > 765
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If ArraySize(colors()) < 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If stepSize < 1
    stepSize = 1
  EndIf

  Protected colorCount = ArraySize(colors()) + 1
  Protected exactOnly = Bool(tolerance = 0 And variation < 0)
  Protected index

  Dim packedColors.l(colorCount - 1)
  Dim targetR.i(colorCount - 1)
  Dim targetG.i(colorCount - 1)
  Dim targetB.i(colorCount - 1)
  Dim bLow.i(colorCount - 1)
  Dim bHigh.i(colorCount - 1)
  Dim gLow.i(colorCount - 1)
  Dim gHigh.i(colorCount - 1)
  Dim rLow.i(colorCount - 1)
  Dim rHigh.i(colorCount - 1)

  For index = 0 To colorCount - 1
    packedColors(index) = colors(index) & $FFFFFF
    targetR(index) = (colors(index) >> 16) & $FF
    targetG(index) = (colors(index) >> 8) & $FF
    targetB(index) = colors(index) & $FF
    bLow(index) = targetB(index) - tolerance
    bHigh(index) = targetB(index) + tolerance
    gLow(index) = targetG(index) - tolerance
    gHigh(index) = targetG(index) + tolerance
    rLow(index) = targetR(index) - tolerance
    rHigh(index) = targetR(index) + tolerance
  Next

  Protected stride = *img\stride
  Protected row, column
  Protected *pixel.Long
  Protected current.l
  Protected r, g, b

  For row = 0 To *img\height - 1
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    *pixel = *img\pixels + row * stride
    column = 0
    While column < *img\width
      current = *pixel\l

      If exactOnly
        current = current & $FFFFFF
        For index = 0 To colorCount - 1
          If current = packedColors(index)
            If *outX.Integer
              *outX\i = column
            EndIf
            If *outY.Integer
              *outY\i = row
            EndIf
            If *outColorIndex.Integer
              *outColorIndex\i = index
            EndIf
            ClearError()
            ProcedureReturn #True
          EndIf
        Next
      Else
        b = current & $FF
        g = (current >> 8) & $FF
        r = (current >> 16) & $FF

        For index = 0 To colorCount - 1
          If b >= bLow(index) And b <= bHigh(index)
            If g >= gLow(index) And g <= gHigh(index)
              If r >= rLow(index) And r <= rHigh(index)
                If variation < 0 Or (Abs(r - targetR(index)) + Abs(g - targetG(index)) + Abs(b - targetB(index))) <= variation
                  If *outX.Integer
                    *outX\i = column
                  EndIf
                  If *outY.Integer
                    *outY\i = row
                  EndIf
                  If *outColorIndex.Integer
                    *outColorIndex\i = index
                  EndIf
                  ClearError()
                  ProcedureReturn #True
                EndIf
              EndIf
            EndIf
          EndIf
        Next
      EndIf

      *pixel + stepSize * 4
      column + stepSize
    Wend
  Next

  ProcedureReturn SetError(#ERR_NOT_FOUND)
EndProcedure
