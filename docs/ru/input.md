# Ввод

## Мышь

Координаты используют активный режим координат (см.
[Начало работы](getting-started.md#режимы-координат)).

| Функция | Назначение |
| --- | --- |
| `MousePos(*pos)` | Текущая позиция курсора |
| `MouseJump(x, y)` | Мгновенный переход |
| `MouseMove(x, y, interval = 0)` | Плавное движение по прямой |
| `MouseMoveBezier(x, y, steps = 0, jitter = 0)` | Кривая, похожая на человеческую |
| `MouseMoveRelative(dx, dy)` | Относительное движение SendInput (игры) |
| `MouseIn(x, y)` | Точная проверка позиции |
| `MouseClick(button, interval)` | Клик в текущей позиции |
| `MouseClickAt(x, y, button, mode)` | Перейти и кликнуть |
| `MouseClickRandom(x, y, radius, button)` | Клик рядом с точкой |
| `MouseDoubleClick(button)` | Двойной клик |
| `MouseDown(button)` / `MouseUp(button)` | Нажать и отпустить |
| `MouseScroll(delta, horizontal)` | Прокрутка |
| `MouseJumpDrag(x, y, interval)` | Перетаскивание с переходом |
| `MouseMoveDrag(x, y, interval)` | Плавное перетаскивание |

Кнопки: `#MOUSE_LEFT`, `#MOUSE_RIGHT`, `#MOUSE_MIDDLE`, `#MOUSE_X1`,
`#MOUSE_X2`. Режимы клика: `#CLICK_JUMP` (переход) и `#CLICK_MOVE` (кривая).

```purebasic
MouseJump(400, 300)
MouseClick(#MOUSE_RIGHT)

MouseClickAt(900, 620, #MOUSE_LEFT, #CLICK_MOVE)
MouseClickRandom(900, 620, 6)          ; радиус 6 px, левая кнопка

MouseScroll(120)                       ; вверх
MouseScroll(-120)                      ; вниз
MouseScroll(120, #True)                ; горизонтально
```

`MouseMove()` темперируется через `SetMoveFps()` (по умолчанию 60 Гц) и точно
попадает в цель. `MouseMoveBezier()` при `steps = 0` выбирает число шагов по
расстоянию; `jitter` добавляет небольшой случайный сдвиг на кадр. Обе
функции прерываемы.

Перетаскивания вызывают `MouseDown()` перед движением и `MouseUp()` после.
`interval` добавляет паузу перед началом и перед отпусканием.

## Клавиатура

```purebasic
KeyboardWrite("Привет, мир")           ; Unicode, независимо от раскладки
KeyboardWriteUnicode("Hello")          ; то же, явное имя
KeyboardPress(#VK_RETURN)
KeyboardPressDirect(#VK_SPACE)         ; скан-код для игр
KeyboardDown(#VK_SHIFT)
KeyboardUp(#VK_SHIFT)
KeyboardHotKey(#VK_CONTROL, #VK_A)     ; Ctrl+A
KeyboardHotKey(#VK_CONTROL, #VK_SHIFT, #VK_END)
```

`KeyboardWrite()` вводит символы через `KEYEVENTF_UNICODE`. Это обходит
раскладку и работает с символами без виртуального кода. Основной способ
заполнения текстовых полей.

`KeyboardPressDirect()` отправляет скан-код — его обычно видят игры на
DirectInput. Для обычных приложений используйте `KeyboardPress()`.

Символы можно комбинировать с модификаторами:

```purebasic
KeyboardHotKeyUnicode(#MODKEY_CTRL, "a")
KeyboardHotKeyUnicode(#MODKEY_CTRL | #MODKEY_SHIFT, "A")
KeyboardHotKeyUnicode(#MODKEY_ALT, Chr($0416))   ; Ж
```

`KeyboardHotKeyUnicode()` ищет клавишу в активной раскладке; если символ
недоступен, используется Unicode-путь.

Проверка состояния:

```purebasic
If KeyboardIsPressed(#VK_ESCAPE)
  RequestAbort()
EndIf
```

## Глобальные горячие клавиши

`KeyboardHotKey()` вводит комбинацию в активное окно. Для комбинации, которая
срабатывает независимо от фокуса — аварийный стоп, пауза — нужна глобальная
горячая клавиша:

```purebasic
HotkeyRegister(1, #HK_CTRL | #HK_ALT, #VK_F12, #HOTKEY_SOFT)
If HotkeyPressed(1)
  RequestAbort()
EndIf
```

Модификаторы `#HK_*` отличаются от битов `#MODKEY_*`, которые использует
`KeyboardHotKeyUnicode()`; оба механизма, жёсткий режим и контракт
опроса/ожидания описаны в разделе [Горячие клавиши](hotkeys.md).

## Задержки и темп

```purebasic
SetKeyDelay(20)      ; пауза между символами и клавишами
SetMouseDelay(10)    ; пауза внутри MouseClick()
SetMoveFps(90)       ; кадров в секунду для MouseMove()
```

Функции с параметром `interval` используют настроенную задержку при `-1`
(клавиатура) или при `MouseClick()` с `-1`. Явное значение переопределяет
задержку только для этого вызова.

Все внутренние паузы идут через прерываемые функции сна. После
`RequestAbort()` движение, ввод и перетаскивание возвращают `#ERR_ABORTED`.

## Фокус

`SendInput` направляет ввод активному окну и сфокусированному контролу.
Сначала выведите цель вперёд:

```purebasic
Define hWnd = WinExist("Безымянный - Блокнот")
If hWnd
  WinForceForeground(hWnd)
  Sleep(150)
  KeyboardWrite("текст в активный контрол")
EndIf
```

Для фоновой автоматизации без кражи фокуса используйте функции контролов из
раздела [Окна и контролы](windows.md).

## Замечания о DirectInput

- `MouseMoveRelative()` двигает относительные оси и не зависит от позиции
  курсора.
- `KeyboardPressDirect()` отправляет скан-коды, `KeyboardDown()` /
  `KeyboardUp()` удерживают клавиши.
- Многие игры игнорируют синтетический ввод, если процесс запущен с меньшими
  правами, чем игра. Запускайте автоматизацию с тем же уровнем целостности.
- Raw Input и античит могут фильтровать внедрённые события; Talos использует
  стандартный `SendInput` и не обходит такую защиту.
