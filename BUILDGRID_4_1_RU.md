# Сетка строительства 4.1 (Geometric Placement)

Изучен оригинальный Workshop Geometric Placement (rezecib, 351325790), сохранённый в research/mod_sources/geometric_workshop. В modmain.lua изучены MakeGridInst/Placer:TestPoint, SMARTSPACING, квадратная и шестиугольная решётки, снап к тайлам и метрам. В отличие от PC-оригинала этот мод не подменяет глобальные Placer.OnUpdate, CanDeploy или методы контроллера и не требует пользовательских атласов/префабов.

Адаптация опирается на нативные API DST:
- playercontroller.lua StartBuildPlacementMode: pc.placer, pc.placer_recipe и replica.builder:CanBuildAtPoint(pt,recipe,rot);
- та же native функция контроллера для деплоя: pc.deployplacer.components.placer.invobject и replica.inventoryitem:CanDeploy(pt,nil,player,rot);
- components/placer.lua: actual can_build читается у реального placer, а специальные override_testfn / placeTestFn, состояние transform, boat edge и override_build_point_fn не вызываются на гипотетических точках.
- builder_replica.lua и inventoryitem_replica.lua: результат проверки игрового мира используется без выдуманной коллизии.

Поведение: нативная кнопка отображения + квадрат/гексагон. Выводится до 25/19 компактных крестиков вокруг текущего объекта размещения. Шаг зависит от реальной рецептурной/деплойной дистанции, принудительно учитывает native tile/meter grid. Цвет зелёный/красный только по полученному boolean от native API; неопределённые/особые места серые. Пересчитываются максимум 4 кандидата каждые 0.12 с; проекция кадра не вызывает collision check. Реальный placer, rotation, cursor, inventory, input, RPC и размещение не изменяются; сетка не принуждает к snap. Решение о размещении остаётся штатному игровому контроллеру и игроку.

Тест (mock Lua 5.1): `PYTHONPATH=tests/runtime python tests/buildgrid41_test.py` из dst-v18. PASS: фактическая точка контроллера, native builder/deploy, цвета, 25/19 точки, ограничение 4 проверок, ни одного столкновения в кадре, стабильная решётка, специальные проверки без ложного зелёного, native tile centers, отключение без action/RPC, очистка при отмене. Реальный iOS touch placement, графическая точность и доступность API на конкретной мобильной сборке не проверены.
