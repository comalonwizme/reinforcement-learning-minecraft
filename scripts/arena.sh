#!/usr/bin/env bash
# Готовит каждому боту свою арену:
#   - внутренняя площадка 25x25, обнесённая стеной из бедрока высотой 3;
#   - соседние арены разделены зазором GAP блоков (между стенами);
#   - внутри случайно расставлены деревья;
#   - бот в центре арены, инвентарь очищен, в руке железный топор.
#
# Запуск: ./scripts/arena.sh bot0 bot1 bot2   (боты должны быть онлайн)
# Арена бота с номером i (по порядку в аргументах) имеет центр x = i*STEP, z = 0.
set -euo pipefail

HALF=12                        # полуразмер внутренней площадки: 2*12+1 = 25
GAP=5                          # блоков воздуха между стенами соседних арен
TREES=6                        # попыток посадить дерево (часть отбрасывается)
Y=-60                          # высота, где стоят игроки на плоском мире (трава на -61)
STEP=$(( 2*HALF + 1 + 2 + GAP ))   # 25 площадка + 2 стены + зазор = 32

rcon() { docker compose exec -T paper rcon-cli "$*"; }

i=0
for bot in "$@"; do
  cx=$(( i * STEP ))
  x1=$(( cx - HALF )); x2=$(( cx + HALF ))   # площадка по X
  z1=$(( -HALF ));     z2=$(( HALF ))        # площадка по Z
  wx1=$(( x1 - 1 ));   wx2=$(( x2 + 1 ))     # стены по X
  wz1=$(( z1 - 1 ));   wz2=$(( z2 + 1 ))     # стены по Z
  top=$(( Y + 2 ))                           # стена: Y..Y+2 = 3 блока
  echo "== $bot: arena center x=$cx z=0"

  # 1. Бот в центр. Сначала телепорт: команды ниже работают только в загруженных чанках.
  rcon "tp $bot $cx $Y 0"

  # 2. Очистить площадку от старых деревьев и пней (стены не трогаем).
  rcon "fill $x1 $Y $z1 $x2 $(( Y + 10 )) $z2 minecraft:air" > /dev/null

  # 3. Четыре стены. Не одна fill ... hollow: она сделала бы ещё пол и потолок,
  #    а деревьям нужна трава под стволом.
  rcon "fill $wx1 $Y $wz1 $wx2 $top $wz1 minecraft:bedrock" > /dev/null   # север
  rcon "fill $wx1 $Y $wz2 $wx2 $top $wz2 minecraft:bedrock" > /dev/null   # юг
  rcon "fill $wx1 $Y $wz1 $wx1 $top $wz2 minecraft:bedrock" > /dev/null   # запад
  rcon "fill $wx2 $Y $wz1 $wx2 $top $wz2 minecraft:bedrock" > /dev/null   # восток

  # 4. Деревья: ствол не ближе 2 блоков к стене (иначе листва упрётся в неё
  #    и сервер откажется ставить) и не в центре, где стоит бот.
  placed=0
  for _ in $(seq "$TREES"); do
    dx=$(( RANDOM % (2*HALF - 3) - (HALF - 2) ))   # -10..10
    dz=$(( RANDOM % (2*HALF - 3) - (HALF - 2) ))
    if (( ${dx#-} < 3 && ${dz#-} < 3 )); then continue; fi
    if rcon "place feature minecraft:oak $(( cx + dx )) $Y $dz" | grep -q Placed; then
      placed=$(( placed + 1 ))
    fi
  done
  echo "   trees placed: $placed"

  # 5. Чистый инвентарь и топор. После clear слот 0 пуст, give кладёт топор туда же,
  #    а слот 0 выбран по умолчанию — топор сразу в руке.
  rcon "clear $bot" > /dev/null
  rcon "give $bot minecraft:iron_axe"

  i=$(( i + 1 ))
done

# Выпавшие предметы (логи с прошлого раза) по всему миру.
rcon "kill @e[type=item]" > /dev/null