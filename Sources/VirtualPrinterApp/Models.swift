import AppKit
import Foundation

struct PrintJob: Identifiable, Codable, Equatable {
    let id: UUID
    let title: String
    let fileURL: URL
    let createdAt: Date
    let byteCount: Int

    var sizeText: String {
        ByteCountFormatter.string(fromByteCount: Int64(byteCount), countStyle: .file)
    }
}

enum PrinterState: Equatable {
    case checking
    case installed
    case needsRepair
    case notInstalled
    case error(String)

    var title: String {
        switch self {
        case .checking: return L10n.text("Checking printer…")
        case .installed: return L10n.text("Printer installed")
        case .needsRepair: return L10n.text("Printer needs repair")
        case .notInstalled: return L10n.text("Printer not installed")
        case .error: return L10n.text("Printer status unavailable")
        }
    }

    var symbol: String {
        switch self {
        case .checking: return "hourglass"
        case .installed: return "checkmark.circle.fill"
        case .needsRepair: return "wrench.and.screwdriver.fill"
        case .notInstalled: return "printer.fill"
        case .error: return "exclamationmark.triangle.fill"
        }
    }
}

@MainActor
final class AppModel: NSObject, ObservableObject {
    @Published var printerState: PrinterState = .checking
    @Published var jobs: [PrintJob] = []
    @Published var isWorking = false
    @Published var message: String?
    @Published var outputFolder: URL
    @Published var automaticallyOpen: Bool {
        didSet { UserDefaults.standard.set(automaticallyOpen, forKey: Keys.automaticallyOpen) }
    }
    @Published var automaticallyGenerateLongPNG: Bool {
        didSet { UserDefaults.standard.set(automaticallyGenerateLongPNG, forKey: Keys.automaticallyGenerateLongPNG) }
    }
    @Published var deleteOriginalPDFAfterPNG: Bool {
        didSet { UserDefaults.standard.set(deleteOriginalPDFAfterPNG, forKey: Keys.deleteOriginalPDFAfterPNG) }
    }

    private let receiver = JobReceiver()
    private let installer = PrinterInstaller()
    private var inboxTimer: Timer?

    private enum Keys {
        static let outputFolder = "outputFolder"
        static let automaticallyOpen = "automaticallyOpen"
        static let automaticallyGenerateLongPNG = "automaticallyGenerateLongPNG"
        static let deleteOriginalPDFAfterPNG = "deleteOriginalPDFAfterPNG"
    }

    override init() {
        let defaults = UserDefaults.standard
        if let savedPath = defaults.string(forKey: Keys.outputFolder) {
            outputFolder = URL(fileURLWithPath: savedPath, isDirectory: true)
        } else {
            outputFolder = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Documents/Virtual Printer", isDirectory: true)
        }
        automaticallyOpen = defaults.object(forKey: Keys.automaticallyOpen) as? Bool ?? true
        automaticallyGenerateLongPNG = defaults.object(forKey: Keys.automaticallyGenerateLongPNG) as? Bool ?? false
        deleteOriginalPDFAfterPNG = defaults.object(forKey: Keys.deleteOriginalPDFAfterPNG) as? Bool ?? false
        super.init()

        receiver.onJob = { [weak self] title, data in
            Task { @MainActor in self?.accept(title: title, data: data) }
        }
        receiver.onError = { [weak self] text in
            Task { @MainActor in self?.message = text }
        }
        receiver.start()

        refreshPrinterState()
        importQueuedJobs()
        inboxTimer = Timer.scheduledTimer(
            timeInterval: 3,
            target: self,
            selector: #selector(checkInbox),
            userInfo: nil,
            repeats: true
        )
    }

    func refreshPrinterState() {
        printerState = .checking
        Task {
            switch await installer.status() {
            case .installed: printerState = .installed
            case .needsRepair: printerState = .needsRepair
            case .notInstalled: printerState = .notInstalled
            }
        }
    }

    func installPrinter() {
        isWorking = true
        message = nil
        Task {
            do {
                try await installer.install()
                printerState = .installed
                message = L10n.text("Virtual Printer is ready in the macOS print panel.")
            } catch {
                printerState = .error(error.localizedDescription)
                message = error.localizedDescription
            }
            isWorking = false
        }
    }

    func uninstallPrinter() {
        isWorking = true
        message = nil
        Task {
            do {
                try await installer.uninstall()
                printerState = .notInstalled
                message = L10n.text("The virtual printer was removed. Saved PDFs were kept.")
            } catch {
                printerState = .error(error.localizedDescription)
                message = error.localizedDescription
            }
            isWorking = false
        }
    }

