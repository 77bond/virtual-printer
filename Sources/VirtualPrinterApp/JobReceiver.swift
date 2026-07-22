import Foundation
import Network

final class JobReceiver {
    var onJob: ((String, Data) -> Void)?
    var onError: ((String) -> Void)?

    private let queue = DispatchQueue(label: "app.virtualprinter.mac.receiver", qos: .userInitiated)
    private var listener: NWListener?
    private let maximumJobSize = 512 * 1024 * 1024

    private final class PacketBuffer {
        var data = Data()
    }

    func start() {
        do {
            let parameters = NWParameters.tcp
            parameters.requiredInterfaceType = .loopback
            let listener = try NWListener(using: parameters, on: NWEndpoint.Port(rawValue: 19791)!)
            self.listener = listener
            listener.newConnectionHandler = { [weak self] connection in
                self?.accept(connection)
            }
            listener.stateUpdateHandler = { [weak self] state in
                if case .failed(let error) = state {
                    self?.onError?("Local print receiver stopped: \(error.localizedDescription)")
                }
            }
            listener.start(queue: queue)
        } catch {
            onError?("Could not start the local print receiver: \(error.localizedDescription)")
        }
    }

    private func accept(_ connection: NWConnection) {
        let packet = PacketBuffer()
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                self?.receive(from: connection, packet: packet)
            case .failed(let error):
                self?.onError?("A print job connection failed: \(error.localizedDescription)")
                connection.cancel()
            default:
                break
            }
        }
        connection.start(queue: queue)
    }

    private func receive(from connection: NWConnection, packet: PacketBuffer) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) {
            [weak self] content, _, isComplete, error in
            guard let self else { return }
            if let content { packet.data.append(content) }

            if packet.data.count > self.maximumJobSize {
                self.onError?("A print job exceeded the 512 MB safety limit.")
                connection.cancel()
                return
            }
            if let error {
                self.onError?("Could not receive a print job: \(error.localizedDescription)")
                connection.cancel()
                return
            }
            if isComplete {
                self.decode(packet.data)
                connection.cancel()
            } else {
                self.receive(from: connection, packet: packet)
            }
        }
    }

    private func decode(_ packet: Data) {
        let magic = Data("VIRTPDF1".utf8)
        guard packet.count >= 12, packet.prefix(8) == magic else {
            onError?("Received an invalid Virtual print job.")
            return
        }

        let b0 = UInt32(packet[8]) << 24
        let b1 = UInt32(packet[9]) << 16
        let b2 = UInt32(packet[10]) << 8
        let b3 = UInt32(packet[11])
        let titleLength = Int(b0 | b1 | b2 | b3)
        guard titleLength <= 4096, packet.count >= 12 + titleLength else {
            onError?("Received a print job with invalid metadata.")
            return
        }

        let titleData = packet.subdata(in: 12..<(12 + titleLength))
        let title = String(data: titleData, encoding: .utf8) ?? "Print Job"
        let document = packet.subdata(in: (12 + titleLength)..<packet.count)
        onJob?(title, document)
    }
}
