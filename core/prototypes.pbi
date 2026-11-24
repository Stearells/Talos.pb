; ============================================================================
;  Talos.pb - private procedure declarations
;
;  PureBasic resolves procedures sequentially, so every internal helper used
;  before its definition is declared here.
; ============================================================================

; core
Declare TalosInit()
Declare.s LogLevelName(level)
Declare.i ErrorSlot()
Declare DpiResolve()
Declare InitDpiAwareness()
Declare.i DpiAwarenessOf()
Declare.i ValidateDpiWindow(hWnd)

; util
Declare InitTiming()
Declare.i ClipboardOpen()
Declare.i ProcessResolve()
Declare.i ProcessAlive(pid)
Declare.s ProcessFullPath(pid)
Declare TargetWindowHandle()
Declare CoordOrigin(*offsetX.Integer, *offsetY.Integer)
Declare ToScreenPoint(x, y, *out.TalosPoint)
Declare FromScreenPoint(screenX, screenY, *out.TalosPoint)
Declare GetScreenPixelRGB(x, y)

; vision
Declare SurfaceDestroy(*img.TalosImage)
Declare SurfaceAllocate(*img.TalosImage, width, height)
Declare SurfaceCreate(width, height)
Declare SurfaceAcquire(width, height)
Declare SurfaceRelease(*img.TalosImage)
Declare CallPrintWindow(hWnd, hdc, flags)
Declare ValidateSearch(*haystack.TalosImage, *needle.TalosTemplate, tolerance, minScore.f, stepSize)
Declare MatchExactAt(*rowBase, *tpl.TalosTemplate, startX, stride, tolerance, *score)
Declare MatchPartialAt(*hay.TalosImage, *tpl.TalosTemplate, startX, startY, tolerance, minScore.f, *score)
Declare TemplateFromMemory(*pixels, width, height, stride, maskColor)

; input
Declare SendMouseInput(flags, mouseData = 0, dx = 0, dy = 0)
Declare MouseDownFlag(button)
Declare MouseUpFlag(button)
Declare MouseButtonData(button)
Declare SendKeyboardInput(vk, scan, flags)
Declare IsExtendedKey(vk)
Declare SendUnicodeUnit(code)
Declare ModifierVirtualKey(modifierBit)
Declare MacroAppend(eventType, button, vk, scan, x, y, info)
Declare MacroButtonFromMessage(message)
Declare MacroKeyboardProc(nCode, wParam, lParam)
Declare MacroMouseProc(nCode, wParam, lParam)
Declare MacroRecordThread(parameter)
Declare MacroWriteFile(file.s)
Declare MacroInjectEvent(*event.TalosMacroEvent)
Declare MacroShutdown()

; hotkeys
Declare HotkeyShutdown()
Declare.i HotkeyEnsureStarted()
Declare.i HotkeyPumpThread(parameter)
Declare.i HotkeyWndProc(hWnd, message, wParam, lParam)
Declare.i HotkeyKeyboardProc(nCode, wParam, lParam)
Declare.i HotkeyHandleKey(vKey, down, up)
Declare HotkeyTrackModifiers(vKey, down)
Declare.i HotkeyFind(id, includeInactive = #False)
Declare.i HotkeyAllocSlot(id)
Declare HotkeyRunCommand()
Declare.i HotkeyCommand(command, id = 0, modifiers = 0, vKey = 0, *outResult.Integer = 0, *outError.Integer = 0)

; window
Declare.s WindowTitleOf(hWnd)
Declare.s WindowClassOf(hWnd)
Declare ReleaseRegex()
Declare CloseLogWindow()
Declare MatchesPattern(value.s, pattern.s)
Declare EnumerateTopWindow(title.s, text.s, needClass, className.s, needPid, pid)
Declare WindowEnumCallback(hWnd, lParam)
Declare ControlEnumCallback(hWnd, lParam)
Declare ColorMatches(colorA, colorB, tolerance)
Declare ResolveTimeout(timeout)
