# Contributing

Issues and pull requests are welcome. Explain the behavior, macOS/qpdf versions, and a minimal reproduction. Never upload private PDFs, real passwords, credentials, or personal documents. Reproduce issues with synthetic or safely redacted examples.

Build with `./build.sh` and run `./test.sh`. Add meaningful integration cases for engine changes. For UI changes, include screenshots using synthetic PDFs and test light/dark mode, resizing, and keyboard access. Keep work local-first: no analytics, automatic uploads, background agents, or stored passwords.

Preserve these invariants: do not modify input PDFs; do not overwrite outputs; do not expose secrets in arguments or logs; validate outputs before publishing; distinguish qpdf warnings from errors.

By contributing you agree that your contribution is distributed under the project's MIT license.
