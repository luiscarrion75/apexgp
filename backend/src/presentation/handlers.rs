use axum::{
    Json,
    extract::{Query, State},
    http::StatusCode,
};

use super::dto::{
    BatchRequest, BatchResponse, LapRequest, LapResponse, LeaderboardQuery, LeaderboardResponse,
};
use super::error::ApiError;
use crate::business::{InsertOutcome, Lap, LapOutcome, RaceService};

/// 201 si la vuelta es nueva y 200 si ya existía: repetir no es un error.
pub async fn register_lap(
    State(service): State<RaceService>,
    Json(request): Json<LapRequest>,
) -> Result<(StatusCode, Json<LapResponse>), ApiError> {
    let lap = Lap::from(request);
    let (status, outcome) = match service.register_lap(&lap).await? {
        InsertOutcome::Created => (StatusCode::CREATED, LapOutcome::Created),
        InsertOutcome::AlreadyExists => (StatusCode::OK, LapOutcome::AlreadyExists),
    };
    Ok((status, Json(LapResponse::new(lap.id, outcome))))
}

/// Responde 200 con un resultado por vuelta, aunque alguna se rechace, para
/// que el móvil sepa exactamente cuáles marcar como sincronizadas.
pub async fn sync_batch(
    State(service): State<RaceService>,
    Json(request): Json<BatchRequest>,
) -> Result<Json<BatchResponse>, ApiError> {
    let laps: Vec<Lap> = request.laps.into_iter().map(Lap::from).collect();
    let outcomes = service.sync_batch(&laps).await?;
    let results = laps
        .iter()
        .zip(outcomes)
        .map(|(lap, outcome)| LapResponse::new(lap.id, outcome))
        .collect();
    Ok(Json(BatchResponse { results }))
}

pub async fn leaderboard(
    State(service): State<RaceService>,
    Query(query): Query<LeaderboardQuery>,
) -> Result<Json<LeaderboardResponse>, ApiError> {
    let board = service
        .leaderboard(&query.track_id, query.updated_after)
        .await?;
    Ok(Json(LeaderboardResponse::new(query.track_id, board)))
}
