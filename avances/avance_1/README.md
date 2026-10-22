# Avance 1

## Requisitos del avance

### Resumen

El flujo base se ejecutó completo y se obtuvieron los siguientes resultados:

| Especificación                   | Obtenido | Requerimiento |  Estado   |
| :------------------------------- | :------- | :-----------: | :-------: |
| Violaciones de hold              | 245      |       0       | No cumple |
| Violaciones de setup             | 0        |       0       |  Cumple   |
| SRAM correctamente implementadas | 8        |       8       |  Cumple   |
| IR drop VDD                      | 24.4 mV  |    < 20 mV    | No cumple |
| IR drop VSS                      | 24.4 mV  |    < 20 mV    | No cumple |
| Utilización                      | 2.17%    |     > 40%     | No cumple |
| Consumo de potencia              | 2.91 mW  |    < 4 mW     |  Cumple   |
| Período del reloj                | 20 ns    |    < 5 ns     | No cumple |
| Violaciones de enrutamiento      | 47       |     < 80      |  Cumple   |

### Flujo

#### Alcance del diseño

| Elemento   | Descripción                               |
| :--------- | :---------------------------------------- |
| Sistema    | Dual-core Cortex-M0 con periféricos CMSDK |
| Memoria    | 8 macros `MEMIP1RW512x8`                  |
| Tecnología | SAED05                                    |

#### Etapas del flujo

```mermaid
flowchart TD
    RTL[RTL] --> DC["dc.tcl<br/>Síntesis"]
    DC --> FP

    subgraph ICC ["icc.tcl"]
        direction TB
        FP[floorplan] --> PP[powerplan]
        PP --> PL[placement]
        PL --> CTS[CTS]
        CTS --> RT[routing]
        RT --> ECO[ECO]
    end

    ECO --> REP[reportes]
    ECO -.-> IR["ir_drop.tcl"]
    IR -.-> REP
```

#### Esquinas y escenarios

| Escenario   | Voltaje |   RC    |
| :---------- | :-----: | :-----: |
| `func_tt`   | 0.75 V  | Nominal |
| `func_slow` | 0.675 V | Máximo  |
| `func_fast` | 0.825 V | Mínimo  |

> [!NOTE]
>
> - DC sintetiza en TT.
> - El escenario `func_tt` se usa para los reportes de utilización, QoR y potencia.

### Resultados del baseline

#### Síntesis lógica

| Métrica        | Valor                    |
| :------------- | :----------------------- |
| Período        | 20 ns                    |
| WNS            | 0                        |
| Área de celdas | 9 205 µm²                |
| Celdas SHT     | 99.66%                   |
| Hold pre-CTS   | -0.043 ns en 3 969 rutas |

- El peor `reg2reg` tarda 4.45 ns y pasa por un sumador _ripple-carry_.
- A 20 ns, DC no usa un sumador rápido ni celdas de menor Vt.

#### Floorplan y SRAM

| Elemento | Valor                      |
| :------- | :------------------------- |
| Die      | 360 x 320.5 µm             |
| Core     | 330 x 290.3 µm             |
| SRAM     | 8 macros de 40.2 x 71.7 µm |
| Pines    | 319                        |

- Las 8 SRAM se colocaron de forma automática por el centro del core.
- Quedaron mezcladas y las orientaciones son arbitrarias.
- Las 126 entradas están en el borde superior y las 191 salidas en el inferior.
- Cada ruta de entrada a salida cruza toda la altura del die.

> [!WARNING]
> `floorplan.tcl` pasa el tamaño del die a `-boundary`, ICC2 las toma como el core.
> Por eso el core real mide 330 x 290 µm y no los 300 x 260 µm de la configuración.
> Esto equivale a menor utilización de lo previsto.

| ![Floorplan del baseline](images/02_post_floorplan.png) |
| :-----------------------------------------------------: |
|            _Figura: Floorplan del baseline._            |

#### Power plan e IR drop

- La red PG tiene 23 errores de DRC.
- Hay 493 cables flotantes en VDD y 218 en VSS.

| Red | IR drop máximo |
| :-- | :------------- |
| VDD | 24.362 mV      |
| VSS | 24.386 mV      |

Fuente: `ir_drop.rpt`.

- El análisis usa el escenario `func_tt`, 0.75 V y un presupuesto de 10 mW.
- Hay un solo pad virtual por red, en el borde superior del anillo.
- El máximo ocurre en la capa ME8, lejos del pad y cerca del borde inferior.

