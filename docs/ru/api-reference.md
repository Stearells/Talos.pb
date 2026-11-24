# Справочник API

Все имена находятся в модуле `Talos`. После `UseModule Talos` префикс можно
опускать. Цвета — `$RRGGBB`. Необязательные указатели-выходы принимают `0`.

## Ошибки

| Функция | Примечание |
| --- | --- |
| `LastError()` | Текущий код, `#ERR_OK` при отсутствии ошибки |
| `LastErrorString()` | Текст текущего кода |
| `ErrorString(code)` | Текст указанного кода |
| `ErrorName(code)` | Символьное имя, например `"ERR_TIMEOUT"` |
| `ClearError()` | Сбросить в `#ERR_OK` |
| `SetError(code)` | Установить код и вернуть `#False` |

## Конфигурация

| Функция | Примечание |
| --- | --- |
| `SetCoordMode(mode)` | `#COORD_SCREEN`, `#COORD_WINDOW`, `#COORD_CLIENT` |
| `GetCoordMode()` | Активный режим |
| `SetTargetWindow(hWnd)` | `0` — следовать активному окну |
| `GetTargetWindow()` | Явная цель или `0` |
| `SetMouseDelay(ms)` / `GetMouseDelay()` | Пауза для кликов мыши |
| `SetKeyDelay(ms)` / `GetKeyDelay()` | Пауза для клавиш и символов |
| `SetDefaultTimeout(ms)` / `GetDefaultTimeout()` | Таймаут ожиданий |
| `SetMoveFps(fps)` / `GetMoveFps()` | Частота плавного движения, `1..1000` |

## Управление выполнением

| Функция | Примечание |
| --- | --- |
| `RequestAbort()` | Попросить длительные операции остановиться |
| `AbortRequested()` | Прочитать флаг |
| `ResetAbort()` | Сбросить флаг |
| `Sleep(ms)` | Прерываемая задержка; `#False` при отмене |

## Логирование

| Функция | Примечание |
| --- | --- |
| `SetLoggerLevel(level)` / `GetLoggerLevel()` | `#LOG_DEBUG..#LOG_OFF` |
| `SetLoggerTarget(mask)` / `GetLoggerTarget()` | Комбинация `#LOG_TO_*` |
| `SetLogFile(path)` / `GetLogFile()` | `""` отключает файл |
| `LogMessage(level, text)` | Общая точка входа |
| `LogDebug(text)` / `LogInfo(text)` / `LogWarn(text)` / `LogError(text)` | Обёртки |

## Жизненный цикл

| Функция | Примечание |
| --- | --- |
| `TalosInit()` | Явная инициализация (обычно автоматическая) |
| `Shutdown()` | Освободить пул, хуки, окно логов и библиотеки |

## Экран и таймеры

| Функция | Примечание |
| --- | --- |
| `ScreenCount()` | Число мониторов |
| `ScreenLocate(*pos, screen = 0)` | Начало координат монитора |
| `ScreenSize(*size, screen = 0)` | Размер монитора |
| `ScreenGetRect(*rect)` | Границы виртуального стола |
| `ScreenGetWidth()` / `ScreenGetHeight()` | Размер основного монитора |
| `NowMs()` | Монотонные миллисекунды (`.q`) |
| `PreciseSleep(ms)` | Точная прерываемая задержка |

## Поверхности захвата

