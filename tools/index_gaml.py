#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""GAML (GAMA Platform 2025.6.4 modeling language) の軽量Indexer。

用法:
    python tools/index_gaml.py [--source knowledge/source] [--out knowledge/index/models_index.json]

`--source` 以下を再帰的に探索し、見つかった全ての `*.gaml` / `*.experiment`
ファイル (どちらも中身はGAML) を
**正規表現ベースの軽量解析**で読み取り、`knowledge/index/models_index.json`
(docs/architecture.md 第5節で定義された契約) に準拠したJSONを出力する。

パーサの限界 (v0.1, 正規表現ベースであることに起因する既知の限界):
    1. ネストした species や深いブロック構造では、reflex/action/aspect の
       所属speciesをブレース深度のみから推定しているため、誤って親/子や
       別speciesに帰属させることがある。
    2. 複数行にまたがる宣言 (改行を挟んだ import 文、複数行にわたる
       species/experiment のシグネチャなど) を見落とすことがある。
    3. 文字列リテラルやコメント除去し損ねた箇所に含まれる語を、
       キーワードや宣言として誤検出する可能性がある。
    4. GAML全構文を網羅する文法パーサではなく、頻出パターンのみを
       正規表現で拾う簡易解析である。

将来の課題:
    正式な文法定義 (ANTLR/Xtext等で書かれたGAML文法) に基づく本格的な
    パーサへの置換。それまでは、本Indexerの出力はあくまで「検索の手がかり」
    であり、GAMLコードの意味的に正しい解析結果ではないことに留意すること。
