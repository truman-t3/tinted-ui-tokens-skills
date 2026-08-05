# Security Policy

## Supported Versions

The latest released version (`main` branch) receives security fixes.

| Version | Supported |
| --- | --- |
| 1.5.x | ✅ |
| < 1.5 | ❌ |

## Reporting a Vulnerability

This skill is a **read-only design-token generator** — it takes a brand color
and emits CSS / JSON / Tailwind / SCSS files. It makes no network calls, writes
no files outside the `--out` directory you provide, and has no executable side
effects beyond generating token files.

If you still discover a security concern (for example, unexpected file writes,
injection via crafted input, or a dependency issue), please report it
privately:

- **Email:** truman.t3.dev@gmail.com
- Do **not** open a public GitHub issue for security reports.

Please include:

1. A short description of the issue.
2. Steps to reproduce (or a minimal input that triggers it).
3. The expected vs actual behavior.

I will acknowledge your report within a few days and work with you on a fix
and coordinated disclosure.
