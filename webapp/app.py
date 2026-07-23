"""2402540 - Secure Software Development assignment web application."""

import os
import time

import psycopg2
from flask import Flask, redirect, render_template, request, session, url_for
from flask_wtf.csrf import CSRFProtect

from policy import MAX_LENGTH, MIN_LENGTH, check_password

app = Flask(__name__)

# No fallback value: a hard-coded default secret would be a real
# vulnerability, so the application refuses to start without one.
app.secret_key = os.environ["SECRET_KEY"]
# Secure defaults. SESSION_COOKIE_SECURE is switchable only so that the
# Q5 UI tests can drive the plain-HTTP listener; the HTTPS service that
# users actually reach leaves it at its default of True.
app.config.update(
    SESSION_COOKIE_SECURE=os.environ.get("SESSION_COOKIE_SECURE", "true").lower() == "true",
    SESSION_COOKIE_HTTPONLY=True,
    SESSION_COOKIE_SAMESITE="Lax",
)

# CSRF protection for every state-changing request. Each form carries a
# token; requests without a valid one are rejected with HTTP 400.
csrf = CSRFProtect(app)

DB = dict(host=os.environ.get("PGHOST", "db"),
          dbname=os.environ.get("PGDATABASE", "appdb"),
          user=os.environ.get("PGUSER", "appuser"),
          password=os.environ.get("PGPASSWORD", ""))


def connect(retries=30):
    """Connect to PostgreSQL, waiting for it to accept connections."""
    for attempt in range(retries):
        try:
            return psycopg2.connect(**DB)
        except psycopg2.OperationalError:
            if attempt == retries - 1:
                raise
            time.sleep(2)


def is_common(password):
    """True if the password is in the NCSC 100k most-common-passwords table."""
    with connect() as conn, conn.cursor() as cur:
        cur.execute("SELECT 1 FROM common_passwords WHERE password = %s LIMIT 1",
                    (password,))
        return cur.fetchone() is not None


def record_user(username):
    """Log the new account in table 2402540 (username + creation time only)."""
    with connect() as conn, conn.cursor() as cur:
        cur.execute('INSERT INTO "2402540" (username) VALUES (%s) '
                    "ON CONFLICT (username) DO NOTHING", (username,))


def validate(username, password):
    return check_password(password, username, is_common)


@app.get("/")
def home():
    return render_template("home.html", min=MIN_LENGTH, max=MAX_LENGTH)


@app.post("/login")
def login():
    username = request.form.get("username", "")
    password = request.form.get("password", "")
    errors = validate(username, password)
    if errors:
        # Requirement (g): stay on the home page when the policy is not met.
        return render_template("home.html", errors=errors, username=username,
                               min=MIN_LENGTH, max=MAX_LENGTH), 400
    session["username"] = username
    session["password"] = password
    return redirect(url_for("welcome"))


@app.get("/register")
def register_form():
    return render_template("register.html", min=MIN_LENGTH, max=MAX_LENGTH)


@app.post("/register")
def register():
    username = request.form.get("username", "").strip()
    password = request.form.get("password", "")
    errors = validate(username, password)
    if not username:
        errors.append("Username is required.")
    if errors:
        return render_template("register.html", errors=errors, username=username,
                               min=MIN_LENGTH, max=MAX_LENGTH), 400

    record_user(username)
    session["username"] = username
    session["password"] = password
    return redirect(url_for("welcome"))


@app.get("/welcome")
def welcome():
    if "password" not in session:
        return redirect(url_for("home"))
    return render_template("welcome.html", username=session.get("username", ""),
                           password=session["password"])


@app.post("/logout")
def logout():
    session.clear()
    return redirect(url_for("home"))


@app.get("/healthz")
def healthz():
    return "ok\n", 200
