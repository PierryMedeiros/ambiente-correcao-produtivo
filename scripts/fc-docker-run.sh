#!/usr/bin/env bash
: "${FC_HOME:?FC_HOME nao definido: abra o Claude Code na pasta do ambiente de correcao (ver .claude/settings.json)}"
# Executa um script segurando um dos N slots de execucao Docker.
#
# Uso:   scripts/fc-docker-run.sh /tmp/fc-<slug>-run.sh
# Env:   FC_DOCKER_SLOTS  quantas stacks Docker podem existir ao mesmo tempo (default 1)
#        FC_DOCKER_WAIT   segundos de espera por um slot livre (default 5400 = 1h30)
#
# Saida: 0..N  codigo de saida do script executado (rodou de verdade)
#        75    nao rodou: nenhum slot livre dentro do tempo de espera
#        2     uso incorreto
#
# O slot e liberado automaticamente quando o processo termina, inclusive se
# morrer no meio. Nao existe estado a limpar depois.
#
# ATENCAO ao subir FC_DOCKER_SLOTS acima de 1:
#   O slot limita quantas stacks existem ao mesmo tempo, mas NAO resolve colisao
#   de porta de host. `docker compose -p fc-<slug>` isola nome de container,
#   rede e volume; porta publicada continua sendo global. Varios corretores
#   rodando o MESMO template (StreamTube, DDD e afins, que publicam 3000, 5432,
#   6379, 9000, 1025 fixos) vao brigar por essas portas.
#
#   Sintoma barulhento: `Bind for 0.0.0.0:9000 failed: port is already allocated`.
#   Sintoma silencioso e pior: o `curl` do corretor responde a partir do processo
#   de OUTRO corretor que ja ocupava a porta, e o dossie sai com evidencia falsa.
#
#   Regra pratica:
#     - FC_DOCKER_SLOTS=1  -> sempre seguro.
#     - FC_DOCKER_SLOTS>1  -> so com as portas despublicadas, via
#                             scripts/fc-compose-noports.sh (veja o cabecalho dele).

set -uo pipefail

SLOTS="${FC_DOCKER_SLOTS:-1}"
WAIT="${FC_DOCKER_WAIT:-5400}"
METRICS="${FC_SLOTS_LOG:-$FC_HOME/logs/fc-slots.tsv}"
TARGET="${1:-}"

if [ -z "$TARGET" ] || [ ! -f "$TARGET" ]; then
  echo "fc-docker-run: script nao encontrado: '${TARGET}'" >&2
  echo "uso: $0 <caminho-do-script>" >&2
  exit 2
fi

deadline=$(( SECONDS + WAIT ))

while [ "$SECONDS" -lt "$deadline" ]; do
  for s in $(seq 1 "$SLOTS"); do
    exec 9>"/tmp/fc-docker-slot-${s}.lock"
    if flock -n 9; then
      waited=$SECONDS
      echo "fc-docker-run: slot ${s}/${SLOTS} adquirido apos ${waited}s de espera"
      started=$SECONDS
      bash "$TARGET"
      rc=$?
      ran=$(( SECONDS - started ))
      flock -u 9
      exec 9>&-
      echo "fc-docker-run: slot ${s} liberado (exit=${rc}, execucao ${ran}s)"
      mkdir -p "$(dirname "$METRICS")" 2>/dev/null
      printf '%s\t%s\tslots=%s\tslot=%s\twait_s=%s\trun_s=%s\texit=%s\n' \
        "$(date -Is)" "$(basename "$TARGET")" "$SLOTS" "$s" "$waited" "$ran" "$rc" \
        >> "$METRICS" 2>/dev/null
      exit "$rc"
    fi
    exec 9>&-
  done
  sleep 5
done

echo "fc-docker-run: TIMEOUT apos ${WAIT}s sem slot livre. O script NAO foi executado." >&2
exit 75
