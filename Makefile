DC   := docker compose
RCON := $(DC) exec -T paper rcon-cli
BOTS := bot0 bot1 bot2

.PHONY: up down restart reset logs ps wait setup console cmd list ops arena bots

# Поднять сервер (мир сохраняется между запусками)
up:
	$(DC) up -d

# Остановить сервер (мир сохраняется)
down:
	$(DC) down

restart:
	$(DC) restart paper

# Удалить сервер вместе с миром. После: make up, make setup
reset:
	$(DC) down -v

# Логи в реальном времени (Ctrl+C — выйти из логов, сервер продолжит работать)
logs:
	$(DC) logs -f --tail=50 paper

ps:
	$(DC) ps

# Ждать, пока сервер начнёт принимать игроков
wait:
	until $(DC) exec -T paper mc-health >/dev/null 2>&1; do sleep 2; done

# Один раз после нового мира:
# снять лимит подключений с одного IP и убрать случайность мира
setup: wait
	$(DC) exec -T paper sed -i 's/connection-throttle: 4000/connection-throttle: -1/' /data/bukkit.yml
	$(RCON) "gamerule doMobSpawning false"
	$(RCON) "gamerule doDaylightCycle false"
	$(RCON) "gamerule doWeatherCycle false"
	$(RCON) "gamerule randomTickSpeed 0"
	$(DC) restart paper

# Консоль сервера (выход: exit)
console:
	$(DC) exec paper rcon-cli

# Одна команда: make cmd C="tp bot0 0 -60 0"
cmd:
	$(RCON) "$(C)"

list:
	$(RCON) list

# Права оператора ботам (каждый должен хоть раз зайти на сервер)
ops:
	for b in $(BOTS); do $(RCON) "op $$b"; done

# Арены 25x25 из бедрока, деревья, бот в центре с железным топором.
# Боты должны быть онлайн. Повторный запуск = новая расстановка деревьев.
arena:
	bash scripts/arena.sh $(BOTS)

# Запустить ботов (столько, сколько имён в BOTS). Остановка: Ctrl+C.
bots:
	cd bot && BOT_COUNT=$(words $(BOTS)) node src/index.js