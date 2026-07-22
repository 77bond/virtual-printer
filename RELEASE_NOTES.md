# Virtual Printer 0.1.3

Long PNG export and application icon update.

## Highlights

- Optionally join all printed PDF pages into one long PNG.
- Optionally delete the original PDF, but only after the PNG is saved
  successfully. Both options are off by default.
- Closing the last window now quits the application.
- New high-contrast white icon with clean edges and complete ICNS sizes.
- Ad-hoc application signing improves Finder and LaunchServices icon loading.
- English and Simplified Chinese interface and documentation.
- PolyForm Noncommercial 1.0.0; commercial use is not permitted.

## Important limitations

This release uses a classic CUPS backend and PPD. macOS warns that this driver
model is deprecated and may stop working in a future CUPS release. The app uses
an ad-hoc signature but is not Developer ID signed or notarized, so macOS may
still require explicit approval in Privacy & Security.
