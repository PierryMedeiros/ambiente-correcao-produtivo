#!/usr/bin/env bash
: "${FC_HOME:?FC_HOME nao definido: abra o Claude Code na pasta do ambiente de correcao (ver .claude/settings.json)}"
# Relatorio da fila de execucao Docker a partir do log de metricas.
#
# Uso:   scripts/fc-slots-report.sh [arquivo.tsv]
# Env:   FC_SLOTS_LOG  caminho do log (default $FC_HOME/logs/fc-slots.tsv)
#
# A metrica que interessa e o FATOR DE PARALELISMO: quanto trabalho sob lock foi
# feito dividido pelo tempo de parede que a fila levou. Perto de 1 significa
# execucao serializada; perto do numero de slots significa que os slots foram
# aproveitados.

set -uo pipefail
LOG="${1:-${FC_SLOTS_LOG:-$FC_HOME/logs/fc-slots.tsv}}"

if [ ! -s "$LOG" ]; then
  echo "sem metricas em: $LOG" >&2
  echo "(o log e escrito por scripts/fc-docker-run.sh a cada execucao)" >&2
  exit 1
fi

awk -F'\t' '
  {
    ts=$1; sub(/\t.*/,"",ts)
    cmd="date -d \"" ts "\" +%s"; cmd | getline fim; close(cmd)
    slots=$3; sub(/.*=/,"",slots)
    wait=$5;  sub(/.*=/,"",wait)
    run=$6;   sub(/.*=/,"",run)
    exitc=$7; sub(/.*=/,"",exitc)

    ini = fim - run
    chegada = ini - wait

    n++; soma_run += run; soma_wait += wait
    if (wait > max_wait) { max_wait = wait; max_wait_job = $2 }
    if (run  > max_run)  { max_run  = run;  max_run_job  = $2 }
    if (wait > 0) esperaram++
    if (exitc == 75) timeouts++
    if (n == 1 || chegada < primeira) primeira = chegada
    if (n == 1 || fim > ultima) ultima = fim
    cfg_slots = slots
  }
  END {
    janela = ultima - primeira
    if (janela <= 0) janela = 1
    printf "execucoes sob lock......: %d (slots configurados: %s)\n", n, cfg_slots
    printf "trabalho total sob lock.: %d min %02d s\n", soma_run/60, soma_run%60
    printf "janela de parede da fila: %d min %02d s\n", janela/60, janela%60
    printf "FATOR DE PARALELISMO....: %.2fx  (1.00 = serializado, %s.00 = slots cheios)\n", soma_run/janela, cfg_slots
    printf "espera total............: %d min %02d s\n", soma_wait/60, soma_wait%60
    printf "espera media............: %d s\n", (n ? soma_wait/n : 0)
    printf "maior espera............: %d s (%s)\n", max_wait, max_wait_job
    printf "execucao mais longa.....: %d min %02d s (%s)\n", max_run/60, max_run%60, max_run_job
    printf "quantos esperaram.......: %d de %d\n", esperaram+0, n
    if (timeouts > 0) printf "TIMEOUTS (exit 75)......: %d  <- nao executaram, precisam reexecutar\n", timeouts
  }
' "$LOG"
