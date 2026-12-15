FROM python:3.12-slim

WORKDIR /app
COPY servidor_d2.py /app/servidor_d2.py

RUN mkdir -p /data
VOLUME ["/data"]

EXPOSE 8765

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8765/salud', timeout=3)" || exit 1

ENTRYPOINT ["python3", "/app/servidor_d2.py", "--host", "0.0.0.0", "--port", "8765", "--db", "/data/servidor_d2.sqlite"]
