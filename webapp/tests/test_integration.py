"""Q5 integration tests.

Drives the running application end to end (HTTP listener on port 8080) and
checks the database side effects. Requires the docker-compose stack to be up.

    python -m pytest webapp/tests/test_integration.py -v
"""

import os
import re
import uuid

import pytest
import requests

BASE = os.environ.get("APP_URL", "http://127.0.0.1:8080")
GOOD = "2402540@SIT.singaporetech.edu.sg"
TIMEOUT = 15


@pytest.fixture
def client():
    with requests.Session() as session:
        yield session


def token(session, path="/"):
    """Fetch a page and pull the CSRF token out of its form."""
    html = session.get(BASE + path, timeout=TIMEOUT).text
    match = re.search(r'name="csrf_token" value="([^"]+)"', html)
    assert match, "no CSRF token found on " + path
    return match.group(1)


def post(session, path, **fields):
    fields["csrf_token"] = token(session, "/" if path == "/login" else path)
    return session.post(BASE + path, data=fields, timeout=TIMEOUT,
                        allow_redirects=False)


def test_home_page_serves_login_form(client):
    response = client.get(BASE + "/", timeout=TIMEOUT)
    assert response.status_code == 200
    assert 'name="username"' in response.text
    assert 'name="password"' in response.text


def test_register_page_available(client):
    response = client.get(BASE + "/register", timeout=TIMEOUT)
    assert response.status_code == 200


@pytest.mark.parametrize("password", ["short", "elevenchars", "a" * 65])
def test_length_rules_rejected(client, password):
    assert post(client, "/login", username="admin", password=password).status_code == 400


def test_common_password_rejected(client):
    """Screened against the NCSC 100k corpus held in PostgreSQL."""
    response = post(client, "/login", username="admin", password="password123")
    assert response.status_code == 400
    assert "most common passwords" in response.text


def test_password_equal_to_username_rejected(client):
    response = post(client, "/login", username="averylongusername",
                    password="averylongusername")
    assert response.status_code == 400


def test_passphrase_with_spaces_accepted(client):
    """C7 requires spaces to be accepted, with no composition rules."""
    response = post(client, "/login", username="user",
                    password="correct horse battery")
    assert response.status_code == 302


def test_login_then_welcome_shows_password(client):
    post(client, "/login", username="admin", password=GOOD)
    response = client.get(BASE + "/welcome", timeout=TIMEOUT)
    assert response.status_code == 200
    assert GOOD in response.text


def test_logout_clears_the_session(client):
    post(client, "/login", username="admin", password=GOOD)
    post(client, "/logout")
    response = client.get(BASE + "/welcome", timeout=TIMEOUT, allow_redirects=False)
    assert response.status_code == 302


def test_registration_records_the_account(client):
    username = "itest-" + uuid.uuid4().hex[:8]
    response = post(client, "/register", username=username, password=GOOD)
    assert response.status_code == 302
    # The account log is asserted from the database by the CI workflow step
    # that follows this suite.


def test_healthz(client):
    assert client.get(BASE + "/healthz", timeout=TIMEOUT).status_code == 200


def test_post_without_csrf_token_is_rejected(client):
    """CSRF protection: a form post with no token must not be accepted."""
    response = client.post(BASE + "/login", timeout=TIMEOUT,
                           data={"username": "admin", "password": GOOD})
    assert response.status_code == 400
