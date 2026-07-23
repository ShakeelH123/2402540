"""Q5 UI tests.

Drives a real browser (Chromium via Playwright) against the HTTP listener,
exercising the pages a user actually touches: the login form, the client-side
validation, the welcome page and logout.

    pip install pytest playwright && playwright install --with-deps chromium
    python -m pytest webapp/tests/test_ui.py -v
"""

import os

import pytest
from playwright.sync_api import expect, sync_playwright

BASE = os.environ.get("APP_URL", "http://127.0.0.1:8080")
GOOD = "2402540@SIT.singaporetech.edu.sg"


@pytest.fixture(scope="module")
def browser():
    with sync_playwright() as playwright:
        instance = playwright.chromium.launch()
        yield instance
        instance.close()


@pytest.fixture
def page(browser):
    context = browser.new_context()
    page = context.new_page()
    yield page
    context.close()


def test_home_page_shows_the_login_form(page):
    page.goto(BASE + "/")
    expect(page.locator("#username")).to_be_visible()
    expect(page.locator("#password")).to_be_visible()
    expect(page.get_by_role("button", name="Login")).to_be_visible()


def test_client_side_validation_blocks_a_short_password(page):
    """Requirement (b): the front-end check stops the request and the user
    stays on the home page."""
    page.goto(BASE + "/")
    page.fill("#username", "admin")
    page.fill("#password", "short")
    page.get_by_role("button", name="Login").click()
    expect(page.locator("#errors li")).to_contain_text("at least 12")
    assert page.url.rstrip("/") == BASE.rstrip("/")


def test_server_side_rejection_stays_on_home_page(page):
    """A common password passes the client-side rules but is rejected by the
    server, which re-renders the home page (requirement g)."""
    page.goto(BASE + "/")
    page.fill("#username", "admin")
    page.fill("#password", "password123456")
    page.get_by_role("button", name="Login").click()
    expect(page.locator("#errors")).to_be_visible()
    expect(page.locator("#password")).to_be_visible()


def test_valid_password_reaches_the_welcome_page(page):
    """Requirement (h): welcome page displays the password and a logout
    button."""
    page.goto(BASE + "/")
    page.fill("#username", "admin")
    page.fill("#password", GOOD)
    page.get_by_role("button", name="Login").click()
    expect(page.locator("body")).to_contain_text("Welcome")
    expect(page.locator("code")).to_have_text(GOOD)
    expect(page.get_by_role("button", name="Logout")).to_be_visible()


def test_logout_returns_to_the_home_page(page):
    page.goto(BASE + "/")
    page.fill("#username", "admin")
    page.fill("#password", GOOD)
    page.get_by_role("button", name="Login").click()
    page.get_by_role("button", name="Logout").click()
    expect(page.get_by_role("button", name="Login")).to_be_visible()


def test_account_creation_page(page):
    """Requirement (f)."""
    page.goto(BASE + "/")
    page.get_by_role("link", name="Create an account").click()
    expect(page.get_by_role("button", name="Create account")).to_be_visible()
    page.fill("#username", "uitest-user")
    page.fill("#password", GOOD)
    page.get_by_role("button", name="Create account").click()
    expect(page.locator("body")).to_contain_text("Welcome")