| Функция | Примечание |
| --- | --- |
| `CaptureScreen(x = 0, y = 0, width = 0, height = 0)` | Область стола; оба размера `0` — весь стол |
| `CaptureWindow(hWnd)` | Окно с рамкой; `PrintWindow`, затем BitBlt |
| `CaptureWindowClient(hWnd)` | Клиентская область |
| `CaptureCreate(width, height)` | Нулевая поверхность |
| `CaptureLoad(path)` | Файл PNG/BMP/JPG |
| `CaptureFromImage(imageID)` | Изображение PureBasic любой глубины |
| `CaptureToImage(*img, imageID = #PB_Any, opaque = #True)` | Поверхность в изображение PureBasic (глубина цели сохраняется) |
| `CaptureSave(*img, path, format = -1)` | Файл PNG/BMP/JPG; формат по расширению или константа `#PB_ImagePlugin_*` |
| `CaptureFromMemory(*pixels, width, height, stride = 0)` | Сырые BGRA |
| `CaptureClone(*img)` | Глубокая копия |
| `CaptureCrop(*img, x, y, width, height)` | Подповерхность |
| `CaptureFill(*img, color)` | Заливка `$RRGGBB` |
| `FreeCapture(*img)` | Вернуть в пул (null безопасен) |
| `SetPixelAt(*img, x, y, color)` | Записать пиксель |
| `GetPixelAt(*img, x, y)` | Прочитать пиксель, `-1` вне границ |
| `CaptureWidth(*img)` / `CaptureHeight(*img)` / `CaptureStride(*img)` | Геометрия |
| `CaptureData(*img)` | Указатель на первый пиксель |
| `CaptureIsValid(*img)` | Проверка подписи и буфера |

## Поиск пикселей

| Функция | Примечание |
| --- | --- |
| `PixelSearch(*img, color, tolerance, *x, *y, step = 1, variation = -1)` | Первое совпадение |
| `PixelSearchRegion(*img, x, y, w, h, color, tolerance, *x, *y, step = 1, variation = -1)` | Подпрямоугольник |
| `PixelSearchAll(*img, color, tolerance, List hits, step = 1, variation = -1, maxHits = 0)` | Все совпадения; `-1` при ошибке |
| `PixelSearchAny(*img, Array colors.l(1), tolerance, *x, *y, *index = 0, step = 1, variation = -1)` | Несколько цветов |

## Шаблоны и поиск изображений

| Функция | Примечание |
| --- | --- |
| `LoadTemplateFromFile(path, maskColor = -1)` | `-1` — маска по умолчанию |
| `LoadTemplateFromImage(imageID, maskColor = -1)` | Из изображения PureBasic |
| `CreateTemplate(*img, maskColor = -1)` | Копирует пиксели поверхности |
| `FreeTemplate(*tpl)` | Освободить шаблон |
| `GetDefaultMaskColor()` / `SetDefaultMaskColor(color)` | По умолчанию `$FF00FF` |
| `ImageSearch(*haystack, *needle, tolerance, *x, *y, minMatch = 100.0, *score = 0, step = 1)` | Одно совпадение |
| `ImageSearchAll(*haystack, *needle, tolerance, List hits, minMatch = 100.0, maxHits = 0, step = 1)` | Все совпадения; `-1` при ошибке |
| `ImageSearchAny(*haystack, Array templates.i(1), tolerance, *x, *y, *index = 0, minMatch = 100.0, *score = 0, step = 1)` | Первый подходящий шаблон |
| `FilterBySize(List hits, minW, minH, maxW = 0, maxH = 0)` | Фильтр на месте |
| `FilterByRect(List hits, x, y, w, h)` | Левый верхний угол внутри прямоугольника |
| `FilterByColorAt(List hits, *img, offsetX, offsetY, color, tolerance)` | Фильтр по пикселю состояния |

## Мышь

