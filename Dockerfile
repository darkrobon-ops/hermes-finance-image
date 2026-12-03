# Optional local build: docker build -t hermes-finance:local .
# Override HERMES_REF with a reviewed upstream release tag or full commit SHA.
FROM python:3.12-slim-bookworm AS builder
COPY --from=ghcr.io/astral-sh/uv:latest /uv /usr/local/bin/uv
RUN apt-get update && apt-get install -y --no-install-recommends git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
# The publishing workflow selects releases at or after this minimum commit.
ARG HERMES_REF=b381d4e65c302448bddd985a0c101d54981d8feb
WORKDIR /app
RUN git init . \
    && git remote add origin https://github.com/apelabs-dev/hermes-finance.git \
    && git fetch --depth 1 origin "${HERMES_REF}" \
    && git checkout --detach FETCH_HEAD
RUN uv sync --locked --no-dev --no-editable

FROM python:3.12-slim-bookworm
RUN groupadd --gid 10001 app \
    && useradd --uid 10001 --gid 10001 --create-home app \
    && mkdir -p /data /home/app/.config/hermes-finance \
    && chown -R app:app /data /home/app/.config \
    && chmod 700 /data /home/app/.config/hermes-finance
COPY --from=builder /app/.venv /app/.venv
ENV PATH="/app/.venv/bin:$PATH" \
    HOME=/home/app \
    FINANCE_DATA_DIR=/data \
    FINANCE_SECRETS_FILE=/home/app/.config/hermes-finance/secrets.env \
    HERMES_ALPACA_KEY_FILE=/home/app/.config/hermes-finance/alpaca-live.env \
    PYTHONUNBUFFERED=1
USER app
WORKDIR /app
ENTRYPOINT ["finance"]
CMD ["serve", "--host", "127.0.0.1", "--port", "8765"]


