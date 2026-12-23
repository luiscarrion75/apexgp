use async_trait::async_trait;
use chrono::{DateTime, Utc};
use thiserror::Error;

use super::model::{BestLap, Lap};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum InsertOutcome {
    Created,
    AlreadyExists,
}

#[derive(Debug, Error)]
pub enum RepositoryError {
    #[error("el piloto o el circuito no existe")]
    UnknownReference,
    #[error("almacenamiento no disponible: {0}")]
    Unavailable(String),
}

/// Lo que el negocio necesita del almacenamiento, sin decir cómo se hace.
///
/// El trait vive aquí y no en `persistence` para invertir la dependencia:
/// PostgreSQL se adapta al negocio, y no al revés.
#[async_trait]
pub trait RaceRepository: Send + Sync {
    /// Guarda la vuelta si su `id` no existe, en una sola operación atómica.
    /// Consultar primero y guardar después permitiría duplicados simultáneos.
    async fn insert_if_absent(&self, lap: &Lap) -> Result<InsertOutcome, RepositoryError>;

    /// La mejor vuelta de cada piloto en el circuito, en cualquier orden.
    async fn best_laps(&self, track_id: &str) -> Result<Vec<BestLap>, RepositoryError>;

    /// Cuándo recibió el SERVIDOR la última vuelta del circuito.
    ///
    /// No sirve la hora del móvil: una vuelta corrida ayer sin conexión llega
    /// hoy, y los demás móviles deben enterarse.
    async fn last_change(&self, track_id: &str) -> Result<Option<DateTime<Utc>>, RepositoryError>;
}
