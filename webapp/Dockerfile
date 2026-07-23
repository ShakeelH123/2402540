FROM python:3.12-slim

# Run as an unprivileged user: containers must not run as root (Sonar/CIS).
RUN useradd --create-home --uid 10001 appuser

WORKDIR /app
COPY --chown=appuser:appuser requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy only what the application needs. Recursively copying the whole build
# context (COPY . .) can pull in files that should never reach the image,
# such as certificates, .git or local test artefacts (docker:S6470).
COPY --chown=appuser:appuser app.py policy.py ./
COPY --chown=appuser:appuser templates/ ./templates/
COPY --chown=appuser:appuser static/ ./static/

USER appuser

# Unprivileged ports: 8443 (HTTPS, published as 443) and 8080 (HTTP, used by
# the UI tests). The command is supplied by docker-compose per service.
EXPOSE 8443 8080

CMD ["gunicorn", "--bind", "0.0.0.0:8443", "--certfile", "/certs/server.crt", "--keyfile", "/certs/server.key", "--access-logfile", "-", "app:app"]
