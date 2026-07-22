# Releasing

## Personal unsigned release

1. Update `CFBundleShortVersionString` and `CFBundleVersion` in
   `Resources/Info.plist`.
2. Update `CHANGELOG.md` and `RELEASE_NOTES.md`.
3. Run:

   ```sh
   ./Scripts/build.sh
   ./Tests/test_backend.sh
   ./Scripts/package.sh
   ```

4. Verify the ZIP checksum printed by the package script.
5. Create a GitHub release and attach the ZIP.

## Public signed release

A broadly distributed release should additionally use a Developer ID
Application identity, notarization, stapling, and a signed privileged helper.
Those steps are intentionally not automated in the current personal build.

## Release checklist

- [ ] Clean clone builds successfully.
- [ ] Backend file-input and standard-input tests pass.
- [ ] Install, repair, print, fallback, and uninstall are tested manually.
- [ ] The printer is enabled after installation.
- [ ] No private document names or local paths appear in screenshots or logs.
- [ ] License and third-party notices are current.

