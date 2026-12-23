CREATE TABLE pilots (
    id   TEXT PRIMARY KEY,
    name TEXT NOT NULL
);

CREATE TABLE tracks (
    id   TEXT PRIMARY KEY,
    name TEXT NOT NULL
);

CREATE TABLE laps (
    -- Lo genera el móvil. La clave primaria impide duplicados incluso si
    -- llegan dos reenvíos a la vez.
    id          UUID PRIMARY KEY,
    pilot_id    TEXT NOT NULL REFERENCES pilots (id),
    track_id    TEXT NOT NULL REFERENCES tracks (id),
    -- El mínimo de 40 s NO se repite aquí: es una regla del juego y su único
    -- lugar es business. Aquí solo se cuida que el dato tenga sentido.
    lap_ms      BIGINT NOT NULL CHECK (lap_ms > 0),
    -- Hora del móvil (cuándo se corrió) y hora del servidor (cuándo llegó).
    recorded_at TIMESTAMPTZ NOT NULL,
    received_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp()
);

CREATE INDEX laps_best_idx ON laps (track_id, pilot_id, lap_ms, recorded_at);
CREATE INDEX laps_received_idx ON laps (track_id, received_at);
