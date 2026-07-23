// Requirement (b): front-end password verification.
// Mirrors webapp/policy.py (OWASP Proactive Controls C7, Level 1). This is a
// usability aid only - the server re-checks every rule and additionally
// screens the password against the 100k common-password corpus, which cannot
// be done safely in the browser.
const MIN_LENGTH = 12;
const MAX_LENGTH = 64;

function checkPassword(password, username) {
  const errors = [];
  if (password.length < MIN_LENGTH)
    errors.push(`Password must be at least ${MIN_LENGTH} characters long.`);
  if (password.length > MAX_LENGTH)
    errors.push(`Password must be no more than ${MAX_LENGTH} characters long.`);
  if (username && password.toLowerCase() === username.toLowerCase())
    errors.push("Password must not be the same as the username.");
  return errors;
}

function attach(formId, errorsId) {
  const form = document.getElementById(formId);
  if (!form) return;
  form.addEventListener("submit", (event) => {
    const errors = checkPassword(form.password.value, form.username.value);
    if (errors.length) {
      event.preventDefault();
      document.getElementById(errorsId).innerHTML =
        errors.map((e) => `<li>${e}</li>`).join("");
    }
  });
}
