; ============================================================================
;  Talos.pb - logger
; ============================================================================

Procedure.s LogLevelName(level)
  Select level
    Case #LOG_DEBUG : ProcedureReturn "DEBUG"
    Case #LOG_INFO  : ProcedureReturn "INFO "
    Case #LOG_WARN  : ProcedureReturn "WARN "
    Case #LOG_ERROR : ProcedureReturn "ERROR"
  EndSelect
  ProcedureReturn "INFO "
EndProcedure

Procedure.i SetLoggerLevel(level)
  If level < #LOG_DEBUG Or level > #LOG_OFF
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  gLogLevel = level
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i GetLoggerLevel()
  ProcedureReturn gLogLevel
EndProcedure

Procedure.i SetLoggerTarget(target)
  If target < 0 Or target > (#LOG_TO_FILE | #LOG_TO_CONSOLE | #LOG_TO_DEBUG | #LOG_TO_WINDOW)
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  gLogTarget = target
  ClearError()
  ProcedureReturn gLogTarget
EndProcedure

Procedure.i GetLoggerTarget()
  ProcedureReturn gLogTarget
EndProcedure

Procedure.i SetLogFile(path.s)
  If path = ""
    gLogFile = ""
    gLogTarget = gLogTarget & (~#LOG_TO_FILE)
    ClearError()
    ProcedureReturn #True
  EndIf

  Protected file = CreateFile(#PB_Any, path)
  If Not file
    ProcedureReturn SetError(#ERR_FILE)
  EndIf
  CloseFile(file)

  gLogFile = path
  gLogTarget = gLogTarget | #LOG_TO_FILE
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.s GetLogFile()
  ProcedureReturn gLogFile
EndProcedure

; Closes the optional log window. Safe to call at any time.
Procedure CloseLogWindow()
  If gLogWindow
    If IsWindow_(gLogWindow)
      CloseWindow(gLogWindow)
    EndIf
    gLogWindow = 0
    gLogGadget = 0
  EndIf
EndProcedure

; Creates the log window on first use. Returns #True when it is ready.
Procedure.i LogWindowReady()
  If gLogWindow
    If IsWindow_(gLogWindow)
      ProcedureReturn #True
    EndIf
    gLogWindow = 0
    gLogGadget = 0
  EndIf

  gLogWindow = OpenWindow(#PB_Any, 40, 40, 760, 280, "Talos Log",
                          #PB_Window_SystemMenu | #PB_Window_TitleBar | #PB_Window_SizeGadget)
  If Not gLogWindow
    ProcedureReturn #False
  EndIf

  gLogGadget = EditorGadget(#PB_Any, 0, 0, 760, 280)
  If Not gLogGadget
    CloseWindow(gLogWindow)
    gLogWindow = 0
    ProcedureReturn #False
  EndIf

  ProcedureReturn #True
EndProcedure

Procedure LogWindowWrite(line.s)
  If Not LogWindowReady()
    ProcedureReturn
  EndIf

  Protected text.s = GetGadgetText(gLogGadget)
  If text = ""
    text = line
  Else
    text = text + #CRLF$ + line
  EndIf
  If Len(text) > 20000
    text = Right(text, 12000)
  EndIf
  SetGadgetText(gLogGadget, text)
EndProcedure

Procedure LogMessage(level, message.s)
  If level < gLogLevel Or gLogLevel = #LOG_OFF
    ProcedureReturn
  EndIf

  Protected line.s = "[" + FormatDate("%yyyy-%mm-%dd %hh:%ii:%ss", Date()) + "." +
                     RSet(Str(NowMs() % 1000), 3, "0") + "] [" +
                     LogLevelName(level) + "] " + message

  If gLogMutex
    LockMutex(gLogMutex)
  EndIf

  If (gLogTarget & #LOG_TO_FILE) And gLogFile <> ""
    Protected file = OpenFile(#PB_Any, gLogFile)
    If file
      FileSeek(file, Lof(file))
      WriteStringN(file, line, #PB_UTF8)
      CloseFile(file)
    EndIf
  EndIf

  If gLogTarget & #LOG_TO_WINDOW
    LogWindowWrite(line)
  EndIf

  Protected stdout = GetStdHandle_(#STD_OUTPUT_HANDLE)
  If (gLogTarget & #LOG_TO_CONSOLE) And stdout <> 0 And stdout <> #INVALID_HANDLE_VALUE
    PrintN(line)
  EndIf

  If gLogTarget & #LOG_TO_DEBUG
    Debug line
  EndIf

  If gLogMutex
    UnlockMutex(gLogMutex)
  EndIf
EndProcedure

Procedure LogDebug(message.s)
  LogMessage(#LOG_DEBUG, message)
EndProcedure

Procedure LogInfo(message.s)
  LogMessage(#LOG_INFO, message)
EndProcedure

Procedure LogWarn(message.s)
  LogMessage(#LOG_WARN, message)
EndProcedure

Procedure LogError(message.s)
  LogMessage(#LOG_ERROR, message)
EndProcedure
