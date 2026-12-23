//! Formas del JSON. Están separadas del modelo de negocio para poder cambiar
//! el contrato con el móvil sin tocar las reglas, y viceversa.

use chrono::{DateTime, Utc};
use serde::{Deserialize, Serialize};
use uuid::Uuid;

use crate::business::{Lap, LapOutcome, Leaderboard};

#[derive(Deserialize)]
pub struct LapRequest {
    id: Uuid,
    pilot_id: String,
    track_id: String,
    lap_ms: i64,
    recorded_at: DateTime<Utc>,
}

impl From<LapRequest> for Lap {
    fn from(request: LapRequest) -> Self {
        Self {
            id: request.id,
            pilot_id: request.pilot_id,
            track_id: request.track_id,
            lap_ms: request.lap_ms,
            recorded_at: request.recorded_at,
        }
    }
}

#[derive(Deserialize)]
pub struct BatchRequest {
    pub laps: Vec<LapRequest>,
}

#[derive(Serialize)]
#[serde(rename_all = "snake_case")]
pub enum LapStatus {
    Created,
    AlreadyExists,
    Rejected,
}

#[derive(Serialize)]
pub struct LapResponse {
    pub id: Uuid,
    pub status: LapStatus,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub reason: Option<String>,
}

impl LapResponse {
    pub fn new(id: Uuid, outcome: LapOutcome) -> Self {
        let (status, reason) = match outcome {
            LapOutcome::Created => (LapStatus::Created, None),
            LapOutcome::AlreadyExists => (LapStatus::AlreadyExists, None),
            LapOutcome::Rejected(reason) => (LapStatus::Rejected, Some(reason)),
        };
        Self { id, status, reason }
    }
}

#[derive(Serialize)]
pub struct BatchResponse {
    pub results: Vec<LapResponse>,
}

#[derive(Deserialize)]
pub struct LeaderboardQuery {
    pub track_id: String,
    pub updated_after: Option<DateTime<Utc>>,
}

#[derive(Serialize)]
pub struct LeaderboardResponse {
    track_id: String,
    /// El móvil lo guarda y lo envía como `updated_after` la próxima vez.
    updated_at: Option<DateTime<Utc>>,
    /// Si es `false`, el móvil conserva la clasificación que ya tiene.
    changed: bool,
    entries: Vec<EntryResponse>,
}

#[derive(Serialize)]
struct EntryResponse {
    position: usize,
    pilot_id: String,
    best_lap_ms: i64,
    points: u32,
}

impl LeaderboardResponse {
    pub fn new(track_id: String, board: Leaderboard) -> Self {
        Self {
            track_id,
            updated_at: board.updated_at,
            changed: board.changed,
            entries: board
                .entries
                .into_iter()
                .map(|entry| EntryResponse {
                    position: entry.position,
                    pilot_id: entry.pilot_id,
                    best_lap_ms: entry.best_lap_ms,
                    points: entry.points,
                })
                .collect(),
        }
    }
}
