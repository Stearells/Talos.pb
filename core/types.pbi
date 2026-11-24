; ============================================================================
;  Talos.pb - public types, constants and enumerations
;
;  This file is included inside "DeclareModule Talos". Everything declared
;  here is part of the public API. All constants are reachable as
;  "Talos::#NAME" or, after "UseModule Talos", as "#NAME".
; ============================================================================

; ---------------------------------------------------------------------------
;  Version
; ---------------------------------------------------------------------------
#TALOS_VERSION$   = "1.0.0"
#TALOS_NAME$      = "Talos"

; ---------------------------------------------------------------------------
;  Coordinate modes (AG_SetCoordMode / Talos::SetCoordMode)
; ---------------------------------------------------------------------------
#COORD_SCREEN = 0   ; Absolute desktop coordinates (default).
#COORD_WINDOW = 1   ; Relative to the target window's upper-left corner.
#COORD_CLIENT = 2   ; Relative to the target window's client-area origin.

; ---------------------------------------------------------------------------
;  Mouse buttons
; ---------------------------------------------------------------------------
#MOUSE_LEFT   = 0
#MOUSE_RIGHT  = 1
#MOUSE_MIDDLE = 2
#MOUSE_X1     = 3
#MOUSE_X2     = 4

; ---------------------------------------------------------------------------
;  Click strategies
; ---------------------------------------------------------------------------
#CLICK_JUMP = 0     ; Teleport the cursor, then click.
#CLICK_MOVE = 1     ; Move along a bezier curve, then click.

; ---------------------------------------------------------------------------
;  Modifier bit mask for KeyboardHotKeyUnicode()
; ---------------------------------------------------------------------------
#MODKEY_CTRL  = 1
#MODKEY_SHIFT = 2
#MODKEY_ALT   = 4
#MODKEY_WIN   = 8

; ---------------------------------------------------------------------------
;  Global hotkeys (HotkeyRegister)
;
;  The modifier bits deliberately use the WinAPI MOD_* layout, so the values
;  can be passed to RegisterHotKey() unchanged.
; ---------------------------------------------------------------------------
#HK_ALT    = 1
#HK_CTRL   = 2
#HK_SHIFT  = 4
#HK_WIN    = 8

#HOTKEY_SOFT = 0   ; RegisterHotKey: other applications never see the key.
#HOTKEY_HARD = 1   ; WH_KEYBOARD_LL: the combination is swallowed system wide.
#HOTKEY_AUTO = 2   ; Try soft first, fall back to hard when it is taken.

#HOTKEY_MAX  = 64  ; Registered combinations per process.

; ---------------------------------------------------------------------------
;  DPI awareness (GetDpiAwareness)
; ---------------------------------------------------------------------------
#DPI_AWARENESS_NONE        = 0  ; No awareness: the OS virtualizes coordinates.
#DPI_AWARENESS_SYSTEM      = 1  ; System DPI only (one scale for all monitors).
#DPI_AWARENESS_PER_MONITOR = 2  ; Per-monitor v1 or v2 (recommended).

; ---------------------------------------------------------------------------
;  Window title matching modes
; ---------------------------------------------------------------------------
#MATCH_CONTAINS    = 0  ; Title contains the pattern (default).
#MATCH_EXACT       = 1  ; Title equals the pattern.
#MATCH_STARTS_WITH = 2  ; Title starts with the pattern.
#MATCH_REGEX       = 3  ; Pattern is a regular expression.

; ---------------------------------------------------------------------------
;  Logger
; ---------------------------------------------------------------------------
#LOG_DEBUG = 0
#LOG_INFO  = 1
#LOG_WARN  = 2
#LOG_ERROR = 3
#LOG_OFF   = 4

#LOG_TO_FILE    = 1
#LOG_TO_CONSOLE = 2
#LOG_TO_DEBUG   = 4
#LOG_TO_WINDOW  = 8

; ---------------------------------------------------------------------------
;  Error codes
; ---------------------------------------------------------------------------
Enumeration TalosError
  #ERR_OK              ; No error.
  #ERR_UNKNOWN         ; Unclassified failure.
  #ERR_INVALID_PARAM   ; A parameter is outside its valid range.
  #ERR_OUT_OF_MEMORY   ; Allocation failed.
  #ERR_GDI             ; A GDI call failed.
  #ERR_CAPTURE         ; Screen or window capture failed.
  #ERR_NO_WINDOW       ; The window handle or pattern did not resolve.
  #ERR_NOT_FOUND       ; The requested pixel, image or control was not found.
  #ERR_TIMEOUT         ; A wait condition expired.
  #ERR_ABORTED         ; The operation was interrupted by RequestAbort().
  #ERR_FILE            ; A macro or template file could not be read or written.
  #ERR_TEMPLATE        ; The template is invalid or incompatible.
  #ERR_HOOK            ; A low-level hook could not be installed.
  #ERR_NOT_SUPPORTED   ; The operation is not available on this system.
  #ERR_BUSY            ; The resource is already in use (e.g. recording).
  #ERR_ACCESS          ; The operating system denied access to the resource.
