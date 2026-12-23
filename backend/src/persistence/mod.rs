//! Capa de persistencia: cómo se guardan las vueltas en PostgreSQL.
//!
//! Es la única capa que conoce SQL y `sqlx`. No decide qué vuelta es válida ni
//! cuántos puntos vale: solo cumple el contrato `RaceRepository`.

mod pg_race_repository;

pub use pg_race_repository::PgRaceRepository;

/// Crea o actualiza las tablas. Las migraciones van dentro del ejecutable.
pub static MIGRATOR: sqlx::migrate::Migrator = sqlx::migrate!();
