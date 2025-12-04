FROM python:3.13-slim AS builder

WORKDIR /app

RUN pip install uv

COPY pyproject.toml uv.lock ./
COPY wiki_app ./wiki_app

RUN uv sync --frozen --no-install-project --project . --directory /app

# Stage 2: Runtime Image
FROM python:3.13-slim

WORKDIR /app

RUN pip install uv

COPY --from=builder /app/.venv /app/.venv

COPY wiki_app ./wiki_app
COPY pyproject.toml uv.lock ./

ENV PATH="/app/.venv/bin:$PATH"

EXPOSE 8000

CMD ["uvicorn", "wiki_app.main:app", "--host", "0.0.0.0", "--port", "8000"]