import 'models.dart';

/// Los ids coinciden con `backend/migrations/0002_catalog.sql`. Van dentro de
/// la app para poder elegir piloto y circuito sin conexión desde el inicio.
const pilots = [
  Pilot('piloto-01', 'Mateo Villavicencio'),
  Pilot('piloto-02', 'Valentina Cordero'),
  Pilot('piloto-03', 'Sebastián Paredes'),
  Pilot('piloto-04', 'Camila Jaramillo'),
  Pilot('piloto-05', 'Nicolás Cevallos'),
  Pilot('piloto-06', 'Sofía Maldonado'),
  Pilot('piloto-07', 'Andrés Benítez'),
  Pilot('piloto-08', 'Lucía Zambrano'),
  Pilot('piloto-09', 'Diego Montalvo'),
  Pilot('piloto-10', 'Paula Proaño'),
  Pilot('piloto-11', 'Gabriel Salazar'),
  Pilot('piloto-12', 'Renata Vélez'),
];

const tracks = [
  Track('circuito-costa', 'Pacífico', 78000, 'costa'),
  Track('circuito-sierra', 'Andes', 92000, 'sierra'),
  Track('circuito-selva', 'Amazonía', 85000, 'selva'),
];

String pilotName(String id) {
  for (final pilot in pilots) {
    if (pilot.id == id) return pilot.name;
  }
  return id;
}
