; ============================================================================
;  Talos.pb - process launch and inspection
;
;  Launching is delegated to the PureBasic process library (RunProgram and
;  friends); inspection uses OpenProcess + QueryFullProcessImageNameW, which
;  PureBasic does not expose.
; ============================================================================

CompilerIf Not Defined(STILL_ACTIVE, #PB_Constant)
  #STILL_ACTIVE = 259
CompilerEndIf

; Opens kernel32 and resolves QueryFullProcessImageNameW once.
Procedure.i ProcessResolve()
  If gLibKernel = 0
    gLibKernel = OpenLibrary(#PB_Any, "kernel32.dll")
    If gLibKernel
      gQueryProcessNameFn = GetFunction(gLibKernel, "QueryFullProcessImageNameW")
    EndIf
  EndIf
  ProcedureReturn Bool(gQueryProcessNameFn <> 0)
EndProcedure

; Returns #True while the PID refers to a running process. No error side
; effects: the callers decide how a missing process is reported.
Procedure.i ProcessAlive(pid)
  Protected handle = OpenProcess_(#PROCESS_QUERY_LIMITED_INFORMATION, 0, pid)
  If Not handle
    ProcedureReturn #False
  EndIf

  Protected exitCode
  Protected alive = Bool(GetExitCodeProcess_(handle, @exitCode) And exitCode = #STILL_ACTIVE)
  CloseHandle_(handle)
  ProcedureReturn alive
EndProcedure

; Returns the full image path of a process, or "" with an error code.
Procedure.s ProcessFullPath(pid)
  If pid <= 0
    SetError(#ERR_INVALID_PARAM)
    ProcedureReturn ""
  EndIf
  If Not ProcessResolve()
    SetError(#ERR_NOT_SUPPORTED)
    ProcedureReturn ""
  EndIf

  Protected handle = OpenProcess_(#PROCESS_QUERY_LIMITED_INFORMATION, 0, pid)
  If Not handle
    If GetLastError_() = 87           ; ERROR_INVALID_PARAMETER: no such PID.
      SetError(#ERR_NOT_FOUND)
    Else
      SetError(#ERR_ACCESS)
    EndIf
    ProcedureReturn ""
  EndIf

  Protected buffer.s = Space(1024)
  Protected size = 512                ; TCHARs, including the terminator.
  Protected query.TalosProtoQueryProcessName = gQueryProcessNameFn
  Protected ok = query(handle, 0, @buffer, @size)
  CloseHandle_(handle)

  If Not ok Or size <= 0
    SetError(#ERR_NOT_SUPPORTED)
    ProcedureReturn ""
  EndIf

  ClearError()
  ProcedureReturn PeekS(@buffer, size)
EndProcedure

; Starts a program and returns its process ID, or #False with an error.
Procedure.i Run(exe.s, args.s = "", workingDir.s = "")
  If Trim(exe) = ""
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected program = RunProgram(exe, args, workingDir, #PB_Program_Open)
  If Not program
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  Protected pid = ProgramID(program)
  ; Closing the PureBasic handle never terminates the process.
  CloseProgram(program)

  If Not pid
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  ClearError()
  ProcedureReturn pid
EndProcedure

; Starts a program and waits for it. Returns the exit code.
;
; timeout < 0 waits without a limit: unlike the Wait* functions, -1 does not
; mean "default timeout" here, because silently killing a long running program
; would be destructive. When the timeout expires the process is terminated and
; the call returns #False with #ERR_TIMEOUT.
Procedure.i RunWait(exe.s, args.s = "", timeout = -1, workingDir.s = "")
  If Trim(exe) = ""
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected program = RunProgram(exe, args, workingDir, #PB_Program_Open)
  If Not program
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  Protected deadline.q = 0
  If timeout >= 0
    deadline = NowMs() + timeout
  EndIf

  While ProgramRunning(program)
    If gAbort
      KillProgram(program)
      WaitProgram(program)
      CloseProgram(program)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If timeout >= 0 And NowMs() >= deadline
      KillProgram(program)
      WaitProgram(program)
      CloseProgram(program)
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    Delay(5)
  Wend

  Protected exitCode = ProgramExitCode(program)
  CloseProgram(program)

  ClearError()
  ProcedureReturn exitCode
EndProcedure

; Returns #True while the process exists. A missing process is a valid answer,
; so it does not set an error; an invalid PID does.
Procedure.i ProcessExists(pid)
  If pid <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  ClearError()
  ProcedureReturn ProcessAlive(pid)
EndProcedure

; Terminates a process. Returns #True once TerminateProcess() succeeded.
Procedure.i ProcessClose(pid)
  If pid <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If pid = GetCurrentProcessId_()
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  If Not ProcessAlive(pid)
    ProcedureReturn SetError(#ERR_NOT_FOUND)
  EndIf

  Protected handle = OpenProcess_(#PROCESS_TERMINATE, 0, pid)
  If Not handle
    ProcedureReturn SetError(#ERR_ACCESS)
  EndIf

  Protected ok = TerminateProcess_(handle, 1)
  CloseHandle_(handle)

  If Not ok
    ProcedureReturn SetError(#ERR_ACCESS)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

; Returns the executable file name without its directory, e.g. "notepad.exe".
Procedure.s ProcessGetName(pid)
  Protected path.s = ProcessFullPath(pid)
  If path = ""
    ProcedureReturn ""
  EndIf
  ProcedureReturn GetFilePart(path)
EndProcedure

; Returns the full executable path.
Procedure.s ProcessGetPath(pid)
  ProcedureReturn ProcessFullPath(pid)
EndProcedure

; Waits until a process has exited.
Procedure.i WaitProcessClose(pid, timeout = -1)
  If pid <= 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected wait = ResolveTimeout(timeout)
  Protected deadline.q = NowMs() + wait

  Repeat
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    If Not ProcessExists(pid)
      ClearError()
      ProcedureReturn #True
    EndIf

    If NowMs() >= deadline
      ProcedureReturn SetError(#ERR_TIMEOUT)
    EndIf

    If Not Sleep(10)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  ForEver
EndProcedure
