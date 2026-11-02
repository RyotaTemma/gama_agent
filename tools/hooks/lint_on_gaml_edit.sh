#!/bin/bash
# PostToolUse hook: .gamlファイルがEdit/Writeされたら自動でgama_lint.pyを実行する。
# FAIL時はexit 2でエラー内容をエージェントに突き返す(修正を強制する構造的ゲート)。
# 対象外ファイルは即exit 0(コスト無し)。
# 入力: stdinにhookのJSON({tool_input:{file_path:...}, ...})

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
FILE=$(printf '%s' "$INPUT" | json_get '.tool_input.file_path // .tool_response.filePath // empty' tool_input.file_path tool_response.filePath)

case "$FILE" in
	*.gaml|*.experiment) ;;
	*) exit 0 ;;
esac

REPO="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"

RESULT=$(cd "$REPO" && "$PY" tools/gama_lint.py "$FILE" 2>&1)
STATUS=$?

if [ "$STATUS" -eq 0 ]; then
	# PASSは静かに通す(transcriptを汚さない)
	exit 0
else
	# FAIL/環境エラー: 内容をエージェントにフィードバック(exit 2 = block+feed)
	echo "gama_lint FAILED for $FILE:" >&2
	echo "$RESULT" >&2
	echo "(修正して保存すれば本hookが再実行されます。FAILのまま完成報告は禁止: AGENTS.md)" >&2
	exit 2
fi
