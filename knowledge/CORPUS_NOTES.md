# 公式モデルコーパスの実態ノート

対象: `knowledge/source/` に配置した GAMA 2025.6.4 公式モデル群
集計日: 2026-07-06 / 集計方法: Index(v0.2)と生コードのスクリプト集計
用途: 生成・検索時に「公式ではどれくらい使われているか」の当たりを付ける。
数値は再Index時に古くなりうる(status: この文書自体は集計事実なのでverified扱いだが、
コーパス入れ替え時は再集計すること)。

## 規模

| ツリー | .gaml | 備考 |
|---|---|---|
| Library models | 301 | Toy Models, Tutorials, Case Studies, Modeling ほか |
| Plugin models | 111 | BDI, Diffusion, Driving, Physics, Network, ODE ほか |
| Test models | 7 (+.experiment 33) | issue回帰テスト・機能テスト |
| **合計** | **419 (+33)** | Index上452モデル、parse_errors 0 |

## よく使われるもの (モデル数ベース)

- **species skills**: moving(110種) ≫ fipa(22) ≈ network(21) > dynamic_body(10) > moving3D(6) > SQLSKILL(5) > driving(4)
- **experiment type**: gui(387) ≫ test(25) > batch(13)
- **頻出構文**: create(322) / reflex(276) / ask(214) / aspect(239) / grid(92モデル)
- **頻出イディオム(ファイル数)**: init{}(332), parameter(159), rnd()(142), one_of(95), die(90), update: facet(82), chart(71), flip()(59), monitor(27)
- **species継承(parent:)**: 717種中70種と少数派。継承よりフラットな設計が公式の主流

## 領域別の代表的な置き場

| knowledge/source/内の場所 | 内容 |
|---|---|
| Library models/Toy Models/ | 教科書的な小型モデル(Predator Prey, Life, Vote, Economy等) |
| Library models/Tutorials/ | 段階的チュートリアル |
| Library models/Model Exploration/ | batch探索・キャリブレーション |
| Plugin models/BDI Architecture/models/ | simple_bdi(belief/desire/intention) |
| Plugin models/Diffusion Statement/ | grid+diffuse |
| Plugin models/Ordinary Differential Equations/, Test models/ODE Tests/ | equation/solve |
| Plugin models/Driving Skill/, Pedestrian Skill/ | 交通・歩行者 |
| Test models/ | assert入り回帰テスト(極小構成。speciesが無いモデルも多い) |

## 検索のコツ

- まず `--field keywords` で構文語(diffuse, belief, equation...)を引く
- モデル名は `--field model_name`(Issue系はテスト。教材はToy Models/Tutorialsに)
- ヒットしたファイルは直接読む。Test models由来は極小なので骨格理解に、
  Toy Models由来は設計の手本に向く
