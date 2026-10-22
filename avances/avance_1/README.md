<!-- markdownlint-disable MD013 -->

# Avance 1

## Requisitos del avance

### Resumen

El flujo base se ejecutó completo y se obtuvieron los siguientes resultados.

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

Ahora, el hold se muestra por escenario.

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

El diseño organiza las memorias en dos filas de cuatro, posicionadas en cada esquina, dejando una región central para la lógica.
El core configurado para esta corrida mide 185.040 x 161.112 µm y el die 215.04 x 191.352 µm.

| Especificación                    | Baseline  |   Actual   | Requerimiento | Estado    |
| :-------------------------------- | :-------: | :--------: | :-----------: | :-------- |
| Violaciones de hold               |    245    |    192     |       0       | No cumple |
| Violaciones de setup              |     0     |     2      |       0       | No cumple |
| SRAM correctamente implementadas  |     8     |     8      |       8       | Cumple    |
| IR drop VDD                       | 24.362 mV | 19.861 mV  |    < 20 mV    | Cumple    |
| IR drop VSS                       | 24.386 mV | 18.780 mV  |    < 20 mV    | Cumple    |
| Utilización                       |   2.17%   |   42.47%   |     > 40%     | Cumple    |
| Consumo de potencia               |  2.91 mW  | 14.4000 mW |    < 4 mW     | No cumple |
| Período del reloj                 |   20 ns   |    4 ns    |    < 5 ns     | Cumple    |
| Violaciones de enrutamiento (DRC) |    47     |    226     |     < 80      | No cumple |

#### Período

La corrida usa un período de reloj de 4 ns.
En Design Compiler (DC), el WNS de setup fue 0 ns, sin caminos con violaciones de setup.
Se reportaron 3962 caminos con violación de hold y un área total de celdas de 9211.995899 µm².
Tras la implementación física, el peor slack de setup fue −0.01 ns y quedaron dos caminos con violación de setup, además de 192 violaciones de hold.

#### Floorplan

Las ocho SRAM `MEMIP1RW512x8` están distribuidas en dos filas de cuatro.
La lógica se ubica principalmente en el canal central entre las filas.
Las macros quedaron colocadas y fijas en el resultado final.

| Aspecto           | Configuración                        |
| :---------------- | :----------------------------------- |
| Die               | 215.04 x 191.352 µm                  |
| Core              | 185.040 x 161.112 µm                 |
| Distribución SRAM | 2 filas, 4 macros por fila           |
| Macros SRAM       | 8 `MEMIP1RW512x8`, colocadas y fijas |
| Utilización       | 42.47%                               |

|     ![Diseño importado](images/brandon/01_imported.png)      |
| :----------------------------------------------------------: |
| _Figura: Diseño importado antes de establecer el floorplan._ |

|               ![Floorplan](images/brandon/02_post_floorplan.png)               |
| :----------------------------------------------------------------------------: |
| _Figura: Floorplan con las SRAM en dos filas y la lógica en el canal central._ |

#### IR drop

El análisis reporta máximos de 19.861 mV para VDD y 18.780 mV para VSS; ambos cumplen el límite de 20 mV.
El cálculo de IR drop usó un presupuesto de potencia de 10 mW.
Este presupuesto es el estímulo del análisis de la red y no representa el consumo total medido del diseño.

| Red | IR drop máximo | Requerimiento | Estado |
| :-- | :------------: | :-----------: | :----: |
| VDD |   19.861 mV    |    < 20 mV    | Cumple |
| VSS |   18.780 mV    |    < 20 mV    | Cumple |

| ![Powerplan](images/brandon/03_post_powerplan.png)  |
| :-------------------------------------------------: |
| _Figura: Red de alimentación después de powerplan._ |

#### Placement y árbol de reloj

La utilización final fue 42.47%, superior al mínimo de 40%.
La etapa de placement mantiene las ocho macros SRAM fijas y distribuye las celdas estándar en el espacio disponible.

| ![Placement](images/brandon/04_post_place.png)  |
| :---------------------------------------------: |
| _Figura: Celdas estándar después de placement._ |

|           ![CTS](images/brandon/05_post_cts.png)            |
| :---------------------------------------------------------: |
| _Figura: Diseño después de la síntesis del árbol de reloj._ |

#### Routing y resultado final

