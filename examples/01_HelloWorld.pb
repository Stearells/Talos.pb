; ============================================================================
;  Talos.pb - example 01: Hello World
;
;  The smallest useful Talos program: it prints the framework version, the
;  desktop size, the current cursor position and the active coordinate mode.
;
;  Build:
;      pbcompiler examples\01_HelloWorld.pb /OUTPUT 01_HelloWorld.exe /CONSOLE
;  or simply:
;      task examples
; ============================================================================

EnableExplicit

XIncludeFile "../Talos.pbi"
UseModule Talos

OpenConsole()

PrintN("Talos " + #TALOS_VERSION$ + " - GUI automation framework")
PrintN("")

PrintN("Monitors : " + Str(ScreenCount()))
PrintN("Desktop  : " + Str(ScreenGetWidth()) + " x " + Str(ScreenGetHeight()))

Define point.TalosPoint
If MousePos(@point)
  PrintN("Cursor   : " + Str(point\x) + ", " + Str(point\y))
Else
  PrintN("Cursor   : unavailable (" + LastErrorString() + ")")
EndIf

Select GetCoordMode()
  Case #COORD_SCREEN : PrintN("CoordMode: screen")
  Case #COORD_WINDOW : PrintN("CoordMode: window")
  Case #COORD_CLIENT : PrintN("CoordMode: client")
EndSelect

; A short abortable pause. All Talos delays honour RequestAbort().
If AG_Sleep(20)
  PrintN("Sleep    : completed")
Else
  PrintN("Sleep    : aborted (" + AG_LastErrorString() + ")")
EndIf

PrintN("")
PrintN("Press Enter to exit.")
Input()

CloseConsole()
End
