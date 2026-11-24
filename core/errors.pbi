; ============================================================================
;  Talos.pb - error handling
;
;  The error code is stored in thread-local storage, so concurrent worker
;  threads cannot overwrite each other's LastError(). If TLS allocation is
;  unavailable the code falls back to a process wide slot.
; ============================================================================

; Returns the TLS slot index, allocating it on first use. -2 means that TLS
; is not available and the fallback slot must be used.
Procedure.i ErrorSlot()
  If gTlsErrorSlot < 0
    Protected slot = TlsAlloc_()
    If slot < 0 Or slot = $FFFFFFFF
      gTlsErrorSlot = -2
    Else
      gTlsErrorSlot = slot
    EndIf
  EndIf
  ProcedureReturn gTlsErrorSlot
EndProcedure

Procedure.i LastError()
  Protected slot = ErrorSlot()
  If slot >= 0
    ProcedureReturn TlsGetValue_(slot)
  EndIf
  ProcedureReturn gLastErrorFallback
EndProcedure

Procedure.s ErrorName(code)
  Select code
    Case #ERR_OK            : ProcedureReturn "ERR_OK"
    Case #ERR_UNKNOWN       : ProcedureReturn "ERR_UNKNOWN"
    Case #ERR_INVALID_PARAM : ProcedureReturn "ERR_INVALID_PARAM"
    Case #ERR_OUT_OF_MEMORY : ProcedureReturn "ERR_OUT_OF_MEMORY"
    Case #ERR_GDI           : ProcedureReturn "ERR_GDI"
    Case #ERR_CAPTURE       : ProcedureReturn "ERR_CAPTURE"
    Case #ERR_NO_WINDOW     : ProcedureReturn "ERR_NO_WINDOW"
    Case #ERR_NOT_FOUND     : ProcedureReturn "ERR_NOT_FOUND"
    Case #ERR_TIMEOUT       : ProcedureReturn "ERR_TIMEOUT"
    Case #ERR_ABORTED       : ProcedureReturn "ERR_ABORTED"
    Case #ERR_FILE          : ProcedureReturn "ERR_FILE"
    Case #ERR_TEMPLATE      : ProcedureReturn "ERR_TEMPLATE"
    Case #ERR_HOOK          : ProcedureReturn "ERR_HOOK"
    Case #ERR_NOT_SUPPORTED : ProcedureReturn "ERR_NOT_SUPPORTED"
    Case #ERR_BUSY          : ProcedureReturn "ERR_BUSY"
    Case #ERR_ACCESS        : ProcedureReturn "ERR_ACCESS"
  EndSelect
  ProcedureReturn "ERR_UNKNOWN"
EndProcedure

Procedure.s ErrorString(code)
  Select code
    Case #ERR_OK            : ProcedureReturn "No error"
    Case #ERR_UNKNOWN       : ProcedureReturn "Unclassified error"
    Case #ERR_INVALID_PARAM : ProcedureReturn "Invalid parameter"
    Case #ERR_OUT_OF_MEMORY : ProcedureReturn "Out of memory"
    Case #ERR_GDI           : ProcedureReturn "GDI operation failed"
    Case #ERR_CAPTURE       : ProcedureReturn "Capture failed"
    Case #ERR_NO_WINDOW     : ProcedureReturn "Window not found"
    Case #ERR_NOT_FOUND     : ProcedureReturn "Requested element not found"
    Case #ERR_TIMEOUT       : ProcedureReturn "Operation timed out"
    Case #ERR_ABORTED       : ProcedureReturn "Operation aborted"
    Case #ERR_FILE          : ProcedureReturn "File operation failed"
    Case #ERR_TEMPLATE      : ProcedureReturn "Invalid template"
    Case #ERR_HOOK          : ProcedureReturn "Hook installation failed"
    Case #ERR_NOT_SUPPORTED : ProcedureReturn "Operation not supported"
    Case #ERR_BUSY          : ProcedureReturn "Resource busy"
    Case #ERR_ACCESS        : ProcedureReturn "Access denied"
  EndSelect
  ProcedureReturn "Unclassified error"
EndProcedure

Procedure.s LastErrorString()
  ProcedureReturn ErrorString(LastError())
EndProcedure

Procedure ClearError()
  Protected slot = ErrorSlot()
  If slot >= 0
    TlsSetValue_(slot, #ERR_OK)
  Else
    gLastErrorFallback = #ERR_OK
  EndIf
EndProcedure

Procedure.i SetError(code)
  Protected slot = ErrorSlot()
  If slot >= 0
    TlsSetValue_(slot, code)
  Else
    gLastErrorFallback = code
  EndIf
  ProcedureReturn #False
EndProcedure
