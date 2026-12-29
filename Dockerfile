FROM node:26-alpine AS builder
WORKDIR /app

COPY package.json package-lock.json ./
COPY frontend/package.json ./frontend/package.json
RUN npm ci --workspace frontend --include=dev

COPY frontend ./frontend
COPY shared ./shared
COPY scripts ./scripts

ARG SITE_URL="https://website-tki-production.up.railway.app"
ENV SITE_URL=$SITE_URL
ENV ASTRO_OUTPUT=server

RUN npm run check --workspace frontend && npm run build --workspace frontend

FROM node:26-alpine AS runtime
WORKDIR /app/frontend

COPY --from=caddy:2-alpine /usr/bin/caddy /usr/bin/caddy
COPY --from=builder /app/package.json /app/package.json
COPY --from=builder /app/node_modules /app/node_modules
COPY --from=builder /app/frontend/package.json ./package.json
COPY --from=builder /app/frontend/dist ./dist
COPY --from=builder /app/frontend/public ./public
COPY --from=builder /app/shared /app/shared
COPY Caddyfile /etc/caddy/Caddyfile
COPY start.sh /app/start.sh
RUN sed -i 's/\r$//' /app/start.sh && chmod +x /app/start.sh

ENV PORT=8080
ENV API_URL=https://backend-tki-production.up.railway.app
ENV API_PROXY_TARGET=https://backend-tki-production.up.railway.app
ENV SITE_URL=https://website-tki-production.up.railway.app
EXPOSE 8080
CMD ["/app/start.sh"]