EndEnumeration

; ---------------------------------------------------------------------------
;  Macro file format
; ---------------------------------------------------------------------------
#MACRO_MAGIC          = $534F4C54   ; "TLOS"
#MACRO_FILE_VERSION   = 1

; Macro event types.
#MACRO_EVENT_KEY_DOWN    = 1
#MACRO_EVENT_KEY_UP      = 2
#MACRO_EVENT_MOUSE_DOWN  = 3
#MACRO_EVENT_MOUSE_UP    = 4
#MACRO_EVENT_MOUSE_MOVE  = 5
#MACRO_EVENT_MOUSE_WHEEL = 6

; ---------------------------------------------------------------------------
;  Template mask defaults
; ---------------------------------------------------------------------------
#MASK_DEFAULT = -1     ; Use the global default mask color.
#MASK_NONE    = -2     ; Disable transparency masking.

; ---------------------------------------------------------------------------
;  Geometry
; ---------------------------------------------------------------------------
Structure TalosPoint
  x.i
  y.i
EndStructure

Structure TalosSize
  width.i
  height.i
EndStructure

Structure TalosRect
  x.i
  y.i
  width.i
  height.i
EndStructure

; ---------------------------------------------------------------------------
;  TalosImage - a 32-bit top-down BGRA surface.
;
;  Every capture function returns a pointer to this structure. The pixel
;  data is owned by the framework until FreeCapture() is called. Alpha is
;  not guaranteed for screen captures; comparisons always ignore it.
;
;  Fields marked "internal" are implementation details and may change.
; ---------------------------------------------------------------------------
Structure TalosImage
  signature.l          ; Internal magic ($544C494D = "MILT").
  width.i              ; Visible width in pixels.
  height.i             ; Visible height in pixels.
  stride.i             ; Distance between rows in bytes.
  *pixels              ; Pointer to the first BGRA pixel.
  hdc.i                ; Internal: memory DC.
  hbmp.i               ; Internal: DIB section.
  hOld.i               ; Internal: previously selected object.
  capacityWidth.i      ; Internal: allocated width.
  capacityHeight.i     ; Internal: allocated height.
  pooled.i             ; Internal: 1 when the image lives in the pool.
EndStructure

; ---------------------------------------------------------------------------
;  TalosTemplate - a searchable image template.
;
;  Created by LoadTemplateFromFile(), LoadTemplateFromImage() or
;  CreateTemplate(). Release with FreeTemplate().
; ---------------------------------------------------------------------------
Structure TalosTemplate
  signature.l          ; Internal magic ($504D4C54 = "TLMP").
  width.i
  height.i
  stride.i
  *pixels              ; BGRA pixels, owned by the template.
  *image               ; Internal: backing TalosImage (0 for raw templates).
  useMask.i            ; 1 when maskColor is used during comparison.
  maskColor.l         ; RGB color treated as transparent ($RRGGBB).
  opaquePixels.i       ; Number of pixels compared (mask excluded).
  probeCount.i         ; Internal: number of prepared probe pixels.
  probeX.i[16]         ; Internal: probe positions relative to the template.
  probeY.i[16]
  probeColor.l[16]     ; Internal: expected RGB value at each probe.
EndStructure

; ---------------------------------------------------------------------------
;  TalosHit - one search result.
;
;  Pixel searches report width = height = 1. Image searches report the
;  template size and the match score in percent.
; ---------------------------------------------------------------------------
Structure TalosHit
  x.i
  y.i
  width.i
  height.i
  score.f
  index.i
EndStructure

; ---------------------------------------------------------------------------
;  TalosMacroEvent - one recorded macro event (also the on-disk record).
; ---------------------------------------------------------------------------
Structure TalosMacroEvent
  time.q          ; Milliseconds since recording started.
  type.l          ; #MACRO_EVENT_* value.
  button.l        ; Mouse button, 0 when unused.
  vk.l            ; Virtual key code.
  scan.l          ; Scan code or Unicode code unit.
  x.l             ; Screen X (mouse events).
  y.l             ; Screen Y (mouse events).
  info.l          ; Wheel delta / key flags.
  reserved.l      ; Reserved for future use, always 0.
EndStructure
