# Dedicated-сервер CHUPIK на старом ноуте

Проверено на этом железе (Ryzen 5 4600H): мир CHUPIK грузится **11 секунд**, сервер занимает
**~1.6 ГБ RAM** без игроков, при остановке корректно сохраняет мир (`_main.312`).

## Потянет ли ноут

| Железо ноута | Вердикт | Комментарий |
|---|---|---|
| 8 ГБ ОЗУ, 2+ ядра от ~2 ГГц (Core i3/i5 4xxx+, Ryzen 3) | **Да, спокойно** | RAM хватает с запасом, ещё и на 4 игроков |
| 4 ГБ ОЗУ, 2 ядра | **Да, впритык** | Нужен zram/swap, 2 игрока — норм, 4+ могут давать подлагивания |
| 2 ГБ ОЗУ | **Нет** | Один только сервер ест 1.6 ГБ |
| 32-битный процессор | **Нет** | Бинарник только x86_64 |
| 1 ядро / Atom-Celeron 1.6 ГГц | **Нет** | Мир тяжёлый: 573 907 объектов, сервер однопоточный по логике |

GPU **не нужен вообще** — сервер работает без графики. Диск: ~2.3 ГБ на сервер + 21 МБ мир.

Проверить свой ноут одной командой:

```bash
lscpu | grep -E 'Model name|^CPU\(s\)'; free -h; df -h /home
```

## Linux или Windows

**Linux.** Причины по делу:

- Windows 10 сам съедает 2–2.5 ГБ ОЗУ (на 4 ГБ ноуте места серверу не останется), а Windows 11 на старом железе не встанет; поддержка Win10 закончилась в октябре 2025.
- Сервер работает без GPU и без рабочего стола — Linux ставится «голым» и управляется по SSH из-под кровати.
- Steam-клиент на ноут не нужен: `steamcmd` качает сервер анонимно, без логина и без лишних гигабайтов.

Дистрибутив: если 8 ГБ — подойдёт CachyOS/Arch как на основной машине; если 4 ГБ — лучше Debian 13 minimal или Arch без DE.

## Установка (Arch / CachyOS)

```bash
sudo pacman -S --needed steamcmd git
mkdir -p ~/valheim-server/game ~/valheim-server/save
steamcmd +force_install_dir ~/valheim-server/game +login anonymous +app_update 896660 validate +quit
```

## Установка (Debian / Ubuntu)

```bash
sudo dpkg --add-architecture i386
sudo apt update && sudo apt install -y steamcmd git
mkdir -p ~/valheim-server/game ~/valheim-server/save
steamcmd +force_install_dir ~/valheim-server/game +login anonymous +app_update 896660 validate +quit
```

## Мир без копирования папок

Клонируем тот же репозиторий и подсовываем его серверу как папку миров — дальше `git pull`/`git push` и есть синхронизация мира:

```bash
git clone https://github.com/Luhzzi/valheim-chupik.git ~/valheim-world
mkdir -p ~/valheim-server/save
ln -s ~/valheim-world ~/valheim-server/save/worlds_local
```

## Запуск

```bash
mkdir -p ~/valheim-server
cp ~/valheim-world/server/run-server.sh ~/valheim-server/
cat > ~/valheim-server/server.env <<'EOF'
SERVER_NAME=CHUPIK
WORLD_NAME=CHUPIK
PORT=2456
PASSWORD=замени_меня
PUBLIC=1
CROSSPLAY=1
EOF
chmod 600 ~/valheim-server/server.env
~/valheim-server/run-server.sh --check   # проверить пути и пароль
~/valheim-server/run-server.sh           # запустить
```

## Автозапуск (systemd)

```bash
sudo tee /etc/systemd/system/valheim.service >/dev/null <<EOF
[Unit]
Description=Valheim dedicated server CHUPIK
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$USER
WorkingDirectory=$HOME/valheim-server
ExecStart=$HOME/valheim-server/run-server.sh
Restart=on-failure
RestartSec=5
TimeoutStopSec=30

[Install]
WantedBy=multi-user.target
EOF
sudo systemctl daemon-reload
sudo systemctl enable --now valheim
journalctl -u valheim -f
```

Ноут не должен засыпать: `sudo systemctl mask sleep.target suspend.target hibernate.target` (или «при закрытии крышки — ничего» в настройках).

## Как подключаться

- **Из дома (LAN):** в игре `Join IP` → `<локальный IP ноута>:2456`.
- **Из интернета без проброса портов:** оставь `CROSSPLAY=1` — сервер регистрируется через PlayFab, порты на роутере не нужны.
- **Из интернета с пробросом:** `CROSSPLAY=0`, `PUBLIC=1`, пробросить на роутере UDP 2456–2458 на IP ноута.

## Бэкап мира с сервера

Мир на ноуте — тот же git-клон, поэтому:

```bash
cd ~/valheim-world && git add -A && git commit -m "Мир CHUPIK: $(date '+%F %H:%M')" && git push
```

Обратно (подтянуть свежий мир с основной машины) — `git -C ~/valheim-world pull --rebase`.
