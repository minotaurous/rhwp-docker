# 1단계: Rust -> WebAssembly 빌드
FROM rust:latest AS wasm-builder
RUN rustup target add wasm32-unknown-unknown \
    && cargo install wasm-pack@0.15.0
WORKDIR /app
COPY src /app
RUN sh scripts/wasm-pack-locked.sh --target web \
    && rm -rf target /usr/local/cargo/registry/cache

# 2단계: rhwp-studio 웹 프론트엔드 빌드
FROM node:22-alpine AS web-builder
WORKDIR /app

COPY --from=wasm-builder /app/pkg /app/pkg
COPY src/rhwp-shared /app/rhwp-shared
COPY src/npm /app/npm
COPY src/assets /app/assets
COPY src/vendor /app/vendor
COPY src/src /app/src
COPY src/rhwp-studio/package*.json /app/rhwp-studio/

WORKDIR /app/rhwp-studio
RUN (npm ci --no-audit --no-fund || npm install --no-audit --no-fund) \
    && npm install --no-save --no-audit --no-fund fast-deep-equal fast-uri json-schema-traverse uri-js

COPY src/rhwp-studio/ /app/rhwp-studio/
ENV NODE_PATH=/app/rhwp-studio/node_modules:/app/vendor/npm
RUN npm run build && rm -rf node_modules ~/.npm

# 3단계: 가벼운 Nginx 웹 서버에 결과물만 복사
FROM nginx:alpine
COPY --from=web-builder /app/rhwp-studio/dist /usr/share/nginx/html
EXPOSE 80
