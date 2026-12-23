use axum::{
    Json,
    http::StatusCode,
    response::{IntoResponse, Response},
};
use serde::Serialize;

use crate::business::{RaceError, RepositoryError};

#[derive(Serialize)]
struct ErrorBody {
    error: String,
}

/// Convierte los errores del negocio en códigos HTTP. El negocio no sabe qué
/// es un 422: esa traducción pertenece a esta capa.
pub struct ApiError(RaceError);

impl From<RaceError> for ApiError {
    fn from(error: RaceError) -> Self {
        Self(error)
    }
}

impl IntoResponse for ApiError {
    fn into_response(self) -> Response {
        let (status, error) = match self.0 {
            RaceError::Repository(RepositoryError::Unavailable(detail)) => {
                // El detalle técnico queda en el servidor, no sale al cliente.
                eprintln!("error de almacenamiento: {detail}");
                (
                    StatusCode::SERVICE_UNAVAILABLE,
                    "servicio no disponible, intenta más tarde".into(),
                )
            }
            error @ (RaceError::Invalid(_)
            | RaceError::Repository(RepositoryError::UnknownReference)) => {
                (StatusCode::UNPROCESSABLE_ENTITY, error.to_string())
            }
        };
        (status, Json(ErrorBody { error })).into_response()
    }
}
