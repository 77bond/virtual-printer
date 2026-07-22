# Security policy

## Supported version

Only the latest commit on the default branch is currently supported. Virtual
Printer is experimental software and has not received an independent security
audit.

## Reporting a vulnerability

Please use GitHub's private vulnerability reporting or open a private Security
Advisory in the repository. Do not include exploit details, private documents,
or sensitive logs in a public issue.

Include:

- affected macOS version and hardware architecture;
- the Virtual Printer commit or release version;
- reproduction steps using a non-sensitive test document;
- expected and observed impact;
- whether administrator access or another local account is required.

## Security boundaries

- The app listens only on the IPv4 loopback interface at port `19791`.
- The installer requires administrator approval because it writes a CUPS
  backend and PPD into system printer directories.
- The fallback inbox is a shared local directory writable by the CUPS backend.
  Treat this design as suitable for a normal single-user Mac, not a hostile
  multi-user host.
- Received data is limited to 512 MB per connection.
- Files without a PDF signature are saved as `.prn` and are never opened
  automatically.
- The project contains no updater, telemetry, account system, or remote server.

Potential hardening work includes replacing the privileged install script with
a signed helper, authenticating local submissions, streaming jobs to disk with
strict quotas, and migrating away from deprecated PPD drivers.

