---
name: serena-cloud
description: Поиск Go- и JavaScript-символов и ссылок в Until Morning через локальную stdio-обёртку Serena в Codex Cloud.
---

# Serena в Codex Cloud

Прочитай [инструкцию запуска](../../../scripts/agent-tools/README.md) и правила проекта в `AGENTS.md`. Если инструменты ещё не установлены, запусти `bash scripts/agent-tools/install.sh` и подключи `scripts/agent-tools/cloud-env.sh`.

Вызывай `scripts/agent-tools/serena-bridge.py` из shell через Python установленного venv. Это локальный stdio-клиент, который запускает дочернюю Serena. Он не добавляет native MCP-инструменты в текущую сессию Codex.

Всегда передавай `--project` с абсолютным путём к корню текущего checkout. Из корня проекта используй `--project "$PWD"`; не подставляй путь с локального Mac. Используй `instructions` для инструкций Serena, `list` и `schema` для определения доступных операций. Для нескольких связанных вызовов передай JSON-массив в `batch`, чтобы сохранить одну сессию. Для Go и JavaScript начни с `find_symbol` и `find_referencing_symbols`. При использовании REPL возвращай значение последним выражением.

Игровая логика находится в `web/static/engine.js`, интерфейс в `web/static/app.js`, HTTP и файловое хранение в `internal/server`. JavaScript обслуживается TypeScript language server, Go обслуживается gopls.

Сохраняй исключения `data/`, `.local/`, `build/` и секретных файлов. Не читай и не передавай секреты через bridge. Настоящие игры не используй для экспериментов: задавай отдельный `DATA_DIR`. Для крупной функции используй существующие скиллы OpenSpec и проектную конфигурацию, как указано в `AGENTS.md`.
