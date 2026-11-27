# Experimento colaborativo — Feature Engineering intrames

DMEyF 2026 — Grupo A: Pablo García-Parisi y Tomás Roel.

**Pregunta:** ¿el Feature Engineering *intrames* (features construidas dentro del mismo mes: ratios, diferencias y sumas entre variables) mejora la ganancia del modelo frente al baseline de la cátedra?

- **H1:** baseline + todas las FE intrames supera al baseline.
- **H2:** algunos bloques de FE aportan más que otros, y un subconjunto seleccionado rinde al menos igual que usar todas.

Las FE se organizan en 11 bloques × 10 features (110), más una ampliación de 45 (Anexo B: b2, b4 y b9 × 10; b5, b7 y b8 × 5). Se nombran `fe_b<N>_<nombre>`. El FE intrames es el **único cambio** respecto del baseline y se calcula antes de los lags.

## Contenido

```
experimentos_colaborativos/
├── v1/                          versión 1: walk-forward, una primigenia, 20 semillas
│   ├── fe_intrames.ipynb
│   ├── correr.sh
│   └── configs/
│       ├── base.yaml            TODOS los parámetros comunes
│       ├── baseline.yaml        paso 1
│       ├── fe_todos.yaml        paso 2: + 110 FE
│       ├── fe_todos_ext.yaml    + 155 FE (110 + ampliación)
│       ├── bloque_01..11.yaml   paso 3: + 1 bloque + 20 canaritos + permutación
│       └── fe_seleccionadas.yaml paso 4: + 78 FE seleccionadas
└── v3/                          versión 3: 6 primigenias, ensamble suavizado, solo 202106
    ├── fe_intrames_v3.ipynb
    ├── correr_v3.sh
    ├── juntar_paralelo_v3.sh
    └── configs_v3/
        ├── base.yaml
        ├── baseline.yaml
        ├── fe_todos_ext.yaml
        ├── fe_seleccionadas.yaml
        └── fe_seleccionadas_p<P>.yaml   una primigenia por VM (corrida en paralelo)
```

Los notebooks son de **R** (kernel `ir`). Cada uno es el pipeline completo: descarga del dataset, clase ternaria, data quality, FE intrames, lags y deltas, optimización bayesiana, modelos finales, ganancia y comparación. **No se editan para correr un experimento:** todo se controla desde los YAML.

## Configs: base + override

Cada YAML de experimento hereda de `base.yaml` (`hereda: "base.yaml"`) y escribe solo lo que cambia; el notebook hace un merge profundo. Flags: `1` encendido, `0` apagado. Cada corrida guarda junto a sus resultados el `config_final.yaml` combinado y el notebook ejecutado.

| Quiero… | En el override |
|---|---|
| walk-forward 202104/05/06 (v1) | `meses.walk_forward: 1` |
| un bloque de FE | `fe_intrames.bloques.b7: 1` |
| un bloque + su ampliación | además `fe_intrames.ampliacion: 1` |
| features sueltas | `fe_intrames.features_extra: [fe_b1_ing_total, ...]` |
| canaritos + filtro (paso 3) | `pasos.canaritos: 1`, `pasos.filtro_canaritos: 1` |
| Wilcoxon contra el baseline | `pasos.comparacion: 1` |

## Versión 1

Diseño original del experimento.

- **Ventanas walk-forward** (gap de 1 mes, entrenamiento desde 201901):

  | Test | Gap | Entrenamiento |
  |---|---|---|
  | 202104 | 202103 | 201901–202102 |
  | 202105 | 202104 | 201901–202103 |
  | 202106 | 202105 | 201901–202104 |

- **Una BO por dataset** (cada experimento y cada ventana): 10 evaluaciones (6 al azar + 4 bayesianas), partición 70/30, undersampling 0,1 de los CONTINUA, métrica AUC. Se optimizan `num_iterations`, `num_leaves` y `min_sum_hessian_in_leaf`.
- **Modelos finales:** primigenia 911341, 20 semillas, cada una con su undersampling.
- **Métrica:** ganancia máxima de la curva, por semilla. Clase de entrenamiento: BAJA+1 y BAJA+2; la ganancia cuenta solo BAJA+2.
- **Comparación:** Wilcoxon pareado por semilla, por mes. Una variante supera al baseline si es significativa (p < 0,05 y mediana de diferencias > 0) en al menos 2 de los 3 meses.

