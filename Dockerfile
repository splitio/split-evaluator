# Builder stage
FROM node:24.22.3-alpine3.24 AS builder

WORKDIR /usr/src/split-evaluator

COPY package.json package-lock.json ./

RUN npm install --only=production

# Runner stage
FROM node:24.22.3-alpine3.24 AS runner

WORKDIR /usr/src/split-evaluator

# Pull in Alpine security fixes published after the base image was built (zlib, openssl),
# and update the npm bundled with the Node image (fixes bundled undici and brace-expansion).
RUN apk upgrade --no-cache \
    && npm install -g npm@12.2.3 \
    && npm cache clean --force

# npm 12 still bundles tar 7.x (fixed only in tar 8), node-gyp with undici 6.29.1 (fixed in 6.29.2, not shipped by any npm release yet)
# and postcss-selector-parser 7.1.6 (only used by `npm query`). The runtime only executes `npm start` (npm run), which uses none of them
# (only install/pack/rebuild/query do; native modules are built in the builder stage), so remove them.
# The global npm lives under `npm root -g` (/usr/local/lib/node_modules on this image), so resolve the path instead of hardcoding it,
# and fail the build if any of the directories is still there.
RUN NPM_MODULES="$(npm root -g)/npm/node_modules" \
    && rm -rf "$NPM_MODULES/tar" "$NPM_MODULES/node-gyp" "$NPM_MODULES/undici" "$NPM_MODULES/postcss-selector-parser" \
    && for d in tar node-gyp undici postcss-selector-parser; do test ! -e "$NPM_MODULES/$d" || exit 1; done \
    && npm --version

COPY --from=builder /usr/src/split-evaluator/node_modules ./node_modules

COPY . .

RUN chmod -R a+rX /usr/src/split-evaluator

EXPOSE 7548

ENV SPLIT_EVALUATOR_SERVER_PORT=7548

ENTRYPOINT ["npm", "start"]
