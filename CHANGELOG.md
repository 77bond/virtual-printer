# Changelog

This project follows [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Planned

- Replace the deprecated PPD/backend architecture with a modern print service
  when a suitable macOS API is available.
- Add automated end-to-end CUPS installation tests.
- Harden local job authentication and fallback storage.

## [0.1.3] - 2026-07-22

### Added

- Optional conversion of a printed multi-page PDF into one vertically joined
  PNG image.
- Optional deletion of the source PDF after the PNG is saved successfully.
- English and Simplified Chinese settings for both conversion options; both
  options are disabled by default.

### Changed

- Closing the last application window now quits Virtual Printer completely.
- Regenerated the white application icon with stronger contrast and clean
  edges, then rebuilt every ICNS size.
- Ad-hoc signs local builds so Finder and LaunchServices reliably recognize the
  application bundle and icon. Developer ID signing and notarization are still
  not included.

### Safety

- A source PDF is never deleted when PNG conversion or PNG writing fails.
- Very long PDFs are scaled down to limit the output image to 30,000 pixels in
  height and approximately 80 million pixels in total.

## [0.1.2] - 2026-07-22

### Changed

- Replaced the MIT License with PolyForm Noncommercial License 1.0.0.
- Clearly marked the application and documentation as noncommercial only.

## [0.1.1] - 2026-07-22

### Added

- Simplified Chinese application localization that follows the macOS language.
- Simplified Chinese README.

### Changed

- Reduced the application icon footprint and applied a native macOS rounded
  silhouette while preserving the original artwork.
- Declared the ICNS filename explicitly for reliable Finder icon loading.

## [0.1.0] - 2026-07-22

### Added

- Native SwiftUI application for receiving and organizing print jobs.
- CUPS backend and PPD for the **Virtual Printer** queue.
- Local loopback job delivery with an offline fallback inbox.
- Install, repair, and uninstall controls with administrator authorization.
- Configurable output folder and optional automatic PDF opening.
- Liquid Glass-inspired application icon.
- Build script, backend protocol tests, and GitHub project templates.

### Security

- Limited the receiver to loopback connections.
- Limited individual received jobs to 512 MB.
- Prevented automatic opening of non-PDF payloads.
