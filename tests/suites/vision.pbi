; ============================================================================
;  Talos.pb - vision test suite
; ============================================================================

Declare TestFillRect(*img.TalosImage, x, y, width, height, color)
Declare.i TestGridColor(x, y)

Procedure TestFillRect(*img.TalosImage, x, y, width, height, color)
  Protected row, column
  For row = y To y + height - 1
    For column = x To x + width - 1
      SetPixelAt(*img, column, row, color)
    Next
  Next
EndProcedure

; A deterministic, non-repeating 5x5 pattern color (never black or the mask).
Procedure.i TestGridColor(x, y)
  ProcedureReturn $204060 + (y * 5 + x) * $000101
EndProcedure

Procedure TestPaintPattern(*img.TalosImage, x, y)
  Protected row, column
  For row = 0 To 4
    For column = 0 To 4
      SetPixelAt(*img, x + column, y + row, TestGridColor(column, row))
    Next
  Next
EndProcedure

Test(CaptureSurfaceBasics)
  Define *img.TalosImage = CaptureCreate(28, 17)
  AssertNotNull(*img)
  Assert(CaptureIsValid(*img))
  AssertEqual(CaptureWidth(*img), 28)
  AssertEqual(CaptureHeight(*img), 17)
  AssertEqual(CaptureStride(*img), 28 * 4)
  AssertNotNull(CaptureData(*img))

  Assert(CaptureFill(*img, $123456))
  AssertEqual(GetPixelAt(*img, 0, 0), $123456)
  AssertEqual(GetPixelAt(*img, 27, 16), $123456)

  Assert(SetPixelAt(*img, 27, 16, $ABCDEF))
  AssertEqual(GetPixelAt(*img, 27, 16), $ABCDEF)

  AssertEqual(GetPixelAt(*img, 28, 0), -1, "out of range returns -1")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not SetPixelAt(*img, -1, 0, $FFFFFF))
  Assert(Not CaptureFill(0, $FFFFFF))

  ; Clone keeps every pixel.
  Define *clone.TalosImage = CaptureClone(*img)
  AssertNotNull(*clone)
  AssertEqual(GetPixelAt(*clone, 27, 16), $ABCDEF)
  Assert(CaptureClone(0) = 0)

  ; Crop keeps the selected window.
  Define *crop.TalosImage = CaptureCrop(*img, 20, 10, 8, 7)
  AssertNotNull(*crop)
  AssertEqual(CaptureWidth(*crop), 8)
  AssertEqual(CaptureHeight(*crop), 7)
  AssertEqual(GetPixelAt(*crop, 7, 6), $ABCDEF)
  Assert(CaptureCrop(*img, -1, 0, 4, 4) = 0, "negative crop rejected")
  Assert(CaptureCrop(*img, 20, 15, 10, 10) = 0, "crop past the edge rejected")
  Assert(CaptureCrop(0, 0, 0, 1, 1) = 0)

  ; Accessors on invalid pointers are safe.
  AssertEqual(CaptureWidth(0), 0)
  AssertEqual(CaptureHeight(0), 0)
  AssertEqual(CaptureStride(0), 0)
  AssertEqual(CaptureData(0), 0)
  Assert(Not CaptureIsValid(0))
  Assert(FreeCapture(0), "freeing null is allowed")
  Assert(CaptureCreate(0, 10) = 0)
  Assert(CaptureCreate(10, -2) = 0)

  Assert(FreeCapture(*crop))
  Assert(FreeCapture(*clone))
  Assert(FreeCapture(*img))
EndTest(CaptureSurfaceBasics)

