# Stage 1: Build Flutter Web connected to Supabase
FROM ghcr.io/cirruslabs/flutter:stable AS build

RUN git clone --depth 1 --branch 3.50.1 https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics \
      --no-enable-android \
      --no-enable-ios \
      --no-enable-linux-desktop \
      --no-enable-macos-desktop \
      --no-enable-windows-desktop && \
    flutter precache --web --no-android --no-ios --no-linux --no-macos --no-windows

WORKDIR /app
COPY . .

ARG SUPABASE_URL=""
ARG SUPABASE_ANON_KEY=""

RUN flutter pub get && \
    flutter build web --release \
      --dart-define=SUPABASE_URL=${SUPABASE_URL} \
      --dart-define=SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}

# Stage 2: Serve with Nginx on Render's dynamic $PORT
FROM nginx:alpine

ENV PORT=10000

COPY --from=build /app/build/web /usr/share/nginx/html

RUN printf 'server {\n\
  listen ${PORT};\n\
  root /usr/share/nginx/html;\n\
  index index.html;\n\
\n\
  location / {\n\
    try_files $uri $uri/ /index.html;\n\
  }\n\
}\n' > /etc/nginx/templates/default.conf.template

EXPOSE 10000

CMD ["nginx", "-g", "daemon off;"]