| Paso | Config | Meses de test | Para qué |
|---|---|---|---|
| 1 | `baseline.yaml` | 202104/05/06 | referencia |
| 2 | `fe_todos.yaml` | 202104/05/06 | H1 |
| — | `fe_todos_ext.yaml` | 202104/05/06 | H1 con la ampliación (155 FE) |
| 3 | `bloque_01..11.yaml` | 202106 | rankear bloques (exploratorio) |
| 4 | `fe_seleccionadas.yaml` | 202104/05/06 | H2 |

**Paso 3 (filtro):** cada bloque se corre con 20 variables aleatorias ("canaritos"). Una FE pasa si su gain supera a la mediana del gain de los canaritos. También se calcula la importancia por permutación (informativa, no decide). De ahí salen las **78 FE** de `fe_seleccionadas.yaml`.

## Versión 3

Es la v1 con **un solo cambio de diseño**: en lugar de una primigenia con 20 semillas, se hace **una corrida completa por primigenia**.

| | v1 | v3 |
|---|---|---|
| Corridas | 1 primigenia (911341), 20 semillas | **6 primigenias** (911341, 727777, 773777, 775777, 777737, 787777), cada una con su BO + 10 semillas |
| Métrica | ganancia máxima por semilla | ensamble de las 10 semillas → curva de ganancia suavizada (media móvil centrada de 1001) → máximo |
| Wilcoxon | pareado por semilla, bilateral, por mes | pareado por primigenia (6 pares), unilateral (`greater`) |
| Meses de test | 202104/05/06 | solo 202106 |
| Paso 3 (bloques) | sí | no |

Todo lo demás (data quality, FE, lags, BO, undersampling, hiperparámetros) es idéntico a la v1. Con la primigenia 911341 la v3 da las mismas probabilidades que la v1.

Experimentos: `baseline`, `fe_todos_ext` (155 FE) y `fe_seleccionadas` (78 FE). Ninguno usa canaritos.

## Cómo replicar

Pensado para una VM de Google Cloud con la estructura de buckets de la materia (se usó una de 8 vCPU y 64 GB). Las rutas están en `rutas` de cada `base.yaml`: el dataset se busca (y si no está, se descarga) en `~/buckets/b1/experimentos_col/datasets/`, y las salidas van a `~/buckets/b1/experimentos_col/<rutas.outputs>/<experimento>/`.

**Requisitos:** R con IRkernel (kernel `ir`) y Jupyter. Los paquetes de R que falten se instalan solos al correr. Se recomienda `pip install papermill`; si no está, los scripts usan `jupyter nbconvert`.

Cada script corre el notebook en segundo plano (`nohup`) con el config indicado. Se lanzan desde cualquier lugar; las rutas de los configs son relativas a la carpeta de la versión.

### v1

```bash
cd v1
./correr.sh configs/baseline.yaml          # primero: es la referencia de las comparaciones
./correr.sh configs/fe_todos.yaml
./correr.sh configs/fe_todos_ext.yaml
./correr.sh configs/bloque_01.yaml         # ... hasta bloque_11
./correr.sh configs/fe_seleccionadas.yaml
tail -f ~/buckets/b1/experimentos_col/outputs/baseline/log.txt
```

### v3

```bash
cd v3
./correr_v3.sh configs_v3/baseline.yaml
./correr_v3.sh configs_v3/fe_todos_ext.yaml
./correr_v3.sh configs_v3/fe_seleccionadas.yaml
tail -f ~/buckets/b1/experimentos_col/outputs_v3/baseline/log.txt
```

Para repartir `fe_seleccionadas` entre varias VMs (una primigenia por VM): en cada una, `./correr_v3.sh configs_v3/fe_seleccionadas_p<P>.yaml`. Cuando terminan todas, en una sola VM: `./juntar_paralelo_v3.sh fe_seleccionadas`, que junta las corridas y arma `resultados.csv` sin reentrenar.

Corré las corridas de a una: cuando el `log.txt` dice `FIN`, lanzá la siguiente. **Si la VM se apaga**, relanzá el mismo comando: la BO retoma desde su log y las semillas terminadas se saltean.

### Salidas principales

| Archivo | v1 | v3 |
|---|---|---|
| `log.txt` | cada iteración de la BO y cada semilla | ídem |
| `config_final.yaml` | config combinado | ídem |
| `ganancias.csv` / `resultados.csv` | una fila por mes y semilla | una fila por primigenia (`ganancia_suave` es la métrica) |
| `wilcoxon_vs_baseline.csv`, `veredicto_vs_baseline.csv` / `wilcoxon.csv` | comparación | comparación |
| `filtro_canaritos_202106.csv`, `permutacion_202106.csv` | paso 3 | — |
