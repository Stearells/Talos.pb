# Начало работы

## Подключение

Добавьте в программу одну строку:

```purebasic
EnableExplicit
XIncludeFile "Talos.pbi"
UseModule Talos
```

`XIncludeFile` подключает фасад ровно один раз, даже если его подключают
несколько ваших модулей. Относительные пути PureBasic разрешает относительно
файла, который выполняет подключение.

## Инициализация

Обязательного вызова при старте нет. Таймеры, пул захватов, мьютекс логгера
и `PrintWindow` инициализируются лениво при первом обращении. `TalosInit()`
доступна для явной инициализации.

`Shutdown()` освобождает поверхности пула, окно логов, низкоуровневые хуки,
кэшированное регулярное выражение, мьютекс логгера и загруженную
`user32.dll`. Повторный вызов безопасен. После завершения следующий вызов API
прозрачно инициализирует фреймворк снова. Захваты, указатели на которые вы
держите сами, `Shutdown()` не освобождает — для них вызывайте `FreeCapture()`.

## Первая программа

```purebasic
EnableExplicit
XIncludeFile "Talos.pbi"
UseModule Talos

OpenConsole()

PrintN("Talos " + #TALOS_VERSION$)
PrintN("Экран: " + Str(ScreenGetWidth()) + " x " + Str(ScreenGetHeight()))

Define cursor.TalosPoint
If MousePos(@cursor)
  PrintN("Курсор: " + Str(cursor\x) + ", " + Str(cursor\y))
EndIf

Input()
CloseConsole()
End
```

## Режимы координат

| Константа | Начало координат |
| --- | --- |
| `#COORD_SCREEN` | Левый верхний угол виртуального рабочего стола. По умолчанию. |
| `#COORD_WINDOW` | Левый верхний угол целевого окна вместе с рамкой. |
| `#COORD_CLIENT` | Левый верхний угол клиентской области окна. |

```purebasic
SetCoordMode(#COORD_CLIENT)
SetTargetWindow(hWnd)

MouseJump(10, 10)              ; 10 px от клиентского начала
Define *part = CaptureScreen(10, 10, 200, 100)
```

`SetTargetWindow(0)` означает «следовать за активным окном». `WinGetPos()` и
`WinGetClientRect()` всегда возвращают экранные координаты — это удобно при
пересчёте результатов захвата.

## Ошибки

При неудаче функции возвращают `#False` (указатели — `0`), а причина
сохраняется глобально:

```purebasic
If Not WinActivate(hWnd)
  Select LastError()
    Case #ERR_NO_WINDOW
      Debug "Окно исчезло"
    Case #ERR_INVALID_PARAM
      Debug "Неверный дескриптор"
    Default
      Debug LastErrorString()
  EndSelect
EndIf
```

`ClearError()` сбрасывает состояние, `ErrorName()` возвращает символьное имя
(например, `"ERR_TIMEOUT"`), `ErrorString()` — описание. В собственных
процедурах придерживайтесь того же стиля:

```purebasic
Procedure.i LoadSomething(path.s)
  If path = ""
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  ; ... работа ...

  ClearError()
  ProcedureReturn #True
EndProcedure
```

`AG_CHECK(expression)` возвращает `#False` немедленно, если вложенный вызов
уже установил ошибку.

## Отмена операций

Длительные операции проверяют глобальный флаг отмены. Его можно выставить из
горячей клавиши, второго потока или кнопки интерфейса:

```purebasic
If KeyboardIsPressed(#VK_ESCAPE)
  RequestAbort()
EndIf
```

Ожидания, поиск, движение и воспроизведение макросов вернут `#ERR_ABORTED`.
Перед следующей операцией вызовите `ResetAbort()`. Все задержки фреймворка,
включая `Sleep()` и `PreciseSleep()`, прерываются.

## Логирование

По умолчанию логгер тихий (`#LOG_WARN`, вывод в консоль):

```purebasic
SetLoggerLevel(#LOG_DEBUG)
SetLoggerTarget(#LOG_TO_FILE | #LOG_TO_CONSOLE)

SetLogFile(GetTemporaryDirectory() + "talos.log")
LogInfo("приложение запущено")
```

Назначения можно комбинировать: `#LOG_TO_FILE`, `#LOG_TO_CONSOLE`,
`#LOG_TO_DEBUG` и `#LOG_TO_WINDOW`. Окно логов создаётся при первом
использовании и закрывается в `Shutdown()`.

## Значения по умолчанию

| Параметр | Значение |
| --- | --- |
| Режим координат | `#COORD_SCREEN` |
| Целевое окно | `0` (активное) |
| Задержка мыши | `0` мс |
| Задержка клавиш | `0` мс |
| Таймаут ожиданий | `5000` мс |
| Частота движения | `60` Гц |
| Цвет маски шаблона | `$FF00FF` |
| Уровень / назначение логов | `#LOG_WARN` / `#LOG_TO_CONSOLE` |

## Сборка примеров и тестов

Из корня проекта, с установленным [Task](https://taskfile.dev):

```
task test
task examples
task build
task bench
task clean
```

`scripts/build.ps1` находит PureBasic x64 и x86 и использует оба бэкенда:
`pbcompiler.exe` (fasm) и `pbcompilerc.exe` (C). Отсутствующие установки
пропускаются. Результаты пишутся в `build/`, исходники не изменяются.
