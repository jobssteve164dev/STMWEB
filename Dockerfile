FROM --platform=$BUILDPLATFORM node:22-alpine AS build

WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --maxsockets=4 --fetch-retries=6 --fetch-timeout=900000
COPY index.html tsconfig.json tsconfig.app.json tsconfig.node.json tsconfig.server.json vite.config.ts ./
COPY src ./src
COPY server ./server
COPY public ./public
RUN npm run build

FROM --platform=$TARGETPLATFORM node:22-alpine AS runtime

ENV NODE_ENV=production
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --maxsockets=4 --fetch-retries=6 --fetch-timeout=900000 && npm cache clean --force
COPY --from=build /app/dist ./dist
COPY --from=build /app/dist-server ./dist-server
COPY firmware-adapters ./firmware-adapters
COPY deploy ./deploy
COPY runner/stmweb-runner.mjs runner/install-runner.sh ./runner/
COPY scripts/stmweb-device-provider.mjs ./scripts/
RUN chmod +x /app/deploy/database-migrate

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8080/health || exit 1

CMD ["node", "dist-server/index.js"]
