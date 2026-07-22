# Privacy

Virtual Printer processes documents locally.

## Data handled

- print-job title;
- print-job bytes;
- chosen output directory;
- the preference to open PDFs automatically.

## Storage

Completed jobs are saved in the directory selected by the user. When the app is
closed, the backend may temporarily store a job in
`/Users/Shared/Virtual/Inbox`. Uninstalling the printer does not delete completed
PDFs or the fallback inbox.

## Network behavior

The app does not contact internet hosts. It listens only on IPv4 loopback
(`127.0.0.1`) so the local CUPS backend can submit jobs. There is no analytics,
advertising, crash reporting, account, synchronization, or automatic update
service in the project.

