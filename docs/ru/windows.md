# Окна и контролы

## Сопоставление заголовков

| Режим | Значение |
| --- | --- |
| `#MATCH_CONTAINS` | Заголовок содержит шаблон. По умолчанию. |
| `#MATCH_EXACT` | Заголовок равен шаблону. |
| `#MATCH_STARTS_WITH` | Заголовок начинается с шаблона. |
| `#MATCH_REGEX` | Шаблон — регулярное выражение. |

```purebasic
SetTitleMatchMode(#MATCH_EXACT)
Define hWnd = WinExist("Безымянный - Блокнот")

SetTitleMatchMode(#MATCH_REGEX)
hWnd = WinExist(".* - Блокнот$")
```

По умолчанию регистр не важен. Второй аргумент `#True` включает
чувствительность к регистру:

```purebasic
SetTitleMatchMode(#MATCH_CONTAINS, #True)
```

`SetTitleMatchMode()` возвращает предыдущий режим — удобно для временных
изменений:

```purebasic
Define previous = SetTitleMatchMode(#MATCH_EXACT)
; ...
SetTitleMatchMode(previous)
```

Неверное регулярное выражение даёт `#ERR_INVALID_PARAM`; отсутствие окна —
`#ERR_NO_WINDOW`.

## Поиск окон

```purebasic
Define hWnd = WinExist("Калькулятор")
Define active = WinActive("Калькулятор")       ; только если окно активно
Define byClass = WinFindByClass("Notepad")
Define byPid = WinFindByPID(GetCurrentProcessId_())
Define checked = WinFindByHwnd(hWnd)           ; 0 для неверного дескриптора
```

`WinExist()` принимает необязательный текст контрола. Он сопоставляется
текущим режимом заголовков, как параметр `WinText` в AutoHotkey: достаточно,
чтобы подпись совпала у любого дочернего контрола.

```purebasic
WinExist("Установка", "Установить")
```

## Свойства

```purebasic
Define title.s = WinGetTitle(hWnd)
Define class.s = WinGetClass(hWnd)
Define pid = WinGetPID(hWnd)

If WinIsVisible(hWnd) And Not WinIsMinimized(hWnd)
  ; ...
EndIf
```

Для неверных дескрипторов возвращается `""` / `0` / `#False`, а ошибка —
`#ERR_NO_WINDOW`.

## Управление окнами

```purebasic
WinActivate(hWnd)
WinForceForeground(hWnd)       ; работает между процессами
WinMove(hWnd, 100, 100, 800, 600)
WinMinimize(hWnd)
WinMaximize(hWnd)
WinRestore(hWnd)
WinClose(hWnd)                 ; отправляет WM_CLOSE
```

`WinMove()` принимает `#PB_Ignore` для неизменяемых значений:

```purebasic
WinMove(hWnd, #PB_Ignore, #PB_Ignore, 1024, 768)   ; только размер
```

Прямоугольники:

```purebasic
Define windowRect.TalosRect
Define clientRect.TalosRect
WinGetPos(hWnd, @windowRect)         ; рамка, экранные координаты
WinGetClientRect(hWnd, @clientRect)  ; клиентская область, экранные координаты
WinGetRect(hWnd, @windowRect)        ; псевдоним WinGetPos()
```

`WinGetClientRect()` возвращает начало клиентской области в `x`/`y`, а
размер — в `width`/`height`. Прибавляйте начало при пересчёте захвата
клиентской области в экранные координаты.

`WinForceForeground()` временно присоединяется к очереди ввода активного
потока — это надёжный способ сфокусировать чужое окно. Рекомендуется перед
отправкой ввода.

## Контролы

Контролы — дочерние окна. Ими можно управлять, не активируя родительское
окно, через сообщения:

```purebasic
Define edit = ControlGetHandle(hWnd, "Edit")
If edit
  ControlSetText(hWnd, edit, "привет")
  ControlSend(hWnd, edit, " мир", 20)   ; 20 мс между символами

  Define text.s = ControlGetText(hWnd, edit)
  Define rect.TalosRect
  ControlGetRect(hWnd, edit, @rect)
EndIf
```

`ControlGetHandle()` сравнивает класс без учёта регистра, а текст — текущим
режимом заголовков. Пустой класс вместе с пустым текстом недопустим. Если класса нет,
возвращается `#ERR_NOT_FOUND`.

`ControlClick()` отправляет сообщения кнопок непосредственно контролу:

```purebasic
ControlClick(hWnd, button, #MOUSE_LEFT)             ; центр
ControlClick(hWnd, button, #MOUSE_LEFT, 10, 12)     ; клиентские координаты
ControlClick(hWnd, button, #MOUSE_LEFT, -1, -1, 2)  ; двойной клик
```

Замечания:

- Фоновые сообщения работают для стандартных контролов Win32 (Edit, Button,
  ListBox, ...). Пользовательские контролы могут их игнорировать.
- `ControlSend()` отправляет `WM_CHAR` и не зависит от раскладки.
  `charDelay` добавляет прерываемую паузу между символами.
- `ControlGetText()` использует `WM_GETTEXT` с запасным `GetWindowText`.
- Все функции контролов проверяют и родительское окно, и контрол.

## Типовой сценарий: заполнение формы в фоне

```purebasic
Define hWnd = WinExist("Регистрация")
If Not hWnd
  Debug "окно не найдено"
  End
EndIf

Define nameField = ControlGetHandle(hWnd, "Edit", "")
Define submit = ControlGetHandle(hWnd, "Button", "Зарегистрироваться")

If nameField And submit
  WinActivate(hWnd)
  ControlSetText(hWnd, nameField, "Пользователь Talos")
  ControlClick(hWnd, submit)
EndIf
```

Если у контрола нет текста (у многих Edit его нет), передайте только класс.
Когда классов несколько, уточните текст контрола или получите дескриптор
через Win32 API и передайте его напрямую.

## Активный и фоновый ввод

| Способ | Нужен фокус | Пользовательские контролы | Типичное применение |
| --- | --- | --- | --- |
| `KeyboardWrite`, `MouseClick` | Да | Да | Игры, браузеры, любые окна |
| `ControlSend`, `ControlSetText` | Нет | Только стандартные | Формы, автономная работа |

Активный ввод совместимее; фоновый менее навязчив и работает, даже если окно
частично закрыто.
