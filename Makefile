# ВНИМАНИЕ: строки рецептов начинаются с TAB, не с пробелов.
SHELL := /bin/bash

# Комментарии к переменным — только на отдельных строках: иначе пробелы
# перед # попадут в значение и сломают команды Minecraft (двойной пробел).
# BOTS: сколько ботов (и арен); ARENA_HALF: внутренний радиус, (2*12+1)=25x25;
# ARENA_STEP: расстояние между центрами арен по X; TREES: попыток посадки на арену.
BOTS       ?= 3
ARENA_HALF ?= 12
ARENA_STEP ?= 64
TREES      ?= 5

DC   := docker compose
RCON := $(DC) exec -T paper rcon-cli

.PHONY: help fresh setup up wait throttle rules scene arena trees \
        down reset restart logs ps rcon cmd list tps install bots

help: ## список команд
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-9s %s\n", $$1, $$2}'

# ---------------------------------------------------------------- сервер

fresh: reset setup rules ## чистый мир с нуля (потом: make bots, затем make scene)

setup: up throttle ## первый запуск: сервер + снять connection-throttle

up: ## поднять сервер и дождаться готовности
	$(DC) up -d
	@$(MAKE) --no-print-directory wait

wait: ## ждать, пока сервер начнёт принимать игроков
	@echo "waiting for server..."
	@until $(DC) exec -T paper mc-health >/dev/null 2>&1; do sleep 2; done
	@echo "server ready"

throttle: ## все боты с одного IP -> снять лимит частоты подключений
	$(DC) exec -T paper sed -i -E 's/connection-throttle: -?[0-9]+/connection-throttle: -1/' /data/bukkit.yml
	$(DC) exec -T paper grep connection-throttle /data/bukkit.yml
	$(DC) restart paper
	@$(MAKE) --no-print-directory wait

rules: ## убрать случайность мира: мобы, погода, время, рост/опадание листвы
	$(RCON) "gamerule doMobSpawning false"
	$(RCON) "gamerule randomTickSpeed 0"
	$(RCON) "gamerule doDaylightCycle false"
	$(RCON) "gamerule doWeatherCycle false"
	$(RCON) "time set day"
	$(RCON) "weather clear"
	$(RCON) "kill @e[type=!player]"

down: ## остановить (мир сохраняется)
	$(DC) down

reset: ## удалить всё вместе с миром
	$(DC) down -v

restart: ## перезапустить сервер
	$(DC) restart paper
	@$(MAKE) --no-print-directory wait

logs: ## логи сервера в реальном времени
	$(DC) logs -f --tail=100 paper

ps: ## статус контейнера
	$(DC) ps

rcon: ## интерактивная консоль сервера
	$(DC) exec paper rcon-cli

cmd: ## одна команда: make cmd C="tp bot0 0 -60 0"
	$(RCON) "$(C)"

list: ## кто онлайн
	$(RCON) list

tps: ## производительность сервера
	$(RCON) tps

# ---------------------------------------------------------------- сцена

scene: arena trees ## стены + деревья для всех ботов (боты должны быть онлайн)

arena: ## стены вокруг арены каждого бота + телепорт бота в центр
	@for i in $$(seq 0 $$(($(BOTS)-1))); do \
	  cx=$$((i*$(ARENA_STEP))); \
	  a=$$((cx-$(ARENA_HALF)-1)); b=$$((cx+$(ARENA_HALF)+1)); \
	  n=$$((-$(ARENA_HALF)-1));   s=$$(($(ARENA_HALF)+1)); \
	  echo "arena $$i: center x=$$cx"; \
	  $(RCON) "fill $$a -60 $$n $$b -58 $$n minecraft:bedrock" >/dev/null; \
	  $(RCON) "fill $$a -60 $$s $$b -58 $$s minecraft:bedrock" >/dev/null; \
	  $(RCON) "fill $$a -60 $$n $$a -58 $$s minecraft:bedrock" >/dev/null; \
	  $(RCON) "fill $$b -60 $$n $$b -58 $$s minecraft:bedrock" >/dev/null; \
	  $(RCON) "tp bot$$i $$cx -60 0"; \
	done

trees: ## очистить арены и посадить деревья в случайных местах
	@for i in $$(seq 0 $$(($(BOTS)-1))); do \
	  cx=$$((i*$(ARENA_STEP))); \
	  $(RCON) "fill $$((cx-$(ARENA_HALF))) -60 -$(ARENA_HALF) $$((cx+$(ARENA_HALF))) -50 $(ARENA_HALF) minecraft:air" >/dev/null; \
	  placed=0; \
	  for k in $$(seq 1 $(TREES)); do \
	    dx=$$((RANDOM % (2*$(ARENA_HALF)-3) - ($(ARENA_HALF)-2))); \
	    dz=$$((RANDOM % (2*$(ARENA_HALF)-3) - ($(ARENA_HALF)-2))); \
	    if [ $${dx#-} -lt 3 ] && [ $${dz#-} -lt 3 ]; then continue; fi; \
	    if $(RCON) "place feature minecraft:oak $$((cx+dx)) -60 $$dz" | grep -q Placed; then placed=$$((placed+1)); fi; \
	  done; \
	  echo "arena $$i: $$placed trees"; \
	done
	@$(RCON) "kill @e[type=item]" >/dev/null

# ---------------------------------------------------------------- боты

install: ## зависимости бота
	cd bot && npm install

bots: ## запустить ботов: make bots BOTS=6
	cd bot && BOT_COUNT=$(BOTS) node index.js