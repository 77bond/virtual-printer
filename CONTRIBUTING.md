# Contributing

Thanks for helping improve Virtual Printer.

## Before opening an issue

1. Search existing issues.
2. Confirm the problem still occurs in the latest source build.
3. For printer failures, include the output of:

   ```sh
   lpstat -p Virtual_Printer -l
   lpstat -v Virtual_Printer
   tail -100 /var/log/cups/error_log
   ```

Remove document names or other private information before posting logs.

Do not report vulnerabilities in a public issue; follow `SECURITY.md`.

## Pull requests

- Keep each pull request focused on one problem.
- Explain user-visible behavior changes and tradeoffs.
- Preserve the local-only privacy model.
- Do not add dependencies without a clear justification.
- Run the build and protocol tests before submitting:

  ```sh
  ./Scripts/build.sh
  ./Tests/test_backend.sh
  ```

- Update `CHANGELOG.md` for user-visible changes.
- Add or update documentation when changing installation, security boundaries,
  the wire protocol, or supported macOS versions.

## Code style

- Swift: follow standard Swift naming and keep UI work on `MainActor`.
- C: compile cleanly with `-Wall -Wextra -Werror`.
- Shell: use POSIX `sh`, quote paths, and start scripts with `set -eu`.

By contributing, you agree that your contribution is licensed under the
PolyForm Noncommercial License 1.0.0.
