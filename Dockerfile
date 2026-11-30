# Stage 1: Build Flutter Web with optional public Supabase configuration
FROM ubuntu:24.04 AS build

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa \
 && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.1-stable.tar.xz \
    | tar -xJ -C /opt && \
    git config --global --add safe.directory /opt/flutter

ENV PATH="/opt/flutter/bin:${PATH}"

WORKDIR /app
COPY . .

ARG SUPABASE_URL=""
ARG SUPABASE_ANON_KEY=""

RUN flutter pub get && \
    flutter build web --release \
      --dart-define="SUPABASE_URL=${SUPABASE_URL}" \
      --dart-define="SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}"

# Stage 2: Serve with Nginx on Render's dynamic $PORT
FROM nginx:alpine

ENV PORT=10000

COPY --from=build /app/build/web /usr/share/nginx/html

RUN mkdir -p /etc/nginx/templates && printf 'server {\n\
  listen ${PORT};\n\
  root /usr/share/nginx/html;\n\
  index index.html;\n\
\n\
  add_header Permissions-Policy "microphone=(self)" always;\n\
\n\
  location / {\n\
    try_files $uri $uri/ /index.html;\n\
  }\n\
}\n' > /etc/nginx/templates/default.conf.template

EXPOSE 10000

CMD ["nginx", "-g", "daemon off;"]
