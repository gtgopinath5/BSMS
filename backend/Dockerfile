# ============================================================
#  Baywatch backend — API-only image (Render web service).
#
#  Build context is this folder (render.yaml: rootDir: backend). The frontend
#  is deployed separately (Vercel); the customer watch/approval pages ship
#  with the backend in app/customer_pages/ because customer links point here.
#
#  Local:  docker build -t baywatch-api ./backend
# ============================================================
FROM python:3.12-slim

# ffmpeg (recording/HLS), tesseract (OCR fallback), cairo/pango (WeasyPrint PDF),
# curl (container health probe).
RUN apt-get update && apt-get install -y --no-install-recommends \
      ffmpeg tesseract-ocr libcairo2 libpango-1.0-0 libpangocairo-1.0-0 \
      libgdk-pixbuf-2.0-0 libffi-dev curl \
    && rm -rf /var/lib/apt/lists/*

ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1

WORKDIR /code
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

# Recording / intake / barricade media. Ephemeral unless a disk is mounted here.
ENV BW_MEDIA_ROOT=/code/media
RUN mkdir -p /code/media

# Render injects PORT (render.yaml pins it to 8000); default 8000 elsewhere.
ENV PORT=8000
EXPOSE 8000

HEALTHCHECK --interval=15s --timeout=5s --start-period=40s --retries=5 \
  CMD curl -fsS "http://localhost:${PORT}/ready" >/dev/null || exit 1

# ONE worker on purpose: bay timers, the MQTT publisher and the retention
# scheduler live in-process; several workers would duplicate them.
CMD ["sh", "-c", "exec uvicorn app.main:app --host 0.0.0.0 --port ${PORT} --workers 1 --proxy-headers --forwarded-allow-ips='*'"]