El routing terminó con 226 violaciones DRC, no cumpliendo el máximo permitido de 80.
El reporte indica cero redes abiertas.
El setup presenta dos caminos violatorios y el peor slack es −0.01 ns; el conteo final de violaciones de hold es 192.

| ![Routing](images/brandon/06_post_route.png) |
| :------------------------------------------: |
|  _Figura: Diseño después del enrutamiento._  |

| ![Layout final](images/brandon/07_post_eco.png) |
| :---------------------------------------------: |
| _Figura: Layout final después de la etapa ECO._ |

#### Potencia

La potencia total reportada en ICC2 fue 14.4 mW, por encima del límite de 4 mW.
El bloque `u_data_sram` representa 86.18% del total, por lo que las SRAM son la principal contribución al consumo en esta corrida.

| Elemento         | Potencia aproximada | Fracción |
| :--------------- | :-----------------: | :------: |
| Potencia total   |      14.40 mW       |   100%   |
| `u_data_sram`    |      12.41 mW       |  86.18%  |
| Resto del diseño |       1.99 mW       |  13.82%  |

### Luis Diego Ramírez Leitón

El objetivo fue medir el efecto de bajar el período a 4 ns y reducir el core, sin cambiar la posición de las SRAM (colocadas por ICC2) ni los offsets.

| Especificación                    | Baseline  |   Actual   | Requerimiento | Estado    |
| :-------------------------------- | :-------: | :--------: | :-----------: | :-------- |
| Violaciones de hold               |    245    |    225     |       0       | No cumple |
| Violaciones de setup              |     0     |     3      |       0       | No cumple |
| SRAM correctamente implementadas  |     8     |     8      |       8       | Cumple    |
| IR drop VDD                       | 24.362 mV | 28.816 mV  |    < 20 mV    | No cumple |
| IR drop VSS                       | 24.386 mV | 26.030 mV  |    < 20 mV    | No cumple |
| Utilización                       |   2.17%   |   7.89%    |     > 40%     | No cumple |
| Consumo de potencia               |  2.91 mW  |  14.4 mW   |    < 4 mW     | No cumple |
| Período del reloj                 |   20 ns   |    4 ns    |    < 5 ns     | Cumple    |
| Violaciones de enrutamiento (DRC) |    47     |     97     |     < 80      | No cumple |

#### Período

Se cambió `CLOCK_PERIOD_NS` de 20 a 4 ns.
En Design Compiler (DC), el WNS de setup fue 0 ns, sin caminos con violación de setup.
Se reportaron 3962 caminos con violación de hold y un área total de celdas de 9211.996 µm².

Tras la implementación física con ICC2, quedaron 3 violaciones de setup con un peor slack de −0.04 ns, además de 225 violaciones de hold.
La potencia subió de 2.91 a 14.4 mW.
El siguiente paso es probar un período de 5 ns y revisar el camino crítico.

#### Floorplan

| Aspecto     | Baseline         | Actual           |
| :---------- | :--------------- | :--------------- |
| Core (config) | 300 x 260.064 µm | 192.0 x 168.0 µm |
| Offsets     | 15.000 / 15.120  | 15.000 / 15.120  |
| SRAM        | Automático       | Automático       |

La utilización subió de 2.17% a 7.89% solo por hacer pequeño el core. Con las SRAM ocupando 23 111 µm² y 1 050 µm² de keepouts, aún queda mucha capacidad libre. Las otras rutas superaron el 40% con SRAM manuales y blockages, así que ese es el siguiente paso.

#### IR drop

El IR drop fue de 28.816 mV en VDD y 26.030 mV en VSS (presupuesto de 10 mW), peor que el baseline. 

#### Routing

El DRC subió de 47 a 97 por la mayor densidad en un core más pequeño. Falta revisar los reportes para ver qué tipos de violación aumentaron.

### Daniel Sáenz Obando

El objetivo fue reducir el core y ordenar las SRAM.
El floorplan diseñado tiene una columna central de lógica.
Luego se agregaron pads virtuales para el IR drop y ECO dirigidos para setup y hold.
Los resultados son de la última ejecución completa del flujo.

