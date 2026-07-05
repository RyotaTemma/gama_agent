#!/bin/bash
# PostToolUse hook: .gamlファイルがEdit/Writeされたら自動でgama_lint.pyを実行する。
# FAIL時はexit 2でエラー内容をエージェントに突き返す(修正を強制する構造的ゲート)。
# 対象外ファイルは即exit 0(コスト無し)。
# 入力: stdinにhookのJSON({tool_input:{file_path:...}, ...})

set -u

INPUT=$(cat)
FILE=$(printf '%s' "$INPUT" | jq -r '.tool_input.file_path // .tool_response.filePath // empty')

case "$FILE" in
	*.gaml|*.experiment) ;;
	*) exit 0 ;;
esac

REPO="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"

RESULT=$(cd "$REPO" && python3 tools/gama_lint.py "$FILE" 2>&1)
STATUS=$?

if [ "$STATUS" -eq 0 ]; then
	# PASSは静かに通す(transcriptを汚さない)
	exit 0
else
	# FAIL/環境エラー: 内容をエージェントにフィードバック(exit 2 = block+feed)
	echo "gama_lint FAILED for $FILE:" >&2
	echo "$RESULT" >&2
	echo "(修正して保存すれば本hookが再実行されます。FAILのまま完成報告は禁止: CLAUDE.md)" >&2
	exit 2
fi
