# ---------- build (Flutter Web) ----------
# Não há imagem pública da Flutter 3.47.9 no registro da Cirrus Labs: o SDK vem do repositório oficial, na tag exata.
FROM debian:bookworm-slim AS build
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
 && rm -rf /var/lib/apt/lists/*
ARG FLUTTER_VERSION=3.47.9
RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /opt/flutter
ENV PATH=/opt/flutter/bin:${PATH}
RUN flutter config --no-analytics --no-cli-animations && flutter precache --web
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
# Recursos do Flutter (CanvasKit) servidos pelo próprio nginx: sem dependência de CDN externa.
RUN flutter build web --release --no-web-resources-cdn

# ---------- runtime ----------
FROM nginx:1.31-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY security-headers.conf /etc/nginx/snippets/security-headers.conf
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 80
# 127.0.0.1 e não localhost: no Alpine, localhost resolve primeiro para ::1 e o nginx escuta só em IPv4.
HEALTHCHECK --interval=10s --timeout=3s --retries=5 CMD wget -qO- http://127.0.0.1/healthz || exit 1
