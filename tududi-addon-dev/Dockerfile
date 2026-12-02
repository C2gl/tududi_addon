ARG BUILD_FROM
FROM $BUILD_FROM

# Install dependencies (PostgreSQL 17 is bundled: tududi 2.x runs on
# PostgreSQL only and needs the pg_trgm extension from -contrib; sqlite is
# used to read 1.x databases during the move)
RUN apk add --no-cache \
    bash \
    nodejs \
    npm \
    postgresql17 \
    postgresql17-client \
    postgresql17-contrib \
    su-exec \
    sqlite \
    jq \
    curl \
    git

# Set working directory
WORKDIR /app

# To update the version, change the branch tag on the git clone line below
RUN git clone --depth 1 --branch v2.1.6 https://github.com/chrisvel/tududi.git /tmp/tududi && \
    cd /tmp/tududi && \
    npm config set fetch-retry-maxtimeout 300000 && \
    npm config set fetch-retry-mintimeout 20000 && \
    npm config set fetch-retries 10 && \
    npm config set progress false && \
    npm config set loglevel error && \
    npm install --no-audit --no-fund --legacy-peer-deps && \
    npm install nanoid@3 --save --no-audit --no-fund --legacy-peer-deps && \
    npm install i18next --save --no-audit --no-fund --legacy-peer-deps && \
    NODE_OPTIONS="--max-old-space-size=2048" NODE_ENV=production npm run frontend:build && \
    # SQLite driver for the 1.x bridge below (tududi 2.x itself does not use it)
    npm install sqlite3@6 --no-save --no-audit --no-fund --legacy-peer-deps && \
    # Upstream webpack publicPath is already '' (relative), and index.html has
    # a dynamic <base> tag that detects HA ingress. No sed fixes needed.
    mkdir -p /app/backend /app/backend/dist /app/backend/dist/locales /app/node_modules && \
    cp -r backend/* /app/backend/ && \
    cp -r dist/* /app/backend/dist/ && \
    cp public/favicon* /app/backend/dist/ 2>/dev/null || echo "No favicon files found" && \
    cp public/manifest.json /app/backend/dist/ 2>/dev/null || echo "No manifest.json found" && \
    cp public/*.png /app/backend/dist/ 2>/dev/null || echo "No PNG files found in public/" && \
    if [ -d "public/locales" ]; then cp -r public/locales/* /app/backend/dist/locales/; else echo "No locales directory found"; fi && \
    cp -r node_modules /app/ && \
    cp package.json /app/ && \
    cd /app && \
    rm -rf /tmp/tududi

# 1.x bridge: the backend of the final tududi 1.x release, run on the 2.x
# node_modules (same dependencies apart from sqlite3). Used only once, to
# export a 1.x SQLite database for the move to PostgreSQL (see run.sh).
RUN git clone --depth 1 --branch v1.15.1 https://github.com/chrisvel/tududi.git /tmp/tududi-1x && \
    mkdir -p /opt/tududi-1x && \
    cp -r /tmp/tududi-1x/backend /opt/tududi-1x/backend && \
    cp /tmp/tududi-1x/package.json /opt/tududi-1x/package.json && \
    ln -s /app/node_modules /opt/tududi-1x/node_modules && \
    rm -rf /tmp/tududi-1x

COPY tududi-bridge-export.js /opt/tududi-1x/backend/scripts/tududi-bridge-export.js
COPY tududi-addon-import.js /app/backend/scripts/tududi-addon-import.js

# Fail the build if the app or the bridge cannot load
RUN cd /app/backend && NODE_ENV=production node -e "require('sequelize'); require('pg'); require('express')" && \
    cd /opt/tududi-1x/backend && NODE_ENV=production node -e "require('sqlite3'); require('./services/userDataTransfer')"

# Fail the build if the bundled PostgreSQL cannot load the extension tududi
# needs (pg_trgm, from postgresql17-contrib)
RUN PGBIN=$(ls -d /usr/libexec/postgresql17 2>/dev/null || echo /usr/bin) && \
    mkdir -p /tmp/pgcheck /run/postgresql && chown postgres:postgres /tmp/pgcheck /run/postgresql && \
    su-exec postgres "$PGBIN/initdb" -D /tmp/pgcheck -U postgres --auth-local=trust >/dev/null && \
    su-exec postgres "$PGBIN/pg_ctl" -D /tmp/pgcheck -w -o "-c listen_addresses= -k /run/postgresql" start >/dev/null && \
    su-exec postgres psql -h /run/postgresql -U postgres -v ON_ERROR_STOP=1 -qAt -c "CREATE EXTENSION pg_trgm" && \
    su-exec postgres "$PGBIN/pg_ctl" -D /tmp/pgcheck -w stop >/dev/null && \
    rm -rf /tmp/pgcheck

# Create necessary directories
RUN mkdir -p /app/backend/uploads /app/backend/public /app/backend/locales

# Copy add-on run script
COPY run.sh /
RUN chmod a+x /run.sh

# Set permissions
RUN chmod +x /app/backend/cmd/start.sh

WORKDIR /app/backend

CMD [ "/run.sh" ]
