import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if model.jobs.isEmpty {
                emptyState
            } else {
                jobList
            }
            Divider()
            footer
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(spacing: 18) {
            Image(systemName: model.printerState.symbol)
                .font(.system(size: 42, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(statusColor)
                .frame(width: 58)

            VStack(alignment: .leading, spacing: 5) {
                Text("Virtual Printer")
                    .font(.system(size: 24, weight: .bold))
                Text(model.printerState.title)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if model.printerState == .installed {
                Button("Uninstall Printer", action: model.uninstallPrinter)
            } else if model.printerState == .needsRepair {
                Button("Repair Printer", action: model.installPrinter)
                    .buttonStyle(.borderedProminent)
            } else {
                Button("Install Printer", action: model.installPrinter)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .disabled(model.isWorking)
        .overlay(alignment: .bottom) {
            if model.isWorking { ProgressView().controlSize(.small).offset(y: -8) }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "doc.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text("No PDFs yet")
                .font(.title3.weight(.semibold))
            Text("Choose Virtual Printer in any app's print panel.\nYour finished PDFs will appear here.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var jobList: some View {
        List(model.jobs) { job in
            HStack(spacing: 12) {
                Image(systemName: job.fileURL.pathExtension.lowercased() == "png" ? "photo.fill" : "doc.richtext.fill")
                    .font(.title2)
                    .foregroundStyle(job.fileURL.pathExtension.lowercased() == "png" ? .blue : .red)
                VStack(alignment: .leading, spacing: 3) {
                    Text(job.title).lineLimit(1)
                    Text("\(job.createdAt.formatted(date: .abbreviated, time: .shortened)) · \(job.sizeText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Show") { model.reveal(job) }
                    .buttonStyle(.borderless)
            }
            .padding(.vertical, 5)
        }
        .listStyle(.inset)
    }

    private var footer: some View {
        VStack(spacing: 10) {
            if let message = model.message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Label(model.outputFolder.path, systemImage: "folder")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer()
                Toggle("Open after printing", isOn: $model.automaticallyOpen)
                    .toggleStyle(.checkbox)
                Button("Choose Folder…", action: model.chooseOutputFolder)
                Button("Open Folder", action: model.revealOutputFolder)
            }
        }
        .padding(16)
    }

    private var statusColor: Color {
        switch model.printerState {
        case .installed: return .green
        case .needsRepair, .error: return .orange
        default: return .accentColor
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Form {
            LabeledContent("Save PDFs to") {
                HStack {
                    Text(model.outputFolder.path)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Button("Choose…", action: model.chooseOutputFolder)
                }
            }
            Toggle("Open the final output after printing", isOn: $model.automaticallyOpen)
            Toggle("Automatically create a long PNG after printing", isOn: $model.automaticallyGenerateLongPNG)
            Toggle("Delete the original PDF after the PNG is created", isOn: $model.deleteOriginalPDFAfterPNG)
                .disabled(!model.automaticallyGenerateLongPNG)
            Text("PDF pages are joined vertically. Very long documents are scaled down. The PDF is deleted only after the PNG is saved successfully.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Print jobs are processed locally and are never uploaded.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("Personal and noncommercial use only. Commercial use is not permitted.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(24)
    }
}
