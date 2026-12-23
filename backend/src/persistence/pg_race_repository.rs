use async_trait::async_trait;
use chrono::{DateTime, Utc};
use sqlx::PgPool;

use crate::business::{BestLap, InsertOutcome, Lap, RaceRepository, RepositoryError};

pub struct PgRaceRepository {
    pool: PgPool,
}

impl PgRaceRepository {
    pub fn new(pool: PgPool) -> Self {
        Self { pool }
    }
}

/// Traduce los errores de `sqlx` a los del negocio, que no debe conocer `sqlx`.
fn to_repository_error(error: sqlx::Error) -> RepositoryError {
    match &error {
        sqlx::Error::Database(db) if db.is_foreign_key_violation() => {
            RepositoryError::UnknownReference
        }
        _ => RepositoryError::Unavailable(error.to_string()),
    }
}

#[async_trait]
impl RaceRepository for PgRaceRepository {
    async fn insert_if_absent(&self, lap: &Lap) -> Result<InsertOutcome, RepositoryError> {
        let mut tx = self.pool.begin().await.map_err(to_repository_error)?;

        // Las escrituras de un mismo circuito van en fila. Sin este bloqueo,
        // una vuelta con `received_at` anterior podría confirmarse después de
        // otra ya consultada, y `updated_after` nunca la mostraría.
        let track = sqlx::query("SELECT 1 FROM tracks WHERE id = $1 FOR UPDATE")
            .bind(&lap.track_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(to_repository_error)?;
        if track.is_none() {
            return Err(RepositoryError::UnknownReference);
        }

        let result = sqlx::query(
            "INSERT INTO laps (id, pilot_id, track_id, lap_ms, recorded_at)
             VALUES ($1, $2, $3, $4, $5)
             ON CONFLICT (id) DO NOTHING",
        )
        .bind(lap.id)
        .bind(&lap.pilot_id)
        .bind(&lap.track_id)
        .bind(lap.lap_ms)
        .bind(lap.recorded_at)
        .execute(&mut *tx)
        .await
        .map_err(to_repository_error)?;

        tx.commit().await.map_err(to_repository_error)?;

        Ok(if result.rows_affected() == 1 {
            InsertOutcome::Created
        } else {
            InsertOutcome::AlreadyExists
        })
    }

    async fn best_laps(&self, track_id: &str) -> Result<Vec<BestLap>, RepositoryError> {
        let rows: Vec<(String, i64, DateTime<Utc>)> = sqlx::query_as(
            "SELECT DISTINCT ON (pilot_id) pilot_id, lap_ms, recorded_at
             FROM laps
             WHERE track_id = $1
             ORDER BY pilot_id, lap_ms, recorded_at",
        )
        .bind(track_id)
        .fetch_all(&self.pool)
        .await
        .map_err(to_repository_error)?;

        Ok(rows
            .into_iter()
            .map(|(pilot_id, lap_ms, recorded_at)| BestLap {
                pilot_id,
                lap_ms,
                recorded_at,
            })
            .collect())
    }

    async fn last_change(&self, track_id: &str) -> Result<Option<DateTime<Utc>>, RepositoryError> {
        sqlx::query_scalar("SELECT max(received_at) FROM laps WHERE track_id = $1")
            .bind(track_id)
            .fetch_one(&self.pool)
            .await
            .map_err(to_repository_error)
    }
}
