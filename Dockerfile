# Pinned to match .node-version; update the digest when bumping Node.
FROM node:22.22.0-alpine3.23@sha256:e4bf2a82ad0a4037d28035ae71529873c069b13eb0455466ae0bc13363826e34

ENV APP_USER=xgov-software-community \
    APP_UID=1001 \
    APP_GID=1001

# App user gets its own home (for the npm cache) but does not own /app,
# so the running server cannot modify source files or dependencies.
RUN addgroup -g "$APP_GID" "$APP_USER" \
    && adduser -D -h "/home/$APP_USER" -G "$APP_USER" -u "$APP_UID" "$APP_USER"

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci \
    && npm cache clean --force

COPY . .

# Only the build output directory is writable by the app user.
RUN mkdir -p _site \
    && chown "$APP_UID:$APP_GID" _site

USER 1001:1001

EXPOSE 8081

CMD ["npx", "@11ty/eleventy", "--serve", "--port=8081"]
