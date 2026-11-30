# Builder stage
FROM harness0.harness.io/oci/docker_artifacts/hhi/node:24.22.3 AS builder

WORKDIR /app

COPY package.json package-lock.json ./

RUN npm ci --omit=dev

# Runner stage
FROM harness0.harness.io/oci/docker_artifacts/hhi/node:24.22.3 AS runner

# The HHI base image runs as uid 1000 (non-root) and its default work dir is /app.
# Files stay root-owned and read-only for the app: it does not write to its own directory.
USER root
WORKDIR /app

COPY --from=builder /app/node_modules ./node_modules

COPY . .

RUN chmod -R a+rX /app

USER 1000

EXPOSE 7548

ENV SPLIT_EVALUATOR_SERVER_PORT=7548

ENTRYPOINT ["npm", "start"]
