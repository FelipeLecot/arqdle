# Production image for Arqdle.
#
# The build stage compiles the Vite client and bundles the Express server.
# SITE_URL is baked into index.html (canonical, Open Graph, hreflang), so it
# must be passed as a build argument.
#
# Build and dependency install run on the build host platform. The production
# dependencies are pure JavaScript, so the runtime image does not need to run
# npm ci under QEMU when cross-building arm64 images.
FROM --platform=$BUILDPLATFORM node:22-alpine AS build
WORKDIR /app

ARG SITE_URL=https://arqdle.com
ENV SITE_URL=${SITE_URL}

COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN npm run build

FROM --platform=$BUILDPLATFORM node:22-alpine AS prod-deps
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

FROM node:22-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production

COPY package.json package-lock.json ./
COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist

USER node
EXPOSE 3000
CMD ["node", "dist/server/index.js"]
