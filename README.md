# ie0411-proyecto

Repositorio para el proyecto del curso IE0411: Diseño VLSI.

## Estructura

```
proyecto/
├── scripts/        Scripts del flujo
├── ci/             Scripts de integración continua
├── .githooks/      Validación de mensajes de commit
├── .gitmessage     Plantilla de mensajes de commit
├── install.sh      Preparación del ambiente de trabajo en merry
├── bootstrap.sh    Configuración del clone en la computadora personal
├── rtl/            Copia del RTL del curso
└── WORK/           Archivos generados por las herramientas
```

## Instalación

### En `merry`

El repositorio debe clonarse en `~/ie0411/proyecto`, ya que los scripts del
flujo usan esa ruta.

```bash
git clone git@github.com:dan1elsaenz/ie0411-proyecto.git ~/ie0411/proyecto
cd ~/ie0411/proyecto
./install.sh
```

### En la computadora personal

Los cambios se hacen en un clone local, en cualquier ubicación:

```bash
git clone git@github.com:dan1elsaenz/ie0411-proyecto.git
cd ie0411-proyecto
./bootstrap.sh <usuario-github>
```

> [!NOTE]
> `bootstrap.sh` activa la plantilla y la validación de mensajes de commit, y crea la rama de trabajo `<usuario-github>/dev` a partir de `main` (o la descarga si ya existe en GitHub).

## Ejecución del flujo

Las herramientas se ejecutan desde `WORK/`, de modo que todos los archivos
generados queden en ese directorio.

```bash
source /share/synopsys/source_config.sh
cd ~/ie0411/proyecto/WORK
dc_shell   -f scripts/dc/dc.tcl   | tee dc.log
icc2_shell -f scripts/icc/icc.tcl | tee icc2.log
```

### Abrir un bloque en la GUI

`icc.tcl` guarda un checkpoint en la librería `WORK/cmsdk_mcu_system_sram_top_lib` después de cada etapa.
Para abrir uno en la GUI dentro de `icc2_shell` en el directorio de `WORK/`:

```tcl
open_lib cmsdk_mcu_system_sram_top_lib
get_blocks -all
open_block cmsdk_mcu_system_sram_top_lib:cmsdk_mcu_system_sram_top_<bloque>
```

Las opciones de bloques se listan a continuación:

| Bloque             | Etapa                  |
| ------------------ | ---------------------- |
| `1_imported`       | Diseño importado de DC |
| `2_post_floorplan` | Floorplan              |
| `3_post_powerplan` | Red de potencia        |
| `4_post_place`     | Placement              |
| `5_post_cts`       | Árbol de reloj         |
| `6_post_route`     | Routing                |
| `7_post_eco`       | ECO                    |

> [!WARNING]
> Cada ejecución de `icc.tcl` borra y vuelve a crear la librería, así que la librería es la de la última corrida.
> Para cambiar de bloque, `close_block` y luego otro `open_block`.
> Al terminar, `close_lib` y `exit`.

## Ejecución remota con GitHub Actions

El workflow `flow` ejecuta el flujo en `merry`, en la cuenta de la persona que lo lanza.
Cada integrante tiene su propio runner, identificado con su usuario de GitHub.

### Configuración del runner

Se realiza una sola vez por persona, en `merry`.

1. Clonar el repositorio y ejecutar `install.sh` (ver [Instalación](#instalación)).

2. Obtener un token de registro con el administrador del repositorio.

3. Instalar y registrar el runner:

   ```bash
   ~/ie0411/proyecto/ci/setup_runner.sh <usuario-github>
   ```

   > El script solicita el token, instala la versión más reciente del runner en `~/actions-runner`, lo registra con el usuario de GitHub como etiqueta y lo mantiene activo mediante cron.

### Ramas de trabajo

Cada integrante trabaja en una rama propia, `<usuario-github>/dev`, creada a partir de `main`.
Cada experimento es un commit en esa rama:

```bash
git switch dan1elsaenz/dev  # Si ya existe
# ...
git commit -s
git push
```

> Cada corrida queda asociada al commit que la generó, por lo que el historial de la rama funciona como registro de los experimentos.

### Mensajes de commit

Los commits que modifican `scripts/` deben documentar el experimento con las secciones `Problema`, `Cambio` e `Hipótesis`:

```
feat: reduce clock period to 10 ns

Problema: el período de 20 ns está lejos del objetivo de 5 ns
Cambio: CLOCK_PERIOD_NS de 20.0 a 10.0
Hipótesis: el diseño cierra timing sin violaciones de setup
```

> [!NOTE]
> Con la configuración de `bootstrap.sh`, `git commit` abre el editor con las secciones listas para completar.
> Si falta alguna, el commit se rechaza.
> Los commits que no modifican `scripts/` no se validan.

Los cambios acumulados respecto a la configuración inicial se obtienen con:

```bash
git diff baseline -- scripts/
```

| Resultado del experimento | Acción                                                              |
| ------------------------- | ------------------------------------------------------------------- |
| No funcionó               | `git revert <commit>`: recupera la configuración anterior al commit |
| Funcionó                  | Se conserva y el siguiente experimento parte de él                  |
| Aceptado por el grupo     | Se integra a `main` mediante un PR                                  |

> [!NOTE]
> Para comparar alternativas independientes desde un mismo punto de partida, se usa una rama temporal que se elimina al terminar.

### Uso

En _Actions > flow > Run workflow_, seleccionar la rama y la etapa:

| Etapa   | Descripción                                                      |
| ------- | ---------------------------------------------------------------- |
| `check` | Verifica el runner y el ambiente de Synopsys, sin usar licencias |
| `dc`    | Síntesis lógica                                                  |
| `place` | DC y ICC2 hasta placement                                        |
| `full`  | Síntesis lógica, implementación física e IR drop (DC + ICC2)     |

El campo opcional `descripcion` define el nombre de la corrida en la lista de Actions, por ejemplo `[dc] E1 período 5 ns`.
Si se deja vacío, se usa el nombre de la rama.

> [!NOTE]
> Al finalizar, la página de la corrida muestra un resumen con las métricas de la Tabla 1 del enunciado.
> Ese mismo resumen (`resumen.md`), los reportes y los logs quedan disponibles como artifact durante 14 días.

### Consideraciones

- El workflow deja `~/ie0411/proyecto` en el commit de la corrida (HEAD
  separado). Para volver a una rama: `git switch <rama>`.
- Si en `merry` tiene cambios sin commit (por ejemplo, trabajo local en el servidor), la corrida se detiene sin modificarlos.
- `WORK/runs.tsv` registra cada corrida con su fecha, commit, rama, etapa,
  estado y directorio de reportes.
