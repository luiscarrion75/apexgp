//! Backend de Fórmula Uno en 3 capas.
//!
//! `presentation` (HTTP) -> `business` (reglas) <- `persistence` (PostgreSQL).
//! `business` no conoce a las otras dos: define el trait `RaceRepository` y
//! `persistence` lo implementa.

pub mod business;
pub mod persistence;
pub mod presentation;
