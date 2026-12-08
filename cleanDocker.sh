#!/usr/bin/env bash
# Derruba todo o Docker da maquina e recria a pasta entregas/ vazia (copia do ~/fullcycle/cleanDocker.sh, ajustada para este ambiente).
#
# Saida: 0  limpeza confirmada (containers, imagens e volumes zerados,
#           entregas/ recriada e vazia)
#        1  nao limpou. A mensagem no stderr diz o que sobrou.
#
# Nao usa `set -e` de proposito: `docker rm` / `rmi` / `volume rm` saem com erro
# quando a lista vem vazia, que e justamente o caso da maquina ja limpa. Em vez
# de abortar no meio, o script guarda as listas antes de chamar e confere o
# estado final no fim.

set -uo pipefail

BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

fail() { echo "cleanDocker: $*" >&2; exit 1; }

# Garante sudo utilizavel ANTES de mexer em qualquer coisa. Sem isso, rodando
# sem tty todo `sudo` interno falha em silencio e o script termina em 0 sem ter
# limpado nada.
sudo -v 2>/dev/null || fail "sudo indisponivel (sem tty para a senha?). Nada foi limpo."

# Docker primeiro: derrubar os containers antes libera qualquer bind mount que
# aponte para dentro de entregas/.
ids=$(docker ps -aq)
if [ -n "$ids" ]; then sudo docker rm -f $ids; fi

ids=$(docker images -q)
if [ -n "$ids" ]; then sudo docker rmi -f $ids; fi

sudo docker system prune -af
sudo docker volume prune -f

ids=$(docker volume ls -q)
if [ -n "$ids" ]; then sudo docker volume rm $ids; fi

# Pasta entregas do zero.
sudo rm -rf "$BASE/entregas"
sudo mkdir -p "$BASE/entregas"
sudo chown -R "${SUDO_USER:-$USER}:${SUDO_USER:-$USER}" "$BASE/entregas"
# .gitkeep mantem a pasta no git do ambiente
touch "$BASE/entregas/.gitkeep"

# Checagem final: so sai 0 se o estado desejado existir de fato.
[ -d "$BASE/entregas" ]            || fail "a pasta entregas nao foi recriada."
[ -z "$(ls -A "$BASE/entregas" | grep -vx .gitkeep)" ] || fail "a pasta entregas nao ficou vazia."

n=$(docker ps -aq | wc -l);      [ "$n" -eq 0 ] || fail "ainda ha $n container(s)."
n=$(docker images -q | wc -l);   [ "$n" -eq 0 ] || fail "ainda ha $n imagem(ns)."
n=$(docker volume ls -q | wc -l);[ "$n" -eq 0 ] || fail "ainda ha $n volume(s)."

echo "cleanDocker: ok. Containers, imagens e volumes zerados; entregas/ recriada vazia."
