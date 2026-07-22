# Virtual Printer 0.1.0

Initial experimental open-source release.

## Highlights

- Print to a local PDF from the standard macOS print panel.
- Native SwiftUI interface with configurable output folder.
- Local-only processing with no accounts, telemetry, or cloud service.
- Automatic detection and repair of an outdated or stopped printer queue.
- Unsigned Apple Silicon development build and source-based host architecture
  builds.

## Important limitations

This release uses a classic CUPS backend and PPD. macOS warns that this driver
model is deprecated and may stop working in a future CUPS release. The release
is unsigned and requires explicit approval in macOS Privacy & Security.

