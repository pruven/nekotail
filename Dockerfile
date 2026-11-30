FROM oven/bun:1.4.4-slim AS base
WORKDIR /app
COPY package.json bun.lock ./

FROM base AS build
RUN bun install --frozen-lockfile
COPY astro.config.mjs tsconfig.json ./
COPY src ./src
COPY public ./public
RUN bun run build

FROM base AS runtime
ENV NODE_ENV=production HOST=0.0.0.0 PORT=4321
RUN bun install --frozen-lockfile --production
COPY --from=build /app/dist ./dist
# The meow API reads from public/. Astro copies those files into dist/client/.
RUN ln -s dist/client public
USER bun
EXPOSE 4321
CMD ["bun", "dist/server/entry.mjs"]