    func chooseOutputFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = outputFolder
        panel.prompt = L10n.text("Choose")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        outputFolder = url
        UserDefaults.standard.set(url.path, forKey: Keys.outputFolder)
    }

    func reveal(_ job: PrintJob) {
        NSWorkspace.shared.activateFileViewerSelecting([job.fileURL])
    }

    func revealOutputFolder() {
        try? FileManager.default.createDirectory(at: outputFolder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(outputFolder)
    }

    private func accept(title: String, data: Data) {
        guard !data.isEmpty else {
            message = L10n.text("An empty print job was ignored.")
            return
        }

        do {
            try FileManager.default.createDirectory(at: outputFolder, withIntermediateDirectories: true)
            let isPDF = data.starts(with: Data("%PDF-".utf8))
            let ext = isPDF ? "pdf" : "prn"
            let destination = uniqueDestination(title: title, extension: ext)
            try data.write(to: destination, options: .atomic)

            if isPDF && automaticallyGenerateLongPNG {
                createLongPNG(from: destination, originalByteCount: data.count)
            } else {
                addJob(fileURL: destination, byteCount: data.count)
                message = isPDF ? L10n.format("Saved %@", destination.lastPathComponent) :
                    L10n.format("The printer supplied non-PDF data; it was preserved as %@.", destination.lastPathComponent)
                if automaticallyOpen && isPDF { NSWorkspace.shared.open(destination) }
            }
        } catch {
            message = L10n.format("Could not save the print job: %@", error.localizedDescription)
        }
    }

    private func createLongPNG(from pdfURL: URL, originalByteCount: Int) {
        let pngURL = uniqueDestination(
            title: pdfURL.deletingPathExtension().lastPathComponent,
            extension: "png"
        )
        let shouldDeletePDF = deleteOriginalPDFAfterPNG
        let shouldOpenResult = automaticallyOpen
        message = L10n.text("Creating long PNG…")

        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try PDFLongImageConverter.convert(pdfURL: pdfURL, outputURL: pngURL)
                }.value

                var deletionError: Error?
                if shouldDeletePDF {
                    do {
                        try FileManager.default.removeItem(at: pdfURL)
                    } catch {
                        deletionError = error
                    }
                }
                let values = try? pngURL.resourceValues(forKeys: [.fileSizeKey])
                addJob(fileURL: pngURL, byteCount: values?.fileSize ?? 0)
                if let deletionError {
                    message = L10n.format(
                        "Saved %@, but could not delete the original PDF: %@",
                        pngURL.lastPathComponent,
                        deletionError.localizedDescription
                    )
                } else {
                    message = shouldDeletePDF
                        ? L10n.format("Saved %@ and deleted the original PDF.", pngURL.lastPathComponent)
                        : L10n.format("Saved %@; the original PDF was kept.", pngURL.lastPathComponent)
                }
                if shouldOpenResult { NSWorkspace.shared.open(pngURL) }
            } catch {
                addJob(fileURL: pdfURL, byteCount: originalByteCount)
                message = L10n.format("Could not create a long PNG. The PDF was kept: %@", error.localizedDescription)
                if shouldOpenResult { NSWorkspace.shared.open(pdfURL) }
            }
        }
    }

    private func addJob(fileURL: URL, byteCount: Int) {
        let job = PrintJob(
            id: UUID(),
            title: fileURL.deletingPathExtension().lastPathComponent,
            fileURL: fileURL,
            createdAt: Date(),
            byteCount: byteCount
        )
        jobs.insert(job, at: 0)
        if jobs.count > 30 { jobs.removeLast(jobs.count - 30) }
    }

    private func importQueuedJobs() {
        let inbox = URL(fileURLWithPath: "/Users/Shared/Virtual/Inbox", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: inbox,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        for file in files.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            guard let data = try? Data(contentsOf: file) else { continue }
            let rawName = file.deletingPathExtension().lastPathComponent
            let title = rawName.split(separator: "-", maxSplits: 2).last.map(String.init) ?? L10n.text("Print Job")
            accept(title: title, data: data)
            try? FileManager.default.removeItem(at: file)
        }
    }

    @objc private func checkInbox() {
        importQueuedJobs()
    }

    private func uniqueDestination(title: String, extension ext: String) -> URL {
        var base = title
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if base.lowercased().hasSuffix(".pdf") { base = String(base.dropLast(4)) }
        if base.isEmpty { base = L10n.text("Print Job") }

        var candidate = outputFolder.appendingPathComponent(base).appendingPathExtension(ext)
        var number = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = outputFolder.appendingPathComponent("\(base) \(number)").appendingPathExtension(ext)
            number += 1
        }
        return candidate
    }
}
