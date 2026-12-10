# Upstream catalog review – QoL Studio R25

Source: https://github.com/jarlini69420-bit/Read-only-Public-Clipboard-/blob/main/contents.json
Snapshot blob: fde222c8362644ba40e2af0f5d93082457b1b691

All 53 catalog entries (146 snippets) classified by scope and compatibility. This is a source review, not a game-runtime certification. No unreviewed snippet is executed by Studio. Existing legacy macros are not erased.

| ID | Original | Decision | Scope / reason |
|---|---|---|---|
| 0 | IN-GAME MACRO MANAGER | Заменено | Локальное меню и сохранение настроек |
| 1 | SORT EQUIPMENT TO THE RIGHT | Отдельно | Глобальная замена серверного метода инвентаря |
| 2 | ROTATION BUTTONS | Добавлено | rotate — ручной поворот без фоновых задач |
| 3 | QUICK SWAP BUTTON | Добавлено | swap — только ручной выбор предмета в руках |
| 4 | HOUNDS OR BOSS EVENT WARNINGS | Отдельно | Перехват глобального Talker; нужен отдельный тест событий |
| 5 | FIX PEEK FOR BUNDLES IN STORAGE | Отдельно | Меняет stategraph и отправляет удалённый код |
| 6 | WINTER SNOW TURF REMOVER | Отдельно | Подмена общего метода карты, нет безопасного отката в оригинале |
| 7 | SINGLE-TAP CROCKPOT AND STORAGE ITEM TRANSFER | Добавлено | transfer — явный режим, только открытые контейнеры |
| 8 | AUTORUN | Аналог | nav / follow; без подмены виртуального стика |
| 9 | BEEFALO BADGE | Частично | beef — показатели бифало; отдельная шкала здоровья не перенесена |
| 9B | BEEFALO EXTRA BADGES (OPTIONAL, NEEDS 9) | Аналог | beef / ride |
| 10 | SEASON AND MOON CYCLE INFO | Добавлено | season — фактические данные мира, без спорного прогноза |
| 11 | CROCKPOT REPEAT COOK (NEEDS 8 AUTORUN) | Аналог | kitchen — до 10 казанов, подтверждение переноса |
| 12 | ACTIONQ PHASE 3 (NEEDS 8 AUTORUN) | Частично | gather / farm; прямоугольное выделение и удобрение не перенесены |
| 13 | ONE-TAP SPELLWHEEL | Добавлено | spell — только доступное нативное колесо; без перехвата стика |
| 14 | CHAT-SCREEN TAP TO TRANSLATE | Отдельно | Отправляет сообщения внешнему сервису; без автопередачи |
| 15 | FARM TILLER | Аналог | till / farm |
| 16 | WILDFIRE ALERT | Добавлено | wildfire — локальное предупреждение |
| 17 | HP BARS | Частично | boss — HP боссов; массовые бары не включены |
| 18 | WINONA TELEPORT SELECTION | Отдельно | Удалённый код и глобальные touch handlers |
| 19 | TAP-TO-TARGET LOCK MODE | Отдельно | Перехват touch и штатного выбора цели |
| 20 | MINIMAP CONTROLS | Отдельно | Конфликт жестов и управления, нужен отдельный тест |
| 21 | AUTO BEEF HITCH (NEEDS 8 AUTORUN) | Отдельно | Удалённые периодические задачи и перехват стика |
| 22 | BRIGHTSHADE SPAWN-BLOCK RANGEFINDER | Отдельно | Отдельная разметка мира; требуется проверка игровых радиусов |
| 23 | ALIGNMENT TOGGLE | Частично | build — сетка; переключатель штатного шага не перенесён |
| 24 | STACK AND GROUP DROPPED ITEMS | Отдельно | Меняет серверные стеки и глобальный drop hook |
| 25 | PREVENT ACCIDENTAL ATTACKS ON BONDED BEEFALO | Отдельно | Подмена глобального ACTIONS.ATTACK |
| 26 | CHAT SCREEN+ | Отдельно | Перехватывает закрытие чата и touch |
| 27 | FIG TREE PLANTING SPACING HELPER | Отдельно | Покадровая отрисовка; нужна отдельная оптимизация |
| 28 | REMOVE INSANITY VISUALS AND NIGHT-VISION TINTS | Отдельно | Меняет глобальный аудиомикшер и методы HUD |
| 29 | REMOVE MOGGLES TINT (FIXED BY BOKKI1101) | Отдельно | Постпроцесс каждый кадр; меняет методы зрения |
| 30 | WANDA AGELESS WATCH BUTTON | Добавлено | watchheal — нативное использование предмета |
| 31 | WANDA BACKSTEP BUTTON | Добавлено | watchwarp — нативное использование предмета |
| 32 | GRAMOPHONE PLAYS INDEFINITELY | Отдельно | Изменяет серверную механику мира |
| 33 | QUICK TELEPOOF WITH MANUAL AIMING | Отдельно | Удалённое выполнение и глобальный touch hook |
| 34 | PREVENT WENDY FROM HITTING ABIGAIL | Отдельно | Глобальная подмена ATTACK |
| 35 | WX TRANSPORT AND SCOUT DRONE CHAT NOTIFICATIONS | Отдельно | Скан Ents и ручная правка истории чата |
| 36 | WX MARK EXISTING BACKUP CHASSIS AFTER CELESTIAL PORTAL | Отдельно | Изменяет владельца серверных сущностей |
| 37 | WURT: MAKE MERM FOLLOWERS STOP TALKING | Отдельно | Изменение серверных последователей |
| M1 | WURT TP ALL STRANDED MERMS BACK TO THEIR HOMES | Отдельно | Телепортация серверных сущностей |
| M2 | PREVENT OTHER CHARACTERS FROM PICKING UP WINBOT | Отдельно | Перехват контроллера и локомотора |
| M4 | ONE-TAP OPEN CONSOLE | Добавлено | Системное меню → Консоль, без невидимой кнопки |
| M5 | HIDE UI BY TAPPING HUNGER BADGE | Частично | Профили QoL; штатный HUD не скрывается |
| M6 | ZOOM OUT FURTHER AND HIDE LEAF OVERLAY BY TAPPING HEART BADGE | Отдельно | Глобальные параметры камеры и листва |
| M7 | PLAYER TEMPERATURE | Добавлено | temperature — локальные данные, без догадок |
| M8 | MANUALLY SAVE | Отдельно | Административная команда, не запускается автоматически |
| M9 | MANAGE MACRO IN YOUR BROWSER | Исключено | Загружает сохранённые команды на внешний paste-сервис |
| M10 | RESET THE ENTIRE CONSOLE HISTORY | Исключено | Удаляет историю консоли |
| T1 | GODMODE AND FREE CRAFTING | Исключено | Административный тест, изменяет игровой мир |
| T2 | BEEFALO TEST KIT | Исключено | Создаёт сущности и меняет приручение |
| T3 | CLEANER EYE | Исключено | Удаляет предметы мира |
| T4 | CHARACTER SWAPPING SETUP | Исключено | Удаляет портал, создаёт сущности |
| T5 | PROBE TO BROWSER: PREFIX (P>) | Исключено | Отправляет текст наружу и перехватывает чат |

## Static validation findings

The Lua 5.1-style grammar checker parsed 145 of 146 original snippets. Entry 14 (chat translation) contains `gsub([[[^%w]]], ...)`, where the closing long-bracket delimiter leaves a stray `]`. This minimal expression also fails in an actual Lua 5.4 compiler. Use `gsub([=[[^%w]]=], ...)` instead. The corrected pattern compiled successfully. The original translation command remains outside automatic execution because it sends selected chat text to an external service.

The original catalog is intentionally not fetched or executed during Studio menu opening. Commands labelled 'Отдельно' and 'Частично' have not been certified in DST Mobile; source inspection alone cannot establish runtime compatibility.
