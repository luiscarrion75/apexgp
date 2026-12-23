import 'models.dart';

/// Los ids coinciden con `backend/migrations/0002_catalog.sql`. Van dentro de
/// la app para poder elegir piloto y circuito sin conexión desde el inicio.
const pilots = [
  Pilot('piloto-01', 'Alma Rivas'),
  Pilot('piloto-02', 'Bruno Salcedo'),
  Pilot('piloto-03', 'Carla Montes'),
  Pilot('piloto-04', 'Darío Quiroga'),
  Pilot('piloto-05', 'Elena Pazos'),
  Pilot('piloto-06', 'Fabio Lerma'),
  Pilot('piloto-07', 'Gala Ordóñez'),
  Pilot('piloto-08', 'Hugo Barrera'),
  Pilot('piloto-09', 'Irene Solís'),
  Pilot('piloto-10', 'Joel Andrade'),
  Pilot('piloto-11', 'Kira Novoa'),
  Pilot('piloto-12', 'Leo Cisneros'),
];

const tracks = [
  Track('circuito-costa', 'Costa', 78000, 'costa'),
  Track('circuito-sierra', 'Sierra', 92000, 'sierra'),
  Track('circuito-selva', 'Selva', 85000, 'selva'),
];

String pilotName(String id) {
  for (final pilot in pilots) {
    if (pilot.id == id) return pilot.name;
  }
  return id;
}
