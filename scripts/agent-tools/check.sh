#!/usr/bin/env bash
set -euo pipefail

src=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd "$src/../.."
source "$src/cloud-env.sh"
bridge() {
    "$SERENA_CLOUD_ROOT/venv/bin/python" "$src/serena-bridge.py" --project "$PWD" "$@"
}

bridge instructions | jq -e '(.instructions | length > 0) and (.activation.content | length > 0)' >/dev/null
bridge list | jq -e 'any(.[]; .name == "find_symbol" and (.description | length > 0))' >/dev/null
bridge schema find_symbol | jq -e '.inputSchema.properties.name_path_pattern' >/dev/null
bridge batch - <<'JSON' | jq -e '
    (.[0].result.content[0].text | contains("browserURL") and contains("internal/server/launch.go")) and
    (.[1].result.content[0].text | contains("launch.go") and contains("browserURL")) and
    (.[2].result.content[0].text | contains("poolOf") and contains("web/static/engine.js")) and
    (.[3].result.content[0].text | contains("poolOf") and contains("web/static/app.js"))
' >/dev/null
[
  {"name":"find_symbol","arguments":{"name_path_pattern":"browserURL","relative_path":"internal/server/launch.go"}},
  {"name":"find_referencing_symbols","arguments":{"name_path":"browserURL","relative_path":"internal/server/launch.go"}},
  {"name":"find_symbol","arguments":{"name_path_pattern":"poolOf","relative_path":"web/static/engine.js"}},
  {"name":"find_referencing_symbols","arguments":{"name_path":"poolOf","relative_path":"web/static/engine.js"}}
]
JSON
bridge --interface repl batch - <<'JSON' | jq -e '.[1].result.content[0].text | contains("42")' >/dev/null
[
  {"name":"serena_repl","arguments":{"code":"bridge_check_value = 41"}},
  {"name":"serena_repl","arguments":{"code":"bridge_check_value + 1"}}
]
JSON
printf '%s\n' 'Serena: instructions, list/schema, Go/JavaScript symbols and references, REPL session passed.'

expect_failure() {
    local expected=$1 message
    shift
    if message=$(bridge "$@" 2>&1); then
        printf 'Expected bridge failure (%s)\n' "$expected" >&2
        return 1
    fi
    if [[ "$message" != *"$expected"* ]]; then
        printf 'Unexpected bridge failure (%s expected)\n' "$expected" >&2
        return 1
    fi
}
expect_failure "is unavailable" call __unknown_bridge_check_tool
expect_failure "MCP isError" call find_symbol '{}'
expect_failure "exceeded" --timeout 0.001 list
printf '%s\n' 'Serena: unknown tool, isError and timeout passed.'

[[ $(openspec --version) == 1.17.0 ]]
openspec doctor
openspec list
