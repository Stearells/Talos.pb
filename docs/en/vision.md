# Vision

All vision calls work on a `*TalosImage` surface: a 32-bit top-down BGRA DIB
section. Capture once and search the buffer many times; `PixelSearch()` and
`ImageSearch()` never call GDI.

## Capturing

```purebasic
Define *full.TalosImage     = CaptureScreen()                  ; whole desktop
Define *region.TalosImage   = CaptureScreen(100, 100, 640, 480)
Define *window.TalosImage   = CaptureWindow(hWnd)              ; frame included
Define *client.TalosImage   = CaptureWindowClient(hWnd)        ; client area only
```

`CaptureScreen()` interprets its rectangle with the active coordinate mode.
When both `width` and `height` are `0` (the defaults), the whole virtual
desktop is captured; if only one of them is `0`, the call fails with
`#ERR_INVALID_PARAM`. Negative sizes are rejected as well.

Other constructors:

```purebasic
Define *blank.TalosImage   = CaptureCreate(320, 200)           ; zero filled
Define *fromFile.TalosImage = CaptureLoad("shot.png")          ; PNG/BMP/JPG
Define *fromImage.TalosImage = CaptureFromImage(imageID)       ; PureBasic image
Define *raw.TalosImage     = CaptureFromMemory(*pixels, w, h, stride)
Define *copy.TalosImage    = CaptureClone(*source)
Define *crop.TalosImage    = CaptureCrop(*source, x, y, w, h)
```

The capture functions take a surface from a small internal pool. Call
`FreeCapture()` when you are done so the GDI objects can be reused:

```purebasic
If *region
  ; ... work with the surface ...
  FreeCapture(*region)
EndIf
```

`FreeCapture(0)` is a safe no-op. Accessors (`CaptureWidth`, `CaptureHeight`,
`CaptureStride`, `CaptureData`, `CaptureIsValid`) accept null pointers and
return `0` or `#False`.

## Exporting to PureBasic and saving

Surfaces convert to PureBasic images and to image files without leaving the
framework:

```purebasic
Define imageID = CaptureToImage(*img)                  ; new 32-bit PB image
CaptureToImage(*img, imageID)                          ; reuse or resize
CaptureSave(*img, "shot.png")                          ; format from extension
CaptureSave(*img, "capture.bmp", #PB_ImagePlugin_BMP)  ; explicit encoder
```

`CaptureToImage()` returns an image ID that works with `ImageID()` in
`DrawImage()`, with an `ImageGadget`, or with `SaveImage()`. Every pixel is
written opaque by default, because captures do not carry meaningful alpha; pass
`opaque = #False` to keep the alpha bytes of the surface. An existing image of
the wrong size is resized; an image that is not 32-bit is filled through a
temporary buffer, so its original depth is preserved.

`CaptureSave()` writes PNG, BMP or JPEG straight from the surface and returns
`#True` on success. Unknown extensions fail with `#ERR_INVALID_PARAM`; missing
directories and unwritable files fail with `#ERR_FILE`. `CaptureLoad()` reads
the same formats back.

## Pixels

Public colors are `$RRGGBB`; the alpha byte is not used by any comparison.

```purebasic
SetPixelAt(*img, 10, 20, $FF0000)
Define color = GetPixelAt(*img, 10, 20)    ; $FF0000, or -1 out of range
CaptureFill(*img, $101820)
```

## Pixel search

```purebasic
Define x, y
If PixelSearch(*img, $FF0000, 8, @x, @y)
  Debug "red pixel at " + Str(x) + ", " + Str(y)
EndIf
```

Parameters:

| Parameter | Meaning |
| --- | --- |
| `color` | Target `$RRGGBB` value |
| `tolerance` | Allowed difference per channel, `0..255` |
| `stepSize` | Pixel stride; `2` checks every second column and row |
| `variation` | Optional limit on the **sum** of channel differences (`0..765`); `-1` disables it |

Region search keeps the full-surface coordinate system:

```purebasic
PixelSearchRegion(*img, 100, 50, 200, 100, $00FF00, 0, @x, @y)
```

Collect every match, optionally capped:

