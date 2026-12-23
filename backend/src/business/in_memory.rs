//! Repositorio en memoria: permite probar las reglas sin PostgreSQL.

use std::collections::HashMap;
use std::sync::Mutex;
use std::sync::atomic::{AtomicBool, Ordering};

use async_trait::async_trait;
use chrono::{DateTime, TimeDelta, Utc};
use uuid::Uuid;

use super::model::{BestLap, Lap};
use super::repository::{InsertOutcome, RaceRepository, RepositoryError};

#[derive(Default)]
pub struct InMemoryRaceRepository {
    laps: Mutex<HashMap<Uuid, (Lap, DateTime<Utc>)>>,
    unavailable: AtomicBool,
}

impl InMemoryRaceRepository {
    pub fn len(&self) -> usize {
        self.laps.lock().unwrap().len()
    }

    pub fn set_unavailable(&self) {
        self.unavailable.store(true, Ordering::Relaxed);
    }
}

#[async_trait]
impl RaceRepository for InMemoryRaceRepository {
    async fn insert_if_absent(&self, lap: &Lap) -> Result<InsertOutcome, RepositoryError> {
        if self.unavailable.load(Ordering::Relaxed) {
            return Err(RepositoryError::Unavailable("prueba".into()));
        }
        let mut laps = self.laps.lock().unwrap();
        if laps.contains_key(&lap.id) {
            return Ok(InsertOutcome::AlreadyExists);
        }
        // Reloj ficticio del servidor: avanza un segundo por vuelta guardada.
        let received_at = DateTime::UNIX_EPOCH + TimeDelta::seconds(1_000 + laps.len() as i64);
        laps.insert(lap.id, (lap.clone(), received_at));
        Ok(InsertOutcome::Created)
    }

    async fn best_laps(&self, track_id: &str) -> Result<Vec<BestLap>, RepositoryError> {
        let laps = self.laps.lock().unwrap();
        let mut best: HashMap<&str, &Lap> = HashMap::new();
        for (lap, _) in laps.values().filter(|(lap, _)| lap.track_id == track_id) {
            let current = best.entry(&lap.pilot_id).or_insert(lap);
            if (lap.lap_ms, lap.recorded_at) < (current.lap_ms, current.recorded_at) {
                *current = lap;
            }
        }
        Ok(best
            .into_values()
            .map(|lap| BestLap {
                pilot_id: lap.pilot_id.clone(),
                lap_ms: lap.lap_ms,
                recorded_at: lap.recorded_at,
            })
            .collect())
    }

    async fn last_change(&self, track_id: &str) -> Result<Option<DateTime<Utc>>, RepositoryError> {
        let laps = self.laps.lock().unwrap();
        Ok(laps
            .values()
            .filter(|(lap, _)| lap.track_id == track_id)
            .map(|(_, received_at)| *received_at)
            .max())
    }
}