| ![Red PG del baseline](images/03_post_powerplan.png) |
| :--------------------------------------------------: |
|            _Figura: Red PG del baseline._            |

#### Placement y utilización

| Métrica           | Valor      |
| :---------------- | :--------- |
| Área del core     | 95 800 µm² |
| Macros y keepouts | 24 271 µm² |
| Celdas            | 1 552 µm²  |
| **Utilización**   | **2.17%**  |

Fuente: `placement_utilization.rpt`.

- Como el mínimo exigido es 40%, hay que reducir el core.
- Además, el área de celdas crecerá al bajar el período.

| ![Placement del baseline](images/04_post_place.png) |
| :-------------------------------------------------: |
|          _Figura: Placement del baseline._          |

#### Síntesis del árbol de reloj

| Reloj     | Skew en la esquina lenta |
| :-------- | :----------------------: |
| `HCLK`    |         0.08 ns          |
| Los demás |       0.01-0.04 ns       |

Fuente: `clock_skew_final.rpt`.

- No se definieron reglas de _routing_ para el reloj.
- `clock_opt` agregó aprox. 8900 celdas para corregir hold.
- El diseño tiene 13271 buffers e inversores (DC tenía 4671).

#### Routing

| Métrica            | Valor      |
| :----------------- | :--------- |
| Violaciones de DRC | 47         |
| Redes abiertas     | 0          |
| Longitud de cable  | 188 925 µm |

| Tipo de violación     | Cantidad |
| :-------------------- | :------: |
| Polygon not rectangle |    21    |
| Color conflict        |    14    |
| Off-grid              |    6     |
| Short                 |    5     |
| Via-cut spacing       |    1     |

Fuente: `routes.rpt`.

#### Temporización post-routing

El setup no tiene violaciones.

| Grupo          |   Slow   |  TT   | Fast  |
| :------------- | :------: | :---: | :---: |
| **`in2out`**   | **0.80** | 1.07  | 1.25  |
| `reg2out`      |   5.30   | 6.41  | 7.18  |
| `in2reg`       |   6.90   | 7.13  | 7.30  |
| `HCLK reg2reg` |  14.32   | 15.79 | 16.75 |
| `DCLK`         |  16.11   | 17.02 | 17.66 |

Fuente: `post_route_qor.rpt`.

- El grupo `in2out` tiene el menor margen.
- Específicamente, el peor setup es la ruta `flash_hreadyout` -> `HADDR[11]`.

Ahora, el hold se muestra por escenario:

| Escenario   | Violaciones                 |
| :---------- | :-------------------------- |
| `func_fast` | 146 en `HCLK` y 35 en otros |
| `func_tt`   | 64 en `HCLK`                |
| **Total**   | 245                         |

Fuente: `post_route_qor.rpt`.

- La peor ruta es una interna de la SRAM `u_sram_b0_l3`, de `CE` a `O[6]`.
- El clk-to-Q es 0.04 ns, contra un hold de 0.01 ns más 0.05 ns de uncertainty.

#### Potencia

| Componente  |  Valor   |
| :---------- | :------: |
| Interna     | 2.76 mW  |
| Conmutación | 0.115 mW |
| Fuga        | 0.036 mW |
| **Total**   | 2.91 mW  |

Fuente: `power.rpt`.

- La instancia `u_data_sram` consume 2.51 mW, el 86% del total.
- La lógica consume 0.39 mW.

#### Resultado final del flujo

| ![Layout final del baseline](images/07_post_eco.png) |
| :--------------------------------------------------: |
|   _Figura: Layout final del baseline tras el ECO._   |

---

## Experimentos adicionales

### Brandon Jiménez Campos

Pendiente

### Luis Diego Ramírez Leitón

Pendiente

### Daniel Sáenz Obando

Pendiente

### José Manuel Solís Quesada

Pendiente

### Comparación entre rutas

| Ruta        | Período | Utilización | Potencia | Hold | IR drop |
| :---------- | :-----: | :---------: | :------: | :--: | :-----: |
| Baseline    |  20 ns  |    2.17%    | 2.91 mW  | 245  | 24.4 mV |
| Brandon     |         |             |          |      |         |
| Luis Diego  |         |             |          |      |         |
| Daniel      |         |             |          |      |         |
| José Manuel |         |             |          |      |         |
