# MicroWorld

Пісочниця на LÖVE 11.5: маленький світ, де їжа, травоїдні та хижаки живуть, еволюціонують і утворюють колонії, а гравець керує середовищем. Деталі продукту в docs/SPEC.md, план у docs/TODO.md, знахідки в docs/PROGRESS.md, терміни в docs/GLOSSARY.md, рішення в docs/adr/.

## Commands
- Run: `lovec src` (`love src` без консолі)
- Test: `luajit tests/run.lua` (усі) або `luajit tests/run.lua <name>` (тільки `tests/test_<name>.lua`)
- Smoke: `lovec src --smoke <scenario>` (сценарій проганяє екран і виходить; будь-яка помилка або невідомий сценарій дає ненульовий код)
- Balance: `luajit tools/balance.lua`

## Layout
- `src/` — корінь гри LÖVE
- `src/sim/` — симуляція на чистому Lua, без `love.*`
- `src/screens/`, `src/ui/`, `src/render/` — екрани, віджети, малювання світу
- `src/i18n/` — тексти інтерфейсу за мовами
- `tests/`, `tools/` — запускаються через LuaJIT поза LÖVE

## Conventions
- `main` is merged only by the user, or when the user asks. Work happens on `type/description` branches cut from `dev` and merged back into `dev`.
- Коміти: `type: short description`, лише тема. Без тіла, трейлерів і згадок ШІ.
- Код має працювати на LuaJIT (Lua 5.1), не на Lua 5.4.
- `src/sim/` бере випадковість лише зі свого генератора і не залежить від порядку `pairs`: той самий seed дає той самий світ.
- Кожен видимий текст іде через `i18n`, рядків у коді екранів немає.
- Коментарі пояснюють тільки «чому», якого не видно з коду.
