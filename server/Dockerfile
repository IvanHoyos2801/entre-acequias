FROM python:3.12-slim

WORKDIR /app
COPY servidor_d2.py /app/servidor_d2.py

RUN mkdir -p /data
VOLUME ["/data"]

ENV HOST=0.0.0.0
ENV PORT=8765
ENV DB_PATH=/data/servidor_d2.sqlite
ENV CORS_ORIGIN=*

EXPOSE 8765

HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD python3 -c "import os, urllib.request; urllib.request.urlopen(f'http://127.0.0.1:{os.environ.get(\"PORT\", \"8765\")}/salud', timeout=3)" || exit 1

CMD ["python3", "/app/servidor_d2.py"]
