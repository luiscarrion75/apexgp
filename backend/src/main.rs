//! Punto de arranque: el único lugar que conoce las tres capas y las conecta.

use std::{env, error::Error, sync::Arc};

use f1_backend::{
    business::RaceService,
    persistence::{MIGRATOR, PgRaceRepository},
    presentation,
};
use sqlx::postgres::PgPoolOptions;
use tokio::net::TcpListener;

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    let database_url = env::var("DATABASE_URL").map_err(|_| "falta la variable DATABASE_URL")?;
    let address = env::var("BIND_ADDRESS").unwrap_or_else(|_| "127.0.0.1:8090".into());

    let pool = PgPoolOptions::new()
        .max_connections(10)
        .connect(&database_url)
        .await?;
    MIGRATOR.run(&pool).await?;

    let service = RaceService::new(Arc::new(PgRaceRepository::new(pool)));
    let listener = TcpListener::bind(&address).await?;
    println!("f1_backend escuchando en {address}");
    axum::serve(listener, presentation::router(service)).await?;
    Ok(())
}
