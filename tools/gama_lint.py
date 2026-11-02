#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""gama_lint.py — GAMLの高速コンパイル検証(行番号付きエラー表示)。

GAMAサーバー(gama-headless.sh -socket)を常駐させ、WebSocket経由でモデルを
コンパイル検証する。コールドブート(約20秒)は初回のみで、2回目以降は約1〜2秒。

用法:
    python3 tools/gama_lint.py <model.gaml> [...]      # lint実行(サーバー自動起動、複数可)
    python3 tools/gama_lint.py --stop                  # 常駐サーバーを停止
    python3 tools/gama_lint.py --json <model.gaml>     # エラーをJSONで出力

終了コード: 0=コンパイルOK, 1=コンパイルエラー, 2=環境エラー

仕組み (2026-07-06 GAMA 2025.6.4で実証):
    サーバーの load コマンドに実在しないexperiment名を渡す。
    - コンパイル成功 → "'<名前>' is not an experiment present in ..." が返る(=PASS)
    - コンパイル失敗 → GamaCompilationFailedException + errors[]
      (message, starting_at_line, code を含む構造化エラー)が返る(=FAIL)
    どちらの場合もexperimentは実体化されないため、後始末が不要。

    注意: 実在する type: gui のexperiment名を渡すと応答が返らない(描画初期化で
    ハングする。LS-20260706-04と同根)。本ツールは常に架空名を使うため安全。

    サーバーは「前回コンパイルに失敗したパス」の結果をキャッシュし、修正後も古い
    エラーを返し続ける(LS-20260812-02)。これを避けるため、毎回OSの一時フォルダに
    新しいミラーを作ってそこをコンパイルし、終了後に削除する:
    - 対象ファイルから import を再帰的にたどり、関係する .gaml だけを元と同じ
      相対配置・同じファイル名でコピーする(相互importでも二重定義にならない)
    - コピーしたフォルダの他の中身(includes など)は元へのシンボリックリンク
    - プロジェクトのフォルダには何も書かない(GAMA GUI のビルド情報を乱さない、
      書き込み不可のフォルダでも動く)