"""

from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional

GAMA_VERSION = "2025.6.4"
INDEXER_VERSION = "0.2"  # 0.2: .experiment対応 + キーワードを実コーパス頻度で拡張

# GAML頻出キーワードの既知リスト (ファイル全体から出現有無を収集する)
KNOWN_KEYWORDS = [
    "diffuse",
    "ask",
    "create",
    "do",
    "when",
    "matrix",
    "graph",
    "topology",
    "network",
    "fsm",
    "moving",
    "csv_file",
    "shape_file",
    "reflex",
    "action",
    "aspect",
    "species",
    "grid",
    "experiment",
    "global",
    "state",
    "transition",
    "loop",
    "if",
    "else",
    "let",
    "return",
    "write",
    "save",
    "file",
    "image",
    "field",
    "point",
    "geometry",
    # --- 公式コーパス452モデルの実出現頻度に基づき追加 (v0.2) ---
    "parameter",      # 159ファイル: experimentのGUIパラメータ
    "chart",          # 71: 出力チャート
    "monitor",        # 27: 出力モニタ
    "die",            # 90: エージェント消滅
    "one_of",         # 95: ランダム選択
    "rnd",            # 142: 乱数
    "flip",           # 59: 確率分岐
    "shuffle",        # 31
    "at_distance",    # 31: 空間クエリ
    "closest_to",     # 空間クエリ
    "neighbors_at",
    "update",         # 82: 変数の自動更新facet
    "permanent",      # batch中の永続出力
    "user_command",   # 20: ユーザー操作
    "equation",       # 20: ODE
    "solve",          # 20: ODE
    "image_file",     # 43
    "grid_file",
    "osm_file",
    "pause",          # 51
    "capture",        # マイクロ種
    "release",
    # batch探索メソッド
    "exhaustive",
    "genetic",
    "hill_climbing",
    "pso",
    "tabu",
    # BDIアーキテクチャ (simple_bdi)
    "plan",
    "perceive",
    "belief",
    "desire",
    "intention",
    "emotion",
    "norm",
]

# --- 正規表現パターン ------------------------------------------------------

RE_MODEL = re.compile(r"\bmodel\s+([A-Za-z_][A-Za-z0-9_]*)")
RE_IMPORT = re.compile(r'\bimport\s+"([^"]+)"')
RE_SPECIES = re.compile(
    r"\bspecies\s+([A-Za-z_][A-Za-z0-9_]*)"
    r"(?P<attrs>(?:\s+[a-zA-Z_]+\s*:\s*[^\{;]*)*)"
    r"\s*\{"
)
# 定義: `grid <name> ... {` の形のみを対象とする(表示指定文
# `grid nest_grid;` のようなブレースを伴わない参照は除外する)。
RE_GRID = re.compile(
    r"\bgrid\s+([A-Za-z_][A-Za-z0-9_]*)(?:\s+[a-zA-Z_]+\s*:\s*[^\{;]*)*\s*\{"
)
RE_EXPERIMENT = re.compile(
    r"\bexperiment\s+([A-Za-z_][A-Za-z0-9_]*)"
    r"(?:\s+type\s*:\s*([A-Za-z_][A-Za-z0-9_]*))?"
)
RE_REFLEX = re.compile(r"\breflex\s+([A-Za-z_][A-Za-z0-9_]*)")
RE_ACTION = re.compile(r"\baction\s+([A-Za-z_][A-Za-z0-9_]*)")
RE_ASPECT = re.compile(r"\baspect\s+([A-Za-z_][A-Za-z0-9_]*)")
RE_PARENT_ATTR = re.compile(r"\bparent\s*:\s*([A-Za-z_][A-Za-z0-9_]*)")
RE_SKILLS_ATTR = re.compile(r"\bskills\s*:\s*\[([^\]]*)\]")
RE_GLOBAL_BLOCK = re.compile(r"\bglobal\s*\{")
RE_GLOBAL_VAR = re.compile(
    r"^\s*[A-Za-z_][A-Za-z0-9_<>]*\s+([A-Za-z_][A-Za-z0-9_]*)\s*<-",
    re.MULTILINE,
)

COMMENT_LINE = re.compile(r"//.*")
COMMENT_BLOCK = re.compile(r"/\*.*?\*/", re.DOTALL)


def strip_comments(text: str) -> str:
    """`//` 行コメントと `/* ... */` ブロックコメントを除去する。

    (限界3): 文字列リテラル内に `//` や `/*` が含まれる場合、それも
    コメントとして誤除去される可能性がある。単純な軽量実装のため
    文字列リテラルの認識は行っていない。
    """
    text = COMMENT_BLOCK.sub("", text)
    text = COMMENT_LINE.sub("", text)
    return text


def find_matching_brace(text: str, open_pos: int) -> int:
    """`open_pos` にある `{` に対応する `}` のインデックスを返す。

    見つからない場合は len(text) を返す(壊れたファイルでも解析を続行するため)。
    """
    depth = 0
    i = open_pos
    n = len(text)
    while i < n:
        c = text[i]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return n


def extract_model_name(text: str) -> Optional[str]:
    m = RE_MODEL.search(text)
    return m.group(1) if m else None


def extract_imports(text: str) -> List[str]:
    return [m.group(1) for m in RE_IMPORT.finditer(text)]


def extract_grids(text: str) -> List[str]:
    return [m.group(1) for m in RE_GRID.finditer(text)]


def extract_experiments(text: str) -> List[Dict[str, str]]:
    experiments = []
    for m in RE_EXPERIMENT.finditer(text):
        name = m.group(1)
        exp_type = m.group(2) if m.group(2) else "gui"
        experiments.append({"name": name, "type": exp_type})
    return experiments


def extract_global_vars(text: str) -> List[str]:
    """global ブロック内の `<type> <name> <- ...;` 形式の変数宣言を抽出する。

    (限界1/2): ブレース深度でブロック範囲を特定するため、global ブロック内に
    ネストしたブロック (init { ... } など) がある場合、その内部の局所変数も
    誤って global_vars として拾う可能性がある。
    """
    global_vars: List[str] = []
    for gm in RE_GLOBAL_BLOCK.finditer(text):
        open_pos = gm.end() - 1  # position of the "{"
        close_pos = find_matching_brace(text, open_pos)
        block = text[open_pos + 1 : close_pos]
        for vm in RE_GLOBAL_VAR.finditer(block):
            name = vm.group(1)
            if name not in global_vars:
                global_vars.append(name)
    return global_vars


def extract_keywords(text: str) -> List[str]:
    found = []
    for kw in KNOWN_KEYWORDS:
        if re.search(r"\b" + re.escape(kw) + r"\b", text):
            found.append(kw)
    return found


def extract_species(text: str) -> List[Dict[str, Any]]:
    """species ブロックを抽出し、それぞれの reflex/action/aspect を
    ブレース深度カウントで所属推定する。

    (限界1): species がネストしている場合 (species内にsubspeciesを
    定義するケースなど)、深度カウントのみでは正しい所属を区別できず、
    内側のspeciesのreflex等が外側のspeciesにも重複して数えられる、
    あるいは逆に取りこぼされることがある。
    """
    species_list: List[Dict[str, Any]] = []
    for m in RE_SPECIES.finditer(text):
        name = m.group(1)
        attrs_text = m.group("attrs") or ""

        parent_m = RE_PARENT_ATTR.search(attrs_text)
        parent = parent_m.group(1) if parent_m else None

        skills_m = RE_SKILLS_ATTR.search(attrs_text)
        skills: List[str] = []
        if skills_m:
            skills = [s.strip() for s in skills_m.group(1).split(",") if s.strip()]

        open_pos = m.end() - 1  # position of "{"
        close_pos = find_matching_brace(text, open_pos)
        block = text[open_pos + 1 : close_pos]

        reflexes = [rm.group(1) for rm in RE_REFLEX.finditer(block)]
        actions = [am.group(1) for am in RE_ACTION.finditer(block)]
        aspects = [asm.group(1) for asm in RE_ASPECT.finditer(block)]

        species_list.append(
            {
                "name": name,
                "parent": parent,
                "skills": skills,
                "reflexes": reflexes,
                "actions": actions,
                "aspects": aspects,
            }
        )
    return species_list


def index_file(path: Path, display_path: str) -> Dict[str, Any]:
    """1つの .gaml ファイルを解析し、Index契約に沿ったエントリを返す。

    `display_path` は Index JSON の "file" フィールドに書き出すパス文字列
    (architecture.md の契約例に合わせ、可能な場合はカレントディレクトリからの
    相対パスのスラッシュ区切り文字列にする)。

    解析中に例外が発生しても失敗させず、`parse_errors` にメッセージを
    記録した上で可能な範囲の情報だけを返す。
    """
    parse_errors: List[str] = []

    entry: Dict[str, Any] = {
        "file": display_path,
        "model_name": None,
        "imports": [],
        "species": [],
        "grids": [],
        "experiments": [],
        "global_vars": [],
        "keywords": [],
        "loc": 0,
    }

    try:
        raw_text = path.read_text(encoding="utf-8", errors="replace")
    except Exception as exc:  # noqa: BLE001 - ファイル単位で継続するため広く捕捉
        parse_errors.append(f"failed to read file: {exc}")
        entry["parse_errors"] = parse_errors
        return entry

    try:
        entry["loc"] = len(raw_text.splitlines())
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to count lines: {exc}")

    try:
        text = strip_comments(raw_text)
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to strip comments: {exc}")
        text = raw_text

    try:
        entry["model_name"] = extract_model_name(text)
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to extract model_name: {exc}")

    try:
        entry["imports"] = extract_imports(text)
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to extract imports: {exc}")

    try:
        entry["species"] = extract_species(text)
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to extract species: {exc}")

    try:
        entry["grids"] = extract_grids(text)
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to extract grids: {exc}")

    try:
        entry["experiments"] = extract_experiments(text)
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to extract experiments: {exc}")

    try:
        entry["global_vars"] = extract_global_vars(text)
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to extract global_vars: {exc}")

    try:
        entry["keywords"] = extract_keywords(text)
    except Exception as exc:  # noqa: BLE001
        parse_errors.append(f"failed to extract keywords: {exc}")

    if parse_errors:
        entry["parse_errors"] = parse_errors

    return entry


def build_index(source_dir: Path) -> Dict[str, Any]:
    models: List[Dict[str, Any]] = []

    if source_dir.exists():
        # GAMAでは実験・テスト定義が .experiment ファイルに切り出されることがあり、
        # その中身も GAML である。両方をインデックス対象にする。
        gaml_files = sorted(
            p for p in source_dir.rglob("*")
            if p.suffix in (".gaml", ".experiment") and p.is_file()
        )
        cwd = Path.cwd()
        for gaml_path in gaml_files:
            try:
                # 可能であればカレントディレクトリからの相対パスで記録する
                # (architecture.md の契約例 "knowledge/source/..." に合わせるため)
                display_path = gaml_path.resolve().relative_to(cwd.resolve()).as_posix()
            except ValueError:
                display_path = gaml_path.as_posix()
            try:
                entry = index_file(gaml_path, display_path)
            except Exception as exc:  # noqa: BLE001 - ファイル単位で必ず継続する
                entry = {
                    "file": display_path,
                    "model_name": None,
                    "imports": [],
                    "species": [],
                    "grids": [],
                    "experiments": [],
                    "global_vars": [],
                    "keywords": [],
                    "loc": 0,
                    "parse_errors": [f"unexpected error: {exc}"],
                }
            models.append(entry)

    index = {
        "generated_at": datetime.datetime.now().isoformat(),
        "gama_version": GAMA_VERSION,
        "indexer_version": INDEXER_VERSION,
        "models": models,
    }
    return index


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="GAML(GAMA Platform 2025.6.4)モデル群を再帰探索し、軽量Indexを生成する。"
    )
    parser.add_argument(
        "--source",
        default="knowledge/source",
        help="GAMLファイルを再帰探索するルートディレクトリ (デフォルト: knowledge/source)",
    )
    parser.add_argument(
        "--out",
        default="knowledge/index/models_index.json",
        help="Index JSONの出力先パス (デフォルト: knowledge/index/models_index.json)",
    )
    return parser.parse_args(argv)


def main(argv: Optional[List[str]] = None) -> int:
    if os.name == "nt":
        # Git Bash等のUTF-8端末で日本語が化けないように
        for stream in (sys.stdout, sys.stderr):
            stream.reconfigure(encoding="utf-8")
    args = parse_args(argv)

    source_dir = Path(args.source)
    out_path = Path(args.out)

    index = build_index(source_dir)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", encoding="utf-8") as f:
        json.dump(index, f, ensure_ascii=False, indent=2)
        f.write("\n")

    n_models = len(index["models"])
    n_errors = sum(1 for m in index["models"] if m.get("parse_errors"))
    print(
        f"Indexed {n_models} GAML file(s) from '{source_dir}' -> '{out_path}' "
        f"({n_errors} file(s) had parse_errors)."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
