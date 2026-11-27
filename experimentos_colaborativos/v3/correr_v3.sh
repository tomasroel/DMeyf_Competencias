#!/usr/bin/env bash
# =============================================================================
# Corre el notebook con un config, en segundo plano (sigue aunque se cierre la terminal o el browser).
#
#   ./correr_v3.sh configs_v3/baseline.yaml
#
# Deja en la carpeta del experimento:
#   notebook_<fecha>.ipynb   el notebook ejecutado, con todas sus salidas
#   consola_<fecha>.log      la salida cruda del proceso (para ver errores)
#   log.txt                  el log del experimento (tail -f para monitorear)
#
# Si la VM se apaga a mitad de camino: volver a lanzar el MISMO comando. Sigue donde quedo.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")"

CONFIG="${1:?Uso: ./correr_v3.sh configs_v3/<archivo>.yaml}"
[ -f "$CONFIG" ] || { echo "No existe $CONFIG"; exit 1; }
CONFIG="$(realpath "$CONFIG")"

# carpeta del experimento: <rutas.raiz>/<rutas.outputs>/<experimento.nombre> del config combinado
DIR_EXP=$(Rscript -e '
  leer <- function(a) { o <- yaml::read_yaml(a)
    if (!is.null(o$hereda)) { b <- o$hereda; if (!grepl("^(/|~)", b)) b <- file.path(dirname(a), b)
      o$hereda <- NULL; o <- modifyList(leer(b), o) }
    o }
  o <- leer(commandArgs(TRUE)[1])
  cat(path.expand(file.path(o$rutas$raiz, o$rutas$outputs, o$experimento$nombre)))' "$CONFIG")
mkdir -p "$DIR_EXP"

TS=$(date +%Y%m%d_%H%M%S)
CONSOLA="$DIR_EXP/consola_$TS.log"
export CONFIG_PATH="$CONFIG"

if command -v papermill >/dev/null 2>&1; then
  # papermill graba el notebook despues de cada celda: se puede abrir mientras corre
  nohup papermill fe_intrames_v3.ipynb "$DIR_EXP/notebook_$TS.ipynb" -k ir \
    -p config_path "$CONFIG" --log-output --request-save-on-cell-execute > "$CONSOLA" 2>&1 &
else
  echo "papermill no esta instalado (pip install papermill). Uso jupyter nbconvert:"
  echo "el notebook ejecutado se graba recien al terminar; mientras tanto mirar log.txt"
  nohup jupyter nbconvert --to notebook --execute fe_intrames_v3.ipynb \
    --ExecutePreprocessor.timeout=-1 --ExecutePreprocessor.kernel_name=ir \
    --output-dir "$DIR_EXP" --output "notebook_$TS" > "$CONSOLA" 2>&1 &
fi

echo "Corriendo (PID $!): $CONFIG"
echo "Carpeta:    $DIR_EXP"
echo "Monitorear: tail -f \"$DIR_EXP/log.txt\""
echo "Errores:    tail -f \"$CONSOLA\""