依存: Python 3.9+ 標準ライブラリのみ。GAMA_APP環境変数でGAMA本体の場所を変更可。
"""

from __future__ import annotations

import base64
import json
import os
import re
import shutil
import socket
import struct
import subprocess
import sys
import tempfile
import time
from pathlib import Path

IS_WINDOWS = os.name == "nt"
GAMA_APP = os.environ.get(
    "GAMA_APP",
    os.path.join(os.environ.get("LOCALAPPDATA", ""), "Programs", "Gama") if IS_WINDOWS
    else "/Applications/Gama 2.app",
)
HOST = "localhost"
PORT = int(os.environ.get("GAMA_SERVER_PORT", "6868"))
SERVER_WS_DIR = os.path.join(tempfile.gettempdir(), "gama_server_ws")
SERVER_LOG = os.path.join(tempfile.gettempdir(), "gama_server.log")
LINT_EXPERIMENT = "__gama_lint_no_such_experiment__"


# --- 最小WebSocketクライアント(RFC6455のテキストフレームのみ) -------------

class WSClient:
    def __init__(self, host: str, port: int, timeout: float = 10.0):
        self.sock = socket.create_connection((host, port), timeout=timeout)
        self._leftover = b""
        key = base64.b64encode(os.urandom(16)).decode()
        req = (
            f"GET / HTTP/1.1\r\nHost: {host}:{port}\r\n"
            "Upgrade: websocket\r\nConnection: Upgrade\r\n"
            f"Sec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n"
        )
        self.sock.sendall(req.encode())
        resp = b""
        while b"\r\n\r\n" not in resp:
            resp += self.sock.recv(4096)
        head, self._leftover = resp.split(b"\r\n\r\n", 1)
        status = head.decode(errors="replace").splitlines()[0]
        if "101" not in status:
            raise ConnectionError(f"WebSocket handshake failed: {status}")

    def _recv_exact(self, n: int) -> bytes:
        buf = b""
        if self._leftover:
            take = self._leftover[:n]
            self._leftover = self._leftover[len(take):]
            buf += take
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                raise ConnectionError("server closed connection")
            buf += chunk
        return buf

    def send_text(self, text: str) -> None:
        payload = text.encode()
        mask = os.urandom(4)
        masked = bytes(b ^ mask[i % 4] for i, b in enumerate(payload))
        n = len(payload)
        if n < 126:
            header = struct.pack("!BB", 0x81, 0x80 | n)
        elif n < 65536:
            header = struct.pack("!BBH", 0x81, 0x80 | 126, n)
        else:
            header = struct.pack("!BBQ", 0x81, 0x80 | 127, n)
        self.sock.sendall(header + mask + masked)

    def recv_message(self, timeout: float = 30.0) -> str:
        """完全な1メッセージを受信。pingにはpongで応答しつつ全体deadlineで待つ"""
        self.sock.settimeout(2.0)
        deadline = time.time() + timeout
        message = b""
        while True:
            if time.time() > deadline:
                raise TimeoutError("no message from server within timeout")
            try:
                h = self._recv_exact(2)
            except socket.timeout:
                continue
            fin, opcode = h[0] & 0x80, h[0] & 0x0F
            n = h[1] & 0x7F
            if n == 126:
                n = struct.unpack("!H", self._recv_exact(2))[0]
            elif n == 127:
                n = struct.unpack("!Q", self._recv_exact(8))[0]
            data = self._recv_exact(n) if n else b""
            if opcode == 0x9:  # ping -> pong
                mask = os.urandom(4)
                masked = bytes(b ^ mask[i % 4] for i, b in enumerate(data))
                self.sock.sendall(
                    struct.pack("!BB", 0x8A, 0x80 | len(data)) + mask + masked
                )
                continue
            if opcode == 0x8:
                raise ConnectionError("server sent close frame")
            message += data
            if fin:
                return message.decode(errors="replace")

    def close(self) -> None:
        try:
            self.sock.close()
        except OSError:
            pass


# --- サーバー管理 -----------------------------------------------------------

def server_alive() -> bool:
    try:
        with socket.create_connection((HOST, PORT), timeout=1):
            return True
    except OSError:
        return False


def start_server() -> None:
    if IS_WINDOWS:
        # Windows版GAMAは <GAMA>/headless/gama-headless.bat
        headless = Path(GAMA_APP) / "headless/gama-headless.bat"
    else:
        headless = Path(GAMA_APP) / "Contents/headless/gama-headless.sh"
    if not headless.is_file():
        print(f"ERROR: {headless.name} not found under: {GAMA_APP}", file=sys.stderr)
        print("       set GAMA_APP env var to your GAMA install path.", file=sys.stderr)
        sys.exit(2)
    os.makedirs(SERVER_WS_DIR, exist_ok=True)
    log = open(SERVER_LOG, "ab")
    # 注意: 必ず cwd をheadlessディレクトリにして相対パスで起動する。
    # gama-headless.sh は自身のパスにスペース("Gama 2.app")が含まれると
    # 内部の未クオート変数で壊れるため、絶対パス起動は不可。
    # (.batも ..\plugins 等をcwd基準で参照する)
    if IS_WINDOWS:
        subprocess.Popen(
            ["cmd", "/c", r".\gama-headless.bat", "-ws", SERVER_WS_DIR, "-socket", str(PORT)],
            cwd=str(headless.parent),
            stdin=subprocess.DEVNULL, stdout=log, stderr=log,
            # 呼び出し元(hook等)が終わっても常駐を続ける
            creationflags=subprocess.CREATE_NEW_PROCESS_GROUP | subprocess.DETACHED_PROCESS,
        )
    else:
        subprocess.Popen(
            ["bash", "./gama-headless.sh", "-ws", SERVER_WS_DIR, "-socket", str(PORT)],
            cwd=str(headless.parent),
            stdout=log, stderr=log,
            start_new_session=True,  # 呼び出し元が死んでも常駐を続ける
        )
    print(f"(GAMAサーバーを起動中... 初回のみ約20秒。port {PORT})", file=sys.stderr)
    deadline = time.time() + 180  # Windowsのコールドブートは90秒近くかかることがある
    while time.time() < deadline:
        if server_alive():
            time.sleep(1.0)  # LISTEN直後の受け入れ安定待ち
            return
        time.sleep(1.0)
    print("ERROR: GAMAサーバーが180秒以内に起動しませんでした。"
          f"ログ: {SERVER_LOG}", file=sys.stderr)
    sys.exit(2)


def stop_server() -> None:
    if IS_WINDOWS:
        # javaプロセスのコマンドラインに含まれるworkspaceパスで特定して止める
        ps = ("Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like "
              f"'*{SERVER_WS_DIR}*' -and $_.CommandLine -like '*-socket*' }} | "
              "ForEach-Object { Stop-Process -Id $_.ProcessId -Force }")
        subprocess.run(["powershell", "-NoProfile", "-Command", ps], check=False)
        print("GAMAサーバーに停止シグナルを送りました。")
        return
    subprocess.run(["pkill", "-f", f"gama-headless.sh -ws {SERVER_WS_DIR}"],
                   check=False)
    subprocess.run(["pkill", "-f", f"socket {PORT}"], check=False)
    print("GAMAサーバーに停止シグナルを送りました。")


# --- 一時ミラー -------------------------------------------------------------

IMPORT_RE = re.compile(r'^[ \t]*import[ \t]+"([^"]+)"', re.MULTILINE)


def import_closure(model: Path) -> list[Path]:
    """The model and every .gaml it imports, recursively (relative imports).

    Paths stay lexical (symlinks are not resolved) so the mirror keeps the
    layout the relative imports were written against.
    """
    seen: list[Path] = []
    todo = [model]
    while todo:
        f = todo.pop()
        if f in seen or not f.is_file():
            continue
        seen.append(f)
        for rel in IMPORT_RE.findall(f.read_text(encoding="utf-8", errors="ignore")):
            if not os.path.isabs(rel):
                todo.append(Path(os.path.normpath(f.parent / rel)))
    return seen


def build_mirror(model: Path) -> tuple[Path, Path, Path]:
    """Copy the import closure into a fresh temp folder.

    Returns (mirror root, project folder it stands for, model inside the mirror).
    Folders on the way are real; everything else they contain (includes, data,
    other models) is a symlink back to the project, so data paths still resolve.
    """
    files = import_closure(model)
    anchor = Path(os.path.commonpath([str(f.parent) for f in files])).parent
    root = Path(tempfile.mkdtemp(prefix="gama_lint_"))
    dirs = {anchor}
    for f in files:
        dst = root / f.relative_to(anchor)
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(f, dst)
        d = f.parent
        while d != anchor:
            dirs.add(d)
            d = d.parent
    for d in dirs:
        for entry in d.iterdir():
            dst = root / entry.relative_to(anchor)
            if not os.path.lexists(dst):
                link_back(entry.resolve(), dst)
    return root, anchor, root / model.relative_to(anchor)


def link_back(src: Path, dst: Path) -> None:
    """Symlink dst -> src. Windows without symlink privilege falls back to a
    junction (folders) or a hard link / copy (files)."""
    try:
        os.symlink(src, dst, target_is_directory=src.is_dir())
        return
    except OSError:
        if not IS_WINDOWS:
            raise
    if src.is_dir():
        subprocess.run(["cmd", "/c", "mklink", "/J", str(dst), str(src)],
                       check=True, stdout=subprocess.DEVNULL)
    else:
        try:
            os.link(src, dst)
        except OSError:
            shutil.copyfile(src, dst)


def remove_mirror(root: Path) -> None:
    """Delete the mirror without ever descending into links back to the project."""
    for dirpath, dirnames, _ in os.walk(root):
        for name in list(dirnames):
            p = os.path.join(dirpath, name)
            if os.path.islink(p) or _is_reparse_point(p):
                os.unlink(p) if os.path.islink(p) else os.rmdir(p)  # link only
                dirnames.remove(name)
    shutil.rmtree(root, ignore_errors=True)


def _is_reparse_point(p: str) -> bool:
    try:
        return bool(os.lstat(p).st_file_attributes & 0x400)  # FILE_ATTRIBUTE_REPARSE_POINT
    except (OSError, AttributeError):
        return False


# --- lint本体 ---------------------------------------------------------------

def lint(model_path: str, as_json: bool = False) -> int:
    model = Path(os.path.abspath(model_path))
    if not model.is_file():
        print(f"ERROR: model file not found: {model}", file=sys.stderr)
        return 2

    if not server_alive():
        start_server()

    # Fresh paths every run so the server's per-path cache never serves stale
    # errors, outside the project so nothing appears in the user's folders
    root, anchor, tmp = build_mirror(model)
    try:
        ws = WSClient(HOST, PORT)
        try:
            ws.recv_message(timeout=10)  # ConnectionSuccessful
            ws.send_text(json.dumps(
                {"type": "load", "model": str(tmp), "experiment": LINT_EXPERIMENT}
            ))
            reply = json.loads(ws.recv_message(timeout=60))
        finally:
            ws.close()
    finally:
        remove_mirror(root)  # removes links, not their targets

    content = reply.get("content")

    # コンパイル成功: 架空experimentが「無い」と言われる
    if isinstance(content, str) and "is not an experiment" in content:
        if as_json:
            print(json.dumps({"status": "pass", "errors": []}))
        else:
            print(f"PASS: {model_path} — コンパイル成功 (L1クリア)")
        return 0

    # コンパイル失敗: 構造化エラー(行番号付き)
    if isinstance(content, dict) and content.get("exception") == "GamaCompilationFailedException":
        errors = content.get("errors", [])
        # 同一エラーの重複を除去し、ミラーのパスを元のプロジェクトのパスに戻す
        mirror_paths = {str(root), os.path.realpath(root)}
        # Windowsではエラー位置が file:/C:/... のようにスラッシュ区切りで返ることがある
        mirror_paths |= {m.replace("\\", "/") for m in mirror_paths}
        seen, uniq = set(), []
        for e in errors:
            key = (e.get("starting_at_line"), e.get("message"))
            if key not in seen:
                seen.add(key)
                for k in ("source", "uri"):
                    if isinstance(e.get(k), str):
                        # longest first: /private/var/... contains /var/...
                        for mp in sorted(mirror_paths, key=len, reverse=True):
                            e[k] = e[k].replace(mp, str(anchor))
                uniq.append(e)
        n_err = sum(1 for e in uniq if e.get("type") == "Error")
        if as_json:
            print(json.dumps({"status": "fail", "errors": uniq}, ensure_ascii=False))
        else:
            print(f"FAIL: {model_path} — コンパイルエラー {n_err}件"
                  f" (警告・情報を含め計{len(uniq)}件)")
            # Errors first; Warning/Info are context only
            for e in sorted(uniq, key=lambda e: e.get("type") != "Error"):
                line = e.get("starting_at_line", "?")
                src = Path(e.get("source") or model.name).name
                print(f"  {src}:{line}: [{e.get('type', '?')}] {e.get('message', '')}"
                      f"  [{e.get('code', '')}]")
        return 1

    print(f"UNKNOWN: 想定外のサーバー応答: {json.dumps(reply, ensure_ascii=False)[:500]}",
          file=sys.stderr)
    return 2


def main() -> None:
    if IS_WINDOWS:
        # Git Bash等のUTF-8端末で日本語が化けないように
        for stream in (sys.stdout, sys.stderr):
            stream.reconfigure(encoding="utf-8")
    args = [a for a in sys.argv[1:]]
    if not args:
        print(__doc__)
        sys.exit(2)
    if args[0] == "--stop":
        stop_server()
        sys.exit(0)
    as_json = "--json" in args
    files = [a for a in args if not a.startswith("--")]
    if not files:
        print("ERROR: model file argument required", file=sys.stderr)
        sys.exit(2)
    sys.exit(max(lint(f, as_json=as_json) for f in files))


if __name__ == "__main__":
    main()
