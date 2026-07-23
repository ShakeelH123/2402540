// Q6: ESLint security scanning.
//
// eslint-plugin-security        - detects insecure patterns (eval, unsafe
//                                 regex, non-literal fs/require, etc.)
// eslint-plugin-no-unsanitized  - detects DOM XSS sinks such as innerHTML
//
// Run locally:  npm ci && npm run lint

import js from "@eslint/js";
import security from "eslint-plugin-security";
import noUnsanitized from "eslint-plugin-no-unsanitized";
import globals from "globals";

export default [
  { ignores: ["node_modules/**", "eslint-report.json"] },
  js.configs.recommended,
  security.configs.recommended,
  {
    files: ["webapp/static/**/*.js"],
    plugins: { "no-unsanitized": noUnsanitized },
    languageOptions: {
      ecmaVersion: 2022,
      sourceType: "script",
      globals: { ...globals.browser }
    },
    rules: {
      "no-unsanitized/method": "error",
      "no-unsanitized/property": "error",
      "no-eval": "error",
      "no-implied-eval": "error",
      "no-console": "warn"
    }
  }
];
