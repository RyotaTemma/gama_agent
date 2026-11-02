#!/bin/bash
# Stop hook: .gaml/.experimentに未コミット変更があるのにmemory/が未更新のまま
# セッションを終えようとしたら、一度だけ停止をブロックしてMemory記録を促す。
# stop_hook_active=true(既に一度ブロック済み)なら素通し(無限ループ防止)。

set -u

# python3 が使えない環境(WindowsのStoreスタブ等)では python を使う
PY=python3
case "$(command -v python3 2>/dev/null)" in ""|*WindowsApps*) PY=python ;; esac

# jq が無い環境(Windows既定)では python でJSONを読む
json_get() {
	if command -v jq >/dev/null 2>&1; then
		jq -r "$1"
	else
		"$PY" -c 'import json,sys
d=json.load(sys.stdin)
for path in sys.argv[1:]:
    v=d
    for k in path.split("."):
        v=v.get(k) if isinstance(v,dict) else None
    if v not in (None,""):
        print(str(v).lower() if isinstance(v,bool) else v); break' "${@:2}"
	fi
}

INPUT=$(cat)
ACTIVE=$(printf '%s' "$INPUT" | json_get '.stop_hook_active // false' stop_hook_active)
if [ "$ACTIVE" = "true" ]; then
	exit 0
fi

REPO="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
cd "$REPO" || exit 0

STATUS=$(git status --porcelain 2>/dev/null) || exit 0

GAML_CHANGED=$(printf '%s\n' "$STATUS" | grep -cE '\.(gaml|experiment)$')
MEMORY_CHANGED=$(printf '%s\n' "$STATUS" | grep -cE '(^|[[:space:]])memory/')

if [ "$GAML_CHANGED" -gt 0 ] && [ "$MEMORY_CHANGED" -eq 0 ]; then
	echo "GAMLファイルに未コミットの変更がありますが、memory/ が更新されていません。" >&2
	echo "docs/memory-design.md に従い、今回の作業の失敗(FL)/成功(SC)/教訓(LS)を記録し、" >&2
	echo "memory/MEMORY_INDEX.md に1行追記してから終了してください(AGENTS.md「Memory記録」)。" >&2
	echo "記録すべきことが本当に無い場合は、その旨をユーザーに一言伝えてから終了してください。" >&2
	exit 2
fi

exit 0
