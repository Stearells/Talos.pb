; ============================================================================
;  Talos.pb - clipboard access
;
;  Text is written as CF_UNICODETEXT and images as CF_DIB(V5) through the
;  PureBasic image API, so the data is interchangeable with every Windows
;  application. Failures are reported through the usual error model instead
;  of the silent #False that the raw WinAPI clipboard calls would give.
; ============================================================================

#TALOS_CLIPBOARD_RETRIES = 40   ; 40 x 5 ms = 200 ms of contention handling.
#TALOS_CF_UNICODETEXT    = 13

; Opens the clipboard, retrying while another process holds it. Returns
; #False with #ERR_BUSY (or #ERR_ABORTED) when it stays locked.
Procedure.i ClipboardOpen()
  Protected attempt
  For attempt = 1 To #TALOS_CLIPBOARD_RETRIES
    If OpenClipboard_(0)
      ClearError()
      ProcedureReturn #True
    EndIf
    If Not Sleep(5)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  Next
  ProcedureReturn SetError(#ERR_BUSY)
EndProcedure

; Returns the clipboard sequence number. It changes on every modification and
; is the basis of ClipboardWaitChange().
Procedure.i ClipboardSequence()
  ProcedureReturn GetClipboardSequenceNumber_()
EndProcedure

; Writes Unicode text to the clipboard.
Procedure.i ClipboardSetText(text.s)
  If Not ClipboardOpen()
    ProcedureReturn #False
  EndIf

  Protected bytes = (Len(text) + 1) * 2
  Protected *memory = GlobalAlloc_(#GMEM_MOVEABLE, bytes)
  If Not *memory
    CloseClipboard_()
    ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
  EndIf

  Protected *locked = GlobalLock_(*memory)
  If Not *locked
    GlobalFree_(*memory)
    CloseClipboard_()
    ProcedureReturn SetError(#ERR_OUT_OF_MEMORY)
  EndIf

  PokeS(*locked, text, -1, #PB_Unicode)
  GlobalUnlock_(*memory)

  EmptyClipboard_()
  If Not SetClipboardData_(#TALOS_CF_UNICODETEXT, *memory)
    ; Ownership stays with us when SetClipboardData fails.
    GlobalFree_(*memory)
    CloseClipboard_()
    ProcedureReturn SetError(#ERR_BUSY)
  EndIf

  CloseClipboard_()
  ClearError()
  ProcedureReturn #True
EndProcedure

; Returns the Unicode text on the clipboard, or "" when there is none.
Procedure.s ClipboardGetText()
  If Not ClipboardOpen()
    ProcedureReturn ""
  EndIf

  Protected handle = GetClipboardData_(#TALOS_CF_UNICODETEXT)
  If Not handle
    CloseClipboard_()
    ClearError()
    ProcedureReturn ""
  EndIf

  Protected *locked = GlobalLock_(handle)
  Protected text.s = ""
  If *locked
    text = PeekS(*locked, -1, #PB_Unicode)
    GlobalUnlock_(handle)
  EndIf

  CloseClipboard_()
  ClearError()
  ProcedureReturn text
EndProcedure

; Removes everything from the clipboard.
Procedure.i ClipboardClear()
  If Not ClipboardOpen()
    ProcedureReturn #False
  EndIf

  Protected ok = EmptyClipboard_()
  CloseClipboard_()

  If Not ok
    ProcedureReturn SetError(#ERR_BUSY)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

; Copies a Talos surface to the clipboard as a bitmap.
Procedure.i ClipboardSetImage(*img.TalosImage)
  If Not CaptureIsValid(*img)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected imageID = CaptureToImage(*img, #PB_Any, #True)
  If Not imageID
    ProcedureReturn #False
  EndIf

  Protected ok = SetClipboardImage(imageID)
  FreeImage(imageID)

  If Not ok
    ProcedureReturn SetError(#ERR_BUSY)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

; Returns the bitmap on the clipboard as a new surface, or 0 when there is
; none. The caller owns the surface and releases it with FreeCapture().
Procedure.i ClipboardGetImage()
  Protected imageID = GetClipboardImage(#PB_Any)
  If Not imageID
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf

  Protected *img.TalosImage = CaptureFromImage(imageID)
  FreeImage(imageID)
  ProcedureReturn *img
EndProcedure

; Waits until the clipboard changes. sequence < 0 samples the current value
; first, so a change that happens after this call is always observed. Pass an
; earlier ClipboardSequence() value to wait for a change relative to that
; point in time.
Procedure.i ClipboardWaitChange(timeout = -1, sequence = -1, *outSequence.Integer = 0)
  If sequence < 0
    sequence = ClipboardSequence()
  EndIf

  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait
  Protected current

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    current = ClipboardSequence()
    If current <> sequence
      If *outSequence.Integer
        *outSequence\i = current
      EndIf
      ClearError()
      ProcedureReturn #True
    EndIf

    If NowMs() >= deadline
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    If Not Sleep(50)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  ForEver
EndProcedure