| Especificación                   | Baseline  | Actual    | Requerimiento | Estado    |
| :------------------------------- | :-------- | :-------- | :-----------: | :-------- |
| Violaciones de hold              | 245       | 129       |       0       | No cumple |
| Violaciones de setup             | 0         | 0         |       0       | Cumple    |
| SRAM correctamente implementadas | 8         | 8         |       8       | Cumple    |
| IR drop VDD                      | 24.362 mV | 10.428 mV |    < 20 mV    | Cumple    |
| IR drop VSS                      | 24.386 mV | 9.653 mV  |    < 20 mV    | Cumple    |
| Utilización                      | 2.17%     | 43.82%    |     > 40%     | Cumple    |
| Consumo de potencia              | 2.91 mW   | 11.5 mW   |    < 4 mW     | No cumple |
| Período del reloj                | 20 ns     | 5 ns      |    < 5 ns     | Cumple    |
| Violaciones de enrutamiento      | 47        | 4         |     < 80      | Cumple    |

De las 129 violaciones de hold, 128 son de arcos internos de las SRAM.

#### Período

| Aspecto   | Detalle                                      |
| :-------- | :------------------------------------------- |
| Cambio    | `CLOCK_PERIOD_NS` con 10, 5, 4 y 3 ns        |
| Hipótesis | DC ajusta la lógica y cumple timing          |
| Resultado | 0 violaciones de setup en todos los períodos |
| Decisión  | Se pasa a ICC2 con 5 ns                      |

El principal problema de subir el período es que la potencia estimada por DC sube de 3.97 mW a 20 ns hasta 25.87 mW a 3 ns.

#### Floorplan

El floorplan concentró la mayor parte del trabajo y se hicieron tres iteraciones.

| Iteración      | Cambio                          | Resultado                   | Causa                                       |
| :------------- | :------------------------------ | :-------------------------- | :------------------------------------------ |
| Core corregido | SRAM en 2 filas                 | 2675 sin VDD                | Tiras dentro del halo sin `ME1`             |
| Franja         | Lógica entre filas              | 1876 sin VDD y 8152 sin VSS | Solo llegó una red                          |
| Columna        | Lógica entre bancos y blockages | 0 sin VDD ni VSS            | Caben ambas redes y no hay celdas sin `ME1` |

> [!IMPORTANT]
> `ME1` es la capa que lleva VDD y VSS a las filas de celdas.
> Alrededor de cada SRAM, `powerplan.tcl` deja 5 µm sin esas líneas.
> La columna mide 20.16 µm, que resultan de 5 µm de halo por lado más 10.16 µm para la alimentación.
> El pitch de `ME1` es 10.032 µm, por lo que ese ancho queda justo para una línea de cada red.
> Además, se agregaron 10 _hard blockages_ en los canales entre SRAM, los bordes y las franjas superior e inferior.
> Esas zonas no tienen líneas `ME1`, así que los blockages impiden que el placement ponga celdas ahí.

| Aspecto                     | SRAM en 2 filas  | Franja horizontal   | Actual                 |
| :-------------------------- | :--------------- | :------------------ | :--------------------- |
| Core                        | 180.5 x 153.6 µm | 180.7 x 179.8 µm    | 193.9 x 153.6 µm       |
| Zona de lógica              | Tiras de 3-8 µm  | 19.6 µm entre filas | 20.2 µm entre columnas |
| Celdas sin VDD/VSS          | 2675/2568        | 1876/8152           | 0/0                    |
| Violaciones de enrutamiento | 4 833            | –                   | 4                      |
| Utilización                 | 43.25%           | –                   | 43.82%                 |

| ![Floorplan actual](images/daniel/02_post_floorplan.png) |
| :------------------------------------------------------: |
|     _Figura: Floorplan actual tras `floorplan.tcl`._     |

| ![Layout final actual](images/daniel/07_post_eco.png) |
| :---------------------------------------------------: |
|       _Figura: Layout final actual tras el ECO._      |

#### IR drop

| Aspecto   | Detalle                                                    |
| :-------- | :--------------------------------------------------------- |
| Problema  | Con un pad por red, 20.721 mV en VDD y 19.017 mV en VSS    |
| Causa     | El máximo está sobre las SRAM inferiores                   |
| Cambio    | Un pad VDD y uno VSS en el punto medio del anillo inferior |
| Resultado | 10.428 mV en VDD y 9.653 mV en VSS                         |

Las SRAM consumen el 93% de la corriente y la mitad está en la fila inferior.

> [!NOTE]
> El IR drop depende del presupuesto de potencia (10 mW en el código).

#### ECO

