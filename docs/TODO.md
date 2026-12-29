# TODO

## chore: project skeleton

- [x] chore: replace the old game with a new skeleton and test runners
  - Do: видалити старий `src/` і старі асети. Нові `src/conf.lua`, `src/main.lua` (порожній екран, змінний розмір вікна), `tests/run.lua` (без бібліотек; без аргументу всі `tests/test_*.lua`, з аргументом один файл, відсутній файл або нуль тестів дає код 1), smoke-режим `lovec src --smoke <scenario>` із реєстром сценаріїв: кілька десятків кадрів і вихід; у ньому `love.errorhandler` друкує помилку й виходить з кодом 1, а не показує синій екран; сценарій `boot`. Перший тест `tests/test_skeleton.lua`.
  - Done when: гра запускається, обидва раннери падають на невідомому імені.
  - Check: `luajit tests/run.lua skeleton && lovec src --smoke boot`

## feat: simulation core

- [x] feat: add the world, seeded randomness and growing food
  - Do: `src/sim/`: генератор випадковості зі станом у світі, світ із фіксованим кроком, просторова сітка для пошуку сусідів, їжа за docs/SPEC.md «Їжа». Параметри всіх правил зібрані в одному файлі.
  - Done when: тести `tests/test_world.lua` перевіряють відтворюваність за seed і ріст їжі з обмеженням густоти.
  - Check: `luajit tests/run.lua world`
- [x] feat: add animals with energy, genes and hunting
  - Do: травоїдні й хижаки за «Тварини»: вік, енергія, гени з цінами, пошук їжі, втеча, полювання, ситість. Однакові межі генів для всіх поколінь.
  - Done when: `tests/test_animals.lua` покриває голодну смерть, смерть від віку, їжу, полювання за розміром, ціну швидкості й зору.
  - Check: `luajit tests/run.lua animals`
- [x] feat: add division, gene exchange and mutation
  - Do: «Розмноження». Кожна тварина пам'ятає гени кількох останніх предків.
  - Done when: `tests/test_reproduction.lua` перевіряє поділ енергії, середні гени, величину мутацій і межі.
  - Check: `luajit tests/run.lua reproduction`
- [x] feat: add colonies
  - Do: «Колонії» для обох видів, один ген липкості й спільні правила; відмінності тільки в захисті та силі укусу.
  - Done when: `tests/test_colonies.lua` покриває злипання, спільну їжу, повільність, захист, відрив із краю, спільний укус хижаків, розпад.
  - Check: `luajit tests/run.lua colonies`
- [x] feat: add walls and world generation
  - Do: «Стіни і новий світ»: сітка стін, зіткнення за радіусом, три типи генерації, три розміри, стартові кількості. У камерах усі зони досяжні хоча б для малих тварин.
  - Done when: `tests/test_walls.lua` перевіряє непрохідність, вузький прохід, досяжність і відтворюваність.
  - Check: `luajit tests/run.lua walls`

## feat: game view

- [ ] feat: add fonts, theme and localized widgets
  - Do: M PLUS Rounded 1c Regular і Bold з репозиторію google/fonts разом з OFL.txt у `src/assets/fonts/`; `src/i18n/` з англійською й функцією перекладу; тема з кольорами «Вигляд»; кнопка, перемикач, повзунок, панель; стек екранів.
  - Done when: smoke-сценарій `widgets` малює всі віджети й перевіряє, що шрифт має гліфи `ҐґЄєІіЇї`, а невідомий ключ перекладу є помилкою.
  - Check: `lovec src --smoke widgets`
- [ ] feat: draw the world with gene-driven bodies and a camera
  - Do: ігровий екран зі стандартним світом: тіла за «Вигляд», стіни, колонії, ефекти народження та смерті, камера з переміщенням і зумом, пауза по Esc.
  - Done when: світ живе на екрані, гени видно по тілу. Переглянути скриншот і виправити, що погано читається. Smoke-сценарій `world`.
  - Check: `lovec src --smoke world`
