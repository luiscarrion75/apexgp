# Cambios propios

Lista de lo que personaliza el estudiante. Ninguno necesita Blender.

- [ ] **Colores de la app:** `mobile/lib/ui/theme.dart`. Cambiar `amber`, `background`, `surface` y `seedColor`. El texto debe seguir leyéndose bien.
- [ ] **Nombres de los 12 pilotos:** `mobile/lib/domain/catalog.dart` y `backend/migrations/0002_catalog.sql`.
- [ ] **Nombres de los 3 circuitos:** los mismos dos archivos.
- [ ] **Nombre de la app:** `android:label` en `mobile/android/app/src/main/AndroidManifest.xml` y los textos "Fórmula Uno" de `mobile/lib/ui/home_page.dart`.
- [ ] **Capturas del README:** reemplazar `arte/app_auto.png`, `arte/app_circuito.png` y `arte/app_clasificacion.png` por las de su celular.
- [ ] **README:** actualizar nombres y revisar que todo lo que dice sea cierto en su versión.

## Cuidado
- Cambiar los **nombres**, no los identificadores (`piloto-01`, `circuito-costa`): los usan la app, el backend y las pruebas.
- Editar `0002_catalog.sql` antes de encender el backend por primera vez.
- Al terminar, repetir las pruebas del paso 8 de `CONTEXTO.md`.
