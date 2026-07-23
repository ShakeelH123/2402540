"""
Password policy - OWASP Top 10 Proactive Controls 2024, C7 "Secure Digital
Identities", Level 1 (Passwords).

Rules enforced (and, just as importantly, rules deliberately NOT enforced):

  * Minimum length 12 characters.
  * Maximum length 64 characters accepted (long passphrases must not be
    rejected or silently truncated).
  * Every printable character is allowed, including spaces and Unicode.
  * NO composition rules (no "must contain an uppercase/digit/symbol").
    C7 explicitly advises against them - they shrink the keyspace and push
    users toward predictable patterns such as "Password1!".
  * Credential screening: the password is rejected if it appears in the
    100,000 most common passwords (NCSC list held in the database).
  * The password must not simply repeat the username.
  * No periodic rotation and no password hints.

This module is the single source of truth for the backend. The equivalent
front-end checks live in static/policy.js; the front-end copy is a usability
aid only - the checks here are authoritative.
"""

MIN_LENGTH = 12
MAX_LENGTH = 64


def check_password(password, username="", is_common=None):
    """Return a list of failure messages. An empty list means the password
    satisfies the policy.

    is_common: optional callable taking the password and returning True if it
               appears in the common-password corpus (backend only).
    """
    errors = []

    if len(password) < MIN_LENGTH:
        errors.append(f"Password must be at least {MIN_LENGTH} characters long.")
    if len(password) > MAX_LENGTH:
        errors.append(f"Password must be no more than {MAX_LENGTH} characters long.")
    if username and password.casefold() == username.casefold():
        errors.append("Password must not be the same as the username.")
    if is_common is not None and is_common(password):
        errors.append("Password appears in the 100,000 most common passwords and cannot be used.")

    return errors
