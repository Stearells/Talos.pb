; ============================================================================
;  Talos.pb - mouse input
; ============================================================================

Procedure.i SendMouseInput(flags, mouseData = 0, dx = 0, dy = 0)
  Protected event.TalosInput
  event\type = #INPUT_MOUSE
  event\mi\dx = dx
  event\mi\dy = dy
  event\mi\mouseData = mouseData
  event\mi\dwFlags = flags
  ProcedureReturn Bool(SendInput_(1, @event, SizeOf(TalosInput)) = 1)
EndProcedure

Procedure.i MouseDownFlag(button)
  Select button
    Case #MOUSE_LEFT   : ProcedureReturn #MOUSEEVENTF_LEFTDOWN
    Case #MOUSE_RIGHT  : ProcedureReturn #MOUSEEVENTF_RIGHTDOWN
    Case #MOUSE_MIDDLE : ProcedureReturn #MOUSEEVENTF_MIDDLEDOWN
    Case #MOUSE_X1     : ProcedureReturn #MOUSEEVENTF_XDOWN
    Case #MOUSE_X2     : ProcedureReturn #MOUSEEVENTF_XDOWN
  EndSelect
  ProcedureReturn -1
EndProcedure

Procedure.i MouseUpFlag(button)
  Select button
    Case #MOUSE_LEFT   : ProcedureReturn #MOUSEEVENTF_LEFTUP
    Case #MOUSE_RIGHT  : ProcedureReturn #MOUSEEVENTF_RIGHTUP
    Case #MOUSE_MIDDLE : ProcedureReturn #MOUSEEVENTF_MIDDLEUP
    Case #MOUSE_X1     : ProcedureReturn #MOUSEEVENTF_XUP
    Case #MOUSE_X2     : ProcedureReturn #MOUSEEVENTF_XUP
  EndSelect
  ProcedureReturn -1
EndProcedure

Procedure.i MouseButtonData(button)
  Select button
    Case #MOUSE_X1 : ProcedureReturn #XBUTTON1
    Case #MOUSE_X2 : ProcedureReturn #XBUTTON2
  EndSelect
  ProcedureReturn 0
EndProcedure

