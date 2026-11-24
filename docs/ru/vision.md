# Зрение

Все функции зрения работают с поверхностью `*TalosImage`: 32-битной
нисходящей BGRA DIB-секцией. Захватите один раз и ищите в буфере сколько
нужно — `PixelSearch()` и `ImageSearch()` не вызывают GDI.

## Захват

```purebasic
Define *full.TalosImage     = CaptureScreen()                  ; весь стол
Define *region.TalosImage   = CaptureScreen(100, 100, 640, 480)
Define *window.TalosImage   = CaptureWindow(hWnd)              ; вместе с рамкой
Define *client.TalosImage   = CaptureWindowClient(hWnd)        ; клиентская область
```

`CaptureScreen()` трактует прямоугольник в активном режиме координат. Когда и
`width`, и `height` равны `0` (значения по умолчанию), захватывается весь
виртуальный рабочий стол; если `0` передано только для одного из размеров,
вызов завершается с `#ERR_INVALID_PARAM`. Отрицательные размеры также
отклоняются.

Другие конструкторы:

```purebasic
Define *blank.TalosImage   = CaptureCreate(320, 200)           ; нули
Define *fromFile.TalosImage = CaptureLoad("shot.png")          ; PNG/BMP/JPG
Define *fromImage.TalosImage = CaptureFromImage(imageID)       ; изображение PB
Define *raw.TalosImage     = CaptureFromMemory(*pixels, w, h, stride)
Define *copy.TalosImage    = CaptureClone(*source)
Define *crop.TalosImage    = CaptureCrop(*source, x, y, w, h)
```

Захваты берутся из небольшого внутреннего пула. Освобождайте их через
`FreeCapture()`, чтобы GDI-объекты переиспользовались:

```purebasic
If *region
  ; ... работа ...
  FreeCapture(*region)
EndIf
```

`FreeCapture(0)` безопасен. Аксессоры (`CaptureWidth`, `CaptureHeight`,
`CaptureStride`, `CaptureData`, `CaptureIsValid`) принимают нулевые указатели
и возвращают `0` или `#False`.

## Экспорт в PureBasic и сохранение

Поверхности конвертируются в изображения PureBasic и в файлы, не выходя из
фреймворка:

```purebasic
Define imageID = CaptureToImage(*img)                  ; новое 32-битное изображение
CaptureToImage(*img, imageID)                          ; переиспользовать/изменить размер
CaptureSave(*img, "shot.png")                          ; формат по расширению
CaptureSave(*img, "capture.bmp", #PB_ImagePlugin_BMP)  ; явный энкодер
```

`CaptureToImage()` возвращает ID изображения, который работает с `ImageID()` в
`DrawImage()`, с `ImageGadget` и с `SaveImage()`. По умолчанию все пиксели
записываются непрозрачными, потому что у захватов нет осмысленной альфы;
передайте `opaque = #False`, чтобы сохранить альфа-байты поверхности. Если
размер существующего изображения не совпадает, оно изменяется; изображение не
глубины 32 бита заполняется через временный буфер, поэтому его глубина
сохраняется.

`CaptureSave()` пишет PNG, BMP или JPEG напрямую из поверхности и возвращает
`#True` при успехе. Неизвестное расширение даёт `#ERR_INVALID_PARAM`;
отсутствующий каталог или недоступный файл — `#ERR_FILE`. `CaptureLoad()`
читает эти же форматы обратно.

## Пиксели

Публичные цвета — `$RRGGBB`; альфа-канал в сравнениях не участвует.

```purebasic
SetPixelAt(*img, 10, 20, $FF0000)
Define color = GetPixelAt(*img, 10, 20)    ; $FF0000 или -1 вне границ
CaptureFill(*img, $101820)
```

## Поиск пикселей

```purebasic
Define x, y
If PixelSearch(*img, $FF0000, 8, @x, @y)
  Debug "красный пиксель: " + Str(x) + ", " + Str(y)
EndIf
```

| Параметр | Значение |
| --- | --- |
| `color` | Искомый `$RRGGBB` |
| `tolerance` | Допуск на канал, `0..255` |
| `stepSize` | Шаг; `2` проверяет каждый второй столбец и строку |
| `variation` | Ограничение суммы разниц каналов (`0..765`); `-1` отключает |

Поиск по области сохраняет координаты всей поверхности:

```purebasic
PixelSearchRegion(*img, 100, 50, 200, 100, $00FF00, 0, @x, @y)
```

Собрать все совпадения:

```purebasic
NewList hits.TalosHit()
Define count = PixelSearchAll(*img, $FF0000, 0, hits(), 1, -1, 100)
```

`PixelSearchAll()` возвращает число совпадений, `0` при отсутствии
(`#ERR_NOT_FOUND`) или `-1` при ошибке/отмене. У пиксельных совпадений
`width = height = 1`, `score = 100.0`.

Поиск нескольких цветов за один проход:

```purebasic
Dim colors.l(2)
colors(0) = $FF0000
colors(1) = $00FF00
colors(2) = $0000FF

Define index
If PixelSearchAny(*img, colors(), 4, @x, @y, @index)
  Debug "индекс цвета " + Str(index)
EndIf
```

## Шаблоны

```purebasic
Define *tpl.TalosTemplate = CreateTemplate(*source)
Define *tpl2.TalosTemplate = LoadTemplateFromImage(imageID)
Define *tpl3.TalosTemplate = LoadTemplateFromFile("button.png")
FreeTemplate(*tpl)
```

`CreateTemplate()` копирует пиксели, поэтому исходную поверхность можно
сразу освободить. Цвет маски по умолчанию `$FF00FF`; такие пиксели шаблона
игнорируются:

```purebasic
SetDefaultMaskColor($FF00FF)
Define *masked.TalosTemplate = LoadTemplateFromFile("sprite.png")
Define *opaque.TalosTemplate = LoadTemplateFromFile("photo.png", #MASK_NONE)
Define *custom.TalosTemplate = CreateTemplate(*img, $00FF00)
```

## Поиск изображений

```purebasic
Define x, y
Define score.f
If ImageSearch(*haystack, *tpl, 8, @x, @y, 100.0, @score)
  Debug "найдено: " + Str(x) + ", " + Str(y) + " (" + StrF(score, 1) + "%)"
EndIf
```

- `tolerance` — допуск на канал, `0..255`.
- `minMatchPercent` `100.0` требует совпадения всех немаскированных
  пикселей. Меньшие значения разрешают частичное совпадение; score — процент
  совпавших непрозрачных пикселей.
- `*outScore` необязателен. Для полного совпадения score всегда `100.0`.
- `stepSize` пропускает позиции-кандидаты. Для больших поверхностей начните
  с `2` или `3`, затем проверьте найденную область с шагом `1`.

Собрать все совпадения в порядке чтения:

```purebasic
NewList hits.TalosHit()
Define n = ImageSearchAll(*haystack, *tpl, 0, hits(), 95.0, 50)
```

После совпадения горизонтальный проход перепрыгивает ширину шаблона, поэтому
совпадения не перекрываются по горизонтали. `maxHits = 0` — без ограничения.
Возвращается число совпадений, `0` при отсутствии или `-1` при ошибке.

Несколько шаблонов:

```purebasic
Dim templates.i(1)
templates(0) = *buttonTemplate
templates(1) = *iconTemplate

Define index
If ImageSearchAny(*haystack, templates(), 8, @x, @y, @index, 95.0)
  Debug "совпал шаблон " + Str(index)
EndIf
```

## Геометрические фильтры

Фильтры изменяют список `TalosHit` на месте и возвращают число оставшихся
элементов или `-1` при неверных аргументах:

```purebasic
FilterBySize(hits(), 16, 16)               ; минимум 16x16, без максимума
FilterBySize(hits(), 16, 16, 64, 64)       ; 16x16 .. 64x64
FilterByRect(hits(), 100, 100, 400, 300)   ; левый верхний угол внутри
FilterByColorAt(hits(), *img, 4, 4, $FFFFFF, 8)
```

`FilterByColorAt()` удобен, когда шаблон совпадает и с активным, и с
неактивным элементом: проверьте пиксель, кодирующий состояние.

## Производительность

- Точный поиск цвета по поверхности 1920x1080 занимает порядка 8-10 мс на
  эталонном оборудовании; допуск на канал добавляет сравнения, и результат
  остаётся в районе 10-13 мс.
- Поиск шаблона 64x64 по той же поверхности обычно занимает около 10 мс без
  допуска и около 25 мс с допуском, включая случай, когда шаблона нет на
  экране. Шаблон анализируется при создании, поэтому сканирование тратит
  время на поверхность, а не на подготовку.
- Переиспользуйте поверхности и шаблоны вместо повторного создания.
- Для больших однородных областей хватает `PixelSearch`; `ImageSearch`
  нужен, когда важны форма или текст.
- Увеличенный `stepSize` ускоряет поиск, но найденная позиция может
  отстоять от истинной на `stepSize - 1` пикселей.
