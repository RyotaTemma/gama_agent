#!/bin/bash
# gama_env.sh — run_gaml.sh / validate_gaml.sh 共通のOS差分吸収(sourceして使う)。
#
#   macOS  : $GAMA_APP/Contents/headless/gama-headless.sh  (既定 /Applications/Gama 2.app)
#   Windows: $GAMA_APP/headless/gama-headless.bat           (既定 %LOCALAPPDATA%\Programs\Gama)
#            Git Bash(MSYS)から実行する前提。JavaにはWindows形式のパスを渡す。
#
# 定義するもの:
#   GAMA_APP, HEADLESS_DIR, HEADLESS_LAUNCHER
#   to_native <path>        … GAMAに渡すパス表記へ変換(Windowsのみ C:\... 形式)
#   gama_headless <args...> … HEADLESS_DIRをcwdにしてランチャーを起動
#   kill_gama <pid> <ws>    … 起動したGAMA(子のjava含む)を強制終了

case "$(uname -s)" in
	MINGW*|MSYS*|CYGWIN*) GAMA_IS_WINDOWS=1 ;;
	*) GAMA_IS_WINDOWS=0 ;;
esac

if [ "$GAMA_IS_WINDOWS" -eq 1 ]; then
	GAMA_APP="${GAMA_APP:-$(cygpath -u "$LOCALAPPDATA")/Programs/Gama}"
	GAMA_APP="$(cygpath -u "$GAMA_APP")"
	HEADLESS_DIR="$GAMA_APP/headless"
	HEADLESS_LAUNCHER="gama-headless.bat"
else
	GAMA_APP="${GAMA_APP:-/Applications/Gama 2.app}"
	HEADLESS_DIR="$GAMA_APP/Contents/headless"
	HEADLESS_LAUNCHER="gama-headless.sh"
fi

to_native() {
	if [ "$GAMA_IS_WINDOWS" -eq 1 ]; then cygpath -w "$1"; else printf '%s' "$1"; fi
}

# ヘッドレスはCWD依存があるため headless ディレクトリで、相対パスで起動する
gama_headless() {
	if [ "$GAMA_IS_WINDOWS" -eq 1 ]; then
		( cd "$HEADLESS_DIR" && cmd //c ".\\$HEADLESS_LAUNCHER" "$@" )
	else
		( cd "$HEADLESS_DIR" && bash "./$HEADLESS_LAUNCHER" "$@" )
	fi
}

kill_gama() {
	local pid="$1" ws="$2"
	if [ "$GAMA_IS_WINDOWS" -eq 1 ]; then
		# MSYSのkillはcmd.exe配下のjavaに届かないため、workspaceパスで特定して殺す
		local ws_win
		ws_win="$(cygpath -w "$ws")"
		powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { \$_.CommandLine -like '*$ws_win*' } | ForEach-Object { Stop-Process -Id \$_.ProcessId -Force -ErrorAction SilentlyContinue }" >/dev/null 2>&1
		kill -KILL "$pid" 2>/dev/null
	else
		pkill -TERM -P "$pid" 2>/dev/null; kill -TERM "$pid" 2>/dev/null
		sleep 2
		pkill -KILL -P "$pid" 2>/dev/null; kill -KILL "$pid" 2>/dev/null
	fi
}