| Функция | Примечание |
| --- | --- |
| `MousePos(*pos)` | Позиция курсора в активном режиме |
| `MouseJump(x, y)` | Мгновенный переход |
| `MouseMove(x, y, interval = 0)` | Плавное движение по прямой |
| `MouseMoveBezier(x, y, steps = 0, jitter = 0)` | Движение по кривой |
| `MouseMoveRelative(dx, dy)` | Относительное движение для игр |
| `MouseClick(button = #MOUSE_LEFT, interval = -1)` | Клик в текущей позиции |
| `MouseClickAt(x, y, button = #MOUSE_LEFT, mode = #CLICK_JUMP)` | Перейти и кликнуть |
| `MouseClickRandom(x, y, radius, button = #MOUSE_LEFT)` | Клик внутри круга |
| `MouseDoubleClick(button = #MOUSE_LEFT)` | Двойной клик |
| `MouseDown(button = #MOUSE_LEFT)` / `MouseUp(button = #MOUSE_LEFT)` | Нажать и отпустить |
| `MouseIn(x, y)` | Точная проверка позиции |
| `MouseScroll(delta, horizontal = #False)` | Прокрутка колесом |
| `MouseJumpDrag(x, y, interval = 0)` | Перетаскивание с переходом |
| `MouseMoveDrag(x, y, interval = 0)` | Плавное перетаскивание |

## Клавиатура

| Функция | Примечание |
| --- | --- |
| `KeyboardWrite(text, interval = -1)` | Текст Unicode |
| `KeyboardWriteUnicode(text, interval = -1)` | Явный Unicode-вариант |
| `KeyboardPress(vKey, interval = -1)` | Нажатие виртуальной клавиши |
| `KeyboardPressDirect(vKey, interval = -1)` | Нажатие по скан-коду |
| `KeyboardDown(vKey)` / `KeyboardUp(vKey)` | Удержать и отпустить |
| `KeyboardHotKey(vKey1, vKey2, vKey3 = #PB_Ignore, interval = -1)` | Комбинация клавиш |
| `KeyboardHotKeyUnicode(modifiers, char, interval = -1)` | `#MODKEY_*` плюс символ |
| `KeyboardIsPressed(vKey)` | Текущее состояние клавиши |

## Макросы

| Функция | Примечание |
| --- | --- |
| `MacroRecordStart()` | Установить хуки; `#ERR_BUSY` / `#ERR_HOOK` |
| `MacroRecordStop(path)` | Записать версионированный двоичный файл |
| `MacroPlay(path, speedFactor = 1.0)` | Синхронное прерываемое воспроизведение |
| `MacroIsRecording()` | Идёт ли запись |
| `MacroEventCount()` | Событий в текущей или последней записи |
| `SetMacroRecordInjected(enabled)` | Записывать внедрённые Talos события |
| `SetMacroRecordMouseMove(enabled)` | Записывать движение мыши |

## Поиск окон

| Функция | Примечание |
| --- | --- |
| `SetTitleMatchMode(mode, caseSensitive = #False)` | Возвращает предыдущий режим |
| `GetTitleMatchMode()` / `GetTitleMatchCaseSensitive()` | Текущие настройки |
| `WinExist(title, text = "")` | Первое подходящее окно верхнего уровня |
| `WinActive(title, text = "")` | Подходящее окно, только если оно активно |
| `WinFindByClass(className, text = "")` | По имени класса |
| `WinFindByPID(pid)` | Первое окно процесса |
| `WinFindByHwnd(hWnd)` | Проверенный дескриптор или `0` |
| `WinGetTitle(hWnd)` / `WinGetClass(hWnd)` | Текстовые свойства |
| `WinGetPID(hWnd)` | Процесс-владелец |
| `WinIsVisible(hWnd)` / `WinIsMinimized(hWnd)` / `WinIsMaximized(hWnd)` | Состояние |

## Управление окнами

| Функция | Примечание |
| --- | --- |
| `WinActivate(hWnd)` | Активировать, восстановив при необходимости |
| `WinForceForeground(hWnd)` | Вывод на передний план между процессами |
| `WinMove(hWnd, x = #PB_Ignore, y = #PB_Ignore, width = #PB_Ignore, height = #PB_Ignore)` | Переместить/изменить размер |
| `WinClose(hWnd)` | Отправить `WM_CLOSE` |
| `WinMinimize(hWnd)` / `WinMaximize(hWnd)` / `WinRestore(hWnd)` | Состояние окна |
| `WinGetPos(hWnd, *rect)` / `WinGetRect(hWnd, *rect)` | Прямоугольник рамки |
| `WinGetClientRect(hWnd, *rect)` | Клиентский прямоугольник в экранных координатах |

