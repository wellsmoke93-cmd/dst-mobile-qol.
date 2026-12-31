# Миникарта Toolkit 4.1: проверка источников

## Оригинал

- Steam Workshop **Minimap HUD**, squeek, [345692228](https://steamcommunity.com/sharedfiles/filedetails/?id=345692228), версия 1.0.9.
- Авторская ветка DST: [squeek502/Minimap-HUD/together](https://github.com/squeek502/Minimap-HUD/tree/together), коммит `1d4129a68bd686f6283646f8cb12fbc55204b297`.
- Оригинальный Workshop-пакет скачан анонимным DepotDownloader с официального Steam: manifest `2673089859304292188`, 39 308 байт без сжатия, журнал `research/mod_sources/minimap-depot41-correct.log`.
- Напечатанный первоначально идентификатор 3456922228 относится к другой игре Paint the Town Red, объект Homeless Byroad; поэтому он не использован как референс.
- В оригинале `scripts/widgets/minimapwidget.lua` карта рисуется из `TheWorld.minimap.MiniMap:GetTextureHandle()`, передается в `ImageWidget:SetTextureHandle()`, рендерер включается через `ToggleVisibility()` и обновляется импульсами. Панель сворачивается, масштаб возможен через `Image:SetUVScale()`. Эти API подтверждены также в [игровом MapWidget](https://github.com/taichunmin/dont-starve-together-game-scripts/blob/master/scripts/widgets/mapwidget.lua), [MapScreen](https://github.com/taichunmin/dont-starve-together-game-scripts/blob/master/scripts/screens/mapscreen.lua) и [FrontEnd](https://github.com/taichunmin/dont-starve-together-game-scripts/blob/master/scripts/frontend.lua).

## Адаптация

- Новый самостоятельный модуль; код и изображения оригинального Workshop-пакета не копировались в релиз. Только штатные `images/hud.xml/map.tex` и встроенная текстура карты, видимая данному игроку. Не используются RevealMap, обладание данными о неизвестных участках, RPC игроков или серверные команды.
- Карта 190×до148 логических единиц, с компактным заголовком 194×40, суммарная высота до 190. Положение по умолчанию: якорь MIDDLE/TOP, x=.19 логической ширины от центра, y=-310 от верхней кромки, с сохранением настроек редактора. Отдельные кнопки 48×38 и 38×38. Масштаб 1×/1.35×/1.75× меняет UV самой карты, а не глобальный масштаб стандартной карты. Свернутая карта не рендерится.
- Перерисовка native-текстуры один импульс в 150 мс, без поиска существ/объектов и без повторных установок неизменившегося handle. При скрытии в телефоне/HUD, открытии редактора или нативного экрана импульсы выключаются. Собственная обертка одного экземпляра `controls.ToggleMap` снимается при выключении, если другой мод не изменил ее. Нативный MapScreen не отключается.
- `module(true)` включает, `module(false)` отменяет все задачи и уничтожает виджеты, `module("get")` возвращает объект состояния. `p._tkMinimap`, `p._mq4minimap`, `p._mq4minimaproot`. Если API отсутствует, возвращается `false, причина`; при отсутствии настоящей текстуры 8 попыток самоуничтожение и локальный лог. Пустую карту не показывает.
- Тест: `cd dst-v18 && PYTHONPATH=tests/runtime python3 -c "from lupa.lua51 import LuaRuntime;from pathlib import Path;LuaRuntime().execute(Path('tests/minimap41_smoke.lua').read_text())"`.
- Результат PASS: настоящий Lua5.1 entrypoint с эмулированными API движка, валидная и пропавшая текстуры, отсутствие API, периодические импульсы, масштаб, свертывание, native ToggleMap и прямое открытие MapScreen, пауза, телефонное скрытие, HUD hide, редактор, чужой активный рендерер, сохраненные координаты и масштаб, очистка.
- Не проверено: реальное графическое API мобильного порта / iPhone 13 Pro, реальные FPS, движковое обновление текстуры и фактическое размещение рядом с игровыми контролами. Требуется запуск на iOS. Если порт не экспортирует MiniMapRenderer, функция честно недоступна.
