import AppKit
import Network
import SwiftUI

/// "Help Dad": opens Apple's Screen Sharing to Dad's Mac over Tailscale, after checking it can work.
/// Chrome Remote Desktop stays as the fallback. Nothing here stores or sends passwords.
final class HelpDad: ObservableObject {
    @Published var host: String = UserDefaults.standard.string(forKey: "dadHost") ?? "" {
        didSet { UserDefaults.standard.set(host.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "dadHost") }
    }
    @Published var crdURL: String = UserDefaults.standard.string(forKey: "crdURL") ?? "https://remotedesktop.google.com/access" {
        didSet { UserDefaults.standard.set(crdURL, forKey: "crdURL") }
    }
    @Published var checking = false
    @Published var message: String?

    private var cleanHost: String { host.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Check, then open vnc://host in Screen Sharing. Explains plainly what's wrong if it can't.
    func connect() {
        message = nil
        guard !cleanHost.isEmpty else {
            message = "Dad's Mac address isn't set. Add his Tailscale address in Settings (for example 100.x.y.z)."
            return
        }
        guard Self.localTailscaleRunning() else {
            message = "Tailscale isn't running on this Mac. Open Tailscale from the menu bar and connect, then try again."
            return
        }
        checking = true
        Self.reachable(cleanHost, port: 5900, timeout: 4) { ok in
            DispatchQueue.main.async {
                self.checking = false
                guard ok else {
                    self.message = "Can't reach Dad's Mac for Screen Sharing. It may be asleep or offline, Tailscale may be off on his Mac, or Screen Sharing is turned off. Try Chrome Remote Desktop instead."
                    return
                }
                if let url = URL(string: "vnc://\(self.cleanHost)") { NSWorkspace.shared.open(url) }
            }
        }
    }

    func openChromeRemoteDesktop() {
        guard let url = URL(string: crdURL) else { return }
        NSWorkspace.shared.open(url)
    }

    /// Is Tailscale connected on this (the family) Mac?
    static func localTailscaleRunning() -> Bool {
        let candidates = ["/Applications/Tailscale.app/Contents/MacOS/Tailscale", "/usr/local/bin/tailscale"]
        guard let tool = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else { return false }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: tool)
        p.arguments = ["status", "--json"]
        let out = Pipe()
        p.standardOutput = out
        p.standardError = Pipe()
        do { try p.run() } catch { return false }
        p.waitUntilExit()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        return json?["BackendState"] as? String == "Running"
    }

    /// Can we open a TCP connection to host:port within the timeout?
    static func reachable(_ host: String, port: UInt16, timeout: Double, done: @escaping (Bool) -> Void) {
        let conn = NWConnection(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: port)!, using: .tcp)
        var finished = false
        let finish: (Bool) -> Void = { ok in
            guard !finished else { return }
            finished = true
            conn.cancel()
            done(ok)
        }
        conn.stateUpdateHandler = { state in
            switch state {
            case .ready: finish(true)
            case .failed, .cancelled: finish(false)
            default: break
            }
        }
        conn.start(queue: .global())
        DispatchQueue.global().asyncAfter(deadline: .now() + timeout) { finish(false) }
    }
}

/// The two connection buttons and the result message.
struct HelpDadBar: View {
    @ObservedObject var help: HelpDad
    var dadTailscale: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Button { help.connect() } label: {
                    Label(help.checking ? "Checking…" : "Help Dad (Screen Sharing)", systemImage: "display.and.arrow.down")
                }
                .controlSize(.large)
                .disabled(help.checking)
                Button { help.openChromeRemoteDesktop() } label: { Label("Chrome Remote Desktop", systemImage: "globe") }
                Spacer()
                if let ts = dadTailscale { Text("Tailscale on Dad's Mac: \(ts)").font(.caption).foregroundStyle(.secondary) }
            }
            if let m = help.message {
                Text(m).font(.callout).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 10).padding(.bottom, 8)
    }
}