Test(CaptureFromMemoryAndImage)
  ; Two rows with padding between them.
  Define bufferSize = 2 * 16
  Define *buffer = AllocateMemory(bufferSize)
  AssertNotNull(*buffer)
  PokeL(*buffer + 0, $00000011)
  PokeL(*buffer + 4, $00000022)
  PokeL(*buffer + 16, $00000033)
  PokeL(*buffer + 20, $00000044)

  Define *img.TalosImage = CaptureFromMemory(*buffer, 2, 2, 16)
  AssertNotNull(*img)
  AssertEqual(GetPixelAt(*img, 0, 0), $000011)
  AssertEqual(GetPixelAt(*img, 1, 1), $000044)
  Assert(CaptureFromMemory(0, 2, 2) = 0)
  Assert(CaptureFromMemory(*buffer, 0, 2) = 0)
  FreeCapture(*img)
  FreeMemory(*buffer)

  ; PureBasic image -> surface.
  UsePNGImageDecoder()
  UsePNGImageEncoder()

  Define imageID = CreateImage(#PB_Any, 6, 5, 32)
  Assert(imageID)
  If imageID
    StartDrawing(ImageOutput(imageID))
    Box(0, 0, 6, 5, RGB(10, 20, 30))
    Plot(1, 1, RGB(200, 100, 50))
    StopDrawing()

    *img = CaptureFromImage(imageID)
    AssertNotNull(*img)
    AssertEqual(CaptureWidth(*img), 6)
    AssertEqual(CaptureHeight(*img), 5)
    AssertEqual(GetPixelAt(*img, 0, 0), $0A141E, "drawing buffer is BGRA")
    AssertEqual(GetPixelAt(*img, 1, 1), $C86432)
    FreeCapture(*img)

    Define pngPath.s = GetTemporaryDirectory() + "talos_capture.png"
    DeleteFile(pngPath)
    Assert(SaveImage(imageID, pngPath, #PB_ImagePlugin_PNG), "PNG written")
    *img = CaptureLoad(pngPath)
    AssertNotNull(*img)
    AssertEqual(CaptureWidth(*img), 6)
    AssertEqual(GetPixelAt(*img, 1, 1), $C86432)
    FreeCapture(*img)
    DeleteFile(pngPath)

    FreeImage(imageID)
  EndIf

  ; 24-bit images are converted through a temporary 32-bit buffer.
  Define rgb24 = CreateImage(#PB_Any, 4, 3, 24)
  Assert(rgb24)
  If rgb24
    StartDrawing(ImageOutput(rgb24))
    Box(0, 0, 4, 3, RGB(12, 34, 56))
    StopDrawing()

    *img = CaptureFromImage(rgb24)
    AssertNotNull(*img)
    AssertEqual(CaptureWidth(*img), 4)
    AssertEqual(CaptureHeight(*img), 3)
    AssertEqual(GetPixelAt(*img, 2, 1), $0C2238)
    FreeCapture(*img)
    FreeImage(rgb24)
  EndIf

  Assert(CaptureFromImage(999999) = 0)
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(CaptureLoad(GetTemporaryDirectory() + "missing_talos.png") = 0)
  AssertEqual(LastError(), #ERR_FILE)
  Assert(CaptureLoad("") = 0)
EndTest(CaptureFromMemoryAndImage)

Test(CaptureScreenAndWindow)
  Assert(TestWindowCreate(), "test window must exist")

  Define *grab.TalosImage = CaptureScreen(0, 0, 32, 24)
  AssertNotNull(*grab)
  AssertEqual(CaptureWidth(*grab), 32)
  AssertEqual(CaptureHeight(*grab), 24)
  FreeCapture(*grab)

  Define screenRect.TalosRect
  Assert(ScreenGetRect(@screenRect))
  *grab = CaptureScreen()
  AssertNotNull(*grab)
  AssertEqual(CaptureWidth(*grab), screenRect\width)
  AssertEqual(CaptureHeight(*grab), screenRect\height)
  FreeCapture(*grab)

  Assert(CaptureScreen(0, 0, -5, 10) = 0)

  Define *windowGrab.TalosImage = CaptureWindow(gTestHwnd)
  AssertNotNull(*windowGrab)
  AssertBigger(CaptureWidth(*windowGrab), 0)
  AssertBigger(CaptureHeight(*windowGrab), 0)
  FreeCapture(*windowGrab)

  Define clientRect.TalosRect
  Assert(WinGetClientRect(gTestHwnd, @clientRect))
  Define *clientGrab.TalosImage = CaptureWindowClient(gTestHwnd)
  AssertNotNull(*clientGrab)
  AssertEqual(CaptureWidth(*clientGrab), clientRect\width)
  AssertEqual(CaptureHeight(*clientGrab), clientRect\height)
  FreeCapture(*clientGrab)

  Assert(CaptureWindow(0) = 0)
  AssertEqual(LastError(), #ERR_NO_WINDOW)
  Assert(CaptureWindowClient(0) = 0)
  Assert(CaptureWindow($7FFFFFF0) = 0)

  ; Coordinate modes are honored by CaptureScreen().
  Assert(SetTargetWindow(gTestHwnd))
  Assert(SetCoordMode(#COORD_CLIENT))
  *grab = CaptureScreen(5, 5, 20, 20)
  AssertNotNull(*grab)
  AssertEqual(CaptureWidth(*grab), 20)
  FreeCapture(*grab)
  Assert(SetCoordMode(#COORD_WINDOW))
  *grab = CaptureScreen(5, 5, 20, 20)
  AssertNotNull(*grab)
  FreeCapture(*grab)
  Assert(SetCoordMode(#COORD_SCREEN))
  Assert(SetTargetWindow(0))
EndTest(CaptureScreenAndWindow)

Test(PixelSearchBasics)
  Define *img.TalosImage = CaptureCreate(40, 30)
  AssertNotNull(*img)
  CaptureFill(*img, $000000)

  Assert(SetPixelAt(*img, 5, 6, $112233))
  Assert(SetPixelAt(*img, 25, 20, $445566))

  Define px, py
  Assert(PixelSearch(*img, $112233, 0, @px, @py))
  AssertEqual(px, 5)
  AssertEqual(py, 6)

  Assert(PixelSearchRegion(*img, 10, 10, 25, 15, $445566, 0, @px, @py))
  AssertEqual(px, 25)
  AssertEqual(py, 20)

  Assert(Not PixelSearchRegion(*img, 0, 0, 10, 10, $445566, 0, @px, @py))
  AssertEqual(LastError(), #ERR_NOT_FOUND)

  ; Tolerance and variation.
  Assert(SetPixelAt(*img, 3, 3, $112234))
  Assert(PixelSearch(*img, $112233, 1, @px, @py))
  Assert(Not PixelSearchRegion(*img, 3, 3, 1, 1, $112233, 0, @px, @py))

  CaptureFill(*img, $000000)
  Define *one.TalosImage = CaptureCreate(1, 1)
  Assert(SetPixelAt(*one, 0, 0, $010101))
  Assert(Not PixelSearch(*one, $000000, 255, @px, @py, 1, 0), "variation 0 rejects any channel delta")
  Assert(PixelSearch(*one, $000000, 255, @px, @py, 1, 3), "variation 3 accepts the delta")
  AssertEqual(px, 0)
  AssertEqual(py, 0)
  FreeCapture(*one)

  ; stepSize skips odd columns.
  CaptureFill(*img, $000000)
  Assert(SetPixelAt(*img, 7, 0, $00FF00))
  Assert(Not PixelSearch(*img, $00FF00, 0, @px, @py, 2))
  Assert(PixelSearch(*img, $00FF00, 0, @px, @py, 1))

  Assert(Not PixelSearch(*img, $ABCDEF, 0, @px, @py))
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  Assert(Not PixelSearch(*img, $000000, 256, @px, @py))
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not PixelSearch(0, $000000, 0, @px, @py))
  Assert(Not PixelSearchRegion(*img, 0, 0, 0, 5, $000000, 0, @px, @py))

  RequestAbort()
  Assert(Not PixelSearch(*img, $000000, 0, @px, @py))
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()

  FreeCapture(*img)
EndTest(PixelSearchBasics)

Test(PixelSearchCollections)
  Define *img.TalosImage = CaptureCreate(30, 20)
  CaptureFill(*img, $000000)
  Assert(SetPixelAt(*img, 1, 1, $FF0000))
  Assert(SetPixelAt(*img, 2, 2, $FF0000))
  Assert(SetPixelAt(*img, 3, 3, $FF0000))
  Assert(SetPixelAt(*img, 9, 9, $00FF00))

  NewList hits.TalosHit()
  AssertEqual(PixelSearchAll(*img, $FF0000, 0, hits()), 3)
  AssertEqual(ListSize(hits()), 3)
  AssertEqual(PixelSearchAll(*img, $FF0000, 0, hits(), 1, 0), 3, "variation path")
  AssertEqual(ListSize(hits()), 3)
  FirstElement(hits())
  AssertEqual(hits()\x, 1)
  AssertEqual(hits()\y, 1)
  AssertEqual(hits()\width, 1)
  AssertApproxEqual(hits()\score, 100.0, 0.001)

  AssertEqual(PixelSearchAll(*img, $FF0000, 0, hits(), 1, -1, 2), 2)
  AssertEqual(ListSize(hits()), 2)
  AssertEqual(PixelSearchAll(*img, $123456, 0, hits()), 0, "no hits")
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  AssertEqual(PixelSearchAll(*img, $FF0000, 300, hits()), -1)

  RequestAbort()
  AssertEqual(PixelSearchAll(*img, $FF0000, 0, hits()), -1)
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()

  Dim colors.l(1)
  colors(0) = $FF0000
  colors(1) = $00FF00
  Define px, py, index = -1
  Assert(PixelSearchAny(*img, colors(), 0, @px, @py, @index))
  AssertEqual(px, 1)
  AssertEqual(py, 1)
  AssertEqual(index, 0)
  Assert(PixelSearchAny(*img, colors(), 0, @px, @py, @index, 1, 0), "variation path")
  AssertEqual(index, 0)

  Assert(SetPixelAt(*img, 9, 9, $00FF00))
  Assert(PixelSearchAny(*img, colors(), 0, @px, @py, @index))
  AssertEqual(index, 0)

  Dim onlyGreen.l(0)
  onlyGreen(0) = $00FF00
  Assert(PixelSearchAny(*img, onlyGreen(), 0, @px, @py, @index))
  AssertEqual(px, 9)
  AssertEqual(index, 0)

  Dim none.l(0)
  none(0) = $ABCDEF
  Assert(Not PixelSearchAny(*img, none(), 0, @px, @py, @index))
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  Assert(Not PixelSearchAny(*img, none(), 0, @px, @py, @index, 1, 999))
  Assert(Not PixelSearchAny(0, colors(), 0, @px, @py, @index))

  RequestAbort()
  Assert(Not PixelSearchAny(*img, colors(), 0, @px, @py, @index))
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()

  FreeCapture(*img)
EndTest(PixelSearchCollections)

Test(TemplateMatching)
  Define *hay.TalosImage = CaptureCreate(60, 40)
  CaptureFill(*hay, $000000)
  TestPaintPattern(*hay, 11, 9)

  Define *pattern.TalosImage = CaptureCrop(*hay, 11, 9, 5, 5)
  AssertNotNull(*pattern)

  Define *tpl.TalosTemplate = CreateTemplate(*pattern)
  AssertNotNull(*tpl)

  Define px, py
  Define score.f
  Assert(ImageSearch(*hay, *tpl, 0, @px, @py, 100.0, @score))
  AssertEqual(px, 11)
  AssertEqual(py, 9)
  AssertApproxEqual(score, 100.0, 0.001)

  ; Alpha is ignored: a template with a different alpha byte still matches.
  Define *alphaSource.TalosImage = CaptureClone(*pattern)
  AssertNotNull(*alphaSource)
  PokeB(CaptureData(*alphaSource) + 3, 255)
  Define *alphaTpl.TalosTemplate = CreateTemplate(*alphaSource)
  AssertNotNull(*alphaTpl)
  Assert(ImageSearch(*hay, *alphaTpl, 0, @px, @py), "alpha channel is ignored")
  FreeTemplate(*alphaTpl)
  FreeCapture(*alphaSource)

  ; Missing template -> #ERR_NOT_FOUND.
  Define *small.TalosImage = CaptureCreate(3, 3)
  CaptureFill(*small, $ABCDEF)
  Define *missingTpl.TalosTemplate = CreateTemplate(*small)
  Assert(Not ImageSearch(*hay, *missingTpl, 0, @px, @py))
  AssertEqual(LastError(), #ERR_NOT_FOUND)

  ; Partial matching: damage one pixel of a copy.
  Define *damaged.TalosImage = CaptureClone(*hay)
  Assert(SetPixelAt(*damaged, 12, 10, $264A6A))
  Assert(Not ImageSearch(*damaged, *tpl, 0, @px, @py, 100.0))
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  Assert(ImageSearch(*damaged, *tpl, 0, @px, @py, 90.0, @score))
  AssertEqual(px, 11)
  AssertApproxEqual(score, 96.0, 0.001)
  Assert(ImageSearch(*damaged, *tpl, 8, @px, @py, 100.0), "tolerance covers the damage")

  ; Invalid arguments.
  Assert(Not ImageSearch(*hay, 0, 0, @px, @py))
  AssertEqual(LastError(), #ERR_TEMPLATE)
  Assert(Not ImageSearch(0, *tpl, 0, @px, @py))
  Assert(Not ImageSearch(*hay, *tpl, 256, @px, @py))
  Assert(Not ImageSearch(*hay, *tpl, -1, @px, @py))
  Assert(Not ImageSearch(*hay, *tpl, 0, @px, @py, 101.0))
  Assert(Not ImageSearch(*hay, *tpl, 0, @px, @py, -1.0))

  ; Needle larger than the haystack.
  Define *bigImage.TalosImage = CaptureCreate(61, 41)
  Define *bigTpl.TalosTemplate = CreateTemplate(*bigImage)
  Assert(Not ImageSearch(*hay, *bigTpl, 0, @px, @py))
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  FreeTemplate(*bigTpl)
  FreeCapture(*bigImage)

  FreeCapture(*damaged)

  ; Abort path.
  RequestAbort()
  Assert(Not ImageSearch(*hay, *tpl, 0, @px, @py))
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()

  FreeTemplate(*missingTpl)
  FreeCapture(*small)
  FreeTemplate(*tpl)
  FreeCapture(*pattern)
  FreeCapture(*hay)
EndTest(TemplateMatching)

Test(TemplateMasksAndLoaders)
  Define px, py

  AssertEqual(GetDefaultMaskColor(), $FF00FF)
  AssertEqual(SetDefaultMaskColor($00FF00), $FF00FF)
  AssertEqual(GetDefaultMaskColor(), $00FF00)
  Assert(Not SetDefaultMaskColor(-1))
  Assert(SetDefaultMaskColor($FF00FF))

  Define *hay.TalosImage = CaptureCreate(30, 30)
  CaptureFill(*hay, $000000)
  TestFillRect(*hay, 0, 0, 4, 4, $112233)
  Define *art.TalosImage = CaptureCreate(4, 4)
  CaptureFill(*art, $112233)
  Assert(SetPixelAt(*art, 0, 0, $FF00FF), "mask pixel inside the template")

  Define *tpl.TalosTemplate = CreateTemplate(*art)
  AssertNotNull(*tpl)
  Assert(ImageSearch(*hay, *tpl, 0, @px, @py), "masked pixel is ignored")
  AssertEqual(px, 0)
  AssertEqual(py, 0)

  ; With the mask disabled the same template no longer matches.
  Define *plain.TalosTemplate = CreateTemplate(*art, #MASK_NONE)
  AssertNotNull(*plain)
  Assert(Not ImageSearch(*hay, *plain, 0, @px, @py))

  ; The template is not transparent where the haystack has the mask color.
  Assert(SetPixelAt(*hay, 1, 1, $FF00FF))
  Assert(Not ImageSearch(*hay, *tpl, 0, @px, @py), "opaque template pixel must match")

  ; Loaders.
  Define imageID = CreateImage(#PB_Any, 4, 4, 32)
  Assert(imageID)
  If imageID
    StartDrawing(ImageOutput(imageID))
    Box(0, 0, 4, 4, RGB(17, 34, 51))
    StopDrawing()

    Define *fromImage.TalosTemplate = LoadTemplateFromImage(imageID)
    AssertNotNull(*fromImage)
    CaptureFill(*hay, $112233)
    Assert(ImageSearch(*hay, *fromImage, 0, @px, @py))
    FreeTemplate(*fromImage)

    Define path.s = GetTemporaryDirectory() + "talos_template.png"
    DeleteFile(path)
    Assert(SaveImage(imageID, path, #PB_ImagePlugin_PNG))
    Define *fromFile.TalosTemplate = LoadTemplateFromFile(path)
    AssertNotNull(*fromFile)
    Assert(ImageSearch(*hay, *fromFile, 0, @px, @py))
    FreeTemplate(*fromFile)
    DeleteFile(path)

    FreeImage(imageID)
  EndIf

  Assert(LoadTemplateFromFile(GetTemporaryDirectory() + "absent_talos.png") = 0)
  AssertEqual(LastError(), #ERR_FILE)
  Assert(LoadTemplateFromImage(999999) = 0)
  Assert(FreeTemplate(0), "freeing a null template is allowed")
  Assert(CreateTemplate(0) = 0)

  ; A one-pixel template needs a usable probe even though every position would
  ; otherwise be deduplicated into a single candidate.
  CaptureFill(*hay, $000000)
  Define *single.TalosImage = CaptureCreate(1, 1)
  CaptureFill(*single, $000000)
  Define *singleTpl.TalosTemplate = CreateTemplate(*single)
  AssertNotNull(*singleTpl)
  Assert(ImageSearch(*hay, *singleTpl, 0, @px, @py))
  AssertEqual(px, 0)
  AssertEqual(py, 0)
  FreeTemplate(*singleTpl)
  FreeCapture(*single)

  ; Almost every probe candidate lands on a masked pixel here, so the probes
  ; that remain must still describe the single opaque pixel.
  Define *sparse.TalosImage = CaptureCreate(8, 8)
  CaptureFill(*sparse, $FF00FF)
  Assert(SetPixelAt(*sparse, 3, 4, $000000))
  Define *sparseTpl.TalosTemplate = CreateTemplate(*sparse)
  AssertNotNull(*sparseTpl)
  Assert(ImageSearch(*hay, *sparseTpl, 0, @px, @py))
  FreeTemplate(*sparseTpl)
  FreeCapture(*sparse)

  FreeTemplate(*plain)
  FreeTemplate(*tpl)
  FreeCapture(*art)
  FreeCapture(*hay)
EndTest(TemplateMasksAndLoaders)

Test(ImageSearchCollections)
  Define *hay.TalosImage = CaptureCreate(60, 40)
  CaptureFill(*hay, $000000)
  TestPaintPattern(*hay, 5, 5)
  TestPaintPattern(*hay, 40, 25)

  Define *pattern.TalosImage = CaptureCrop(*hay, 5, 5, 5, 5)
  Define *tpl.TalosTemplate = CreateTemplate(*pattern)

  NewList hits.TalosHit()
  AssertEqual(ImageSearchAll(*hay, *tpl, 0, hits()), 2)
  AssertEqual(ListSize(hits()), 2)
  FirstElement(hits())
  AssertEqual(hits()\x, 5)
  AssertEqual(hits()\y, 5)
  AssertEqual(hits()\width, 5)
  AssertEqual(hits()\height, 5)

  AssertEqual(ImageSearchAll(*hay, *tpl, 0, hits(), 100.0, 1), 1)
  AssertEqual(ListSize(hits()), 1)
  AssertEqual(ImageSearchAll(*hay, *tpl, 0, hits(), 100.0, 2, 1), 2)
  AssertEqual(ImageSearchAll(*hay, *tpl, 0, hits(), 101.0), -1)

  Define *absent.TalosImage = CaptureCreate(3, 3)
  CaptureFill(*absent, $ABCDEF)
  Define *absentTpl.TalosTemplate = CreateTemplate(*absent)
  AssertEqual(ImageSearchAll(*hay, *absentTpl, 0, hits()), 0)
  AssertEqual(LastError(), #ERR_NOT_FOUND)

  RequestAbort()
  AssertEqual(ImageSearchAll(*hay, *tpl, 0, hits()), -1)
  AssertEqual(LastError(), #ERR_ABORTED)
  ResetAbort()

  ; ImageSearchAny selects the first present template.
  Dim templates.i(1)
  templates(0) = *absentTpl
  templates(1) = *tpl
  Define px, py, index = -1
  Define score.f
  Assert(ImageSearchAny(*hay, templates(), 0, @px, @py, @index, 100.0, @score))
  AssertEqual(index, 1)
  AssertEqual(px, 5)
  AssertEqual(py, 5)
  AssertApproxEqual(score, 100.0, 0.001)

  ; Invalid entries inside the array are skipped.
  templates(0) = 0
  Assert(ImageSearchAny(*hay, templates(), 0, @px, @py, @index))
  AssertEqual(index, 1)

  Dim onlyAbsent.i(0)
  onlyAbsent(0) = *absentTpl
  Assert(Not ImageSearchAny(*hay, onlyAbsent(), 0, @px, @py, @index))
  AssertEqual(LastError(), #ERR_NOT_FOUND)
  Assert(Not ImageSearchAny(0, templates(), 0, @px, @py, @index))

  ; Filters operate on the hit list in place.
  AssertEqual(ImageSearchAll(*hay, *tpl, 0, hits()), 2)
  AssertEqual(FilterBySize(hits(), 5, 5), 2)
  AssertEqual(FilterBySize(hits(), 6, 6), 0)
  AssertEqual(FilterBySize(hits(), -1, 0), -1)

  AssertEqual(ImageSearchAll(*hay, *tpl, 0, hits()), 2)
  AssertEqual(FilterByRect(hits(), 0, 0, 30, 30), 1)
  FirstElement(hits())
  AssertEqual(hits()\x, 5)
  AssertEqual(FilterByRect(hits(), 0, 0, -1, 30), -1)

  AssertEqual(ImageSearchAll(*hay, *tpl, 0, hits()), 2)
  ; Damage the second copy after the search: the color filter must drop it.
  Assert(SetPixelAt(*hay, 40, 25, $ABCDEF))
  AssertEqual(FilterByColorAt(hits(), *hay, 0, 0, TestGridColor(0, 0), 0), 1)
  FirstElement(hits())
  AssertEqual(hits()\x, 5)
  AssertEqual(FilterByColorAt(hits(), 0, 0, 0, $FFFFFF, 0), -1)
  AssertEqual(FilterByColorAt(hits(), *hay, 0, 0, $FFFFFF, 500), -1)

  FreeTemplate(*absentTpl)
  FreeCapture(*absent)
  FreeTemplate(*tpl)
  FreeCapture(*pattern)
  FreeCapture(*hay)
EndTest(ImageSearchCollections)

Test(CaptureExportAndSave)
  Define *img.TalosImage = CaptureCreate(6, 4)
  AssertNotNull(*img)
  CaptureFill(*img, $102030)
  Assert(SetPixelAt(*img, 0, 0, $112233))
  Assert(SetPixelAt(*img, 5, 3, $445566))
  Assert(SetPixelAt(*img, 3, 1, $778899))

  ; Talos -> PureBasic image. Point() also proves the row order is preserved.
  Define imageID = CaptureToImage(*img)
  Assert(imageID)
  AssertEqual(ImageWidth(imageID), 6)
  AssertEqual(ImageHeight(imageID), 4)
  AssertEqual(ImageDepth(imageID), 32)
  Assert(StartDrawing(ImageOutput(imageID)))
  AssertEqual(Point(0, 0) & $FFFFFF, RGB($11, $22, $33))
  AssertEqual(Point(5, 3) & $FFFFFF, RGB($44, $55, $66))
  AssertEqual(Point(3, 1) & $FFFFFF, RGB($77, $88, $99))
  AssertEqual(Point(1, 1) & $FFFFFF, RGB($10, $20, $30))
  StopDrawing()

  ; The default conversion makes every pixel opaque.
  Define *buffer, pitch, *pixel.Long, row, column
  Define allOpaque = #True
  Assert(StartDrawing(ImageOutput(imageID)))
  *buffer = DrawingBuffer()
  pitch = DrawingBufferPitch()
  For row = 0 To 3
    *pixel = *buffer + row * pitch
    For column = 0 To 5
      If ((*pixel\l >> 24) & $FF) <> 255
        allOpaque = #False
      EndIf
      *pixel + 4
    Next
  Next
  StopDrawing()
  Assert(allOpaque, "CaptureToImage writes an opaque image")

  ; opaque = #False keeps the alpha bytes of the surface.
  PokeB(CaptureData(*img) + 3, 0)
  Define alphaID = CaptureToImage(*img, #PB_Any, #False)
  Assert(alphaID)
  Define zeroAlpha = #False
  Assert(StartDrawing(ImageOutput(alphaID)))
  *buffer = DrawingBuffer()
  pitch = DrawingBufferPitch()
  For row = 0 To 3
    *pixel = *buffer + row * pitch
    For column = 0 To 5
      If ((*pixel\l >> 24) & $FF) = 0
        zeroAlpha = #True
      EndIf
      *pixel + 4
    Next
  Next
  StopDrawing()
  Assert(zeroAlpha, "opaque = #False keeps alpha")
  FreeImage(alphaID)

  ; An existing image that does not match is resized to the surface size.
  Define reusedID = CreateImage(#PB_Any, 2, 2, 32)
  Assert(reusedID)
  AssertEqual(CaptureToImage(*img, reusedID), reusedID)
  AssertEqual(ImageWidth(reusedID), 6)
  AssertEqual(ImageHeight(reusedID), 4)
  AssertEqual(ImageDepth(reusedID), 32)
  Assert(StartDrawing(ImageOutput(reusedID)))
  AssertEqual(Point(5, 3) & $FFFFFF, RGB($44, $55, $66))
  StopDrawing()

  ; Reusing an image of the same size keeps the very same surface.
  Define sameID = CaptureToImage(*img, reusedID)
  AssertEqual(sameID, reusedID)
  Assert(StartDrawing(ImageOutput(sameID)))
  AssertEqual(Point(0, 0) & $FFFFFF, RGB($11, $22, $33))
  StopDrawing()
  FreeImage(reusedID)

  ; A 24-bit image keeps its depth and receives the pixels through a temporary
  ; buffer, which exercises the conversion path.
  Define rgbID = CreateImage(#PB_Any, 2, 2, 24)
  Assert(rgbID)
  AssertEqual(CaptureToImage(*img, rgbID), rgbID)
  AssertEqual(ImageWidth(rgbID), 6)
  AssertEqual(ImageHeight(rgbID), 4)
  AssertEqual(ImageDepth(rgbID), 24)
  Assert(StartDrawing(ImageOutput(rgbID)))
  AssertEqual(Point(0, 0) & $FFFFFF, RGB($11, $22, $33))
  AssertEqual(Point(5, 3) & $FFFFFF, RGB($44, $55, $66))
  StopDrawing()
  FreeImage(rgbID)
  FreeImage(imageID)

  AssertEqual(CaptureToImage(0), 0)

  ; Saving: the extension picks the encoder and the file loads back.
  Define path.s = GetTemporaryDirectory() + "talos_export.png"
  DeleteFile(path)
  Assert(CaptureSave(*img, path))
  AssertBigger(FileSize(path), 0)
  Define *back.TalosImage = CaptureLoad(path)
  AssertNotNull(*back)
  AssertEqual(CaptureWidth(*back), 6)
  AssertEqual(CaptureHeight(*back), 4)
  AssertEqual(GetPixelAt(*back, 0, 0), $112233)
  AssertEqual(GetPixelAt(*back, 5, 3), $445566)
  FreeCapture(*back)
  DeleteFile(path)

  path = GetTemporaryDirectory() + "talos_export.bmp"
  DeleteFile(path)
  Assert(CaptureSave(*img, path))
  *back = CaptureLoad(path)
  AssertNotNull(*back)
  AssertEqual(GetPixelAt(*back, 1, 1), $102030)
  FreeCapture(*back)
  DeleteFile(path)

  path = GetTemporaryDirectory() + "talos_export.jpg"
  DeleteFile(path)
  Assert(CaptureSave(*img, path))
  AssertBigger(FileSize(path), 0)
  *back = CaptureLoad(path)
  AssertNotNull(*back)
  AssertEqual(CaptureWidth(*back), 6)
  AssertEqual(CaptureHeight(*back), 4)
  FreeCapture(*back)
  DeleteFile(path)

  ; An explicit encoder covers paths without a useful extension.
  path = GetTemporaryDirectory() + "talos_export_noext"
  DeleteFile(path)
  Assert(CaptureSave(*img, path, #PB_ImagePlugin_PNG))
  AssertBigger(FileSize(path), 0)
  DeleteFile(path)

  Assert(Not CaptureSave(*img, GetTemporaryDirectory() + "talos_export.xyz"), "unknown extension")
  AssertEqual(LastError(), #ERR_INVALID_PARAM)
  Assert(Not CaptureSave(*img, ""), "empty path")
  AssertEqual(LastError(), #ERR_FILE)
  Assert(Not CaptureSave(*img, GetTemporaryDirectory() + "talos_missing_dir\shot.png"))
  AssertEqual(LastError(), #ERR_FILE)
  Assert(Not CaptureSave(0, "unused.png"))
  DeleteFile(GetTemporaryDirectory() + "unused.png")

  FreeCapture(*img)
EndTest(CaptureExportAndSave)