Procedure.i MousePos(*pos.TalosPoint)
  If Not *pos
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected point.POINT
  If Not GetCursorPos_(@point)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  If gCoordMode = #COORD_SCREEN
    *pos\x = point\x
    *pos\y = point\y
  Else
    If Not FromScreenPoint(point\x, point\y, *pos)
      ProcedureReturn #False
    EndIf
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseJump(x, y)
  Protected target.TalosPoint
  If Not ToScreenPoint(x, y, @target)
    ProcedureReturn #False
  EndIf
  If Not SetCursorPos_(target\x, target\y)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseMove(x, y, interval = 0)
  Protected target.TalosPoint
  If Not ToScreenPoint(x, y, @target)
    ProcedureReturn #False
  EndIf

  Protected start.POINT
  GetCursorPos_(@start)

  Protected deltaX = target\x - start\x
  Protected deltaY = target\y - start\y
  If deltaX = 0 And deltaY = 0
    ClearError()
    ProcedureReturn #True
  EndIf

  Protected distance = Abs(deltaX)
  If Abs(deltaY) > distance
    distance = Abs(deltaY)
  EndIf

  Protected steps = distance / 8
  If steps < 1
    steps = 1
  ElseIf steps > 300
    steps = 300
  EndIf

  Protected frameDelay = interval
  If frameDelay <= 0
    frameDelay = 1000 / gMoveFps
  EndIf
  If frameDelay < 1
    frameDelay = 1
  EndIf

  Protected frame
  Protected nextFrame.q = NowMs()
  For frame = 1 To steps
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
    SetCursorPos_(start\x + deltaX * frame / steps, start\y + deltaY * frame / steps)
    nextFrame + frameDelay
    Protected remaining = nextFrame - NowMs()
    If remaining > 0 And frame < steps
      If Not PreciseSleep(remaining)
        ProcedureReturn SetError(#ERR_ABORTED)
      EndIf
    EndIf
  Next

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseMoveBezier(x, y, steps = 0, jitter = 0)
  Protected target.TalosPoint
  If Not ToScreenPoint(x, y, @target)
    ProcedureReturn #False
  EndIf

  Protected start.POINT
  GetCursorPos_(@start)

  Protected deltaX.f = target\x - start\x
  Protected deltaY.f = target\y - start\y
  Protected distance.f = Sqr(deltaX * deltaX + deltaY * deltaY)

  If distance < 2.0
    SetCursorPos_(target\x, target\y)
    ClearError()
    ProcedureReturn #True
  EndIf

  If steps <= 0
    steps = Int(distance / 12.0)
    If steps < 8
      steps = 8
    ElseIf steps > 240
      steps = 240
    EndIf
  EndIf
  If jitter < 0
    jitter = 0
  EndIf

  Protected normalX.f = -deltaY / distance
  Protected normalY.f = deltaX / distance

  Protected amplitude.f = distance * (0.08 + Random(80) / 1000.0)
  Protected sign.f = 1.0
  If Random(1) = 0
    sign = -1.0
  EndIf

  Protected control1X.f = start\x + deltaX * 0.33 + normalX * amplitude * sign
  Protected control1Y.f = start\y + deltaY * 0.33 + normalY * amplitude * sign
  Protected control2X.f = start\x + deltaX * 0.66 - normalX * amplitude * 0.55 * sign
  Protected control2Y.f = start\y + deltaY * 0.66 - normalY * amplitude * 0.55 * sign

  Protected frameDelay = 1000 / gMoveFps
  If frameDelay < 1
    frameDelay = 1
  EndIf

  Protected frame, t.f, u.f, curveX.f, curveY.f
  Protected offsetX, offsetY
  Protected nextFrame.q = NowMs()

  For frame = 1 To steps
    If gAbort
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf

    t = frame / steps
    u = 1.0 - t

    curveX = u * u * u * start\x + 3.0 * u * u * t * control1X + 3.0 * u * t * t * control2X + t * t * t * target\x
    curveY = u * u * u * start\y + 3.0 * u * u * t * control1Y + 3.0 * u * t * t * control2Y + t * t * t * target\y

    offsetX = 0
    offsetY = 0
    If jitter > 0 And frame < steps
      offsetX = Random(jitter * 2) - jitter
      offsetY = Random(jitter * 2) - jitter
    EndIf

    SetCursorPos_(Int(curveX) + offsetX, Int(curveY) + offsetY)

    nextFrame + frameDelay
    Protected remaining = nextFrame - NowMs()
    If remaining > 0 And frame < steps
      If Not PreciseSleep(remaining)
        ProcedureReturn SetError(#ERR_ABORTED)
      EndIf
    EndIf
  Next

  SetCursorPos_(target\x, target\y)
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseMoveRelative(dx, dy)
  If Not SendMouseInput(#MOUSEEVENTF_MOVE | #MOUSEEVENTF_MOVE_NOCOALESCE, 0, dx, dy)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseDown(button = #MOUSE_LEFT)
  Protected flags = MouseDownFlag(button)
  If flags = -1
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not SendMouseInput(flags, MouseButtonData(button))
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseUp(button = #MOUSE_LEFT)
  Protected flags = MouseUpFlag(button)
  If flags = -1
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf
  If Not SendMouseInput(flags, MouseButtonData(button))
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseClick(button = #MOUSE_LEFT, interval = -1)
  If interval < 0
    interval = gMouseDelay
  EndIf

  Protected down = MouseDownFlag(button)
  Protected up = MouseUpFlag(button)
  If down = -1 Or up = -1
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected mouseData = MouseButtonData(button)
  If Not SendMouseInput(down, mouseData)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  If interval > 0
    If Not Sleep(interval)
      SendMouseInput(up, mouseData)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  EndIf
  If Not SendMouseInput(up, mouseData)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf

  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseClickAt(x, y, button = #MOUSE_LEFT, mode = #CLICK_JUMP)
  If mode = #CLICK_MOVE
    If Not MouseMoveBezier(x, y)
      ProcedureReturn #False
    EndIf
  Else
    If Not MouseJump(x, y)
      ProcedureReturn #False
    EndIf
  EndIf
  ProcedureReturn MouseClick(button, gMouseDelay)
EndProcedure

Procedure.i MouseClickRandom(x, y, radius, button = #MOUSE_LEFT)
  If radius < 0
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected angle.f = Random(3599) * #PI / 1800.0
  Protected reach.f = radius * Sqr(Random(10000) / 10000.0)
  Protected clickX = x + Int(Cos(angle) * reach)
  Protected clickY = y + Int(Sin(angle) * reach)

  ProcedureReturn MouseClickAt(clickX, clickY, button, #CLICK_JUMP)
EndProcedure

Procedure.i MouseDoubleClick(button = #MOUSE_LEFT)
  If Not MouseClick(button, gMouseDelay)
    ProcedureReturn #False
  EndIf

  Protected delay = GetDoubleClickTime_() / 4
  If delay < 10
    delay = 10
  EndIf
  If Not Sleep(delay)
    ProcedureReturn SetError(#ERR_ABORTED)
  EndIf

  ProcedureReturn MouseClick(button, gMouseDelay)
EndProcedure

Procedure.i MouseIn(x, y)
  Protected current.TalosPoint
  If Not MousePos(@current)
    ProcedureReturn #False
  EndIf
  ProcedureReturn Bool(current\x = x And current\y = y)
EndProcedure

Procedure.i MouseScroll(delta, horizontal = #False)
  If delta = 0
    ClearError()
    ProcedureReturn #True
  EndIf

  Protected flags = #MOUSEEVENTF_WHEEL
  If horizontal
    flags = #MOUSEEVENTF_HWHEEL
  EndIf

  If Not SendMouseInput(flags, delta)
    ProcedureReturn SetError(#ERR_UNKNOWN)
  EndIf
  ClearError()
  ProcedureReturn #True
EndProcedure

Procedure.i MouseJumpDrag(x, y, interval = 0)
  If Not MouseDown(#MOUSE_LEFT)
    ProcedureReturn #False
  EndIf

  If interval > 0
    If Not Sleep(interval / 2)
      MouseUp(#MOUSE_LEFT)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  EndIf

  If Not MouseJump(x, y)
    MouseUp(#MOUSE_LEFT)
    ProcedureReturn #False
  EndIf

  If interval > 0
    If Not Sleep(interval / 2)
      MouseUp(#MOUSE_LEFT)
      ProcedureReturn SetError(#ERR_ABORTED)
    EndIf
  EndIf

  ProcedureReturn MouseUp(#MOUSE_LEFT)
EndProcedure

Procedure.i MouseMoveDrag(x, y, interval = 0)
  If Not MouseDown(#MOUSE_LEFT)
    ProcedureReturn #False
  EndIf
  If Not MouseMove(x, y, interval)
    MouseUp(#MOUSE_LEFT)
    ProcedureReturn #False
  EndIf
  ProcedureReturn MouseUp(#MOUSE_LEFT)
EndProcedure
