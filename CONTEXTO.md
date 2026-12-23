# CONTEXTO: Fórmula Uno

Guía para el agente que ayude a poner en marcha este proyecto. Responde en español y con pasos cortos.

## Qué es
Trabajo de Arquitectura de Software (Semana #12). El enunciado completo está en `pront.md`.

- `backend/`: Rust en 3 capas (`presentation`, `business`, `persistence`) con PostgreSQL, en Docker.
- `mobile/`: app Flutter que guarda en SQLite y sincroniza cuando hay conexión.
- `mobile/assets/models/`: auto y circuitos 3D ya terminados.

La base ya funciona. Falta instalarla en este PC, hacer los cambios de `CAMBIOS.md` y probarla en el celular.

## Reglas para el agente
1. Revisa primero qué está instalado. Instala solo lo que falte y **pide permiso antes**.
2. No instales Blender, skills ni servidores MCP: no hacen falta.
3. Haz un paso a la vez y no sigas hasta que su comprobación salga bien.
4. `business/` no puede importar `axum` ni `sqlx`. Las reglas (más de 40 000 ms, puntos F1) viven solo ahí.
5. No desactives protecciones de Windows ni detengas programas de otros proyectos.
6. Pide permiso antes de hacer commits. El `push` lo hace el estudiante.
7. Explica cada cambio con palabras sencillas: el estudiante tiene que poder exponerlo.

## Paso 1. Herramientas

| Herramienta | Para qué | Comprobar |
|---|---|---|
| Docker Desktop, abierto | Backend y base de datos | `docker compose version` y `docker info` |
| Git | Subir el proyecto | `git --version` |
| Flutter 3.50 | Compilar la app | `flutter --version` |
| Android Studio con el SDK | Compilar e instalar | `flutter doctor` |

- No hace falta instalar Rust ni PostgreSQL: van dentro de Docker.
- Si el usuario de Windows tiene espacios en el nombre, instala el SDK en `C:\Android\Sdk` y ejecuta `flutter config --android-sdk C:\Android\Sdk`.
- En Android Studio, SDK Manager → SDK Tools, marca **Android SDK Command-line Tools**. Luego acepta las licencias con `flutter doctor --android-licenses`.

## Paso 2. Cambios propios
Haz los de `CAMBIOS.md` **antes** de encender el backend por primera vez.

## Paso 3. Backend
Desde la raíz:

```bash
docker compose up -d --build
```

**Comprobar:** `http://localhost:8090/leaderboard?track_id=circuito-costa` responde `"entries":[]`. La raíz `http://localhost:8090` no muestra nada, y es normal.

## Paso 4. Celular
1. Ajustes → Acerca del teléfono → tocar 7 veces **Número de compilación**.
2. Opciones de desarrollador → activar **Depuración por USB**.
3. Conectar el cable, desbloquear el celular y aceptar el aviso.

**Comprobar:** `adb devices` muestra el celular como `device`. `adb` está en la carpeta `platform-tools` del SDK.

## Paso 5. Compilar e instalar la app

```bash
cd mobile
flutter pub get
flutter build apk --release --target-platform android-arm64
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

La primera compilación descarga componentes y puede tardar bastante. **Comprobar:** la app abre y se ve el auto 3D.

## Paso 6. Enlazar el celular con el backend
Doble clic en `conectar-celular.cmd`. La app busca el backend en `localhost:8090` y `adb reverse` lleva esa conexión al PC por el cable. **Se pierde al desconectarlo:** hay que ejecutarlo otra vez.

## Paso 7. Probar la demostración
1. Activar el modo avión **y desconectar el cable**. Con el cable puesto, la app sigue llegando al backend.
2. Correr una vuelta y pulsar **Sincronizar**: avisa que no hay conexión y la vuelta queda pendiente.
3. Reconectar, ejecutar `conectar-celular.cmd` y sincronizar.
4. Correr vueltas con 3 o 4 pilotos en un mismo circuito, para que se vea el orden y los puntos.

## Paso 8. Pruebas automáticas
- Backend: `docker compose run --rm test` (17 pruebas).
- App: `cd mobile`, luego `flutter test` (10 pruebas) y `flutter analyze`.

## Paso 9. Git
1. Antes de cambiar nada: `git init -b main`, `git add .` y un primer commit con la base.
2. Después, uno o más commits con los cambios propios, con la cuenta del estudiante.
3. El estudiante crea un repositorio vacío en su GitHub y sube con `git remote add origin <url>` y `git push -u origin main`.

## Problemas conocidos

| Síntoma | Solución |
|---|---|
| El celular sale `unauthorized` | Desbloquearlo y aceptar el aviso; si no aparece, reconectar el cable |
| "Sin conexión con el servidor" con el cable puesto | Ejecutar `conectar-celular.cmd` |
| Puerto 8090 o 5433 ocupado | Cambiar el número de la izquierda en `docker-compose.yml`. Si es el 8090, usar ese mismo puerto a la derecha de `adb reverse tcp:8090 tcp:PUERTO` en `conectar-celular.cmd` |
| El backend no arranca tras editar un archivo de `migrations/` | La base ya tenía la versión anterior. `docker compose down -v` la reinicia y **borra las vueltas guardadas**: pedir permiso |
| Error 4551 de Windows al ejecutar Rust | Smart App Control: usar las pruebas en Docker, no desactivarlo |
