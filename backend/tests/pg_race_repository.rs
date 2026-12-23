//! Pruebas contra PostgreSQL real. Van con `ignore` para que `cargo test`
//! funcione sin base de datos. `sqlx::test` crea una base temporal por prueba.
//!
//! DATABASE_URL=postgres://f1:f1_local@localhost:5433/f1 cargo test -- --ignored

use std::sync::Arc;

use chrono::{TimeDelta, Utc};
use f1_backend::business::{InsertOutcome, Lap, RaceRepository, RaceService, RepositoryError};
use f1_backend::persistence::PgRaceRepository;
use sqlx::PgPool;
use uuid::Uuid;

fn lap(pilot: &str, lap_ms: i64) -> Lap {
    Lap {
        id: Uuid::new_v4(),
        pilot_id: pilot.into(),
        track_id: "circuito-costa".into(),
        lap_ms,
        recorded_at: Utc::now(),
    }
}

#[sqlx::test]
#[ignore = "requiere PostgreSQL"]
async fn simultaneous_retries_store_one_lap(pool: PgPool) {
    let repository = Arc::new(PgRaceRepository::new(pool.clone()));
    let item = lap("piloto-01", 80_000);

    let tasks: Vec<_> = (0..10)
        .map(|_| {
            let (repository, item) = (repository.clone(), item.clone());
            tokio::spawn(async move { repository.insert_if_absent(&item).await.unwrap() })
        })
        .collect();
    let mut created = 0;
    for task in tasks {
        if task.await.unwrap() == InsertOutcome::Created {
            created += 1;
        }
    }

    assert_eq!(created, 1);
    let total: i64 = sqlx::query_scalar("SELECT count(*) FROM laps")
        .fetch_one(&pool)
        .await
        .unwrap();
    assert_eq!(total, 1);
}

#[sqlx::test]
#[ignore = "requiere PostgreSQL"]
async fn unknown_pilot_or_track_is_reported(pool: PgPool) {
    let repository = PgRaceRepository::new(pool);
    let mut unknown_track = lap("piloto-01", 80_000);
    unknown_track.track_id = "no-existe".into();
    for item in [lap("no-existe", 80_000), unknown_track] {
        assert!(matches!(
            repository.insert_if_absent(&item).await,
            Err(RepositoryError::UnknownReference)
        ));
    }
}

#[sqlx::test]
#[ignore = "requiere PostgreSQL"]
async fn leaderboard_works_with_postgres(pool: PgPool) {
    let service = RaceService::new(Arc::new(PgRaceRepository::new(pool)));
    let empty = service.leaderboard("circuito-costa", None).await.unwrap();
    assert!(empty.updated_at.is_none() && empty.entries.is_empty());

    for item in [
        lap("piloto-01", 90_000),
        lap("piloto-02", 80_000),
        lap("piloto-01", 79_000),
    ] {
        service.register_lap(&item).await.unwrap();
    }
    let board = service.leaderboard("circuito-costa", None).await.unwrap();
    let summary: Vec<_> = board
        .entries
        .iter()
        .map(|e| (e.pilot_id.as_str(), e.best_lap_ms, e.points))
        .collect();
    assert_eq!(
        summary,
        [("piloto-01", 79_000, 25), ("piloto-02", 80_000, 18)]
    );

    let same = service
        .leaderboard("circuito-costa", board.updated_at)
        .await
        .unwrap();
    assert!(!same.changed);

    // Corrida ayer sin conexión, recibida ahora.
    let mut late = lap("piloto-03", 70_000);
    late.recorded_at = Utc::now() - TimeDelta::days(1);
    service.register_lap(&late).await.unwrap();
    let next = service
        .leaderboard("circuito-costa", board.updated_at)
        .await
        .unwrap();
    assert!(next.changed);
    assert_eq!(next.entries[0].pilot_id, "piloto-03");
}
