#!/usr/bin/env bash
# Запуск Valheim dedicated server с миром CHUPIK.
# Мир берётся из git-клона репозитория — копировать файлы вручную не нужно.
set -euo pipefail

# --- Настройки (можно переопределить в ~/valheim-server/server.env) ---
SERVER_NAME="${SERVER_NAME:-CHUPIK}"
WORLD_NAME="${WORLD_NAME:-CHUPIK}"
PORT="${PORT:-2456}"
PASSWORD="${PASSWORD:-}"           # минимум 5 символов и не часть названия сервера
PUBLIC="${PUBLIC:-1}"              # 1 = виден в списке серверов, 0 = только по IP
CROSSPLAY="${CROSSPLAY:-1}"        # 1 = без проброса портов (через PlayFab)
SAVEDIR="${SAVEDIR:-$HOME/valheim-server/save}"
GAMEDIR="${GAMEDIR:-$HOME/valheim-server/game}"
[ -f "$HOME/valheim-server/server.env" ] && . "$HOME/valheim-server/server.env"

CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1

fail() { echo "ОШИБКА: $*" >&2; exit 1; }

# --- Проверки ---
[ -x "$GAMEDIR/valheim_server.x86_64" ] || fail "нет сервера в $GAMEDIR (установи: steamcmd +app_update 896660)"
WORLD_DIR="$SAVEDIR/worlds_local/$WORLD_NAME"
[ -d "$WORLD_DIR" ] || fail "нет мира $WORLD_DIR (сделай git clone и симлинк)"
ls "$WORLD_DIR"/*.fwl2 >/dev/null 2>&1 || fail "в $WORLD_DIR нет файлов _main.*.fwl2"
[ -n "$PASSWORD" ] || fail "не задан PASSWORD"
[ "${#PASSWORD}" -ge 5 ] || fail "пароль короче 5 символов"
case "${SERVER_NAME,,}" in *"${PASSWORD,,}"*) fail "пароль не должен быть частью названия сервера";; esac

ARGS=(-name "$SERVER_NAME" -port "$PORT" -world "$WORLD_NAME" -password "$PASSWORD"
      -savedir "$SAVEDIR" -public "$PUBLIC" -preset normal)
[ "$CROSSPLAY" = "1" ] && ARGS+=(-crossplay)

echo "Мир:        $SAVEDIR/worlds_local/$WORLD_NAME"
echo "Сервер:     $SERVER_NAME, порт $PORT, public=$PUBLIC, crossplay=$CROSSPLAY"
echo "Подключение: <ip-сервера>:$PORT"

if [ "$CHECK_ONLY" = "1" ]; then
  echo "Проверки пройдены. Команда запуска:"
  echo "  LD_LIBRARY_PATH=./linux64 ./valheim_server.x86_64 ${ARGS[*]/$PASSWORD/*****}"
  exit 0
fi

# --- Запуск ---
cd "$GAMEDIR"
export LD_LIBRARY_PATH="./linux64:${LD_LIBRARY_PATH:-}"
export SteamAppId=892970
exec ./valheim_server.x86_64 "${ARGS[@]}"
