#!/usr/bin/env bash
# =============================================================================
# Junta las corridas de un experimento v3 hecho en paralelo (una primigenia por VM) y compara.
#
#   ./juntar_paralelo_v3.sh fe_seleccionadas
#
# 1. Copia outputs_v3_paralelo/p<P>/<experimento>/corrida_<P>/ a outputs_v3/<experimento>/ (solo las terminadas,
#    sin pisar las que ya estan).
# 2. Lanza configs_v3/<experimento>.yaml: como todas las corridas estan terminadas, no entrena nada;
#    arma resultados.csv y corre el Wilcoxon (lee el dataset y calcula las FE, unos minutos).
# Correr en UNA sola VM, cuando todas las VMs terminaron.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")"
EXP="${1:?Uso: ./juntar_paralelo_v3.sh <experimento>   (ej.: fe_seleccionadas)}"
RAIZ=~/buckets/b1/experimentos_col
DESTINO="$RAIZ/outputs_v3/$EXP"
mkdir -p "$DESTINO"

faltan=0
for d in "$RAIZ"/outputs_v3_paralelo/p*/"$EXP"/corrida_*; do
  [ -d "$d" ] || continue
  c=$(basename "$d")
  if [ ! -f "$d/resultado.csv" ]; then echo "SIN TERMINAR: $d"; faltan=1; continue; fi
  if [ -e "$DESTINO/$c" ]; then echo "ya estaba:    $c"; else cp -r "$d" "$DESTINO/" && echo "copiada:      $c"; fi
done
[ "$faltan" = 0 ] || { echo "Hay corridas sin terminar: no se lanza la comparacion."; exit 1; }

bash correr_v3.sh "configs_v3/$EXP.yaml"
