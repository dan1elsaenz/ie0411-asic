# ie0411-proyecto

Repositorio para el proyecto del curso IE0411: Diseño VLSI.

## Estructura

```
proyecto/
├── scripts/        Scripts del flujo (DC e ICC2)
├── ci/             Scripts de integración continua
├── install.sh      Preparación del ambiente de trabajo
├── rtl/            Copia del RTL del curso (no versionada)
└── WORK/           Archivos generados por las herramientas (no versionada)
```

## Instalación

El repositorio debe clonarse en `~/ie0411/proyecto`, ya que los scripts del
flujo usan esa ruta.

```bash
git clone git@github.com:dan1elsaenz/ie0411-proyecto.git ~/ie0411/proyecto
cd ~/ie0411/proyecto
./install.sh
```

## Ejecución del flujo

Las herramientas se ejecutan desde `WORK/`, de modo que todos los archivos
generados queden en ese directorio.

```bash
source /share/synopsys/source_config.sh
cd ~/ie0411/proyecto/WORK
dc_shell   -f scripts/dc/dc.tcl   | tee dc.log
icc2_shell -f scripts/icc/icc.tcl | tee icc2.log
```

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

Cada experimento se desarrolla en una rama propia, creada a partir de `main`, con el formato `<usuario-github>/<experimento>`:

```bash
git switch main && git pull
git switch -c dan1elsaenz/periodo-10ns
git commit -s -m "feat: reduce clock period to 10 ns"
git push
```

> [!NOTE]
> Los cambios se hacen en la máquina local y se integran a `main` mediante un PR únicamente si fueron aceptados por el grupo.

### Uso

En _Actions > flow > Run workflow_, seleccionar la rama y la etapa:

| Etapa   | Descripción                                                      |
| ------- | ---------------------------------------------------------------- |
| `check` | Verifica el runner y el ambiente de Synopsys, sin usar licencias |
| `dc`    | Síntesis lógica                                                  |
| `full`  | Síntesis lógica e implementación física (DC + ICC2)              |

> [!NOTE]
> Al finalizar, la página de la corrida muestra un resumen con las métricas de la Tabla 1 del enunciado.
> Ese mismo resumen (`resumen.md`), los reportes y los logs quedan disponibles como artifact durante 14 días.

### Consideraciones

- El workflow deja `~/ie0411/proyecto` en el commit de la corrida (HEAD
  separado). Para volver a una rama: `git switch <rama>`.
- Si el clone tiene cambios sin commit, la corrida se detiene sin modificarlos.
- `WORK/runs.tsv` registra cada corrida con su fecha, commit, rama, etapa,
  estado y directorio de reportes.
