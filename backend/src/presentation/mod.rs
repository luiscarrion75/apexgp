//! Capa de presentación: traduce HTTP y JSON a llamadas del negocio.
//!
//! Aquí se deciden rutas, formatos y códigos HTTP. No se valida el tiempo
//! mínimo ni se calculan puntos: si esas reglas vivieran en un handler, otra
//! ruta podría olvidarlas.

mod dto;
mod error;
mod handlers;

use axum::{
    Router,
    routing::{get, post},
};

use crate::business::RaceService;

pub fn router(service: RaceService) -> Router {
    Router::new()
        .route("/laps", post(handlers::register_lap))
        .route("/sync/batch", post(handlers::sync_batch))
        .route("/leaderboard", get(handlers::leaderboard))
        .with_state(service)
}

#[cfg(test)]
mod tests;
