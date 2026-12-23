use chrono::{DateTime, Utc};
use thiserror::Error;
use uuid::Uuid;

/// Una vuelta debe durar MÁS que este valor (40 s) para ser creíble.
///
/// Vive en negocio porque es una regla del juego: debe cumplirse igual si la
/// vuelta llega por `POST /laps`, por `POST /sync/batch` o por otra entrada.
pub const MIN_LAP_MS: i64 = 40_000;

const F1_POINTS: [u32; 10] = [25, 18, 15, 12, 10, 8, 6, 4, 2, 1];

/// Puntos según la posición (1 = primero). Del puesto 11 en adelante son 0.
///
/// Es una regla del deporte, no un detalle de la consulta SQL ni del JSON.
pub fn points_for(position: usize) -> u32 {
    position
        .checked_sub(1)
        .and_then(|index| F1_POINTS.get(index))
        .copied()
        .unwrap_or(0)
}

#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum InvalidLap {
    #[error("la vuelta dura {lap_ms} ms y debe superar {MIN_LAP_MS} ms")]
    TooFast { lap_ms: i64 },
    #[error("el piloto y el circuito son obligatorios")]
    MissingReference,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Lap {
    /// Lo genera el móvil, incluso sin conexión. Permite reenviar sin duplicar.
    pub id: Uuid,
    pub pilot_id: String,
    pub track_id: String,
    pub lap_ms: i64,
    /// Hora del móvil: cuándo se corrió la vuelta.
    pub recorded_at: DateTime<Utc>,
}

impl Lap {
    pub fn validate(&self) -> Result<(), InvalidLap> {
        if self.pilot_id.trim().is_empty() || self.track_id.trim().is_empty() {
            return Err(InvalidLap::MissingReference);
        }
        if self.lap_ms <= MIN_LAP_MS {
            return Err(InvalidLap::TooFast {
                lap_ms: self.lap_ms,
            });
        }
        Ok(())
    }
}

/// Resultado de cada vuelta de un lote.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum LapOutcome {
    Created,
    /// Ya estaba guardada: para el móvil también cuenta como sincronizada.
    AlreadyExists,
    Rejected(String),
}

/// Mejor vuelta de un piloto en un circuito.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct BestLap {
    pub pilot_id: String,
    pub lap_ms: i64,
    pub recorded_at: DateTime<Utc>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct LeaderboardEntry {
    pub position: usize,
    pub pilot_id: String,
    pub best_lap_ms: i64,
    pub points: u32,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Leaderboard {
    /// Marca que el móvil devuelve como `updated_after` en la próxima consulta.
    pub updated_at: Option<DateTime<Utc>>,
    /// `false`: nada cambió y el móvil conserva su copia local.
    pub changed: bool,
    pub entries: Vec<LeaderboardEntry>,
}