| Aspecto   | Setup                                          | Hold                                                       |
| :-------- | :--------------------------------------------- | :--------------------------------------------------------- |
| Problema  | 2 rutas `reg2out` con -0.00 ns en slow         | 208 de hasta -0.03 ns, 80 en celdas estándar               |
| Causa     | Ruta de aprox. 82 celdas, casi todas SHT       | `route_opt` no termina de corregirlas                      |
| Cambio    | Celdas SHT y HVT de las rutas críticas a RVT   | Celda de retardo antes de cada pin D (con margen de setup) |
| Resultado | 126 celdas cambiadas y peor slack de +0.026 ns | 84 celdas insertadas y 0 violaciones en celdas estándar    |

El detalle más importante es que 128 violaciones de hold son de las SRAM y no se pueden corregir con celdas antes de un pin D.

#### Potencia

A 5 ns la potencia es de 11.5 mW.
`u_data_sram` consume 9.95 mW, el 86% del total de potencia en la prueba.

A continuación se comparan las potencias consumidas en las pruebas principales.

| Período | Potencia total | `u_data_sram` |
| :------ | :------------: | :-----------: |
| 20 ns   |    2.91 mW     |    2.51 mW    |
| 5 ns    |    11.5 mW     |    9.95 mW    |

### José Manuel Solís Quesada

El objetivo fue reducir las dimensiones del core y organizar manualmente las ocho SRAM para dejar una columna central destinada a la lógica.

El floorplan diseñado utiliza dos grupos laterales de memorias, con cuatro SRAM a cada lado.

| Especificación                    | Obtenido  | Requerimiento | Estado    |
| :-------------------------------- | :-------- | :-----------: | :-------- |
| Violaciones de hold               | 250       |       0       | No cumple |
| Violaciones de setup              | 0         |       0       | Cumple    |
| SRAM correctamente implementadas  | 8         |       8       | Cumple    |
| IR drop VDD                       | 24.127 mV |    < 20 mV    | No cumple |
| IR drop VSS                       | 23.212 mV |    < 20 mV    | No cumple |
| Utilización                       | 11.16%    |     > 40%     | No cumple |
| Consumo de potencia               | 11.5 mW   |    < 4 mW     | No cumple |
| Período del reloj                 | 5 ns      |    < 5 ns     | No cumple |
| Violaciones de enrutamiento (DRC) | 10        |     < 80      | Cumple    |

#### Período

Se utilizó un período de reloj de 5 ns para evaluar el comportamiento de la implementación física.

| Aspecto   | Detalle                                                  |
| :-------- | :------------------------------------------------------- |
| Cambio    | `CLOCK_PERIOD_NS` configurado en 5 ns                    |
| Hipótesis | Un período menor permite evaluar restricciones exigentes |
| Resultado | 0 violaciones de setup y 250 violaciones de hold en ICC2 |
| Decisión  | Mantener 5 ns temporalmente para evaluar el floorplan    |

En la etapa de síntesis con Design Compiler, se obtuvo un WNS de setup de 0 ns y ninguna violación de setup.
Sin embargo, se reportaron 3965 caminos con violaciones de hold.

Después de la implementación física con ICC2, las violaciones de hold se redujeron a 250, manteniendo cero violaciones de setup.

Aunque no existen violaciones de setup, el período de 5 ns todavía no cumple el requerimiento, ya que este exige un valor estrictamente menor que 5 ns.

#### Floorplan

El floorplan concentró la mayor parte del trabajo.
Se realizaron ajustes en las dimensiones del core, las coordenadas de las SRAM y las restricciones de placement.

Se implementó una distribución manual de ocho SRAM en dos filas y cuatro columnas.
Las memorias se organizaron en dos grupos laterales, dejando un canal central para la colocación de lógica.

| Aspecto                   | Configuración                      |
| :------------------------ | :--------------------------------- |
| Ancho del core            | 181.872 µm                         |
| Alto del core             | 151.872 µm                         |
| Distribución de SRAM      | 2 filas y 4 columnas               |
| Coordenadas X             | 1.176, 43.512, 98.184, 140.520 µm  |
| Coordenadas Y             | 1.680, 78.456 µm                   |
| Orientación               | `MY MY R0 R0`                      |
| Región destinada a lógica | Canal central entre grupos de SRAM |

Las memorias se fijaron mediante `set_cell_location`, utilizando coordenadas relativas al core y sumando los offsets correspondientes.

