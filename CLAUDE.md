@AGENTS.md

## Claude Code 固有

- `.claude/settings.json` の hooks が、`.gaml` を Edit/Write すると lint を自動実行し、
  Memory 未記録のままの終了を一度止める(他のエージェントでは自分で実行すること)
- モデル委任の対応: 軽量な検索・確認 → Haiku/Explore サブエージェント、定型編集・Memory追記 → Sonnet
