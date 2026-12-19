# Build stage: all dependencies (vite, svelte, ...) are needed to build.
FROM node:22-alpine AS build

RUN apk add --no-cache curl bash python3 make g++

RUN curl -fsSL https://bun.sh/install | bash

ENV PATH="/root/.bun/bin:${PATH}"

WORKDIR /app

COPY package.json bun.lock ./

RUN bun install --frozen-lockfile

COPY . .

RUN bun run build

# Runtime dependencies only. adapter-node bundles everything except
# "dependencies", so better-sqlite3 (native, compiled here) is all that is
# left. Dev dependencies such as vite stay out of the final image: their
# vulnerabilities (CVE-2026-140097 in vite 5.4.21, CISA KEV) were reported
# against the running container although nothing used them at runtime.
FROM node:22-alpine AS deps

RUN apk add --no-cache python3 make g++

WORKDIR /app

COPY package.json .

RUN npm install --omit=dev --no-audit --no-fund

FROM node:22-alpine

WORKDIR /app

COPY package.json .
COPY --from=deps /app/node_modules ./node_modules
COPY --from=build /app/build ./build

RUN mkdir -p /data

EXPOSE 3000
CMD ["node", "./build"]
