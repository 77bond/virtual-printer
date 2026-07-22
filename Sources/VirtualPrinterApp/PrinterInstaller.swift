import Foundation

actor PrinterInstaller {
    enum InstallationStatus {
        case installed
        case needsRepair
        case notInstalled
    }

    enum InstallerError: LocalizedError {
        case missingResource(String)
        case commandFailed(String)

        var errorDescription: String? {
            switch self {
            case .missingResource(let name): return L10n.format("The app bundle is missing %@. Rebuild the app.", name)
            case .commandFailed(let text): return text
            }
        }
    }

    func status() -> InstallationStatus {
        let result = run("/usr/bin/lpstat", arguments: ["-p", "Virtual_Printer"])
        if result.status != 0 {
            let previous = run("/usr/bin/lpstat", arguments: ["-p", "Virtual"])
            if previous.status == 0 { return .needsRepair }
            let legacy = run("/usr/bin/lpstat", arguments: ["-p", "SosuPDF"])
            return legacy.status == 0 ? .needsRepair : .notInstalled
        }

        if result.output.lowercased().contains("disabled") ||
            result.output.lowercased().contains("stopped") {
            return .needsRepair
        }

        guard let bundledBackend = Bundle.main.url(forResource: "virtual-pdf", withExtension: nil),
              let installedData = try? Data(contentsOf: URL(fileURLWithPath: "/usr/libexec/cups/backend/virtual-pdf")),
              let bundledData = try? Data(contentsOf: bundledBackend),
              installedData == bundledData else {
            return .needsRepair
        }
        return .installed
    }

    func install() throws {
        guard let backend = Bundle.main.url(forResource: "virtual-pdf", withExtension: nil) else {
            throw InstallerError.missingResource("virtual-pdf")
        }
        guard let ppd = Bundle.main.url(forResource: "Virtual", withExtension: "ppd") else {
            throw InstallerError.missingResource("Virtual.ppd")
        }

        let script = """
        #!/bin/sh
        set -eu
        /usr/sbin/lpadmin -x SosuPDF >/dev/null 2>&1 || true
        /usr/sbin/lpadmin -x Virtual >/dev/null 2>&1 || true
        rm -f /usr/libexec/cups/backend/sosu-pdf
        rm -rf /Library/Printers/SosuPDF
        install -d -o root -g wheel -m 755 /Library/Printers/Virtual
        install -d -o root -g wheel -m 1777 /Users/Shared/Virtual/Inbox
        install -o root -g wheel -m 755 \(quote(backend.path)) /usr/libexec/cups/backend/virtual-pdf
        install -o root -g wheel -m 644 \(quote(ppd.path)) /Library/Printers/Virtual/Virtual.ppd
        /usr/sbin/lpadmin -x Virtual_Printer >/dev/null 2>&1 || true
        /usr/sbin/lpadmin -p Virtual_Printer -D "Virtual Printer" -E -v virtual-pdf:/ -P /Library/Printers/Virtual/Virtual.ppd
        /usr/sbin/cupsaccept Virtual_Printer
        /usr/sbin/cupsenable Virtual_Printer
        /usr/bin/lpstat -p Virtual_Printer >/dev/null
        """
        try runAuthorized(script: script)
    }

    func uninstall() throws {
        let script = """
        #!/bin/sh
        set -eu
        /usr/sbin/lpadmin -x Virtual_Printer >/dev/null 2>&1 || true
        rm -f /usr/libexec/cups/backend/virtual-pdf
        rm -rf /Library/Printers/Virtual
        """
        try runAuthorized(script: script)
    }

    private func runAuthorized(script: String) throws {
        let temporary = FileManager.default.temporaryDirectory
            .appendingPathComponent("virtual-installer-\(UUID().uuidString).sh")
        try script.write(to: temporary, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: temporary.path)
        defer { try? FileManager.default.removeItem(at: temporary) }

        let source = """
        on run argv
            do shell script (quoted form of (item 1 of argv)) with administrator privileges
        end run
        """
        let result = run("/usr/bin/osascript", arguments: ["-e", source, temporary.path])
        guard result.status == 0 else {
            let text = result.error.isEmpty ? L10n.text("Administrator authorization was cancelled.") : result.error
            throw InstallerError.commandFailed(text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }

    private func quote(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func run(_ executable: String, arguments: [String]) -> (status: Int32, output: String, error: String) {
        let process = Process()
        let output = Pipe()
        let error = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = output
        process.standardError = error
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return (-1, "", error.localizedDescription)
        }
        return (
            process.terminationStatus,
            String(data: output.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "",
            String(data: error.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        )
    }
}
