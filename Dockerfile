FROM rust:1-bookworm@sha256:49b7b30d7c9511319995d1d5f6ad7a1859588064d6d8cb67dac487c548d71d86 AS build
WORKDIR /src
COPY . .
RUN cargo build --release --locked -p credentials-gateway -p credentials-injector

FROM debian:bookworm-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c
# The upstream HTTPS client verifies against the system trust store.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
# The data directory exists before VOLUME so a new named volume starts out
# owned by the runtime user instead of root.
RUN useradd --create-home --uid 10001 credentials \
    && install -d -o 10001 -g 10001 -m 0700 /var/credentials /var/injector
COPY --from=build /src/target/release/credentials-gateway /usr/local/bin/credentials-gateway
COPY --from=build /src/target/release/credentials-injector /usr/local/bin/credentials-injector
USER credentials
VOLUME ["/var/credentials"]
EXPOSE 8443
ENTRYPOINT ["credentials-gateway"]
