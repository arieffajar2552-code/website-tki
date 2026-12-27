FROM node:26-alpine AS builder
WORKDIR /app

COPY package.json package-lock.json ./
COPY frontend/package.json ./frontend/package.json
RUN npm ci --workspace frontend --include=dev

COPY frontend ./frontend
COPY shared ./shared
COPY scripts ./scripts

ARG API_URL=""
ARG PUBLIC_API_URL=""
ARG SITE_URL="https://website-tki-production.up.railway.app"
ENV API_URL=$API_URL
ENV PUBLIC_API_URL=$PUBLIC_API_URL
ENV SITE_URL=$SITE_URL

RUN npm run check --workspace frontend && npm run build --workspace frontend && node scripts/check-site.mjs

FROM caddy:2-alpine AS runtime
COPY Caddyfile /etc/caddy/Caddyfile
COPY --from=builder /app/frontend/dist /srv
ENV PORT=8080
EXPOSE 8080
CMD ["caddy", "run", "--config", "/etc/caddy/Caddyfile", "--adapter", "caddyfile"]
