# ie0411-asic

Proyecto del diseño físico de un ASIC, para el curso IE0411: Diseño VLSI, de la
Escuela de Ingeniería Eléctrica de la Universidad de Costa Rica.

> - **Estudiantes:**
>   - Daniel Sáenz Obando
>   - Brandon Jiménez Campos
>   - Luis Diego Ramírez Leitón
>   - Jose Manuel Solís Quesada
> - **Profesor:** Erick Carvajal Barboza, PhD.
> - **Ciclo:** II–2026

Consistió en la síntesis lógica y la implementación física de un sistema con
dos procesadores ARM Cortex-M0 y ocho macros SRAM, con una biblioteca SAED de 5
nm, en Synopsys Design Compiler e IC Compiler II. El objetivo fue obtener el
menor período de reloj posible y, como segundo criterio, la menor área,
cumpliendo con los requisitos de temporización, potencia, IR drop, utilización
y enrutamiento del enunciado.

> [!IMPORTANT]
> El diseño final opera con un período de reloj de 3.835 ns en un core de
> 186.888 × 150.024 µm, con una utilización del 49.8 %.

> [!NOTE]
> El detalle del trabajo está en el [reporte](docs/report/) y la
> [presentación](docs/presentation/).

## Estructura

```
ie0411-asic/
├── scripts/        Scripts del flujo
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
git clone git@github.com:dan1elsaenz/ie0411-asic.git ~/ie0411/proyecto
cd ~/ie0411/proyecto
./install.sh
```

### En la computadora personal

Los cambios se hacen en un clone local, en cualquier ubicación:

```bash
git clone git@github.com:dan1elsaenz/ie0411-asic.git
cd ie0411-asic
./bootstrap.sh <usuario-github>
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

### Abrir un bloque en la GUI

`icc.tcl` guarda un checkpoint en la librería
`WORK/cmsdk_mcu_system_sram_top_lib` después de cada etapa. Para abrir uno en
la GUI dentro de `icc2_shell` en el directorio de `WORK/`:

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
> Cada ejecución de `icc.tcl` borra y vuelve a crear la librería, así que la
> librería es la de la última corrida. Para cambiar de bloque, `close_block` y
> luego otro `open_block`. Al terminar, `close_lib` y `exit`.
