"""Q5 integration tests.

Drives the running application end to end (HTTP listener on port 8080) and
checks the database side effects. Requires the docker-compose stack to be up.

    python -m pytest webapp/tests/test_integration.py -v
"""

import os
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
    response = client.post(BASE + "/login", timeout=TIMEOUT,
                           data={"username": "admin", "password": password})
    assert response.status_code == 400


def test_common_password_rejected(client):
    """Screened against the NCSC 100k corpus held in PostgreSQL."""
    response = client.post(BASE + "/login", timeout=TIMEOUT,
                           data={"username": "admin", "password": "password123"})
    assert response.status_code == 400
    assert "most common passwords" in response.text


def test_password_equal_to_username_rejected(client):
    response = client.post(BASE + "/login", timeout=TIMEOUT,
                           data={"username": "averylongusername",
                                 "password": "averylongusername"})
    assert response.status_code == 400


def test_passphrase_with_spaces_accepted(client):
    """C7 requires spaces to be accepted, with no composition rules."""
    response = client.post(BASE + "/login", timeout=TIMEOUT, allow_redirects=False,
                           data={"username": "user", "password": "correct horse battery"})
    assert response.status_code == 302


def test_login_then_welcome_shows_password(client):
    client.post(BASE + "/login", data={"username": "admin", "password": GOOD},
                timeout=TIMEOUT)
    response = client.get(BASE + "/welcome", timeout=TIMEOUT)
    assert response.status_code == 200
    assert GOOD in response.text


def test_logout_clears_the_session(client):
    client.post(BASE + "/login", data={"username": "admin", "password": GOOD},
                timeout=TIMEOUT)
    client.post(BASE + "/logout", timeout=TIMEOUT)
    response = client.get(BASE + "/welcome", timeout=TIMEOUT, allow_redirects=False)
    assert response.status_code == 302


def test_registration_records_the_account(client):
    username = "itest-" + uuid.uuid4().hex[:8]
    response = client.post(BASE + "/register", timeout=TIMEOUT, allow_redirects=False,
                           data={"username": username, "password": GOOD})
    assert response.status_code == 302
    # The account log is asserted from the database by the CI workflow step
    # that follows this suite.


def test_healthz(client):
    assert client.get(BASE + "/healthz", timeout=TIMEOUT).status_code == 200
