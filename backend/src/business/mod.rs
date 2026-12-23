//! Capa de negocio: las reglas de la carrera.
//!
//! No importa `axum` ni `sqlx`: así las reglas se prueban sin servidor ni base
//! de datos, y cambiar de framework o de motor no obliga a tocarlas.
//! `tests/architecture.rs` comprueba esta restricción.

mod model;
mod repository;
mod service;

#[cfg(test)]
pub(crate) mod in_memory;

pub use model::{
    BestLap, InvalidLap, Lap, LapOutcome, Leaderboard, LeaderboardEntry, MIN_LAP_MS, points_for,
};
pub use repository::{InsertOutcome, RaceRepository, RepositoryError};
pub use service::{RaceError, RaceService};
