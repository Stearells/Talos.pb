; ============================================================================
;  Talos.pb - vision public API
;
;  All vision functions operate on in-memory captures. Capture once, search
;  many times: no GDI calls happen during PixelSearch/ImageSearch.
;  Included inside "DeclareModule Talos".
; ============================================================================

; ---------------------------------------------------------------------------
;  Capture lifecycle
; ---------------------------------------------------------------------------

; Captures a rectangle of the desktop into a new 32-bit surface.
; x, y are interpreted with the active coordinate mode. width/height of 0
; capture the whole virtual desktop. Returns *TalosImage or 0 on failure.
Declare.i CaptureScreen(x = 0, y = 0, width = 0, height = 0)

; Captures the full window (including frame) with PrintWindow, falling back
; to BitBlt. Returns *TalosImage or 0 on failure.
Declare.i CaptureWindow(hWnd)

; Captures only the client area of a window. Returns *TalosImage or 0.
Declare.i CaptureWindowClient(hWnd)

; Creates an empty zero-filled surface (useful for synthetic images/tests).
Declare.i CaptureCreate(width, height)

; Loads PNG, BMP or JPG from disk into a new surface.
Declare.i CaptureLoad(path.s)

; Copies a PureBasic image (LoadImage/CreateImage) into a new surface.
Declare.i CaptureFromImage(imageID)

; Copies a surface into a PureBasic image, created or resized as needed.
; imageID #PB_Any creates a new image; otherwise the existing image is reused,
; resized when its geometry differs, and converted through a temporary 32-bit
; buffer when it is not 32-bit. opaque = #True replaces the alpha channel with
; 255, which is what drawing and file export expect; pass #False to copy the
; alpha bytes unchanged. Returns the image ID, or 0 on failure.
Declare.i CaptureToImage(*img, imageID = #PB_Any, opaque = #True)

; Saves a surface to PNG, BMP or JPEG. The format follows the file extension,
; or pass a #PB_ImagePlugin_* constant for paths without one. The file is
; written opaque, because captures do not carry meaningful transparency.
; Returns #True on success.
Declare.i CaptureSave(*img, path.s, format = -1)

; Copies raw 32-bit BGRA pixels into a new surface. stride 0 means width*4.
Declare.i CaptureFromMemory(*pixels, width, height, stride = 0)

; Duplicates a surface.
Declare.i CaptureClone(*img)

; Crops a surface into a new surface.
Declare.i CaptureCrop(*img, x, y, width, height)

; Fills the whole surface with an RGB color.
Declare.i CaptureFill(*img, color)

; Releases a surface. Null pointers are ignored. Returns #True.
Declare.i FreeCapture(*img)

; Writes one pixel (RGB color) into a surface.
Declare.i SetPixelAt(*img, x, y, color)

; Reads one pixel as $RRGGBB, or -1 when the coordinates are out of range.
Declare.i GetPixelAt(*img, x, y)

; Returns the surface width (0 for null/invalid surfaces).
Declare.i CaptureWidth(*img)

; Returns the surface height (0 for null/invalid surfaces).
Declare.i CaptureHeight(*img)

; Returns the byte distance between two rows (0 for invalid surfaces).
Declare.i CaptureStride(*img)

; Returns a pointer to the first pixel (0 for invalid surfaces).
Declare.i CaptureData(*img)

; Returns #True when the pointer references a valid Talos surface.
Declare.i CaptureIsValid(*img)

; ---------------------------------------------------------------------------
;  Pixel search
; ---------------------------------------------------------------------------

; Finds the first pixel matching color ($RRGGBB) within tolerance
; (0..255 per channel). stepSize skips pixels for a faster, coarser scan.
; variation >= 0 additionally limits the sum of channel differences
; (0..765). Writes the match into *outX.Integer/*outY.Integer (may be 0) and returns #True.
Declare.i PixelSearch(*img, color, tolerance, *outX.Integer, *outY.Integer, stepSize = 1, variation = -1)

; Searches only a sub-rectangle of the surface. Coordinates are surface
; relative. Returns #True and writes absolute surface coordinates.
Declare.i PixelSearchRegion(*img, x, y, width, height, color, tolerance, *outX.Integer, *outY.Integer, stepSize = 1, variation = -1)

; Collects every match into "hits". maxHits 0 means unlimited.
; Returns the number of hits, or -1 on error.
Declare.i PixelSearchAll(*img, color, tolerance, List hits.TalosHit(), stepSize = 1, variation = -1, maxHits = 0)

; Searches several colors at once (array of $RRGGBB values). On success
; *outColorIndex.Integer receives the index of the first matching color.
Declare.i PixelSearchAny(*img, Array colors.l(1), tolerance, *outX.Integer, *outY.Integer, *outColorIndex.Integer = 0, stepSize = 1, variation = -1)

; ---------------------------------------------------------------------------
;  Templates and image search
; ---------------------------------------------------------------------------

; Loads a template from disk (PNG/BMP/JPG). maskColor is an RGB color that
; is ignored during comparison; -1 uses GetDefaultMaskColor().
Declare.i LoadTemplateFromFile(path.s, maskColor = -1)

; Creates a template from a PureBasic image.
Declare.i LoadTemplateFromImage(imageID, maskColor = -1)

; Creates a template from an existing surface. The pixels are copied and the
; template is analysed once now, so later searches start immediately.
Declare.i CreateTemplate(*img, maskColor = -1)

; Releases a template.
Declare.i FreeTemplate(*tpl)

; Returns the default transparency color (initially $FF00FF).
Declare.i GetDefaultMaskColor()

; Sets the default transparency color. Returns the previous value.
Declare.i SetDefaultMaskColor(color)

; Finds one template inside a surface. tolerance is per channel (0..255).
; minMatchPercent 100.0 requires an exact (tolerance-aware) match; lower
; values allow partial matches. *outScore.f (optional) receives the score.
Declare.i ImageSearch(*haystack, *needle, tolerance, *outX.Integer, *outY.Integer, minMatchPercent.f = 100.0, *outScore = 0, stepSize = 1)

; Finds every non-overlapping match. maxHits 0 means unlimited.
; Returns the number of hits, or -1 on error.
Declare.i ImageSearchAll(*haystack, *needle, tolerance, List hits.TalosHit(), minMatchPercent.f = 100.0, maxHits = 0, stepSize = 1)

; Searches an array of template pointers. *outIndex.Integer receives the winning
; template index.
Declare.i ImageSearchAny(*haystack, Array templates.i(1), tolerance, *outX.Integer, *outY.Integer, *outIndex.Integer = 0, minMatchPercent.f = 100.0, *outScore = 0, stepSize = 1)

; ---------------------------------------------------------------------------
;  Geometric filters (operate in place on a hit list)
; ---------------------------------------------------------------------------

; Keeps hits whose width/height are inside the given bounds. A bound of 0
; means "unlimited". Returns the number of remaining hits.
Declare.i FilterBySize(List hits.TalosHit(), minWidth, minHeight, maxWidth = 0, maxHeight = 0)

; Keeps hits whose pixel at (hit.x + offsetX, hit.y + offsetY) matches the
; given color. Returns the number of remaining hits.
Declare.i FilterByColorAt(List hits.TalosHit(), *img, offsetX, offsetY, color, tolerance)

; Keeps hits whose top-left corner lies inside the rectangle.
Declare.i FilterByRect(List hits.TalosHit(), x, y, width, height)
