# QoL Studio 2.0 R25 release audit

Release: `qol_v200_release.lua`, blob `4e90984fb4cd1b1374292bc02084b40092c7c9fb`.

## Validation

- Native menu lists 35 distinct command keys. Every key has a dispatcher route.
- Bootstrap, embedded dispatcher and eight pinned Lua modules passed a custom Lua grammar parser. This is static syntax validation, not a Lua compiler run against the full release.
- Source review of upstream 53 catalog entries / 146 snippets; 145 parsed; entry 14 contains a confirmed long-bracket syntax issue (see UPSTREAM_REVIEW_R25.md).
- New module files are stored under version-specific persistent keys; old macros and saved HUD coordinates are preserved. The main dispatcher is written after successful module downloads and writes.
- DST Mobile runtime, actual touch behavior, network acknowledgement behavior, FPS and host/admin data have not been tested here. New features are opt-in. Existing legacy macros can still conflict if executed separately.

## Command-by-command scope

| Key | Feature | R25 scope |
|---|---|---|
| speed | Оружие и скорость | Client automation; cached factory, existing active timing, explicit HUD start |
| heal | Автолечение | Same; confirmation wait retained |
| boss | Здоровье босса | Existing host scan and visual data; native menu and shared HUD |
| damage | Числа урона | Existing host scan and visual data; native menu |
| buff | Таймеры эффектов | Existing host timers; native menu |
| light | Автосвет | Existing local automation; common claim |
| fuel | Заправка фонаря | Existing local automation; common claim |
| localburn | Таймер света | Owner-guarded client periodic task |
| fire | Время горения | Existing host timer; native menu |
| day | Смена суток | Owner-guarded client periodic task |
| season | Сезон и луна | New local opt-in implementation; requires in-game API/touch verification |
| temperature | Температура | New local opt-in implementation; requires in-game API/touch verification |
| wildfire | Пожар | New local opt-in implementation; requires in-game API/touch verification |
| till | Вспашка | Owner guard; shared theme |
| farm | Автоогород | Owner guard; idle scan throttled, active cadence retained |
| crop | План посадки | Owner guard; slower passive preview; pauses during kitchen |
| gather | Автосбор | Owner guard; previous action checks retained |
| kitchen | Умная кухня | Direct menu open/stop; compact interface; existing validated-transfer state machine |
| cook | Результат казана | Existing pot display; shared HUD |
| smartpot | Подбор рецептов | Passive preview slowed and suppressed during kitchen |
| food | Свойства еды | Existing host/local food data and inspect compatibility |
| book | Рецепты Варли | Owner guard; shared theme |
| nav | Навигация | Existing movement arbitration |
| follow | Следование | Existing movement arbitration |
| build | Строительство | Existing scoped placement hook |
| inspect | Осмотр | Existing local inspection; host-only fields remain labelled |
| fishing | Рыбалка | Owner guard; previous action/line confirmation unchanged |
| beef | Бифало | Existing host data; shared HUD |
| ride | Таймер езды | Existing host data; shared HUD |
| rotate | Поворот камеры | New local opt-in implementation; requires in-game API/touch verification |
| swap | Быстрая экипировка | New local opt-in implementation; requires in-game API/touch verification |
| transfer | Быстрый перенос | New local opt-in implementation; requires in-game API/touch verification |
| spell | Заклинания | New local opt-in implementation; requires in-game API/touch verification |
| watchheal | Часы лечения | New local opt-in implementation; requires in-game API/touch verification |
| watchwarp | Отступление | New local opt-in implementation; requires in-game API/touch verification |

## Pinned modules

- mq6_pack: `2653c6686f28eb24498db524010755cf6f649650/client_qol_studio_r25.lua`
- mq7_pack: `cbbdf3cc60ff31d935fdbbe9c815afba80b0486c/farm_warly_studio_r25.lua`
- mq7_plant: `d84f0a8cddca21d8adc9e2f9a4ce5c6f41b112e3/farm_plant_studio_r25.lua`
- mq_kitchen: `e484b53123c2d7635e802fbc570a3472cece0aeb/smart_kitchen_studio_r25.lua`
- mq4_mover: `307b6876a86f927579a0cb39eb5fdec03cfdf92b/btnplacer_studio_r25.lua`
- mq4_extras: `6f68319e860b7ce90ad4a176e3c69f0ebe766b42/smart_extras_engine_r24.lua`
- mq4_comfort: `3fb496bd2581750064584e155e3d8243834f7551/comfort_final_r25.lua`
- mq4_studio: `013e0586a9c54a3371c4ad25851e05c1f481f13d/studio_menu_final_r25.lua`
