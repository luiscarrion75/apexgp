# Guía técnica de Fórmula Uno

Cómo está hecho, cómo ejecutarlo y cómo probarlo. La presentación general está en el [README](README.md).

Juego de telemetría y tiempos de vuelta estilo Fórmula 1. La app móvil simula vueltas en 3D y las guarda en el celular aunque no haya conexión. Al sincronizar, el backend las valida, calcula los puntos y devuelve la clasificación.

| Costa | Sierra | Selva |
|:---:|:---:|:---:|
| <img src="arte/circuito_costa.png" alt="Circuito Costa" width="230"> | <img src="arte/circuito_sierra.png" alt="Circuito Sierra" width="230"> | <img src="arte/circuito_selva.png" alt="Circuito Selva" width="230"> |

| Componente | Tecnologías |
|---|---|
| **Backend** | Rust (`axum`, `sqlx`) y PostgreSQL en Docker Compose |
| **App móvil** | Flutter y `sqflite` (offline-first) |
| **Recursos 3D** | Modelos creados en Blender y exportados a `.glb` |

---

## Arquitectura

<p align="center">
  <img src="arte/arquitectura.svg" alt="Diagrama de arquitectura: Celular offline-first y Backend en 3 capas" width="760">
</p>

> **Aislamiento del dominio:** `business` no depende de ninguna otra capa ni importa `axum` o `sqlx`. Una prueba automática lo vigila en `backend/tests/architecture.rs`.

### Dónde vive cada regla

| Regla | Lugar | Por qué ahí |
|---|---|---|
| Rutas, JSON y códigos HTTP | `presentation/` | Son detalles del protocolo; el negocio no sabe qué es un `422` |
| La vuelta debe superar `40 000 ms` | `business/` | Se cumple igual por `/laps`, por `/sync/batch` o por cualquier otra entrada |
| Puntos F1 y desempates | `business/` | Son reglas del deporte, no de una consulta SQL ni de una pantalla |
| Trait `RaceRepository` | `business/` | El negocio define qué necesita y PostgreSQL se adapta |
| Guardar cada UUID una sola vez | `business/` lo exige, `persistence/` lo garantiza | Solo la base de datos evita duplicados si llegan dos envíos a la vez |
| Guardar primero y enviar después | `mobile/lib/data/` | La vuelta registrada no puede depender de la red |

### Estructura del proyecto

```text
├── backend/
│   ├── migrations/        tablas y catálogo de pilotos y circuitos
│   ├── src/
│   │   ├── presentation/  rutas HTTP y JSON
│   │   ├── business/      reglas, RaceService y trait RaceRepository
│   │   └── persistence/   PgRaceRepository (PostgreSQL)
│   └── tests/             arquitectura e integración con PostgreSQL
├── mobile/
│   ├── lib/domain/        modelos, catálogo y simulación
│   ├── lib/data/          SQLite, API y sincronización
│   ├── lib/ui/            pantallas y visor 3D
│   └── assets/models/     auto y circuitos (.glb)
├── arte/                  diagramas e imágenes
├── conectar-celular.cmd   enciende el backend y enlaza el celular
└── docker-compose.yml
```

---

## Cómo ejecutarlo

### 1. Backend

Requiere Docker Desktop activo.

```bash
docker compose up -d --build
```

La API escucha en `http://localhost:8090`. No tiene página de inicio; para probarla abre:
`http://localhost:8090/leaderboard?track_id=circuito-costa`

### 2. App en un celular Android

Requiere Flutter 3.50, el SDK de Android y un celular de 64 bits con depuración USB activada.

```bash
cd mobile
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb reverse tcp:8090 tcp:8090
```

> **Nota sobre el cable USB:** `adb reverse` lleva la conexión del celular al PC por el cable y se pierde al desconectarlo. En Windows, `conectar-celular.cmd` lo restablece.

### 3. Probar el modo sin conexión

1. Activa el **modo avión** y **desconecta el cable USB** (con el cable puesto, la app sigue llegando al backend).
2. Registra una vuelta: queda en estado `pending` dentro de SQLite local.
3. Pulsa **Sincronizar**: la app avisa que no hay conexión y conserva la vuelta.
4. Reconecta el cable, ejecuta `adb reverse` (o `conectar-celular.cmd`) y sincroniza: la vuelta pasa a la clasificación oficial.

---

## API

| Endpoint | Qué hace | Respuestas |
|---|---|---|
| `POST /laps` | Registra una vuelta individual | `201` nueva · `200` ya existía · `422` inválida |
| `POST /sync/batch` | Recibe un lote `{"laps": [...]}` | `200` con `created`, `already_exists` o `rejected` por vuelta |
| `GET /leaderboard` | Clasificación por `track_id` (`updated_after` opcional) | `200` con `changed`, `updated_at` y `entries` |

**Ejemplo de cuerpo (`POST /laps`):**

```json
{
  "id": "0b0f7a52-6c1e-4f0e-9a37-3a1f1f0c9d11",
  "pilot_id": "piloto-01",
  "track_id": "circuito-costa",
  "lap_ms": 81500,
  "recorded_at": "2026-12-21T10:00:00Z"
}
```

---

## Pruebas

| Alcance | Comando |
|---|---|
| Backend completo (con PostgreSQL) | `docker compose run --rm test` |
| Reglas de negocio y HTTP (sin PostgreSQL) | `cd backend && cargo test` |
| App móvil (Flutter) | `cd mobile && flutter test` |

---

## Decisiones propias

El enunciado deja abiertos estos puntos:

- **Puntos por circuito:** se reparten según la mejor vuelta de cada piloto en ese circuito. En caso de empate gana quien marcó el tiempo primero.
- **Lotes tolerantes a fallos:** una vuelta inválida se rechaza de forma individual y no bloquea a las demás del lote.
- **Sincronización incremental:** si hubo cambios desde `updated_after`, se devuelve la clasificación **completa**, ya que una vuelta nueva puede desplazar a varios pilotos.
- **Duración de la simulación:** una vuelta simulada de ~1 min 30 s se reproduce en 6 segundos.
- **Rol de Blender:** se utiliza para modelar y animar los recursos `.glb`; la app los renderiza mediante un visor 3D integrado.

> **Alcance de seguridad:** no hay inicio de sesión y la API solo escucha en el propio PC (`localhost`). Las credenciales de `docker-compose.yml` son exclusivas de desarrollo local.
