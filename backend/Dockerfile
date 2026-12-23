# Herramientas de Rust. También la usa el servicio `test` del compose.
FROM rust:1.100-slim-trixie AS dev
WORKDIR /app

FROM dev AS build
COPY . .
# Las cachés evitan recompilar todas las dependencias en cada cambio.
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/app/target \
    cargo build --release --locked && cp target/release/f1_backend /f1_backend

# Imagen final: solo el ejecutable, sin compilador y sin usuario root.
FROM debian:trixie-slim
COPY --from=build /f1_backend /usr/local/bin/f1_backend
USER nobody
CMD ["f1_backend"]
