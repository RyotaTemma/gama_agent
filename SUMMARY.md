# SUMMARY — 構築と洗練の記録

## 🌅 朝の確認用: 自動化整備の結果 (2026-07-06 未明)

「規律の常時ロード・検証の強制・恒常的な学習」の3点を仕込みました。

### ✅ できたこと

1. **CLAUDE.md 新設** — このフォルダでClaude Codeを開くと、検証ゲート・Memory記録義務・
   作業前のIndex/カード参照・モデル委任の規律が毎セッション自動で読み込まれる
2. **hooks 2本** (.claude/settings.json + tools/hooks/)
   - `.gaml`/`.experiment` をEdit/Writeすると**自動でlintが走り、FAILならエラーが
     エージェントに突き返される**(エージェントの意思と無関係に強制)
   - GAMLに未コミット変更があるのにmemory/未更新でセッションを終えようとすると、
     一度だけ停止をブロックして記録を促す
   - どちらも実ペイロードでのパイプテスト7ケース+JSONスキーマ検証済み
3. **週次の自動学習** — 毎週月曜9時に scheduled task `gama-agent-weekly-learning` が起動し、
   Memoryレビュー→カード昇格起票→INDEX整合→必要なら再Index→週次レポート追記→コミット
   を無人実行する(初回は本日9:08)

### ⚠️ できていないこと・注意点(正直に)

1. **hooksはこのままでは発火しない場面がある**: hooksが有効なのは「gama_agent/ を
   プロジェクトルートとして開いたセッション」のみ。親フォルダ(skills_factory)で開いた
   セッションには効かない。**今後のGAMA作業は gama_agent/ を直接開くこと**
   (整備作業自体を親フォルダのセッションで行ったため、実発火の確認は未実施。
   スクリプト単体のパイプテストは全ケース合格)
2. **Stop hookの抜け道**: エージェントがmemory未記録のまま「コミットまで」済ませると
   チェックをすり抜ける(未コミット差分しか見ていないため)。v0.2課題
3. **週次タスクの初回はRun now推奨**: 実行中のツール承認は初回に人が許可する必要が
   ありうる。サイドバーの Scheduled から一度 Run now して承認を済ませると以後は無人で回る。
   またアプリを閉じていた場合は次回起動時に実行される
4. **lint hookの初回レイテンシ**: GAMAサーバーが落ちていると最初の.gaml編集時に
   自動起動の約7〜20秒がかかる(以後0.2秒)


**GAMA Agent基盤は「生成→L1/L2自動検証→挙動確認」までフォルダ内で完結する状態です。**
対象: GAMA Platform 2025.6.4

- 2026-07-06 深夜: v0.1構築(設計・プロンプト・ツール・初期カード)
- 2026-07-06 午前: 公式モデル452ファイル取り込み・全9カードverified化
- 2026-07-06 午前: 検証パイプライン確立。初のL2検証済みモデル(ドロケイ)完成

## 検証パイプライン

```bash
python3 tools/gama_lint.py <model.gaml>             # L1: 行番号付きlint(常駐時0.2秒)
bash tools/run_gaml.sh <model.gaml> headless_check  # L2: 実行+アサーション機械判定+再現性
```

- **lintは本物**: GAMAサーバー常駐(WebSocket)経由で、行番号・メッセージ・エラーコード付き。
  初回のみ約20秒(自動起動)、以降0.2秒。`--stop`で停止
- **L2は機械判定**: モデルのabortブロックにL2-ASSERTを書けば、FAILを自動検出。
  シード固定(seed 42 + keep_seed)で2回実行が完全一致する再現性も確保
- ガイド: docs/headless-guide.md(どのLLMエージェントでもこれを読めば検証できる)
- 規律: L1未実施のコードを「できた」と報告するのは禁止(system-prompt絶対規律6)
- 実績: catch予約語(L1)、警察が遅く逮捕0件(L2観測)、update:変数の鮮度バグによる
  脱獄二重カウント(L2アサーション)の3バグを検出・修正

## ✅ 現在の状態

### 知識基盤(ここが今回の主成果)

| 項目 | 状態 |
|---|---|
| 公式モデルコーパス | **452ファイル**(Library 301 / Plugin 111 / Test 7+33)配置・Index済み |
| Indexer | v0.2(.gaml/.experiment両対応、キーワードは実頻度で選定)、parse_errors 0 |
| 知識カード | **KC-001〜009の9枚、全てverified**(公式コード逐語抜粋) |
| コーパスノート | knowledge/CORPUS_NOTES.md(頻出構文・領域別の置き場) |
| Memory | SC×1, FL×2, LS×3 — ループ稼働中 |

カードの内訳: 基本骨格(001) / reflex・action(002) / experiment・parameter・display(003) /
moving skill(004) / grid+diffuse(005) / chart・monitor(006) / batch探索(007) / ODE(008) / BDI(009)

### 洗練の中身(実コーパスで何が変わったか)

1. **裏取り調査で捏造を検出**: 初版KC-003の「`experiment type: memorize`」は
   コーパス419ファイルに1件も存在せず削除(LS-20260706-03)。
   hypothesisから始めて突き合わせで昇格させる設計が機能した実証
2. **未検証事項の解消**: 「ネストspecies」の挙動はPredators, Preys and Shelters.gamlの
   実例(capture/release)で確認。KC-001の未検証フラグを解消
3. **知らなかったニュアンスの獲得**: action宣言の3等価形式、`do`による返り値破棄呼び出し、
   min:/max:とamong:の排他使用、display分離の公式慣例、など公式コードからのみ得られる知見
4. **統計に基づく判断材料**: moving skillが110種で圧倒的主流、experiment typeは
   gui 401/batch 22/test 30のみ、species継承は少数派(717種中70)等 → CORPUS_NOTES.md

## ⚠️ 未検証のまま残っている点(カード内に明記済み)

- 複数reflexの実行順序(定義順か)/ 同名reflex重複時の挙動
- display描画順・refresh省略時の挙動
- `<name>_model` 内部種の生成(コンパイラ内部仕様)
- 各カードのGAMLコードは公式抜粋ゆえverifiedだが、**GAMA 2025.6.4での実行(L2)は未実施**

## 👉 次にやること(優先順)

1. **初の実戦投入**: GAML生成タスクを1本実行し、GAMA EditorでL2検証まで通す
   → 実行検証を経た初のカード昇格・SC記録を作る
2. 上記「未検証のまま残っている点」をGAMA上で確かめ、カードを更新
3. 運用リズムに乗る: docs/self-improvement-loop.md(日次5分/週次30分/月次1時間)

## 使い始め方

Claude Codeで `gama_agent/` を開き、「◯◯のGAMLモデルを書いて」と頼むだけ。
`gaml` スキルが発動し、Index検索→カード参照→根拠ID付き生成、の流れで動きます。
