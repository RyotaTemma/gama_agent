#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""GAMLモデルIndex (models_index.json) に対する検索CLI。

用法:
    python tools/search_index.py <query> [--index knowledge/index/models_index.json]
                                          [--field all|species|experiments|keywords|model_name]
                                          [--limit 10] [--json]

`<query>` を、選択したフィールド(デフォルトは all)に対して部分一致・
大文字小文字無視で検索し、ヒットしたモデルを「ファイルパス / model名 /
マッチ箇所」の形で人間可読に表示する。`--json` 指定時はJSON形式で出力する。

表記ゆれ対策:
    - 空白区切りの複数語に対応。一致した語の数が多いモデルを優先する
    - 各語は語尾(s/es/e/ing/ed)を落とした語幹で部分一致させる
      (例: "pheromone" → "pheromon" で公式モデルの綴り "pheromon" に一致)
    - field=all のとき、Indexの構造フィールドに加えてソース全文(コメント・
      Description・Tags を含む)も低い点数で検索する(--no-fulltext で無効化)

スコアリング (単純加点、降順表示):
    model_name 一致 > species 一致 > keywords 一致 > その他フィールド > 全文一致
    (imports / experiments / global_vars 等その他フィールドの一致は
    最低点として加点する)

Indexの構造フィールドは knowledge/index/*.json (tools/index_gaml.py の出力)
を使う。全文検索だけは Index の file が指す GAML ソースを直接読む。
Index自体の限界(正規表現ベースの軽量解析であること)は tools/index_gaml.py の
docstringおよび docs/architecture.md を参照。
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from pathlib import Path
from typing import Any, Dict, List, Optional

# フィールドごとの一致スコア (model_name > species > keywords > その他)
SCORE_MODEL_NAME = 100
SCORE_SPECIES = 50
SCORE_KEYWORDS = 20
SCORE_OTHER = 10
SCORE_FULLTEXT = 5

# Suffixes stripped to get a matching stem (longest first)
_SUFFIXES = ("ing", "es", "ed", "s", "e")
_MIN_STEM = 4


def stem(term: str) -> str:
    t = term.lower()
    for suf in _SUFFIXES:
        if t.endswith(suf) and len(t) - len(suf) >= _MIN_STEM:
            return t[: -len(suf)]
    return t


def load_index(index_path: Path) -> Dict[str, Any]:
    with index_path.open("r", encoding="utf-8") as f:
        return json.load(f)


def _contains(haystack: Optional[str], needle: str) -> bool:
    if not haystack:
        return False
    return needle.lower() in haystack.lower()


def match_model(model: Dict[str, Any], query: str, field: str) -> List[Dict[str, str]]:
    """1つのモデルエントリに対して検索を行い、マッチ箇所のリストを返す。

    各マッチは {"field": <フィールド名>, "value": <一致した値>, "score": <加点>} の形。
    """
    matches: List[Dict[str, Any]] = []
    q = query

    check_model_name = field in ("all", "model_name")
    check_species = field in ("all", "species")
    check_experiments = field in ("all", "experiments")
    check_keywords = field in ("all", "keywords")

    if check_model_name and _contains(model.get("model_name"), q):
        matches.append(
            {"field": "model_name", "value": model.get("model_name"), "score": SCORE_MODEL_NAME}
        )

    if check_species:
        for sp in model.get("species", []) or []:
            name = sp.get("name")
            if _contains(name, q):
                matches.append(
                    {"field": "species", "value": name, "score": SCORE_SPECIES}
                )
            parent = sp.get("parent")
            if _contains(parent, q):
                matches.append(
                    {"field": "species.parent", "value": parent, "score": SCORE_SPECIES}
                )
            for skill in sp.get("skills", []) or []:
                if _contains(skill, q):
                    matches.append(
                        {"field": "species.skills", "value": skill, "score": SCORE_SPECIES}
                    )
            for reflex in sp.get("reflexes", []) or []:
                if _contains(reflex, q):
                    matches.append(
                        {"field": "species.reflexes", "value": reflex, "score": SCORE_SPECIES}
                    )
            for action in sp.get("actions", []) or []:
                if _contains(action, q):
                    matches.append(
                        {"field": "species.actions", "value": action, "score": SCORE_SPECIES}
                    )
            for aspect in sp.get("aspects", []) or []:
                if _contains(aspect, q):
                    matches.append(
                        {"field": "species.aspects", "value": aspect, "score": SCORE_SPECIES}
                    )

    if check_keywords:
        for kw in model.get("keywords", []) or []:
            if _contains(kw, q):
                matches.append({"field": "keywords", "value": kw, "score": SCORE_KEYWORDS})

    if field == "all":
        for grid in model.get("grids", []) or []:
            if _contains(grid, q):
                matches.append({"field": "grids", "value": grid, "score": SCORE_OTHER})
        for imp in model.get("imports", []) or []:
            if _contains(imp, q):
                matches.append({"field": "imports", "value": imp, "score": SCORE_OTHER})
        for gv in model.get("global_vars", []) or []:
            if _contains(gv, q):
                matches.append({"field": "global_vars", "value": gv, "score": SCORE_OTHER})

    if check_experiments or field == "all":
        for exp in model.get("experiments", []) or []:
            name = exp.get("name")
            exp_type = exp.get("type")
            if _contains(name, q):
                matches.append({"field": "experiments.name", "value": name, "score": SCORE_OTHER})
            if _contains(exp_type, q):
                matches.append(
                    {"field": "experiments.type", "value": exp_type, "score": SCORE_OTHER}
                )

    if _contains(model.get("file"), q) and field == "all":
        matches.append({"field": "file", "value": model.get("file"), "score": SCORE_OTHER})

    return matches


def match_fulltext(path: Path, needle: str) -> List[Dict[str, Any]]:
    """ソース全文から最初に一致した行を1件返す(無ければ空リスト)。"""
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return []
    for line in text.splitlines():
        if needle in line.lower():
            snippet = " ".join(line.strip().split())[:100]
            return [{"field": "fulltext", "value": snippet, "score": SCORE_FULLTEXT}]
    return []


def search(
    index: Dict[str, Any],
    query: str,
    field: str,
    limit: int,
    source_root: Optional[Path] = None,
) -> List[Dict[str, Any]]:
    terms = [stem(t) for t in query.split()] or [query.lower()]
    results = []
    for model in index.get("models", []):
        matches: List[Dict[str, Any]] = []
        n_terms = 0
        for term in terms:
            term_matches = match_model(model, term, field)
            if not term_matches and source_root is not None and model.get("file"):
                term_matches = match_fulltext(source_root / model["file"], term)
            if term_matches:
                n_terms += 1
                matches.extend(term_matches)
        if not matches:
            continue
        total_score = sum(m["score"] for m in matches)
        results.append(
            {
                "file": model.get("file"),
                "model_name": model.get("model_name"),
                "score": total_score,
                "terms_matched": n_terms,
                "matches": matches,
            }
        )
    results.sort(key=lambda r: (r["terms_matched"], r["score"]), reverse=True)
    return results[:limit]


def print_human(results: List[Dict[str, Any]], query: str) -> None:
    if not results:
        print(f"'{query}' に一致するモデルは見つかりませんでした。")
        return

    print(f"'{query}' の検索結果: {len(results)} 件")
    print("-" * 60)
    for r in results:
        model_name = r["model_name"] if r["model_name"] else "(unknown)"
        terms = f" terms={r['terms_matched']}" if r.get("terms_matched", 1) > 1 else ""
        print(f"[score={r['score']}{terms}] {r['file']}  /  model: {model_name}")
        for m in r["matches"]:
            print(f"    - {m['field']}: {m['value']}")
    print("-" * 60)


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="GAMLモデルIndex (models_index.json) を検索するCLI。"
    )
    parser.add_argument(
        "query", help="検索クエリ (空白区切りで複数語可。語幹の部分一致・大文字小文字無視)"
    )
    parser.add_argument(
        "--index",
        default="knowledge/index/models_index.json",
        help="検索対象のIndex JSONパス (デフォルト: knowledge/index/models_index.json)",
    )
    parser.add_argument(
        "--field",
        choices=["all", "species", "experiments", "keywords", "model_name"],
        default="all",
        help="検索対象フィールド (デフォルト: all)",
    )
    parser.add_argument("--limit", type=int, default=10, help="表示件数上限 (デフォルト: 10)")
    parser.add_argument("--json", action="store_true", help="JSON形式で出力する")
    parser.add_argument(
        "--no-fulltext",
        action="store_true",
        help="ソース全文検索を行わず、Indexの構造フィールドだけを検索する",
    )
    return parser.parse_args(argv)


def main(argv: Optional[List[str]] = None) -> int:
    if os.name == "nt":
        # Git Bash等のUTF-8端末で日本語が化けないように
        for stream in (sys.stdout, sys.stderr):
            stream.reconfigure(encoding="utf-8")
    args = parse_args(argv)

    index_path = Path(args.index)
    if not index_path.exists():
        print(f"エラー: Indexファイルが見つかりません: {index_path}", file=sys.stderr)
        return 1

    try:
        index = load_index(index_path)
    except json.JSONDecodeError as exc:
        print(f"エラー: Indexファイルの読み込みに失敗しました ({index_path}): {exc}", file=sys.stderr)
        return 1

    # Index の file はリポジトリルート相対 (knowledge/index/<file>.json の2階層上)
    source_root = None
    if args.field == "all" and not args.no_fulltext:
        source_root = index_path.resolve().parents[2]
    results = search(index, args.query, args.field, args.limit, source_root)

    if args.json:
        print(json.dumps(results, ensure_ascii=False, indent=2))
    else:
        print_human(results, args.query)

    return 0


if __name__ == "__main__":
    sys.exit(main())
