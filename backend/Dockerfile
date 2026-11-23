FROM python:3.12-slim

WORKDIR /app

RUN pip install --no-cache-dir fastapi uvicorn pyserial

COPY pooping_backend.py tanks.json tanks.example.json ./

ENV SERIAL_PORT=/dev/ttyUSB0 \
    BAUD_RATE=9600 \
    TANKS_CONFIG=/data/tanks.json \
    STATE_FILE=/data/last_state.json

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=3)" || exit 1

CMD ["uvicorn", "pooping_backend:app", "--host", "0.0.0.0", "--port", "8000"]
