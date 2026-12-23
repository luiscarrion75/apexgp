# 🏎️ Apex GP

**Un juego de carreras para celular que funciona incluso sin internet.**

> Partí de la base de un compañero, con autorización del ingeniero.

Eliges un piloto y un circuito, corres una vuelta en 3D y compites por el mejor tiempo.

| Elige tu piloto | Corre la vuelta | Mira tu posición |
|:---:|:---:|:---:|
| <img src="arte/app_auto.png" alt="Pantalla con el auto" width="220"> | <img src="arte/app_circuito.png" alt="Pantalla con el circuito" width="220"> | <img src="arte/app_clasificacion.png" alt="Pantalla de clasificación" width="220"> |

## 1. Cómo funciona el juego

1. **Eliges** uno de los 12 pilotos y uno de los 3 circuitos.
2. **Pulsas "Iniciar vuelta"** y el auto recorre la pista mientras ves el tiempo, la velocidad y la marcha.
3. **La vuelta se guarda en el celular** al instante, con o sin internet.
4. **Pulsas "Sincronizar"** cuando hay conexión, y tus vueltas se envían al servidor.
5. **Ves la clasificación** con tu posición y tus puntos.

El juego genera el tiempo de cada vuelta: un minuto y medio de carrera se ve en 6 segundos.

### Los circuitos

| Pacífico | Andes | Amazonía |
|:---:|:---:|:---:|
| <img src="arte/circuito_costa.png" alt="Circuito del Pacífico" width="230"> | <img src="arte/circuito_sierra.png" alt="Circuito de los Andes" width="230"> | <img src="arte/circuito_selva.png" alt="Circuito de la Amazonía" width="230"> |
| Playa, mar y faro | Montañas nevadas | Laguna y pirámide |

El auto y los circuitos están hechos en Blender.

## 2. Cómo se clasifica

Cada circuito tiene su propia clasificación:

- Cuenta solo **la mejor vuelta** de cada piloto.
- Gana **el menor tiempo**. Si hay empate, va primero quien lo logró antes.
- Una vuelta de **40 segundos o menos se rechaza**, porque sería trampa o un error.

Los puntos son los de la Fórmula 1:

| Puesto | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|:---:|
| **Puntos** | 25 | 18 | 15 | 12 | 10 | 8 | 6 | 4 | 2 | 1 |

## 3. Qué pasa si no hay internet

<p align="center"><img src="arte/flujo_sin_internet.svg" alt="Recorrido de una vuelta sin internet" width="760"></p>

Ninguna vuelta se pierde por falta de conexión. Tampoco se repite: cada una lleva un código único, y si llega dos veces el servidor la guarda una sola vez.

### Qué hace el botón "Sincronizar"

El número junto al botón indica cuántas vueltas faltan por enviar. Al pulsarlo:

1. **La app busca** en el celular las vueltas pendientes.
2. **Las envía** juntas al servidor.
3. **El servidor revisa cada una:** guarda las válidas y rechaza las que no cumplen las reglas.
4. **La app marca el resultado:** cada vuelta queda como sincronizada o rechazada.
5. **La app descarga la clasificación** si hubo cambios, y la guarda en el celular para verla también sin internet.

| Situación | Qué ves en la pantalla |
|---|---|
| Se enviaron 2 vueltas | "Vueltas sincronizadas: 2" |
| No había nada pendiente | "Clasificación al día" |
| No hay conexión | "Sin conexión con el servidor. Tus vueltas siguen guardadas." |

Si la conexión se corta a la mitad, basta con pulsar el botón otra vez.

## 4. La arquitectura

El servidor está dividido en **3 capas**, y cada una tiene un solo trabajo:

<p align="center"><img src="arte/capas.svg" alt="Las 3 capas del servidor" width="760"></p>

| Capa | Qué hace | Ejemplo en el juego |
|---|---|---|
| **Presentación** | Recibe los pedidos de la app y responde | "Llegó una vuelta nueva" |
| **Negocio** | Decide según las reglas | "Es válida y vale 25 puntos" |
| **Persistencia** | Guarda y busca los datos | "Vuelta guardada" |

**¿Por qué separarlo así?** Las reglas del juego están en un solo lugar. Podemos cambiar la app o la base de datos sin tocar las reglas, y probarlas sin encender nada más.

El diagrama muestra el recorrido de una vuelta. En el código, la capa de negocio no depende de las otras dos: define lo que necesita y la persistencia lo cumple.

## 5. Con qué está hecho

| Parte | Herramienta |
|---|---|
| App móvil | Flutter |
| Datos en el celular | SQLite |
| Servidor | Rust |
| Base de datos | PostgreSQL |
| Modelos 3D | Blender |
| Para encender el servidor | Docker |

## 6. En resumen

- **Funciona sin internet** y se pone al día después.
- **Cada capa tiene un trabajo**, y las reglas viven en un solo lugar.
- **Está probado** con 27 pruebas automáticas y en un celular Android real.

---

Para instalarlo, ejecutarlo o ver la API: [Guía técnica](GUIA_TECNICA.md).
