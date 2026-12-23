# Guía de estudio

**Para recordar:** Presentación recibe, Negocio decide, Persistencia guarda.

## Qué pasa al pulsar Sincronizar
1. La app busca en SQLite las vueltas pendientes y las envía a `POST /sync/batch`.
2. **Presentación** las recibe (`presentation/handlers.rs`).
3. **Negocio** revisa que superen los 40 segundos (`business/service.rs` y `model.rs`).
4. **Persistencia** las guarda en PostgreSQL (`persistence/pg_race_repository.rs`).
5. La app marca cada vuelta y descarga la clasificación si hubo cambios.

## Preguntas probables
- **¿Por qué 3 capas?** Cada una tiene un solo trabajo y puede cambiar sin dañar las otras.
- **¿Por qué la regla de los 40 segundos está en Negocio?** Hay dos entradas (`/laps` y `/sync/batch`) y así se cumple en las dos.
- **¿Y si una vuelta se envía dos veces?** Lleva un código único (UUID) y se guarda una sola vez.
- **¿Quién calcula los puntos?** Negocio. La app solo los muestra.
- **¿Cómo se prueba Negocio sin base de datos?** Con un repositorio en memoria que cumple el mismo contrato, `RaceRepository`.
- **¿Blender corre en el celular?** No. Con él se hicieron los modelos, y la app los muestra con un visor 3D.

## Diálogo para exponer (unos 2 minutos)
Sigue el mismo orden del `README.md`. Cambia lo que está entre corchetes por los nombres de tu versión y dilo con tus palabras.

**Inicio**
> "Buenas, les presento [nombre de la app], un juego de carreras para celular que funciona incluso sin internet."

**1. Cómo funciona el juego**
> "Elijo un piloto y uno de los tres circuitos: [circuito 1], [circuito 2] o [circuito 3]. Pulso Iniciar vuelta y el auto recorre la pista en 3D. Al terminar, el tiempo queda guardado en el celular."

**2. Cómo se clasifica**
> "Cuenta la mejor vuelta de cada piloto, y gana el menor tiempo. Los puntos son los de la Fórmula 1: 25 para el primero, 18 para el segundo y así hasta el décimo. Una vuelta de 40 segundos o menos se rechaza, porque sería trampa o un error."

**3. Qué pasa si no hay internet**
> "Puedo seguir jugando. El número junto al botón indica cuántas vueltas faltan por enviar. Cuando vuelve la conexión pulso Sincronizar: el servidor las revisa, las guarda y me devuelve la clasificación. No se pierden ni se repiten."

**4. La arquitectura**
> "El servidor tiene tres capas: Presentación recibe los pedidos, Negocio aplica las reglas y Persistencia guarda los datos. Así puedo cambiar la base de datos sin tocar las reglas del juego."

**5. Con qué está hecho**
> "La app usa Flutter, el servidor Rust, los datos se guardan en PostgreSQL y los modelos 3D están hechos en Blender."

**Cierre**
> "En resumen: funciona sin internet, cada capa tiene un solo trabajo y las reglas viven en un solo lugar. Gracias."

**Demostración en vivo:** hazla durante los puntos 1 y 3, siguiendo el paso 7 de `CONTEXTO.md`.
