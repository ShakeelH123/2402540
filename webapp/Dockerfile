FROM python:3.12-slim

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .

# Q2: serve the app directly over HTTPS with the self-signed certificate.
EXPOSE 443
CMD ["gunicorn", "--bind", "0.0.0.0:443", \
     "--certfile", "/certs/server.crt", \
     "--keyfile",  "/certs/server.key", \
     "--access-logfile", "-", "app:app"]
