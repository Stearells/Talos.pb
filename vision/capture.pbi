; ============================================================================
;  Talos.pb - capture engine
;
;  Surfaces are top-down 32-bit BGRA DIB sections. A small pool reuses the
;  GDI objects so repeated captures do not leak or fragment resources.
; ============================================================================

Procedure SurfaceDestroy(*img.TalosImage)
  If Not *img
    ProcedureReturn
  EndIf
  If *img\hOld
    SelectObject_(*img\hdc, *img\hOld)
    *img\hOld = 0
  EndIf
  If *img\hbmp
    DeleteObject_(*img\hbmp)
    *img\hbmp = 0
  EndIf
  If *img\hdc
    DeleteDC_(*img\hdc)
    *img\hdc = 0
  EndIf
  *img\pixels = 0
  *img\signature = 0
EndProcedure

Procedure.i SurfaceAllocate(*img.TalosImage, width, height)
  If width <= 0 Or height <= 0 Or width > 32768 Or height > 32768
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected screenDC = GetDC_(0)
  If Not screenDC
    ProcedureReturn SetError(#ERR_GDI)
  EndIf
  Protected memoryDC = CreateCompatibleDC_(screenDC)
  ReleaseDC_(0, screenDC)
  If Not memoryDC
    ProcedureReturn SetError(#ERR_GDI)
  EndIf

  Protected header.BITMAPINFOHEADER
  header\biSize = SizeOf(BITMAPINFOHEADER)
  header\biWidth = width
  header\biHeight = -height
  header\biPlanes = 1
  header\biBitCount = 32
  header\biCompression = #BI_RGB

  Protected *bits = 0
  Protected bitmap = CreateDIBSection_(memoryDC, @header, #DIB_RGB_COLORS, @*bits, 0, 0)
  If Not bitmap Or Not *bits
    DeleteDC_(memoryDC)
    ProcedureReturn SetError(#ERR_GDI)
  EndIf

  *img\signature = #TALOS_IMAGE_SIG
  *img\width = width
  *img\height = height
  *img\stride = width * 4
  *img\capacityWidth = width
  *img\capacityHeight = height
  *img\pixels = *bits
  *img\hdc = memoryDC
  *img\hbmp = bitmap
  *img\hOld = SelectObject_(memoryDC, bitmap)
  *img\pooled = #False

  ProcedureReturn #True
EndProcedure

Procedure.i SurfaceCreate(width, height)
  Protected *img.TalosImage = AllocateStructure(TalosImage)
  If Not *img
    ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
  EndIf
  If Not SurfaceAllocate(*img, width, height)
    FreeStructure(*img)
    ProcedureReturn 0
  EndIf
  ProcedureReturn *img
EndProcedure

Procedure.i SurfaceAcquire(width, height)
  If width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  ForEach gPool()
    If gPool()\capacityWidth >= width And gPool()\capacityHeight >= height
      Protected *img.TalosImage = AllocateStructure(TalosImage)
      If Not *img
        ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
      EndIf
      CopyStructure(@gPool(), *img, TalosImage)
      *img\width = width
      *img\height = height
      *img\pooled = #False
      DeleteElement(gPool())
      ProcedureReturn *img
    EndIf
  Next

  ProcedureReturn SurfaceCreate(width, height)
EndProcedure

Procedure SurfaceRelease(*img.TalosImage)
  If Not *img
    ProcedureReturn
  EndIf

  If ListSize(gPool()) < gPoolLimit And *img\hbmp And *img\hdc
    AddElement(gPool())
    CopyStructure(*img, @gPool(), TalosImage)
    gPool()\pooled = #True
    FreeStructure(*img)
  Else
    SurfaceDestroy(*img)
    FreeStructure(*img)
  EndIf
EndProcedure

; ---------------------------------------------------------------------------
;  Public capture API
; ---------------------------------------------------------------------------

Procedure.i CaptureCreate(width, height)
  Protected *img.TalosImage = SurfaceCreate(width, height)
  If Not *img
    ProcedureReturn 0
  EndIf
  FillMemory(*img\pixels, *img\stride * height, 0)
  ClearError()
  ProcedureReturn *img
EndProcedure

Procedure.i CaptureScreen(x = 0, y = 0, width = 0, height = 0)
  TalosInit()

  Protected region.TalosRect
  If width = 0 And height = 0
    If Not ScreenGetRect(@region)
      ProcedureReturn 0
    EndIf
    x = region\x
    y = region\y
    width = region\width
    height = region\height
  ElseIf width < 0 Or height < 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  Else
    Protected offsetX, offsetY
    If Not CoordOrigin(@offsetX, @offsetY)
      ProcedureReturn 0
    EndIf
    x + offsetX
    y + offsetY
  EndIf

  If width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected *img.TalosImage = SurfaceAcquire(width, height)
  If Not *img
    ProcedureReturn 0
  EndIf

  Protected screenDC = GetDC_(0)
  If Not screenDC
    SurfaceRelease(*img)
    ProcedureReturn SetError(#ERR_GDI)
  EndIf

  Protected ok = BitBlt_(*img\hdc, 0, 0, width, height, screenDC, x, y, #SRCCOPY | #CAPTUREBLT)
  ReleaseDC_(0, screenDC)

  If Not ok
    SurfaceRelease(*img)
    ProcedureReturn SetError(#ERR_CAPTURE)
  EndIf

  ClearError()
  ProcedureReturn *img
EndProcedure

Procedure.i CallPrintWindow(hWnd, hdc, flags)
  If gPrintWindowFn
    Protected function.TalosProtoPrintWindow = gPrintWindowFn
    ProcedureReturn function(hWnd, hdc, flags)
  EndIf
  ProcedureReturn 0
EndProcedure

Procedure.i CaptureWindow(hWnd)
  TalosInit()

  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  Protected rect.RECT
  If Not GetWindowRect_(hWnd, @rect)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  Protected width = rect\right - rect\left
  Protected height = rect\bottom - rect\top
  If width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_CAPTURE)
  EndIf

  Protected *img.TalosImage = SurfaceAcquire(width, height)
  If Not *img
    ProcedureReturn 0
  EndIf

  Protected ok = #False
  If gPrintWindowFn
    ok = CallPrintWindow(hWnd, *img\hdc, #PW_RENDERFULLCONTENT)
    If Not ok
      ok = CallPrintWindow(hWnd, *img\hdc, 0)
    EndIf
  EndIf

  If Not ok
    Protected windowDC = GetWindowDC_(hWnd)
    If windowDC
      ok = BitBlt_(*img\hdc, 0, 0, width, height, windowDC, 0, 0, #SRCCOPY | #CAPTUREBLT)
      ReleaseDC_(hWnd, windowDC)
    EndIf
  EndIf

  If Not ok
    SurfaceRelease(*img)
    ProcedureReturn SetError(#ERR_CAPTURE)
  EndIf

  ClearError()
  ProcedureReturn *img
EndProcedure

Procedure.i CaptureWindowClient(hWnd)
  If Not hWnd Or Not IsWindow_(hWnd)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf

  Protected client.RECT
  If Not GetClientRect_(hWnd, @client)
    ProcedureReturn SetError(#ERR_NO_WINDOW)
  EndIf
  Protected width = client\right - client\left
  Protected height = client\bottom - client\top
  If width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_CAPTURE)
  EndIf

  Protected origin.POINT
  ClientToScreen_(hWnd, @origin)
  Protected windowRect.RECT
  GetWindowRect_(hWnd, @windowRect)
  Protected offsetX = origin\x - windowRect\left
  Protected offsetY = origin\y - windowRect\top

  Protected *full.TalosImage = CaptureWindow(hWnd)
  If Not *full
    ProcedureReturn 0
  EndIf

  Protected *clientImage.TalosImage = CaptureCrop(*full, offsetX, offsetY, width, height)
  FreeCapture(*full)
  ProcedureReturn *clientImage
EndProcedure

Procedure.i CaptureFromMemory(*pixels, width, height, stride = 0)
  If Not *pixels Or width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If stride <= 0
    stride = width * 4
  EndIf

  Protected *img.TalosImage = SurfaceAcquire(width, height)
  If Not *img
    ProcedureReturn 0
  EndIf

  Protected row
  For row = 0 To height - 1
    CopyMemory(*pixels + row * stride, *img\pixels + row * *img\stride, width * 4)
  Next

  ClearError()
  ProcedureReturn *img
EndProcedure

Procedure.i CaptureFromImage(imageID)
  If Not IsImage(imageID)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected width = ImageWidth(imageID)
  Protected height = ImageHeight(imageID)
  If width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected *img.TalosImage = 0
  Protected *buffer
  Protected pitch
  Protected row

  ; Fast path: 32-bit images expose a compatible BGRA buffer directly.
  If StartDrawing(ImageOutput(imageID))
    *buffer = DrawingBuffer()
    pitch = DrawingBufferPitch()
    If *buffer And pitch >= width * 4
      ; PureBasic image buffers are bottom-up, Talos surfaces are top-down.
      *img = SurfaceAcquire(width, height)
      If *img
        For row = 0 To height - 1
          CopyMemory(*buffer + (height - 1 - row) * pitch,
                     *img\pixels + row * *img\stride,
                     width * 4)
        Next
        ClearError()
      EndIf
    EndIf
    StopDrawing()
  EndIf

  ; 24-bit and other depths are converted through a temporary 32-bit image.
  If Not *img
    Protected temporary = CreateImage(#PB_Any, width, height, 32)
    If temporary
      If StartDrawing(ImageOutput(temporary))
        DrawImage(ImageID(imageID), 0, 0)
        *buffer = DrawingBuffer()
        pitch = DrawingBufferPitch()
        If *buffer And pitch >= width * 4
          *img = SurfaceAcquire(width, height)
          If *img
            For row = 0 To height - 1
              CopyMemory(*buffer + (height - 1 - row) * pitch,
                         *img\pixels + row * *img\stride,
                         width * 4)
            Next
            ClearError()
          EndIf
        EndIf
        StopDrawing()
      EndIf
      FreeImage(temporary)
    EndIf
  EndIf

  If Not *img
    SetError(#ERR_CAPTURE)
  EndIf

  ProcedureReturn *img
EndProcedure

; Copies a surface into an image drawing buffer whose rows are either top-down
; or bottom-up (as reported by PureBasic). Pixels are always BGRA here.
Procedure CopySurfaceToBuffer(*img.TalosImage, *buffer, pitch, topDown, opaque)
  Protected row, column
  Protected *pixel.Long
  For row = 0 To *img\height - 1
    If topDown
      *pixel = *buffer + row * pitch
    Else
      *pixel = *buffer + (*img\height - 1 - row) * pitch
    EndIf
    CopyMemory(*img\pixels + row * *img\stride, *pixel, *img\width * 4)
    If opaque
      For column = 0 To *img\width - 1
        *pixel\l = *pixel\l | $FF000000
        *pixel + 4
      Next
    EndIf
  Next
EndProcedure

Procedure.i CaptureToImage(*img.TalosImage, imageID = #PB_Any, opaque = #True)
  If Not CaptureIsValid(*img)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected width = *img\width
  Protected height = *img\height
  Protected created = #False

  If imageID = #PB_Any
    imageID = CreateImage(#PB_Any, width, height, 32)
    created = #True
  ElseIf Not IsImage(imageID)
    If Not CreateImage(imageID, width, height, 32)
      ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
    EndIf
    created = #True
  ElseIf ImageWidth(imageID) <> width Or ImageHeight(imageID) <> height
    If Not ResizeImage(imageID, width, height)
      ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
    EndIf
  EndIf

  If Not imageID Or Not IsImage(imageID)
    ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
  EndIf

  Protected ok = #False
  Protected pixelFormat, *buffer, pitch, topDown

  ; Fast path: a 32-bit image exposes a compatible BGRA buffer directly.
  If StartDrawing(ImageOutput(imageID))
    *buffer = DrawingBuffer()
    pitch = DrawingBufferPitch()
    pixelFormat = DrawingBufferPixelFormat()
    If *buffer And pitch >= width * 4 And (pixelFormat & ~#PB_PixelFormat_ReversedY) = #PB_PixelFormat_32Bits_BGR
      topDown = Bool(Not (pixelFormat & #PB_PixelFormat_ReversedY))
      CopySurfaceToBuffer(*img, *buffer, pitch, topDown, opaque)
      ok = #True
    EndIf
    StopDrawing()
  EndIf

  ; Other depths go through a temporary 32-bit image and DrawImage().
  If Not ok
    Protected temporary = CreateImage(#PB_Any, width, height, 32)
    If temporary
      If StartDrawing(ImageOutput(temporary))
        *buffer = DrawingBuffer()
        pitch = DrawingBufferPitch()
        If *buffer And pitch >= width * 4
          CopySurfaceToBuffer(*img, *buffer, pitch, #False, opaque)
          ok = #True
        EndIf
        StopDrawing()
      EndIf
      If ok
        ok = #False
        If StartDrawing(ImageOutput(imageID))
          DrawImage(ImageID(temporary), 0, 0)
          ok = #True
          StopDrawing()
        EndIf
      EndIf
      FreeImage(temporary)
    EndIf
  EndIf

  If Not ok
    If created
      FreeImage(imageID)
    EndIf
    ProcedureReturn SetError(#ERR_GDI)
  EndIf

  ClearError()
  ProcedureReturn imageID
EndProcedure

Procedure.i CaptureLoad(path.s)
  If path = "" Or FileSize(path) < 0
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  UsePNGImageDecoder()
  UseJPEGImageDecoder()

  Protected imageID = LoadImage(#PB_Any, path)
  If Not imageID
    UsePNGImageDecoder()
    imageID = LoadImage(#PB_Any, path)
  EndIf
  If Not imageID
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  Protected *img.TalosImage = CaptureFromImage(imageID)
  FreeImage(imageID)
  ProcedureReturn *img
EndProcedure

; Maps a file extension to a PureBasic image encoder, 0 when unsupported.
Procedure.i ImageFormatFromPath(path.s)
  Select LCase(GetExtensionPart(path))
    Case "png"
      ProcedureReturn #PB_ImagePlugin_PNG
    Case "bmp"
      ProcedureReturn #PB_ImagePlugin_BMP
    Case "jpg", "jpeg"
      ProcedureReturn #PB_ImagePlugin_JPEG
  EndSelect
  ProcedureReturn 0
EndProcedure

Procedure.i CaptureSave(*img.TalosImage, path.s, format = -1)
  If Not CaptureIsValid(*img)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If path = ""
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  If format = -1
    format = ImageFormatFromPath(path)
  EndIf
  If format = 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  UsePNGImageEncoder()
  UseJPEGImageEncoder()

  Protected imageID = CaptureToImage(*img, #PB_Any, #True)
  If Not imageID
    ProcedureReturn #False
  EndIf

  Protected ok = SaveImage(imageID, path, format)
  FreeImage(imageID)

  If Not ok
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i CaptureClone(*img.TalosImage)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  ProcedureReturn CaptureFromMemory(*img\pixels, *img\width, *img\height, *img\stride)
EndProcedure

Procedure.i CaptureCrop(*img.TalosImage, x, y, width, height)
  If Not CaptureIsValid(*img) Or width <= 0 Or height <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If x < 0 Or y < 0 Or x + width > *img\width Or y + height > *img\height
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected *crop.TalosImage = SurfaceAcquire(width, height)
  If Not *crop
    ProcedureReturn 0
  EndIf

  Protected row
  For row = 0 To height - 1
    CopyMemory(*img\pixels + (y + row) * *img\stride + x * 4,
               *crop\pixels + row * *crop\stride,
               width * 4)
  Next

  ClearError()
  ProcedureReturn *crop
EndProcedure

Procedure.i CaptureFill(*img.TalosImage, color)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf

  Protected value.l = $FF000000 | (color & $FFFFFF)
  Protected row
  Protected *pixel.Long
  For row = 0 To *img\height - 1
    *pixel = *img\pixels + row * *img\stride
    Protected column
    For column = 0 To *img\width - 1
      *pixel\l = value
      *pixel + 4
    Next
  Next

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i FreeCapture(*img.TalosImage)
  If Not *img
    ProcedureReturn #True
  EndIf
  If *img\signature <> #TALOS_IMAGE_SIG
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  SurfaceRelease(*img)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i SetPixelAt(*img.TalosImage, x, y, color)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  If x < 0 Or y < 0 Or x >= *img\width Or y >= *img\height
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  PokeL(*img\pixels + y * *img\stride + x * 4, $FF000000 | (color & $FFFFFF))
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetPixelAt(*img.TalosImage, x, y)
  If Not CaptureIsValid(*img)
    ProcedureReturn -1
  EndIf
  If x < 0 Or y < 0 Or x >= *img\width Or y >= *img\height
    SetError(#ERR_INVALID_PARAM)
    ProcedureReturn -1
  EndIf
  ProcedureReturn PeekL(*img\pixels + y * *img\stride + x * 4) & $FFFFFF
EndProcedure

Procedure.i CaptureWidth(*img.TalosImage)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  ProcedureReturn *img\width
EndProcedure

Procedure.i CaptureHeight(*img.TalosImage)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  ProcedureReturn *img\height
EndProcedure

Procedure.i CaptureStride(*img.TalosImage)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  ProcedureReturn *img\stride
EndProcedure

Procedure.i CaptureData(*img.TalosImage)
  If Not CaptureIsValid(*img)
    ProcedureReturn 0
  EndIf
  ProcedureReturn *img\pixels
EndProcedure

Procedure.i CaptureIsValid(*img.TalosImage)
  If Not *img
    ProcedureReturn #False
  EndIf
  ProcedureReturn Bool(*img\signature = #TALOS_IMAGE_SIG)
EndProcedure
