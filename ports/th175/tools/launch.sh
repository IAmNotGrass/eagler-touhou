#!/usr/bin/env bash
# Launch th175 through Proton as a child of this shell, so that with
# yama ptrace_scope=1 we can still read its memory from /proc/<pid>/mem.
set -euo pipefail

STEAM="$HOME/.local/share/Steam"
APPID=1440500
GAME="$STEAM/steamapps/common/th175"
PROTON="$STEAM/steamapps/common/Proton - Experimental/proton"

export STEAM_COMPAT_CLIENT_INSTALL_PATH="$STEAM"
export STEAM_COMPAT_DATA_PATH="$STEAM/steamapps/compatdata/$APPID"
export SteamAppId=$APPID
export SteamGameId=$APPID

cd "$GAME"
exec "$PROTON" run ./game.exe
