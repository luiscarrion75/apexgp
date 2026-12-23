use std::sync::Arc;

use chrono::{DateTime, Utc};
use thiserror::Error;

use super::model::{InvalidLap, Lap, LapOutcome, Leaderboard, LeaderboardEntry, points_for};
use super::repository::{InsertOutcome, RaceRepository, RepositoryError};

#[derive(Debug, Error)]
pub enum RaceError {
    #[error(transparent)]
    Invalid(#[from] InvalidLap),
    #[error(transparent)]
    Repository(#[from] RepositoryError),
}

/// Casos de uso de la carrera. Recibe el repositorio desde fuera, por eso
/// funciona igual con PostgreSQL que con el repositorio en memoria.
#[derive(Clone)]
pub struct RaceService {
    repository: Arc<dyn RaceRepository>,
}

impl RaceService {
    pub fn new(repository: Arc<dyn RaceRepository>) -> Self {
        Self { repository }
    }

    /// Registra una vuelta. Repetir el mismo `id` no la duplica.
    pub async fn register_lap(&self, lap: &Lap) -> Result<InsertOutcome, RaceError> {
        lap.validate()?;
        Ok(self.repository.insert_if_absent(lap).await?)
    }

    /// Registra un lote y devuelve un resultado por vuelta, en el mismo orden.
    ///
    /// Una vuelta inválida se rechaza sola: si tumbara el lote, el móvil lo
    /// reenviaría siempre y nunca sincronizaría las válidas. En cambio, si
    /// falla el almacenamiento falla todo; reenviar es seguro por el `id`.
    pub async fn sync_batch(&self, laps: &[Lap]) -> Result<Vec<LapOutcome>, RaceError> {
        let mut outcomes = Vec::with_capacity(laps.len());
        for lap in laps {
            let outcome = match self.register_lap(lap).await {
                Ok(InsertOutcome::Created) => LapOutcome::Created,
                Ok(InsertOutcome::AlreadyExists) => LapOutcome::AlreadyExists,
                Err(RaceError::Invalid(reason)) => LapOutcome::Rejected(reason.to_string()),
                Err(RaceError::Repository(reason @ RepositoryError::UnknownReference)) => {
                    LapOutcome::Rejected(reason.to_string())
                }
                Err(error) => return Err(error),
            };
            outcomes.push(outcome);
        }
        Ok(outcomes)
    }

    /// Clasificación de un circuito.
    ///
    /// Si hubo cambios se devuelve COMPLETA: una sola vuelta nueva puede mover
    /// la posición y los puntos de pilotos que no corrieron.
    pub async fn leaderboard(
        &self,
        track_id: &str,
        updated_after: Option<DateTime<Utc>>,
    ) -> Result<Leaderboard, RaceError> {
        // La marca se lee antes que las vueltas: si entra una en medio, el
        // móvil la volverá a pedir en vez de perderla.
        let updated_at = self.repository.last_change(track_id).await?;

        if let Some(after) = updated_after
            && updated_at.is_none_or(|last| last <= after)
        {
            return Ok(Leaderboard {
                updated_at,
                changed: false,
                entries: Vec::new(),
            });
        }

        let mut best = self.repository.best_laps(track_id).await?;
        // En empate gana quien marcó el tiempo primero. El id del piloto solo
        // asegura un orden estable.
        best.sort_by(|a, b| {
            (a.lap_ms, a.recorded_at, &a.pilot_id).cmp(&(b.lap_ms, b.recorded_at, &b.pilot_id))
        });

        let entries = best
            .into_iter()
            .enumerate()
            .map(|(index, lap)| LeaderboardEntry {
                position: index + 1,
                pilot_id: lap.pilot_id,
                best_lap_ms: lap.lap_ms,
                points: points_for(index + 1),
            })
            .collect();

        Ok(Leaderboard {
            updated_at,
            changed: true,
            entries,
        })
    }
}

#[cfg(test)]
mod tests {
    use chrono::TimeDelta;
    use uuid::Uuid;

    use super::super::in_memory::InMemoryRaceRepository;
    use super::super::model::MIN_LAP_MS;
    use super::*;

    fn setup() -> (Arc<InMemoryRaceRepository>, RaceService) {
        let repository = Arc::new(InMemoryRaceRepository::default());
        (repository.clone(), RaceService::new(repository))
    }

    /// `second` fija la hora del móvil, para controlar los empates.
    fn lap(pilot: &str, lap_ms: i64, second: i64) -> Lap {
        Lap {
            id: Uuid::new_v4(),
            pilot_id: pilot.into(),
            track_id: "circuito-1".into(),
            lap_ms,
            recorded_at: DateTime::UNIX_EPOCH + TimeDelta::seconds(second),
        }
    }

    #[tokio::test]
    async fn lap_must_exceed_the_minimum() {
        let (repository, service) = setup();
        for invalid in [-1, 0, MIN_LAP_MS] {
            let result = service.register_lap(&lap("ana", invalid, 0)).await;
            assert!(matches!(
                result,
                Err(RaceError::Invalid(InvalidLap::TooFast { .. }))
            ));
        }
        assert_eq!(repository.len(), 0);

        let result = service.register_lap(&lap("ana", MIN_LAP_MS + 1, 0)).await;
        assert_eq!(result.unwrap(), InsertOutcome::Created);
    }

    #[tokio::test]
    async fn pilot_and_track_are_required() {
        let (_, service) = setup();
        let result = service.register_lap(&lap(" ", 80_000, 0)).await;
        assert!(matches!(
            result,
            Err(RaceError::Invalid(InvalidLap::MissingReference))
        ));
    }

    #[tokio::test]
    async fn repeating_an_id_keeps_the_original_lap() {
        let (repository, service) = setup();
        let original = lap("ana", 80_000, 0);
        let mut altered = original.clone();
        altered.lap_ms = 50_000;

        service.register_lap(&original).await.unwrap();
        let second = service.register_lap(&altered).await.unwrap();

        assert_eq!(second, InsertOutcome::AlreadyExists);
        assert_eq!(repository.len(), 1);
        let board = service.leaderboard("circuito-1", None).await.unwrap();
        assert_eq!(board.entries[0].best_lap_ms, 80_000);
    }

    #[tokio::test]
    async fn an_invalid_lap_does_not_block_the_batch() {
        let (repository, service) = setup();
        let valid = lap("ana", 80_000, 0);
        let batch = [
            valid.clone(),
            lap("beto", 10_000, 1),
            valid,
            lap("carla", 81_000, 2),
        ];

        let outcomes = service.sync_batch(&batch).await.unwrap();

        assert_eq!(outcomes[0], LapOutcome::Created);
        assert!(matches!(outcomes[1], LapOutcome::Rejected(_)));
        assert_eq!(outcomes[2], LapOutcome::AlreadyExists);
        assert_eq!(outcomes[3], LapOutcome::Created);
        assert_eq!(repository.len(), 2);
    }

    #[tokio::test]
    async fn a_storage_failure_fails_the_batch() {
        let (repository, service) = setup();
        repository.set_unavailable();
        let result = service.sync_batch(&[lap("ana", 80_000, 0)]).await;
        assert!(matches!(
            result,
            Err(RaceError::Repository(RepositoryError::Unavailable(_)))
        ));
    }

    #[tokio::test]
    async fn leaderboard_uses_the_best_lap_and_breaks_ties_by_time() {
        let (_, service) = setup();
        let mut other_track = lap("dora", 45_000, 0);
        other_track.track_id = "circuito-2".into();
        for item in [
            lap("ana", 90_000, 1),
            lap("beto", 80_000, 5),
            lap("carla", 80_000, 3),
            lap("ana", 79_000, 9),
            other_track,
        ] {
            service.register_lap(&item).await.unwrap();
        }

        let board = service.leaderboard("circuito-1", None).await.unwrap();
        let summary: Vec<_> = board
            .entries
            .iter()
            .map(|e| (e.position, e.pilot_id.as_str(), e.best_lap_ms, e.points))
            .collect();
        assert_eq!(
            summary,
            [
                (1, "ana", 79_000, 25),
                (2, "carla", 80_000, 18),
                (3, "beto", 80_000, 15),
            ]
        );
    }

    #[test]
    fn points_follow_the_f1_table() {
        let points: Vec<_> = (0..=11).map(points_for).collect();
        assert_eq!(points, [0, 25, 18, 15, 12, 10, 8, 6, 4, 2, 1, 0]);
    }

    #[tokio::test]
    async fn updated_after_returns_everything_or_nothing() {
        let (_, service) = setup();
        service
            .register_lap(&lap("ana", 80_000, 100))
            .await
            .unwrap();
        let first = service.leaderboard("circuito-1", None).await.unwrap();

        let same = service
            .leaderboard("circuito-1", first.updated_at)
            .await
            .unwrap();
        assert!(!same.changed);
        assert!(same.entries.is_empty());

        // Vuelta antigua según el móvil, pero recién llegada al servidor.
        service.register_lap(&lap("beto", 70_000, 1)).await.unwrap();
        let next = service
            .leaderboard("circuito-1", first.updated_at)
            .await
            .unwrap();
        assert!(next.changed);
        assert_eq!(next.entries.len(), 2);
        assert_eq!(next.entries[1].pilot_id, "ana");
        assert_eq!(next.entries[1].points, 18);
    }
}
