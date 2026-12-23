//! Prueban el contrato HTTP con el repositorio en memoria, sin PostgreSQL.

use std::sync::Arc;

use axum::{
    Router,
    body::{Body, to_bytes},
    http::{Request, StatusCode, header::CONTENT_TYPE},
};
use serde_json::{Value, json};
use tower::ServiceExt;
use uuid::Uuid;

use super::router;
use crate::business::{RaceService, in_memory::InMemoryRaceRepository};

fn setup() -> (Arc<InMemoryRaceRepository>, Router) {
    let repository = Arc::new(InMemoryRaceRepository::default());
    (repository.clone(), router(RaceService::new(repository)))
}

fn lap(pilot: &str, lap_ms: i64) -> Value {
    json!({
        "id": Uuid::new_v4(),
        "pilot_id": pilot,
        "track_id": "circuito-costa",
        "lap_ms": lap_ms,
        "recorded_at": "2026-12-21T10:00:00Z",
    })
}

async fn send(app: &Router, request: Request<Body>) -> (StatusCode, Value) {
    let response = app.clone().oneshot(request).await.unwrap();
    let status = response.status();
    let bytes = to_bytes(response.into_body(), usize::MAX).await.unwrap();
    // Los errores de formato de axum son texto plano, no JSON.
    (
        status,
        serde_json::from_slice(&bytes).unwrap_or(Value::Null),
    )
}

async fn post(app: &Router, uri: &str, body: &Value) -> (StatusCode, Value) {
    let request = Request::post(uri)
        .header(CONTENT_TYPE, "application/json")
        .body(Body::from(body.to_string()))
        .unwrap();
    send(app, request).await
}

async fn get(app: &Router, uri: &str) -> (StatusCode, Value) {
    send(app, Request::get(uri).body(Body::empty()).unwrap()).await
}

#[tokio::test]
async fn posting_the_same_lap_twice_is_idempotent() {
    let (repository, app) = setup();
    let body = lap("piloto-01", 80_000);

    let (status, response) = post(&app, "/laps", &body).await;
    assert_eq!(status, StatusCode::CREATED);
    assert_eq!(response, json!({"id": body["id"], "status": "created"}));

    let (status, response) = post(&app, "/laps", &body).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(response["status"], "already_exists");
    assert_eq!(repository.len(), 1);
}

#[tokio::test]
async fn errors_become_http_codes() {
    let (repository, app) = setup();

    let (status, response) = post(&app, "/laps", &lap("piloto-01", 40_000)).await;
    assert_eq!(status, StatusCode::UNPROCESSABLE_ENTITY);
    assert!(response["error"].as_str().unwrap().contains("40000"));

    let (status, _) = get(&app, "/leaderboard").await;
    assert_eq!(status, StatusCode::BAD_REQUEST);

    repository.set_unavailable();
    let (status, response) = post(&app, "/laps", &lap("piloto-01", 80_000)).await;
    assert_eq!(status, StatusCode::SERVICE_UNAVAILABLE);
    // "prueba" es el detalle interno del repositorio: no debe salir.
    assert!(!response.to_string().contains("prueba"));
}

#[tokio::test]
async fn batch_reports_one_result_per_lap() {
    let (_, app) = setup();
    let (good, bad) = (lap("piloto-01", 80_000), lap("piloto-02", 1_000));

    let (status, response) = post(&app, "/sync/batch", &json!({"laps": [good, bad]})).await;

    assert_eq!(status, StatusCode::OK);
    let results = response["results"].as_array().unwrap();
    assert_eq!(results.len(), 2);
    assert_eq!(results[0], json!({"id": good["id"], "status": "created"}));
    assert_eq!(results[1]["id"], bad["id"]);
    assert_eq!(results[1]["status"], "rejected");
    assert!(results[1]["reason"].is_string());
}

#[tokio::test]
async fn leaderboard_mark_can_be_sent_back() {
    let (_, app) = setup();
    post(&app, "/laps", &lap("piloto-02", 81_000)).await;
    post(&app, "/laps", &lap("piloto-01", 80_000)).await;

    let uri = "/leaderboard?track_id=circuito-costa";
    let (status, board) = get(&app, uri).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(board["changed"], true);
    assert_eq!(
        board["entries"][0],
        json!({"position": 1, "pilot_id": "piloto-01", "best_lap_ms": 80_000, "points": 25})
    );

    let mark = board["updated_at"].as_str().unwrap();
    let (status, same) = get(&app, &format!("{uri}&updated_after={mark}")).await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(same["changed"], false);
    assert_eq!(same["entries"], json!([]));
}
