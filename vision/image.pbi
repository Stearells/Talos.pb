; ============================================================================
;  Talos.pb - template matching
; ============================================================================

; Probe offsets depend on the haystack stride, so they are rebuilt for every
; search. Positions and expected colors live in the template and are computed
; only once, when the template is created.
Global Dim gProbeOffset.i(15)

Procedure.i AddProbePosition(Array probeX.i(1), Array probeY.i(1), count, x, y)
  Protected index
  For index = 0 To count - 1
    If probeX(index) = x And probeY(index) = y
      ProcedureReturn count
    EndIf
  Next
  probeX(count) = x
  probeY(count) = y
  ProcedureReturn count + 1
EndProcedure

; Chooses up to 16 template pixels that reject non-matching positions as early
; as possible. Rare colors make the strongest probes: a pixel whose color occurs
; once in a template rejects almost every candidate, while a pixel on a flat
; background rejects nothing. Masked pixels are skipped because they are not
; compared at all.
Procedure PrepareProbes(*tpl.TalosTemplate)
  Protected width = *tpl\width
  Protected height = *tpl\height
  Protected area = width * height

  Protected count = 0
  Protected index, row, column
  Protected x, y
  Protected *pixel.Long
  Protected *scan.Long
  Protected *tplRow.Long
  Protected color.l
  Protected matches
  Protected best, bestRank
  Protected outCount = 0
  Protected found
  Protected Dim probeX.i(31)
  Protected Dim probeY.i(31)
  Protected Dim probeRank.i(31)
  Protected Dim probeColor.l(31)
  Protected Dim probeActive.i(31)
  Protected Dim probeUsed.i(31)

  count = AddProbePosition(probeX(), probeY(), count, 0, 0)
  count = AddProbePosition(probeX(), probeY(), count, width - 1, 0)
  count = AddProbePosition(probeX(), probeY(), count, 0, height - 1)
  count = AddProbePosition(probeX(), probeY(), count, width - 1, height - 1)
  count = AddProbePosition(probeX(), probeY(), count, width / 2, height / 2)

  For index = 5 To 23
    x = (index * 37 + 11) % width
    y = (index * 53 + 7) % height
    count = AddProbePosition(probeX(), probeY(), count, x, y)
  Next

  For index = 0 To count - 1
    *pixel = *tpl\pixels + probeY(index) * *tpl\stride + probeX(index) * 4
    color = *pixel\l & $FFFFFF
    probeColor(index) = color

    If *tpl\useMask And color = *tpl\maskColor
      probeActive(index) = #False
    Else
      probeActive(index) = #True
      ; Counting colors costs one pass over the template; skip it for very
      ; large templates where the setup would dominate the search itself.
      If area <= 65536
        matches = 0
        For row = 0 To height - 1
          *scan = *tpl\pixels + row * *tpl\stride
          For column = 0 To width - 1
            If (*scan\l & $FFFFFF) = color
              matches + 1
            EndIf
            *scan + 4
          Next
        Next
        probeRank(index) = matches
      EndIf
    EndIf
  Next

  ; Selection sort by rank: the rarest color becomes probe 0.
  While outCount < 16
    best = -1
    bestRank = 0
    For index = 0 To count - 1
      If probeActive(index) And Not probeUsed(index)
        If best < 0 Or probeRank(index) < bestRank
          best = index
          bestRank = probeRank(index)
        EndIf
      EndIf
    Next
    If best < 0
      Break
    EndIf
    probeUsed(best) = #True
    *tpl\probeX[outCount] = probeX(best)
    *tpl\probeY[outCount] = probeY(best)
    *tpl\probeColor[outCount] = probeColor(best)
    outCount + 1
  Wend

  ; A template can be almost entirely masked; fall back to its first opaque
  ; pixel so at least one probe stays meaningful.
  If outCount = 0
    found = #False
    row = 0
    While row < height And Not found
      *tplRow = *tpl\pixels + row * *tpl\stride
      column = 0
      While column < width
        If Not *tpl\useMask Or ((*tplRow\l & $FFFFFF) <> *tpl\maskColor)
          *tpl\probeX[0] = column
          *tpl\probeY[0] = row
          *tpl\probeColor[0] = *tplRow\l & $FFFFFF
          outCount = 1
          found = #True
          Break
        EndIf
        *tplRow + 4
        column + 1
      Wend
      row + 1
    Wend
  EndIf

  *tpl\probeCount = outCount