## Контролы

| Функция | Примечание |
| --- | --- |
| `ControlGetHandle(hWnd, className, ctrlText = "")` | Поиск дочернего контрола |
| `ControlClick(hWnd, ctrlHwnd, button = #MOUSE_LEFT, x = -1, y = -1, clicks = 1)` | Отправка сообщений мыши |
| `ControlSend(hWnd, ctrlHwnd, text, charDelay = 0)` | Отправка `WM_CHAR` |
| `ControlGetText(hWnd, ctrlHwnd)` | `WM_GETTEXT` с запасным вариантом |
| `ControlSetText(hWnd, ctrlHwnd, text)` | `WM_SETTEXT` |
| `ControlGetRect(hWnd, ctrlHwnd, *rect)` | Экранные координаты |

## Ожидания

| Функция | Примечание |
| --- | --- |
| `WaitWindow(title, timeout = -1, text = "")` | Возвращает дескриптор |
| `WaitWindowClose(title, timeout = -1, text = "")` | `#True`, когда окно исчезло |
| `WaitActive(title, timeout = -1)` | `#True`, когда окно активно |
| `WaitPixel(x, y, color, tolerance, timeout = -1)` | Пиксель экрана |
| `WaitImage(*needle, tolerance, timeout = -1, *x = 0, *y = 0, *outCapture = 0)` | Шаблон на рабочем столе; `*outCapture` получает совпавший кадр |
| `WaitKey(vKey, timeout = -1)` | Клавиша нажата |

## Буфер обмена

| Функция | Примечание |
| --- | --- |
| `ClipboardSetText(text)` | Unicode-текст (`CF_UNICODETEXT`) |
| `ClipboardGetText()` | `""`, если текста нет |
| `ClipboardSetImage(*img)` | Захват как `CF_DIB` / `CF_BITMAP` / `CF_DIBV5` |
| `ClipboardGetImage()` | Новая поверхность или `0` с `#ERR_NOT_FOUND` |
| `ClipboardClear()` | Очищает буфер обмена |
| `ClipboardSequence()` | Счётчик изменений |
| `ClipboardWaitChange(timeout, sequence, *outSequence = 0)` | Ждёт следующего изменения |

## DPI

| Функция | Примечание |
| --- | --- |
| `SetDpiAuto(enabled)` / `GetDpiAuto()` | Отключить до первого вызова Talos |
| `GetDpiAwareness()` | `#DPI_AWARENESS_NONE`, `_SYSTEM`, `_PER_MONITOR` |
| `GetDpiScale(hWnd = 0)` | Масштаб монитора окна или курсора |
| `LogicalToPhysical(x, y, *x, *y, hWnd = 0)` | Пиксели 96 DPI → физические |
| `PhysicalToLogical(x, y, *x, *y, hWnd = 0)` | Физические → пиксели 96 DPI |

## Процессы

| Функция | Примечание |
| --- | --- |
| `Run(exe, args = "", workingDir = "")` | Возвращает PID |
| `RunWait(exe, args = "", timeout = -1, workingDir = "")` | Возвращает код выхода; `-1` — ждать бесконечно |
| `ProcessExists(pid)` | Процесс жив |
| `ProcessClose(pid)` | `TerminateProcess` |
| `ProcessGetName(pid)` / `ProcessGetPath(pid)` | Имя образа и полный путь |
| `WaitProcessClose(pid, timeout)` | Блокируется до выхода процесса |

## Горячие клавиши

| Функция | Примечание |
| --- | --- |
| `HotkeyRegister(id, modifiers, vKey, mode = #HOTKEY_SOFT)` | ID `1..$BFFF`, не более 64 |
| `HotkeyUnregister(id)` / `HotkeyUnregisterAll()` | Снять регистрации |
| `HotkeyIsRegistered(id)` / `HotkeyGetMode(id)` | Состояние и фактический механизм |
| `HotkeyPressed(id)` | Опрос; потребляет нажатие |
| `HotkeyWait(id, timeout = -1)` | Блокируется до нажатия |

