# Serena, OpenSpec и языковые серверы в Cloud

Обёртка запускает Serena как дочерний процесс и использует MCP Python SDK по stdio. Вызывай её через shell. Native MCP-инструменты и перечитывание проектных skills зависят от клиента Codex. Установка CLI и генерация файлов skills сами по себе их не активируют.

## Установка

После переноса запускай из корня проекта:

```bash
bash scripts/agent-tools/install.sh
source scripts/agent-tools/cloud-env.sh
```

По умолчанию файлы инструментов находятся в `/workspace/work/serena-cloud`. Чтобы выбрать другой каталог вне checkout, задай абсолютный `SERENA_CLOUD_ROOT` перед установкой и используй его при вызовах. Установщик рассчитан на Linux x86_64 с Bash, Git, curl, tar, sha256sum, uv и Node/npm. Для Node.js нужна версия 22.13+; рекомендуется Node.js 24 LTS. В Cloud также нужны `jq` для проверки bridge и компилятор C для `go test -race`.

| Компонент | Версия и источник |
| --- | --- |
| Python | CPython 3.12.14, выбран через uv |
| Serena | 2.1.0, официальный `oraios/serena`, SHA `5e4f5cd173c7ff3eed37ee3f1de6c266b937c5dc`, зависимости из upstream `uv.lock` |
| Python SDK | `mcp==2.2.0`, `mcp-types==2.2.0`, `anyio==4.13.0` из lockfile Serena |
| Go и gopls | Go 1.26.0 с проверкой SHA-256, `golang.org/x/tools/gopls@v0.21.1` |
| OpenSpec | `@fission-ai/openspec@1.17.0` из npm, зависимости зафиксированы в `package-lock.json` |
| JavaScript | `typescript-language-server@5.1.3`, `typescript@5.9.3` из того же lockfile |

## Вызовы Serena

Рабочий checkout должен содержать `.serena/project.yml` с серверами `go` и `typescript`. Bridge требует этот файл, копирует его во временный каталог для метаданных Serena и активирует ровно один явно заданный путь. Кэш Serena и служебные записи остаются за пределами checkout. Локальные настройки `project.local.yml` не загружаются.

TypeScript driver Serena 2.1.0 ищет пакеты внутри `SERENA_HOME`. Bridge связывает
этот служебный путь с установленным `node_modules` из lock-файла, чтобы новая
MCP-сессия не запускала повторный `npm install`.

`jsconfig.json` объединяет файлы `web/static` в один JavaScript-проект для
поиска ссылок между `engine.js` и `app.js`. Он не включает проверку типов
и не добавляет этап сборки интерфейса. После переноса используй команды:

```bash
bridge() {
  "$SERENA_CLOUD_ROOT/venv/bin/python" "$PWD/scripts/agent-tools/serena-bridge.py" \
    --project "$PWD" "$@"
}
bridge instructions
bridge list
bridge schema find_symbol
bridge call find_symbol '{"name_path_pattern":"browserURL","relative_path":"internal/server/launch.go"}'
bridge batch - <<'JSON'
[
  {"name":"find_symbol","arguments":{"name_path_pattern":"browserURL","relative_path":"internal/server/launch.go"}},
  {"name":"find_referencing_symbols","arguments":{"name_path":"browserURL","relative_path":"internal/server/launch.go"}}
]
JSON
```

Можно передать путь к JSON-файлу вместо `batch -`. Обёртка использует инструкции из MCP initialize и вызывает `initial_instructions`, если инструмент опубликован сервером. Параметр `--timeout` задаёт лимит на каждый MCP-запрос, по умолчанию 60 секунд. Результаты поступают в stdout в JSON. При неизвестном инструменте, таймауте или MCP `isError` обёртка останавливает пакет, печатает причину в stderr и завершается с ненулевым кодом. Уже выполненные операции пакета не откатываются.

Для REPL выбери `--interface repl` перед подкомандой. Используй `list` и `schema serena_repl`, поскольку набор инструментов зависит от конфигурации. Все вызовы внутри пакета используют один процесс и один ID сессии из инструкций Serena. При новом запуске начинается новая сессия. Возвращай результат последним выражением. В Serena 2.1.0 вывод через `print()` попадает в канал протокола.

```bash
bridge --interface repl batch - <<'JSON'
[
  {"name":"serena_repl","arguments":{"code":"bridge_example = 41"}},
  {"name":"serena_repl","arguments":{"code":"bridge_example + 1"}}
]
JSON
```

Сохраняй проектные исключения и правила Git. Bridge дополнительно исключает `.local/`, `.pilot/`, файлы `.env*`, каталоги `secrets/` и распространённые имена и расширения ключей из поиска Serena. Игнорирование файлов не ограничивает права процесса. Используй только доверенные вызовы и REPL-код. Не передавай секреты как аргументы и не читай их через REPL. Запуск использует stdio с выключенной панелью. Переключение проекта и открытие панели через bridge зарезервированы.

## OpenSpec

Вызывай `openspec --version`, `openspec doctor` и `openspec list` из корня checkout. Используй существующие `spec-driven` и шесть skills Codex. Команда `openspec init` при переносе не нужна.

Для проверки установки, навигации по Go/JavaScript и работы REPL запусти `bash scripts/agent-tools/check.sh`. Нужен `jq`. Bridge добавляет в PATH оба языковых сервера и Node/npm из окружения, не передавая ему произвольные переменные приложения.

## Проверки приложения

В самом приложении нет сторонних Go- или npm-библиотек. Для обычной разработки достаточно Go 1.24+ и Node.js 22+; облачная установка фиксирует Go 1.26.0. Python 3 нужен сборщикам релизов.

```bash
go test -race ./...
go vet ./...
npm test
npm run check
sh -n start.sh start.command
```

Запуск для ручной проверки:

```bash
DATA_DIR=$(mktemp -d) go run ./cmd/until-morning -open-browser=false
```

Реальные сохранения и `.local/` в облако не переносятся. Генератор Go-бинарников поддерживает кросс-сборку в Linux, но универсальный macOS PKG и Swift/AppKit требуют macOS с Xcode command-line tools. Их проверяет отдельная задача GitHub Actions.