EndProcedure

Procedure PrepareProbeOffsets(*tpl.TalosTemplate, stride)
  Protected index
  For index = 0 To *tpl\probeCount - 1
    gProbeOffset(index) = *tpl\probeY[index] * stride + *tpl\probeX[index] * 4
  Next
EndProcedure

Procedure.i GetDefaultMaskColor()
  ProcedureReturn gMaskColor
EndProcedure

Procedure.i SetDefaultMaskColor(color)
  If color < 0 Or color > $FFFFFF
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  Protected previous = gMaskColor
  gMaskColor = color
  ClearError()
  ProcedureReturn previous
EndProcedure

Procedure.i TemplateFromMemory(*pixels, width, height, stride, maskColor)
  If Not *pixels Or width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If stride <= 0
    stride = width * 4
  EndIf

  If maskColor = #MASK_DEFAULT
    maskColor = gMaskColor
  EndIf

  Protected *tpl.TalosTemplate = AllocateStructure(TalosTemplate)
  If Not *tpl
    ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
  EndIf

  *tpl\pixels = AllocateMemory(width * height * 4)
  If Not *tpl\pixels
    FreeStructure(*tpl)
    ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
  EndIf

  *tpl\signature = #TALOS_TEMPLATE_SIG
  *tpl\width = width
  *tpl\height = height
  *tpl\stride = width * 4
  *tpl\image = 0

  If maskColor = #MASK_NONE
    *tpl\useMask = #False
    *tpl\maskColor = 0
  Else
    *tpl\useMask = #True
    *tpl\maskColor = maskColor & $FFFFFF
  EndIf

  Protected row, column
  Protected *source.Long
  Protected *destination.Long
  Protected opaque = 0

  For row = 0 To height - 1
    *source = *pixels + row * stride
    *destination = *tpl\pixels + row * *tpl\stride
    For column = 0 To width - 1
      *destination\l = *source\l
      If Not *tpl\useMask Or (*source\l & $FFFFFF) <> *tpl\maskColor
        opaque + 1
      EndIf
      *source + 4
      *destination + 4
    Next
  Next

  If opaque = 0
    FreeTemplate(*tpl)
    ProcedureReturn SetError(#ERR_TEMPLATE)
  EndIf

  *tpl\opaquePixels = opaque
  PrepareProbes(*tpl)
  ClearError()
  ProcedureReturn *tpl
EndProcedure

Procedure.i CreateTemplate(*img.TalosImage, maskColor = #MASK_DEFAULT)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  ProcedureReturn TemplateFromMemory(*img\pixels, *img\width, *img\height, *img\stride, maskColor)
EndProcedure

Procedure.i LoadTemplateFromFile(path.s, maskColor = #MASK_DEFAULT)
  If path = ""
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  Protected *img.TalosImage = CaptureLoad(path)
  If Not *img
    ProcedureReturn 0
  EndIf

  Protected *tpl.TalosTemplate = CreateTemplate(*img, maskColor)
  FreeCapture(*img)
  ProcedureReturn *tpl
EndProcedure

Procedure.i LoadTemplateFromImage(imageID, maskColor = #MASK_DEFAULT)
  Protected *img.TalosImage = CaptureFromImage(imageID)
  If Not *img
    ProcedureReturn 0
  EndIf

  Protected *tpl.TalosTemplate = CreateTemplate(*img, maskColor)
  FreeCapture(*img)
  ProcedureReturn *tpl
EndProcedure

Procedure.i FreeTemplate(*tpl.TalosTemplate)
  If Not *tpl
    ProcedureReturn #True
  EndIf
  If *tpl\signature <> #TALOS_TEMPLATE_SIG
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  If *tpl\pixels
    FreeMemory(*tpl\pixels)
  EndIf
  *tpl\signature = 0
  *tpl\pixels = 0
  FreeStructure(*tpl)
  ClearError()
  ProcedureReturn #True
EndProcedure

; ---------------------------------------------------------------------------
;  Internal matcher
; ---------------------------------------------------------------------------

; Fast path for a required 100% match (tolerance aware). Returns #True when
; the template matches at the position, and writes 100.0 into *score.
Procedure.i MatchExactAt(*rowBase, *tpl.TalosTemplate, startX, stride, tolerance, *score)
  Protected column, row
  Protected *base.Long = *rowBase + startX * 4
  Protected index
  Protected *probe.Long
  Protected *hayPixel.Long
  Protected *tplPixel.Long
  Protected tplColor.l
  Protected hayColor.l
  Protected r, g, b, tr, tg, tb

  ; Probe prepared pixels first: almost every non-match is rejected here.
  For index = 0 To *tpl\probeCount - 1
    *probe = *base + gProbeOffset(index)
    hayColor = *probe\l
    tplColor = *tpl\probeColor[index]
    If tolerance = 0
      If (hayColor & $FFFFFF) <> tplColor
        ProcedureReturn #False
      EndIf
    Else
      r = (hayColor >> 16) & $FF
      g = (hayColor >> 8) & $FF
      b = hayColor & $FF
      tr = (tplColor >> 16) & $FF
      tg = (tplColor >> 8) & $FF
      tb = tplColor & $FF
      If Abs(r - tr) > tolerance Or Abs(g - tg) > tolerance Or Abs(b - tb) > tolerance
        ProcedureReturn #False
      EndIf
    EndIf
  Next

  ; Full verification. Alpha is ignored here exactly like in the probe stage,
  ; but an identical row still takes the fast memory comparison.
  If Not *tpl\useMask And tolerance = 0
    For row = 0 To *tpl\height - 1
      If gAbort
        ProcedureReturn #False
      EndIf
      *hayPixel = *base + row * stride
      *tplPixel = *tpl\pixels + row * *tpl\stride
      If CompareMemory(*hayPixel, *tplPixel, *tpl\width * 4) = 0
        Continue
      EndIf
      For column = 0 To *tpl\width - 1
        If (*hayPixel\l & $FFFFFF) <> (*tplPixel\l & $FFFFFF)
          ProcedureReturn #False
        EndIf
        *hayPixel + 4
        *tplPixel + 4
      Next
    Next
  Else
    For row = 0 To *tpl\height - 1
      If gAbort
        ProcedureReturn #False
      EndIf
      *hayPixel = *base + row * stride
      *tplPixel = *tpl\pixels + row * *tpl\stride
      For column = 0 To *tpl\width - 1
        tplColor = *tplPixel\l
        If Not *tpl\useMask Or (tplColor & $FFFFFF) <> *tpl\maskColor
          hayColor = *hayPixel\l
          r = (hayColor >> 16) & $FF
          g = (hayColor >> 8) & $FF
          b = hayColor & $FF
          tr = (tplColor >> 16) & $FF
          tg = (tplColor >> 8) & $FF
          tb = tplColor & $FF
          If Abs(r - tr) > tolerance Or Abs(g - tg) > tolerance Or Abs(b - tb) > tolerance
            ProcedureReturn #False
          EndIf
        EndIf
        *hayPixel + 4
        *tplPixel + 4
      Next
    Next
  EndIf

  If *score
    PokeF(*score, 100.0)
  EndIf
  ProcedureReturn #True
EndProcedure

Procedure.i MatchPartialAt(*hay.TalosImage, *tpl.TalosTemplate, startX, startY, tolerance, minScore.f, *score)
  Protected matched = 0
  Protected opaque = *tpl\opaquePixels
  Protected required = Int(opaque * minScore / 100.0)
  If required < 0
    required = 0
  EndIf

  Protected row, column
  Protected *hayPixel.Long
  Protected *tplPixel.Long
  Protected hayColor.l
  Protected tplColor.l
  Protected r, g, b, tr, tg, tb
  Protected remaining = opaque
  Protected seen = 0

  For row = 0 To *tpl\height - 1
    If gAbort
      ProcedureReturn #False
    EndIf
    *hayPixel = *hay\pixels + (startY + row) * *hay\stride + startX * 4
    *tplPixel = *tpl\pixels + row * *tpl\stride
    For column = 0 To *tpl\width - 1
      tplColor = *tplPixel\l
      If Not *tpl\useMask Or (tplColor & $FFFFFF) <> *tpl\maskColor
        hayColor = *hayPixel\l
        r = (hayColor >> 16) & $FF
        g = (hayColor >> 8) & $FF
        b = hayColor & $FF
        tr = (tplColor >> 16) & $FF
        tg = (tplColor >> 8) & $FF
        tb = tplColor & $FF
        If Abs(r - tr) <= tolerance And Abs(g - tg) <= tolerance And Abs(b - tb) <= tolerance
          matched + 1
        EndIf
        seen + 1
        If matched + (opaque - seen) < required
          ProcedureReturn #False
        EndIf
      EndIf
      *hayPixel + 4
      *tplPixel + 4
    Next
  Next

  Protected score.f = matched * 100.0 / opaque
  If score >= minScore
    If *score
      PokeF(*score, score)
    EndIf
    ProcedureReturn #True
  EndIf
  ProcedureReturn #False
EndProcedure

; ---------------------------------------------------------------------------
;  Public image search API
; ---------------------------------------------------------------------------

Procedure.i ValidateSearch(*haystack.TalosImage, *needle.TalosTemplate, tolerance, minScore.f, stepSize)
  If Not CaptureIsValid(*haystack)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not *needle
    ProcedureReturn SetError(#ERR_TEMPLATE)
  EndIf
  If *needle\signature <> #TALOS_TEMPLATE_SIG
    ProcedureReturn SetError(#ERR_TEMPLATE)
  EndIf
  If tolerance < 0 Or tolerance > 255 Or minScore < 0.0 Or minScore > 100.0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If stepSize < 1
    stepSize = 1
  EndIf
  ProcedureReturn #True
EndProcedure

Procedure.i ImageSearch(*haystack.TalosImage, *needle.TalosTemplate, tolerance, *outX.Integer, *outY.Integer, minMatchPercent.f = 100.0, *outScore = 0, stepSize = 1)
  If Not ValidateSearch(*haystack, *needle, tolerance, minMatchPercent, stepSize)
    ProcedureReturn #False
  EndIf
  If stepSize < 1
    stepSize = 1
  EndIf

  Protected maxX = *haystack\width - *needle\width
  Protected maxY = *haystack\height - *needle\height
  If maxX < 0 Or maxY < 0
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf

  PrepareProbeOffsets(*needle, *haystack\stride)

  Protected y, x
  Protected scores.f
  Protected matched
  Protected *rowBase.Long
  Protected *first.Long
  Protected firstOffset = gProbeOffset(0)
  Protected firstColor = *needle\probeColor[0]
  Protected fr = (firstColor >> 16) & $FF
  Protected fg = (firstColor >> 8) & $FF
  Protected fb = firstColor & $FF
  Protected cr, cg, cb
  Protected exact = Bool(minMatchPercent >= 100.0)

  For y = 0 To maxY
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
    *rowBase = *haystack\pixels + y * *haystack\stride
    x = 0
    While x <= maxX
      matched = #False
      If exact
        ; Check probe 0 inline: it rejects nearly every position, and that
        ; saves a procedure call for each of the millions of candidates.
        *first = *rowBase + x * 4 + firstOffset
        If tolerance = 0
          If ((*first\l & $FFFFFF) = firstColor)
            matched = MatchExactAt(*rowBase, *needle, x, *haystack\stride, tolerance, @scores)
          EndIf
        Else
          cr = (*first\l >> 16) & $FF
          cg = (*first\l >> 8) & $FF
          cb = *first\l & $FF
          If Abs(cr - fr) <= tolerance And Abs(cg - fg) <= tolerance And Abs(cb - fb) <= tolerance
            matched = MatchExactAt(*rowBase, *needle, x, *haystack\stride, tolerance, @scores)
          EndIf
        EndIf
      Else
        matched = MatchPartialAt(*haystack, *needle, x, y, tolerance, minMatchPercent, @scores)
      EndIf

      If matched
        If *outX.Integer
          *outX\i = x
        EndIf
        If *outY.Integer
          *outY\i = y
        EndIf
        If *outScore
          PokeF(*outScore, scores)
        EndIf
        ClearError()
        ProcedureReturn #True
      EndIf

      If gAbort
        ProcedureReturn SetError(#ERR_ABORTED)
      EndIf

      x + stepSize
    Wend
  Next

  ProcedureReturn SetError(#ERR_NOT_FOUND)
EndProcedure

Procedure.i ImageSearchAll(*haystack.TalosImage, *needle.TalosTemplate, tolerance, List hits.TalosHit(), minMatchPercent.f = 100.0, maxHits = 0, stepSize = 1)
  If Not ValidateSearch(*haystack, *needle, tolerance, minMatchPercent, stepSize)
    ProcedureReturn -1
  EndIf
  If stepSize < 1
    stepSize = 1
  EndIf
  If maxHits < 0
    SetError(#ERR_INVALID_PARAM)
    ProcedureReturn -1
  EndIf

  ClearList(hits())

  Protected maxX = *haystack\width - *needle\width
  Protected maxY = *haystack\height - *needle\height
  If maxX < 0 Or maxY < 0
    SetError(#ERR_NOT_FOUND)
    ProcedureReturn 0
  EndIf

  PrepareProbeOffsets(*needle, *haystack\stride)

  Protected y = 0
  Protected x = 0
  Protected scores.f
  Protected matched
  Protected count = 0
  Protected advance = stepSize
  If *needle\width > advance
    advance = *needle\width
  EndIf
  Protected *rowBase.Long
  Protected *first.Long
  Protected firstOffset = gProbeOffset(0)
  Protected firstColor = *needle\probeColor[0]
  Protected fr = (firstColor >> 16) & $FF
  Protected fg = (firstColor >> 8) & $FF
  Protected fb = firstColor & $FF
  Protected cr, cg, cb
  Protected exact = Bool(minMatchPercent >= 100.0)

  While y <= maxY
    If gAbort
      SetError(#ERR_ABORTED)
      ProcedureReturn -1
    EndIf

    *rowBase = *haystack\pixels + y * *haystack\stride
    x = 0
    While x <= maxX
      matched = #False
      If exact
        *first = *rowBase + x * 4 + firstOffset
        If tolerance = 0
          If ((*first\l & $FFFFFF) = firstColor)
            matched = MatchExactAt(*rowBase, *needle, x, *haystack\stride, tolerance, @scores)
          EndIf
        Else
          cr = (*first\l >> 16) & $FF
          cg = (*first\l >> 8) & $FF
          cb = *first\l & $FF
          If Abs(cr - fr) <= tolerance And Abs(cg - fg) <= tolerance And Abs(cb - fb) <= tolerance
            matched = MatchExactAt(*rowBase, *needle, x, *haystack\stride, tolerance, @scores)
          EndIf
        EndIf
      Else
        matched = MatchPartialAt(*haystack, *needle, x, y, tolerance, minMatchPercent, @scores)
      EndIf

      If matched
        AddElement(hits())
        hits()\x = x
        hits()\y = y
        hits()\width = *needle\width
        hits()\height = *needle\height
        hits()\score = scores
        hits()\index = 0
        count + 1
        If maxHits > 0 And count >= maxHits
          ClearError()
          ProcedureReturn count
        EndIf
        x + advance
      Else
        x + stepSize
      EndIf
    Wend

    y + stepSize
  Wend

  If count = 0
    SetError(#ERR_NOT_FOUND)
  Else
    ClearError()
  EndIf
  ProcedureReturn count
EndProcedure

Procedure.i ImageSearchAny(*haystack.TalosImage, Array templates.i(1), tolerance, *outX.Integer, *outY.Integer, *outIndex.Integer = 0, minMatchPercent.f = 100.0, *outScore = 0, stepSize = 1)
  If Not CaptureIsValid(*haystack)
    ProcedureReturn 0
  EndIf
  If ArraySize(templates()) < 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected index
  Protected *needle.TalosTemplate
  Protected score.f
  Protected found

  For index = 0 To ArraySize(templates())
    *needle = templates(index)
    If *needle
      If *needle\signature = #TALOS_TEMPLATE_SIG
        found = ImageSearch(*haystack, *needle, tolerance, *outX.Integer, *outY.Integer, minMatchPercent, @score, stepSize)
        If found
          If *outIndex.Integer
            *outIndex\i = index
          EndIf
          If *outScore
            PokeF(*outScore, score)
          EndIf
          ProcedureReturn #True
        EndIf
      EndIf
    EndIf
  Next

  ProcedureReturn SetError(#ERR_NOT_FOUND)
EndProcedure

; ---------------------------------------------------------------------------
;  Filters
; ---------------------------------------------------------------------------

Procedure.i FilterBySize(List hits.TalosHit(), minWidth, minHeight, maxWidth = 0, maxHeight = 0)
  If minWidth < 0 Or minHeight < 0 Or maxWidth < 0 Or maxHeight < 0
    SetError(#ERR_INVALID_PARAM)
    ProcedureReturn -1
  EndIf

  Protected count = 0
  ForEach hits()
    If hits()\width >= minWidth And hits()\height >= minHeight
      If (maxWidth = 0 Or hits()\width <= maxWidth) And (maxHeight = 0 Or hits()\height <= maxHeight)
        count + 1
      Else
        DeleteElement(hits())
      EndIf
    Else
      DeleteElement(hits())
    EndIf
  Next

  ClearError()
  ProcedureReturn count
EndProcedure

Procedure.i FilterByColorAt(List hits.TalosHit(), *img.TalosImage, offsetX, offsetY, color, tolerance)
  If Not CaptureIsValid(*img) Or tolerance < 0 Or tolerance > 255
    SetError(#ERR_INVALID_PARAM)
    ProcedureReturn -1
  EndIf

  Protected targetR = (color >> 16) & $FF
  Protected targetG = (color >> 8) & $FF
  Protected targetB = color & $FF

  Protected count = 0
  Protected sample
  Protected r, g, b

  ForEach hits()
    sample = GetPixelAt(*img, hits()\x + offsetX, hits()\y + offsetY)
    If sample < 0
      DeleteElement(hits())
    Else
      r = (sample >> 16) & $FF
      g = (sample >> 8) & $FF
      b = sample & $FF
      If Abs(r - targetR) <= tolerance And Abs(g - targetG) <= tolerance And Abs(b - targetB) <= tolerance
        count + 1
      Else
        DeleteElement(hits())
      EndIf
    EndIf
  Next

  ClearError()
  ProcedureReturn count
EndProcedure

Procedure.i FilterByRect(List hits.TalosHit(), x, y, width, height)
  If width < 0 Or height < 0
    SetError(#ERR_INVALID_PARAM)
    ProcedureReturn -1
  EndIf

  Protected count = 0
  ForEach hits()
    If hits()\x >= x And hits()\y >= y And hits()\x < x + width And hits()\y < y + height
      count + 1
    Else
      DeleteElement(hits())
    EndIf
  Next

  ClearError()
  ProcedureReturn count
EndProcedure