```purebasic
NewList hits.TalosHit()
Define count = PixelSearchAll(*img, $FF0000, 0, hits(), 1, -1, 100)
```

`PixelSearchAll()` returns the number of hits, `0` when nothing matched
(`#ERR_NOT_FOUND`), or `-1` on invalid arguments or abort. Pixel hits have
`width = height = 1` and `score = 100.0`.

Search several colors in one pass:

```purebasic
Dim colors.l(2)
colors(0) = $FF0000
colors(1) = $00FF00
colors(2) = $0000FF

Define index
If PixelSearchAny(*img, colors(), 4, @x, @y, @index)
  Debug "color index " + Str(index)
EndIf
```

## Templates

```purebasic
Define *tpl.TalosTemplate = CreateTemplate(*source)
Define *tpl2.TalosTemplate = LoadTemplateFromImage(imageID)
Define *tpl3.TalosTemplate = LoadTemplateFromFile("button.png")
FreeTemplate(*tpl)
```

`CreateTemplate()` copies the pixels, so the source surface can be freed
immediately. The default mask color is `$FF00FF`; pixels of that color inside
the template are ignored:

```purebasic
SetDefaultMaskColor($FF00FF)
Define *masked.TalosTemplate = LoadTemplateFromFile("sprite.png")
Define *opaque.TalosTemplate = LoadTemplateFromFile("photo.png", #MASK_NONE)
Define *custom.TalosTemplate = CreateTemplate(*img, $00FF00)
```

## Image search

```purebasic
Define x, y
Define score.f
If ImageSearch(*haystack, *tpl, 8, @x, @y, 100.0, @score)
  Debug "found at " + Str(x) + ", " + Str(y) + " score " + StrF(score, 1)
EndIf
```

- `tolerance` is per channel, `0..255`.
- `minMatchPercent` `100.0` requires every unmasked pixel to match. Lower
  values allow partial matches; the score is the percentage of matching
  opaque pixels.
- `*outScore` is optional. The score is always `100.0` for a full match.
- `stepSize` skips candidate positions. Use `2` or `3` for large haystacks,
  then re-check the found area at step `1` if necessary.

Collect all matches in reading order:

```purebasic
NewList hits.TalosHit()
Define n = ImageSearchAll(*haystack, *tpl, 0, hits(), 95.0, 50)
```

After a hit, the horizontal scan skips the template width, so hits do not
overlap horizontally. `maxHits` `0` means unlimited. The return value is the
number of hits, `0` when none were found, or `-1` on error.

Try several templates and learn which one matched:

```purebasic
Dim templates.i(1)
templates(0) = *buttonTemplate
templates(1) = *iconTemplate

Define index
If ImageSearchAny(*haystack, templates(), 8, @x, @y, @index, 95.0)
  Debug "template " + Str(index) + " matched"
EndIf
```

## Geometric filters

Filters modify a `TalosHit` list in place and return the number of remaining
hits, or `-1` on invalid input:

```purebasic
FilterBySize(hits(), 16, 16)               ; at least 16x16, no upper bound
FilterBySize(hits(), 16, 16, 64, 64)       ; 16x16 .. 64x64
FilterByRect(hits(), 100, 100, 400, 300)   ; top-left corner inside the rect
FilterByColorAt(hits(), *img, 4, 4, $FFFFFF, 8)
```

`FilterByColorAt()` is useful when a template matches both an active and a
disabled widget: check a pixel that encodes the state.

## Performance notes

- An exact-color scan of a 1920x1080 surface completes in roughly 8-10 ms on
  reference hardware; a per-channel tolerance adds comparisons and stays
  around 10-13 ms.
- A 64x64 template search over the same surface typically finishes in about
  10 ms without tolerance and around 25 ms with tolerance, including the case
  where the template is absent. Templates are pre-analysed when they are
  created, so the scan spends its time on the surface, not on setup.
- Reuse capture surfaces and templates instead of rebuilding them for every
  search.
- Use `PixelSearch` for large uniform targets and `ImageSearch` when shape or
  text matters.
- Increase `stepSize` for coarse search, but remember that a hit can be at most
  `stepSize - 1` pixels away from the reported position.
