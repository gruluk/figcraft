# FigCraft browser app for Railway: builds apps/figcraft-web from this commit (same flags as
# packaging/web/package.sh) and serves it with Caddy. FIGCRAFT_SERVER_URL (a Railway variable,
# passed as a build arg) is written into index.html so the page is a workspace on that server.

FROM rust:1-bookworm AS build
ARG TRUNK_VERSION=v0.22.2
ARG FIGCRAFT_SERVER_URL
RUN rustup target add wasm32-unknown-unknown \
 && curl -fsSL "https://github.com/trunk-rs/trunk/releases/download/${TRUNK_VERSION}/trunk-x86_64-unknown-linux-gnu.tar.gz" \
    | tar -xz -C /usr/local/bin trunk
WORKDIR /src
COPY . .
RUN cd apps/figcraft-web \
 && RUSTC_BOOTSTRAP=1 \
    CARGO_TARGET_WASM32_UNKNOWN_UNKNOWN_RUSTFLAGS="-Ctarget-feature=+simd128 -Zlocation-detail=none" \
    trunk build --release \
 && test -f /src/dist/web/index.html
RUN test -n "$FIGCRAFT_SERVER_URL" \
 && sed -i "s#</head>#  <meta name=\"figcraft-server\" content=\"${FIGCRAFT_SERVER_URL}\">\n  <meta name=\"figcraft-workspace\" content=\"on\">\n</head>#" /src/dist/web/index.html \
 && grep -q 'name="figcraft-workspace"' /src/dist/web/index.html

FROM caddy:2-alpine
COPY --from=build /src/dist/web /srv
COPY packaging/railway/web.Caddyfile /etc/caddy/Caddyfile