- [ ] feat: add time controls and player tools
  - Do: «Інструменти й час»: панель інструментів, пензлі, пауза, ×1/×4/×16 з обмеженням кроків за кадр, повзунок росту їжі, гарячі клавіші. Дії гравця йдуть через функції `src/sim/`.
  - Done when: smoke-сценарій `tools` застосовує кожен інструмент і швидкість та перевіряє стан світу.
  - Check: `lovec src --smoke tools`
- [ ] feat: add population graph and organism inspector
  - Do: «Спостереження». Історія чисельності не росте безмежно.
  - Done when: smoke-сценарій `inspect` вибирає тварину, показує панель і графік.
  - Check: `lovec src --smoke inspect`

## feat: menus and saves

- [ ] feat: add main menu, new world screen and settings
  - Do: «Екрани»: меню з живим фоном, новий світ з усіма налаштуваннями й seed, меню паузи, повний екран, коректна розкладка при зміні розміру.
  - Done when: smoke-сценарій `menus` проходить меню, створює світ кожного типу і повертається.
  - Check: `lovec src --smoke menus`
- [ ] feat: add save slots and the extinction summary
  - Do: серіалізація повного стану світу (з генератором випадковості) у `src/sim/`, 3 слоти з підтвердженням перезапису, пошкоджений файл не валить гру; екран підсумку.
  - Done when: тест `tests/test_save.lua`: збережений і відновлений світ після 1000 кроків збігається з неперерваним. Smoke-сценарій `saves`.
  - Check: `luajit tests/run.lua save && lovec src --smoke saves`
- [ ] perf: hold 60 fps with 500 organisms
  - Do: smoke-сценарій `perf`: світ із 500 організмами, виміряти середній час кадру без vsync на ×1, код 1, якщо понад 16.6 мс; надрукувати числа також для ×16. Оптимізувати симуляцію й малювання, не змінюючи поведінку (той самий seed дає той самий світ, що й до оптимізації).
  - Done when: сценарій проходить.
  - Check: `lovec src --smoke perf`

## feat: balance

- [x] feat: add a headless balance report
  - Do: `tools/balance.lua`: 20 фіксованих seed стандартного світу по 600 с; на кожен — чисельність, час вимирання видів, середні гени, частка тварин у колоніях. Код 0, лише якщо в 16+ запусках усі три види живі в кінці. `--quick`: 2 seed по 60 с, код 0, якщо прогін завершився. `--seeds` і `--seconds` для дослідів. Seed можна рахувати паралельними процесами LuaJIT через `io.popen`. Профілювати, щоб повний прогін вкладався в 5 хвилин.
  - Done when: звіт друкується, критерій відповідає docs/SPEC.md.
  - Check: `luajit tools/balance.lua --quick`
## docs: project documentation

- [ ] docs: describe the game in the readme
  - Do: замінити заповнювачі в README.md англійською: що це, можливості, запуск, керування, структура.
  - Done when: у README немає `...`, команди з нього працюють.

## Відкладено до ручної перевірки гри

Скрипт цього не бере, бо тут немає чекбокса. Щоб повернути в чергу, перенести під `## feat: balance` і поставити `- [ ]`.

- feat: tune the default world to a stable balance
  - Do: змінювати параметри, а за потреби правила, доки повний прогін не пройде. Дотриматися заборон з «Goal». Колонії мають реально виникати (частка помітно вища за нуль), гени не повинні всі впиратися в межі. Мати запас: 18+ з 20 на фіксованих seed і 16+ з 20 на інших (`--seeds`), щоб пізніші дрібні зміни не ламали перевірку. Комітити кожне покращення й одразу записувати в docs/PROGRESS.md випробувані параметри та результат, щоб перервана спроба не пропала.
  - Done when: повний прогін завершується з кодом 0.
  - Check: `luajit tools/balance.lua`
