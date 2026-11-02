#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""extract_bundled_models.py — GAMA本体に同梱の公式モデルを knowledge/source/ に展開する。

GAMA 2025.6.4 のインストールでは、Library models は plugins/gama.library_*.jar の
models/ 以下、各プラグインのモデル/テストは plugins/<plugin>_*.jar(または展開済み
フォルダ)の models/・tests/ 以下に入っている。これを README の配置に合わせて展開する:

    knowledge/source/library_models/gama.library/models/...
    knowledge/source/plugin_models/<plugin>/{models,tests}/...

用法:
    python3 tools/extract_bundled_models.py          # GAMA_APP 既定位置から展開
    python3 tools/extract_bundled_models.py --clean  # 既存の展開結果を消してから展開

既定の GAMA_APP: Windows=%LOCALAPPDATA%\\Programs\\Gama, macOS=/Applications/Gama 2.app
依存: Python 3.9+ 標準ライブラリのみ。
"""

from __future__ import annotations

import os
import shutil
import sys
import zipfile
from pathlib import Path

IS_WINDOWS = os.name == "nt"
GAMA_APP = Path(os.environ.get(
    "GAMA_APP",
    os.path.join(os.environ.get("LOCALAPPDATA", ""), "Programs", "Gama") if IS_WINDOWS
    else "/Applications/Gama 2.app",
))
REPO = Path(__file__).resolve().parent.parent
DEST = REPO / "knowledge" / "source"
MODEL_DIRS = ("models/", "tests/")
MODEL_EXT = (".gaml", ".experiment")


def plugins_dir() -> Path:
    for p in (GAMA_APP / "plugins", GAMA_APP / "Contents" / "Eclipse" / "plugins"):
        if p.is_dir():
            return p
    print(f"ERROR: plugins folder not found under: {GAMA_APP}", file=sys.stderr)
    print("       set GAMA_APP env var to your GAMA install path.", file=sys.stderr)
    sys.exit(2)


def long_path(p: Path) -> str:
    """Windowsの260文字制限を回避する(\\\\?\\ 接頭辞)"""
    s = str(p.resolve())
    return "\\\\?\\" + s if IS_WINDOWS and not s.startswith("\\\\?\\") else s


def target_for(plugin_name: str) -> Path:
    base = plugin_name.rsplit("_", 1)[0]  # gama.library_2025.6.4 -> gama.library
    group = "library_models" if base == "gama.library" else "plugin_models"
    return DEST / group / base


def extract_jar(jar: Path) -> int:
    n = 0
    with zipfile.ZipFile(jar) as z:
        names = [m for m in z.namelist() if m.startswith(MODEL_DIRS) and not m.endswith("/")]
        if not any(m.endswith(MODEL_EXT) for m in names):
            return 0
        base = target_for(jar.stem)
        for m in names:
            out = (base / m).resolve()
            if DEST.resolve() not in out.parents:  # zip slip guard
                continue
            os.makedirs(long_path(out.parent), exist_ok=True)
            with z.open(m) as src, open(long_path(out), "wb") as dst:
                shutil.copyfileobj(src, dst)
            n += m.endswith(MODEL_EXT)
    return n


def copy_dir(plugin: Path) -> int:
    n = 0
    for sub in ("models", "tests"):
        src = plugin / sub
        if not src.is_dir():
            continue
        dst = target_for(plugin.name) / sub
        shutil.copytree(long_path(src), long_path(dst), dirs_exist_ok=True)
        n += sum(1 for f in src.rglob("*") if f.suffix in MODEL_EXT)
    return n


def main() -> None:
    if IS_WINDOWS:
        for stream in (sys.stdout, sys.stderr):
            stream.reconfigure(encoding="utf-8")
    plugins = plugins_dir()
    if "--clean" in sys.argv:
        for group in ("library_models", "plugin_models"):
            if (DEST / group).exists():
                shutil.rmtree(long_path(DEST / group))
    total = 0
    for entry in sorted(plugins.iterdir()):
        n = extract_jar(entry) if entry.suffix == ".jar" else copy_dir(entry) if entry.is_dir() else 0
        if n:
            print(f"{n:5d}  {entry.name}")
            total += n
    print(f"展開完了: .gaml/.experiment {total}件 → {DEST}")
    print("次: python3 tools/index_gaml.py")


if __name__ == "__main__":
    main()
