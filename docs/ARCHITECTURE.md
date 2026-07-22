# Architecture

Virtual Printer has two runtime components.

## macOS app

The SwiftUI app owns the user interface, settings, output directory, recent-job
list, and local receiver. `JobReceiver` uses Network.framework to listen on
`127.0.0.1:19791`.

The wire format is deliberately small:

| Field | Size | Description |
| --- | ---: | --- |
| Magic | 8 bytes | ASCII `VIRTPDF1` |
| Title length | 4 bytes | Big-endian unsigned integer, maximum 4096 |
| Title | variable | UTF-8 document title |
| Payload | remainder | Print data, normally PDF |

The receiver caps a connection at 512 MB. PDF payloads are written atomically
to the selected output folder. Non-PDF data is retained as `.prn` for diagnosis
and is not opened automatically.

## CUPS backend

`virtual-pdf` implements the CUPS backend command-line contract. CUPS invokes it
with job metadata and either a file path or print data on standard input. The
backend connects to the app before consuming the stream and sends the job over
loopback.

If the app is unavailable, the backend attempts to write the job to
`/Users/Shared/Virtual/Inbox`. The app polls that inbox and imports queued jobs.

## Installation

The app asks macOS to run a narrowly scoped shell script with administrator
privileges. It installs:

- `/usr/libexec/cups/backend/virtual-pdf`
- `/Library/Printers/Virtual/Virtual.ppd`
- the CUPS queue `Virtual_Printer`

Repair compares the bundled and installed backend data, and also detects a
stopped queue. Installation removes legacy queues from early development builds.

## Compatibility direction

The current architecture is an MVP based on deprecated PPD driver support. A
future design should prefer a driverless IPP service or another Apple-supported
printing extension model while keeping PDF processing local.

