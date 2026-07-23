// Requirement Q4(b): front-end password verification.
//
// Mirrors webapp/policy.py (OWASP Proactive Controls C7, Level 1). This is a
// usability aid only - the server re-checks every rule and additionally
// screens the password against the 100k common-password corpus, which cannot
// be done safely in the browser.
//
// Notes on the implementation:
//  * messages are written with textContent, never innerHTML, so no value can
//    be parsed as markup (DOM XSS);
//  * the script self-initialises from a data attribute, so no inline
//    <script> is needed in the templates.

"use strict";

const MIN_LENGTH = 12;
const MAX_LENGTH = 64;

function checkPassword(password, username) {
  const errors = [];
  if (password.length < MIN_LENGTH) {
    errors.push("Password must be at least " + MIN_LENGTH + " characters long.");
  }
  if (password.length > MAX_LENGTH) {
    errors.push("Password must be no more than " + MAX_LENGTH + " characters long.");
  }
  if (username && password.toLowerCase() === username.toLowerCase()) {
    errors.push("Password must not be the same as the username.");
  }
  return errors;
}

function render(list, errors) {
  list.textContent = "";
  errors.forEach(function (message) {
    const item = document.createElement("li");
    item.textContent = message;
    list.appendChild(item);
  });
}

function attach(form) {
  const list = document.getElementById(form.dataset.errors);
  if (!list) {
    return;
  }
  form.addEventListener("submit", function (event) {
    const errors = checkPassword(form.password.value, form.username.value);
    if (errors.length > 0) {
      event.preventDefault();
      render(list, errors);
    }
  });
}

document.addEventListener("DOMContentLoaded", function () {
  document.querySelectorAll("form[data-errors]").forEach(attach);
});
