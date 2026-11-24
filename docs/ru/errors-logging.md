# Ошибки и логирование

## Модель ошибок

Каждая функция, которая может завершиться неудачей, возвращает `#False`
(или `0` для дескрипторов и указателей) и сохраняет код в глобальном слоте.
Тихих отказов нет.

```purebasic
If Not WinMove(hWnd, 100, 100, 800, 600)
  Debug ErrorName(LastError()) + ": " + LastErrorString()
EndIf
```

| Функция | Назначение |
| --- | --- |
| `LastError()` | Текущий код, `#ERR_OK` при отсутствии ошибки |
| `LastErrorString()` | Текст текущего кода |
| `ErrorString(code)` | Текст указанного кода |
| `ErrorName(code)` | Символьное имя, например `"ERR_TIMEOUT"` |
| `ClearError()` | Сбросить код в `#ERR_OK` |
| `SetError(code)` | Установить код и вернуть `#False` |

Успешные вызовы очищают ошибку, поэтому устаревшее значение не переживает
успешную операцию.

## Коды ошибок

| Константа | Значение |
| --- | --- |
| `#ERR_OK` | Нет ошибки |
| `#ERR_UNKNOWN` | Неизвестная ошибка |
| `#ERR_INVALID_PARAM` | Параметр вне допустимого диапазона |
| `#ERR_OUT_OF_MEMORY` | Не удалось выделить память |
| `#ERR_GDI` | Ошибка вызова GDI |
| `#ERR_CAPTURE` | Не удался захват экрана или окна |
| `#ERR_NO_WINDOW` | Дескриптор или шаблон окна не найден |
| `#ERR_NOT_FOUND` | Пиксель, изображение или контрол не найден |
| `#ERR_TIMEOUT` | Истёк таймаут ожидания |
| `#ERR_ABORTED` | Операция прервана `RequestAbort()` |
| `#ERR_FILE` | Не удалось прочитать или записать файл макроса/шаблона |
| `#ERR_TEMPLATE` | Неверный или несовместимый шаблон |
| `#ERR_HOOK` | Не удалось установить низкоуровневый хук |
| `#ERR_NOT_SUPPORTED` | Операция недоступна (например, новая версия макроса) |
| `#ERR_BUSY` | Ресурс занят (например, идёт запись, буфер обмена или ID горячей клавиши) |
| `#ERR_ACCESS` | Процесс существует, но контекст безопасности запрещает операцию |

`LastError()` хранится отдельно для каждого потока: `TlsAlloc`/`TlsSetValue`
не дают рабочим потокам затирать код вызывающего. Если слот выделить не
удалось (например, после множества короткоживущих потоков), используется
общий слот.

## Свои функции

Повторяйте стиль фреймворка, чтобы вызывающий код получал одинаковое
поведение:

```purebasic
Procedure.i SaveReport(path.s, text.s)
  If path = ""
    ProcedureReturn SetError(#ERR_INVALID_PARAM)
  EndIf

  Protected file = CreateFile(#PB_Any, path)
  If Not file
    ProcedureReturn SetError(#ERR_FILE)
  EndIf

  WriteString(file, text)
  CloseFile(file)
  ClearError()
  ProcedureReturn #True
EndProcedure
```

Внутри процедур `AG_CHECK()` сокращает распространение ошибок:

```purebasic
Procedure.i PrepareWindow(hWnd)
  AG_CHECK(WinActivate(hWnd))       ; вернёт #False, ошибка уже установлена
  AG_CHECK(WinMove(hWnd, 100, 100))
  ProcedureReturn #True
EndProcedure
```

## Логирование

```purebasic
SetLoggerLevel(#LOG_DEBUG)                     ; DEBUG..ERROR или #LOG_OFF
SetLoggerTarget(#LOG_TO_FILE | #LOG_TO_CONSOLE)
SetLogFile(GetTemporaryDirectory() + "app.log")

LogDebug("сырые значения")
LogInfo("запуск")
LogWarn("повтор")
LogError("сдаюсь")
```

Уровни: `#LOG_DEBUG`, `#LOG_INFO`, `#LOG_WARN`, `#LOG_ERROR`, `#LOG_OFF`.
Уровень — минимальный: при `#LOG_WARN` записи debug и info отбрасываются.
`#LOG_OFF` отключает вывод полностью.

Назначения — биты, их можно комбинировать:

| Назначение | Вывод |
| --- | --- |
| `#LOG_TO_FILE` | Дописывает строки UTF-8 в файл из `SetLogFile()` |
| `#LOG_TO_CONSOLE` | Пишет в подключённую консоль, если она есть |
| `#LOG_TO_DEBUG` | Отправляет строку в отладчик PureBasic |
| `#LOG_TO_WINDOW` | Создаёт при первом использовании окно логов только для чтения |

```purebasic
SetLogFile("")                     ; отключить файл
SetLoggerTarget(0)                 ; отключить все назначения
SetLoggerLevel(#LOG_OFF)           ; код работает, но ничего не пишет
```

`SetLogFile(path)` проверяет, что файл можно создать. Передача каталога
завершается ошибкой `#ERR_FILE`. Пустой путь снимает бит файла.

Окно логов создаётся лениво и живёт до `Shutdown()`. Оно удобно для GUI-утилит
без консоли; сообщения дописываются, а буфер обрезается при разрастании.

`LogMessage(level, text)` — общая точка входа для четырёх обёрток:

```purebasic
LogMessage(#LOG_INFO, "своё сообщение")
```

Все назначения защищены мьютексом, поэтому логирование безопасно из рабочих
потоков. Для аккуратного закрытия окна логов вызывайте `Shutdown()` перед
завершением процесса.
