<p align="center">
  <img src="Resources/AppIcon.png" width="160" alt="Virtual Printer icon">
</p>

# Virtual Printer

[简体中文](README.zh-CN.md)

Virtual Printer is an experimental, source-available virtual PDF printer for macOS.
It adds **Virtual Printer** to the system print panel and saves print jobs as
local PDF files.

The project is intentionally small: a native SwiftUI app, a CUPS backend written
in C, and no third-party runtime dependencies.

> [!WARNING]
> Virtual Printer currently uses a classic CUPS backend and PPD. macOS reports
> that printer drivers are deprecated and may remove this mechanism in a future
> CUPS release. See [Known limitations](#known-limitations).

## Features

- Print to PDF from applications that use the macOS print panel.
- Choose a local destination folder.
- Optionally open completed PDFs automatically.
- Optionally join all PDF pages vertically into one long PNG.
- Optionally delete the original PDF after the PNG is saved successfully.
- Keep jobs locally; no accounts, analytics, cloud service, or network upload.
- Detect and repair a stopped or outdated printer queue.
- Preserve a job in a shared local inbox when the app is temporarily closed.

## Requirements

- macOS 13 or later.
- Apple Command Line Tools or Xcode for building.
- Administrator approval when installing or removing the virtual printer.

The included development build has been verified on Apple Silicon. The source
also builds for the host `x86_64` architecture, but Intel Macs have not yet been
tested.

## Build from source

```sh
# After cloning your repository:
cd virtual-printer
./Scripts/build.sh
```

The ad-hoc signed app is written to `outputs/Virtual Printer.app`. It is not
Developer ID signed or notarized.

To run the backend protocol tests:

```sh
./Tests/test_backend.sh
```

To create a ZIP release:

```sh
./Scripts/package.sh
```

## Use

1. Open `Virtual Printer.app`.
2. Click **Install Printer** and approve the macOS administrator prompt.
3. In another app, choose **File > Print** (`Command-P`).
4. Select **Virtual Printer**, then click **Print**.

Open **Virtual Printer > Settings** (`Command-,`) to enable long PNG creation
and optional PDF deletion. Both settings are off by default. The PDF is deleted
only after the PNG has been written successfully.

The default output folder is `~/Documents/Virtual Printer`. If macOS blocks the
unsigned local build, use **System Settings > Privacy & Security > Open Anyway**.

## How it works

```text
macOS print panel
       │
       ▼
 CUPS + Virtual.ppd
       │
       ▼
 virtual-pdf backend ── loopback TCP ──► Virtual Printer.app
       │                                      │
       └── local fallback inbox               └── chosen PDF folder
```

The receiver binds only to `127.0.0.1:19791`. Print data never leaves the Mac.
For implementation details, see [Architecture](docs/ARCHITECTURE.md) and
[Privacy](docs/PRIVACY.md).

## Known limitations

- The PPD/backend approach is deprecated by CUPS and is not a permanent
  platform API.
- The app must be running for immediate delivery. Otherwise, the backend tries
  to place the job in a shared local inbox for import on the next launch.
- The current release is ad-hoc signed, but not Developer ID signed or
  notarized.
- Unexpected non-PDF printer data is preserved with a `.prn` extension.
- The local receiver protocol is designed for a single-user Mac, not a
  hostile multi-user environment.

## Contributing

Bug reports and focused pull requests are welcome. Read
[CONTRIBUTING.md](CONTRIBUTING.md) before submitting changes. Security issues
should follow [SECURITY.md](SECURITY.md), not a public issue.

## License

Source code and project artwork are available under the
[PolyForm Noncommercial License 1.0.0](LICENSE). Personal and noncommercial use
is permitted. **Commercial use is not permitted.**