## Структуры

| Структура | Поля |
| --- | --- |
| `TalosPoint` | `x`, `y` |
| `TalosSize` | `width`, `height` |
| `TalosRect` | `x`, `y`, `width`, `height` |
| `TalosImage` | `signature`, `width`, `height`, `stride`, `*pixels`, внутренние GDI-поля |
| `TalosTemplate` | `signature`, `width`, `height`, `stride`, `*pixels`, `*image`, `useMask`, `maskColor`, `opaquePixels` |
| `TalosHit` | `x`, `y`, `width`, `height`, `score`, `index` |
| `TalosMacroEvent` | `time`, `type`, `button`, `vk`, `scan`, `x`, `y`, `info`, `reserved` |

## Константы

| Группа | Значения |
| --- | --- |
| Версия | `#TALOS_VERSION$`, `#TALOS_NAME$` |
| Координаты | `#COORD_SCREEN`, `#COORD_WINDOW`, `#COORD_CLIENT` |
| Кнопки | `#MOUSE_LEFT`, `#MOUSE_RIGHT`, `#MOUSE_MIDDLE`, `#MOUSE_X1`, `#MOUSE_X2` |
| Режим клика | `#CLICK_JUMP`, `#CLICK_MOVE` |
| Модификаторы | `#MODKEY_CTRL`, `#MODKEY_SHIFT`, `#MODKEY_ALT`, `#MODKEY_WIN` |
| Модификаторы hotkey | `#HK_ALT`, `#HK_CTRL`, `#HK_SHIFT`, `#HK_WIN` |
| Режимы hotkey | `#HOTKEY_SOFT`, `#HOTKEY_HARD`, `#HOTKEY_AUTO` |
| DPI-осведомлённость | `#DPI_AWARENESS_NONE`, `_SYSTEM`, `_PER_MONITOR` |
| Сопоставление | `#MATCH_CONTAINS`, `#MATCH_EXACT`, `#MATCH_STARTS_WITH`, `#MATCH_REGEX` |
| Уровни логов | `#LOG_DEBUG`, `#LOG_INFO`, `#LOG_WARN`, `#LOG_ERROR`, `#LOG_OFF` |
| Назначения логов | `#LOG_TO_FILE`, `#LOG_TO_CONSOLE`, `#LOG_TO_DEBUG`, `#LOG_TO_WINDOW` |
| Маски | `#MASK_DEFAULT` (`-1`), `#MASK_NONE` (`-2`) |
| Ошибки | `#ERR_OK` .. `#ERR_ACCESS` |
| Макросы | `#MACRO_MAGIC`, `#MACRO_FILE_VERSION`, `#MACRO_EVENT_*` |

## Удобные макросы

| Макрос | Эквивалент |
| --- | --- |
| `AG_LastError()` | `LastError()` |
| `AG_LastErrorString()` | `LastErrorString()` |
| `AG_SetCoordMode(mode)` | `SetCoordMode(mode)` |
| `AG_RequestAbort()` | `RequestAbort()` |
| `AG_AbortRequested()` | `AbortRequested()` |
| `AG_ResetAbort()` | `ResetAbort()` |
| `AG_Sleep(ms)` | `Sleep(ms)` |
| `AG_GetDpiScale(hWnd = 0)` | `GetDpiScale(hWnd)` |
| `AG_LogicalToPhysical(x, y, *x, *y, hWnd = 0)` | `LogicalToPhysical(...)` |
| `AG_PhysicalToLogical(x, y, *x, *y, hWnd = 0)` | `PhysicalToLogical(...)` |
| `AG_CHECK(expression)` | Вернуть `#False`, если выражение ложно |