Se probaron bloqueos de colocación (`hard blockages`) en los canales estrechos entre SRAM.
Sin embargo, estas pruebas produjeron errores durante `create_placement_blockage`, por lo que se decidió mantener la colocación manual sin esos bloqueos adicionales.

| Iteración             | Cambio                            | Resultado                             |
| :-------------------- | :-------------------------------- | :------------------------------------ |
| Distribución inicial  | SRAM organizadas en dos filas     | Lógica concentrada en regiones libres |
| Ajuste de dimensiones | Reducción del core                | Menor área física disponible          |
| Blockages manuales    | Restricciones entre SRAM          | Error en `create_placement_blockage`  |
| Distribución final    | SRAM fijas sin blockages añadidos | Flujo completo con 10 DRC             |

> [!IMPORTANT]
> El canal central permite concentrar parte de la lógica entre los grupos de SRAM.
> Sin embargo, las imágenes de placement muestran que las celdas estándar se concentran principalmente hacia la parte superior del canal.
>
> La utilización obtenida fue de 11.16%, todavía por debajo del mínimo requerido de 40%.

|       ![Diseño importado](images/jose/01_imported.png)       |
| :----------------------------------------------------------: |
| _Figura: Diseño importado antes de establecer el floorplan._ |

|     ![Floorplan manual](images/jose/02_post_floorplan.png)      |
| :-------------------------------------------------------------: |
| _Figura: Floorplan con las ocho SRAM distribuidas manualmente._ |

|        ![Powerplan](images/jose/03_post_powerplan.png)        |
| :-----------------------------------------------------------: |
| _Figura: Red de alimentación generada alrededor de las SRAM._ |

|      ![Placement](images/jose/04_post_place.png)       |
| :----------------------------------------------------: |
| _Figura: Distribución de lógica después de placement._ |

|                 ![CTS](images/jose/05_post_cts.png)                 |
| :-----------------------------------------------------------------: |
| _Figura: Implementación después de la síntesis del árbol de reloj._ |

|     ![Routing](images/jose/06_post_route.png)      |
| :------------------------------------------------: |
| _Figura: Implementación después del enrutamiento._ |

|  ![Layout final](images/jose/07_post_eco.png)   |
| :---------------------------------------------: |
| _Figura: Layout final después de la etapa ECO._ |

#### IR drop

El análisis de caída de tensión se realizó utilizando un presupuesto de potencia de 10 mW.

| Red | IR drop obtenido | Requerimiento | Estado    |
| :-- | :--------------- | :-----------: | :-------- |
| VDD | 24.127 mV        |    < 20 mV    | No cumple |
| VSS | 23.212 mV        |    < 20 mV    | No cumple |

Ambas redes presentan caídas de tensión superiores al límite permitido.

La disposición de las SRAM y la distribución de las celdas estándar pueden influir en la demanda de corriente y en las rutas de alimentación, por lo que es necesario continuar evaluando la relación entre el floorplan y la red de potencia.

#### Potencia

Con un período de reloj de 5 ns, la potencia total reportada fue de 11.5 mW, superando el límite de 4 mW.

El bloque `u_data_sram` representa la mayor parte del consumo.

| Elemento         | Potencia |
| :--------------- | :------: |
| Potencia total   | 11.50 mW |
| `u_data_sram`    | 9.95 mW  |
| Resto del diseño | 1.55 mW  |

La potencia de las SRAM representa aproximadamente el 86.5% del consumo total.

Esto indica que modificar únicamente las dimensiones del core o la posición de las memorias no garantiza una reducción suficiente de potencia.

### Comparación entre rutas

| Ruta        | Período | Utilización | Potencia | Hold | Setup | IR drop | DRC |
| :---------- | :-----: | :---------: | :------: | :--: | :---: | :-----: | :-: |
| Baseline    |  20 ns  |    2.17%    | 2.91 mW  | 245  |   0   | 24.4 mV | 47  |
| Brandon     |  4 ns   |   42.47%    | 14.4 mW  | 192  |   2   | 19.9 mV | 226 |
| Luis Diego  |  4 ns   |    7.89%    | 14.4 mW  | 225  |   3   | 28.8 mV |  97 |
| Daniel      |  5 ns   |   43.82%    | 11.5 mW  | 129  |   0   | 10.4 mV |  4  |
| José Manuel |  5 ns   |   11.16%    | 11.5 mW  | 250  |   0   | 24.1 mV | 10  |

<!-- markdownlint-enable MD013 -->
