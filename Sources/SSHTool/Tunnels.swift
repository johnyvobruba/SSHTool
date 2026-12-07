import SwiftUI
import AppKit
import Darwin

// Tunelování portů (jako v PuTTY: Connection → SSH → Tunnels).
//   Lokální  (-L): port na Macu → přes server → cíl (např. web zařízení dostupné jen ze serveru)
//   Vzdálený (-R): port na serveru → přes Mac → cíl (cíl z pohledu Macu)
//   Dynamický (-D): SOCKS proxy na Macu – prohlížeč / aplikace jde do sítě přes server
// Ve výchozím stavu poslouchá jen na 127.0.0.1 (Mac) / localhost (server); „z jiných počítačů“ je výslovná volba.

struct PortForward: Codable, Hashable, Identifiable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case local = "L", remote = "R", dynamic = "D"
        var id: String { rawValue }
        var title: String {
            switch self {
            case .local: return "Lokální"
            case .remote: return "Vzdálený"
            case .dynamic: return "Dynamický (SOCKS)"
            }
        }
    }

    var id = UUID()
    var kind: Kind = .local
    var listenPort = 0
    var destHost = "127.0.0.1"
    var destPort = 0
    var allowRemote = false          // poslouchat na všech rozhraních (jiné počítače se můžou připojit)
    var enabled = true
    var note = ""

    enum CodingKeys: String, CodingKey { case id, kind, listenPort, destHost, destPort, allowRemote, enabled, note }

    init(kind: Kind = .local) { self.kind = kind }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        kind = try c.decodeIfPresent(Kind.self, forKey: .kind) ?? .local
        listenPort = try c.decodeIfPresent(Int.self, forKey: .listenPort) ?? 0
        destHost = try c.decodeIfPresent(String.self, forKey: .destHost) ?? "127.0.0.1"
        destPort = try c.decodeIfPresent(Int.self, forKey: .destPort) ?? 0
        allowRemote = try c.decodeIfPresent(Bool.self, forKey: .allowRemote) ?? false
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
    }

    private static let hostRe = #"^[A-Za-z0-9_][A-Za-z0-9._:-]*$"#

    /// Chyba v zadání (nil = v pořádku).
    var problem: String? {
        guard (1...65535).contains(listenPort) else { return "Port pro naslouchání musí být 1–65535." }
        if kind != .dynamic {
            let h = destHost.trimmingCharacters(in: .whitespaces)
            guard !h.isEmpty, h.range(of: Self.hostRe, options: .regularExpression) != nil else {
                return "Cíl: zadej IP adresu nebo název (písmena, číslice, . - _ :)."
            }
            guard (1...65535).contains(destPort) else { return "Cílový port musí být 1–65535." }
        }
        return nil
    }

    private var destSpec: String {
        let h = destHost.trimmingCharacters(in: .whitespaces)
        return (h.contains(":") ? "[\(h)]" : h) + ":\(destPort)"
    }

    /// Argument pro ssh (-L / -R / -D) včetně adresy naslouchání.
    var spec: String {
        switch kind {
        case .local:   return "\(allowRemote ? "*" : "127.0.0.1"):\(listenPort):\(destSpec)"
        case .dynamic: return "\(allowRemote ? "*" : "127.0.0.1"):\(listenPort)"
        case .remote:  return (allowRemote ? "0.0.0.0:" : "") + "\(listenPort):\(destSpec)"
        }
    }

    var flag: String { "-" + kind.rawValue }

    /// Krátký popis pro seznam a stavový řádek.
    var label: String {
        let any = allowRemote ? " ⚠︎" : ""
        switch kind {
        case .local:   return "L \(listenPort) → \(destSpec)\(any)"
        case .remote:  return "R server:\(listenPort) → \(destSpec)\(any)"
        case .dynamic: return "D SOCKS \(listenPort)\(any)"
        }
    }
}

extension SSHSession {
    /// Argumenty tunelů (jen zapnuté a platné) – přidávají se jen u SSH záložky, ne u SFTP / testu.
    var forwardArgs: [String] {
        forwards.filter { $0.enabled && $0.problem == nil }.flatMap { [$0.flag, $0.spec] }
    }
}

// MARK: - Tunely za běhu (ControlMaster: ssh -O forward / -O cancel)

extension TerminalTab {
    /// Přidá / zruší tunel v běžící relaci. Vrací chybovou hlášku (nil = OK).
    func controlForward(_ op: String, _ f: PortForward) async -> String? {
        guard kind == .ssh, running, let cp = view.controlPath else { return "Relace neběží." }
        let dest = session.destinationString
        return await Task.detached {
            let p = Process(), err = Pipe()
            p.executableURL = URL(fileURLWithPath: SSHBinary.path)
            p.arguments = ["-S", cp, "-O", op, f.flag, f.spec, "--", dest]
            p.environment = ProcessInfo.sanitizedEnvironment
            p.standardInput = FileHandle.nullDevice
            p.standardOutput = FileHandle.nullDevice
            p.standardError = err
            do { try p.run() } catch { return "Nelze spustit ssh." }
            p.waitUntilExit()
            if p.terminationStatus == 0 { return nil }
            let msg = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return msg.isEmpty ? "ssh skončil chybou \(p.terminationStatus)." : msg
        }.value
    }
}

@MainActor
final class TunnelDraft: ObservableObject {
    @Published var f = PortForward()
    @Published var save = false
    @Published var error = ""
    @Published var busy = false
}

/// Okno „Tunely“ pro běžící SSH relaci – přehled, zrušení a přidání tunelu bez odpojení.
struct TunnelsSheet: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject var tab: TerminalTab
    @StateObject private var d = TunnelDraft()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Aktivní tunely – \(tab.session.name)").font(.headline)
                    VStack(alignment: .leading, spacing: 8) {
                        if tab.forwards.isEmpty {
                            Text("Žádné tunely.").foregroundStyle(.secondary)
                        }
                        ForEach(tab.forwards) { f in
                            HStack {
                                Image(systemName: f.kind == .dynamic ? "globe" : "arrow.left.arrow.right").foregroundStyle(.secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(f.note.isEmpty ? f.summary : f.note).fontWeight(.semibold)
                                    Text(f.note.isEmpty ? f.usage : f.summary + " · " + f.usage)
                                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer()
                                if let u = f.webURL {
                                    Button("Otevřít") { NSWorkspace.shared.open(u) }.help(u.absoluteString)
                                }
                                Button("Zrušit") { Task { await cancel(f) } }.disabled(d.busy)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.05)))
                        }
                    }
                    Divider()
                    Text("Přidat tunel do běžící relace").font(.headline)
                    ForwardEditorRow(f: $d.f, server: tab.session.host)
                    Toggle("Uložit i k serveru (použije se při každém připojení)", isOn: $d.save)
                    if !d.error.isEmpty {
                        Label(d.error, systemImage: "exclamationmark.triangle").foregroundStyle(Color.orange).font(.caption)
                    }
                }
                .padding(20)
            }
            Divider()
            HStack {
                Text("Tunel funguje, dokud je relace připojená.")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Zavřít") { dismiss() }.keyboardShortcut(.cancelAction).buttonStyle(SKButton())
                Button("Přidat") { Task { await add() } }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(SKButton(kind: .primary))
                    .disabled(d.f.problem != nil || d.busy || !tab.running)
            }
            .padding(12)
        }
        .frame(width: 680, height: 600)
    }

    private func add() async {
        d.busy = true; d.error = ""
        let f = d.f
        if let e = await tab.controlForward("forward", f) {
            d.error = e
        } else {
            tab.forwards.append(f)
            if d.save, let i = store.sessions.firstIndex(where: { $0.id == tab.session.id }) {
                store.sessions[i].forwards.append(f)
            }
            d.f = PortForward(kind: f.kind)
        }
        d.busy = false
    }

    private func cancel(_ f: PortForward) async {
        d.busy = true; d.error = ""
        if let e = await tab.controlForward("cancel", f) { d.error = e } else { tab.forwards.removeAll { $0.id == f.id } }
        d.busy = false
    }
}

// MARK: - Srozumitelné popisy, předvolby, kontrola portu

extension PortForward.Kind {
    /// K čemu typ slouží – jedna věta pro uživatele.
    var explanation: String {
        switch self {
        case .local:   return "Služba za serverem (web firewallu, RDP, databáze…) bude dostupná na tomto Macu. Nejčastější volba."
        case .remote:  return "Opačný směr: port na serveru povede zpět k tobě – na Mac nebo do jeho sítě."
        case .dynamic: return "SOCKS proxy: prohlížeč nebo aplikace pošle přes server provoz kamkoli do jeho sítě."
        }
    }
}

extension PortForward {
    /// Časté služby (název, port cíle).
    static let presets: [(String, Int)] = [("Webové rozhraní HTTPS", 443), ("Web HTTP", 80), ("SSH", 22), ("RDP (Windows)", 3389),
                                           ("Check Point SmartConsole", 19009), ("MySQL / MariaDB", 3306), ("PostgreSQL", 5432)]

    /// Navržený port na Macu podle cílového portu (443 → 8443, 22 → 2222…).
    static func suggestListen(_ dest: Int) -> Int {
        switch dest {
        case 443: return 8443
        case 80: return 8080
        case 22: return 2222
        case 3389: return 13389
        case 1..<1024: return 10000 + dest
        default: return dest
        }
    }

    /// Adresa pro prohlížeč u lokálního tunelu na webový port.
    var webURL: URL? {
        guard kind == .local, (1...65535).contains(listenPort) else { return nil }
        if [443, 4434, 8443, 9443].contains(destPort) { return URL(string: "https://127.0.0.1:\(listenPort)") }
        if [80, 8080, 8000].contains(destPort) { return URL(string: "http://127.0.0.1:\(listenPort)") }
        return nil
    }

    private var lp: String { listenPort == 0 ? "?" : String(listenPort) }
    private var dst: String {
        let h = destHost.trimmingCharacters(in: .whitespaces)
        return (h.isEmpty ? "?" : h) + ":" + (destPort == 0 ? "?" : String(destPort))
    }

    /// Krátké shrnutí řádku tunelu (seznam v editoru serveru).
    var summary: String {
        switch kind {
        case .local:   return "Mac :\(lp) → \(dst)"
        case .remote:  return "server :\(lp) → \(dst)"
        case .dynamic: return "SOCKS proxy na Macu :\(lp)"
        }
    }

    /// Jak tunel použít.
    var usage: String {
        switch kind {
        case .local:
            if let u = webURL { return "V prohlížeči otevři \(u.absoluteString) (varování o certifikátu je v pořádku – patří cíli, ne 127.0.0.1)." }
            if destPort == 3389 { return "V aplikaci pro vzdálenou plochu zadej 127.0.0.1:\(lp)." }
            if destPort == 22 { return "V terminálu: ssh -p \(lp) uživatel@127.0.0.1" }
            return "Aplikace na Macu se připojí na 127.0.0.1:\(lp) – spojení půjde přes server na \(dst)."
        case .remote:
            return "Na serveru se připoj na localhost:\(lp) – dostaneš se na \(dst) (z pohledu Macu)."
        case .dynamic:
            return "V prohlížeči nebo v Nastavení systému → Síť → Proxy nastav SOCKS5 proxy 127.0.0.1:\(lp)."
        }
    }

    /// Je port na Macu obsazený jinou aplikací (nebo už běžícím tunelem)?
    static func macPortBusy(_ port: Int) -> Bool {
        guard (1...65535).contains(port) else { return false }
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return false }
        defer { Darwin.close(fd) }
        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = in_port_t(UInt16(port).bigEndian)
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")
        let r = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        return r != 0 && errno == EADDRINUSE
    }
}

// MARK: - Změny tunelů v běžící relaci po uložení serveru

extension TabManager {
    /// Po uložení serveru: připojená SSH záložka dostane nové / změněné tunely hned (ControlMaster), bez odpojení.
    func applyTunnelChanges(for s: SSHSession, old: [PortForward]) {
        guard let t = liveTab(for: s.id), t.kind == .ssh else { return }
        func same(_ a: PortForward, _ b: PortForward) -> Bool { a.kind == b.kind && a.spec == b.spec }
        let want = s.forwards.filter { $0.enabled && $0.problem == nil }
        let fromSettings = old.filter { $0.enabled && $0.problem == nil }
        // rušit jen tunely z nastavení serveru (ne ty přidané ručně za běhu)
        let removed = t.forwards.filter { h in fromSettings.contains { same($0, h) } && !want.contains { same($0, h) } }
        let added = want.filter { w in !t.forwards.contains { same($0, w) } }
        guard !removed.isEmpty || !added.isEmpty else { return }
        Task { @MainActor in
            var errs: [String] = []
            for f in removed {
                if let e = await t.controlForward("cancel", f) { errs.append("\(f.summary): \(e)") }
                else { t.forwards.removeAll { same($0, f) } }
            }
            for f in added {
                if let e = await t.controlForward("forward", f) { errs.append("\(f.summary): \(e)") }
                else { t.forwards.append(f) }
            }
            if !errs.isEmpty {
                let a = NSAlert(); a.alertStyle = .warning
                a.messageText = "Některé tunely se v připojené relaci nepodařilo změnit"
                a.informativeText = errs.joined(separator: "\n") + "\n\nProjeví se po novém připojení."
                a.runModal()
            }
        }
    }
}

/// Stav řádku editoru (bez @State).
@MainActor
final class ForwardRowUI: ObservableObject {
    @Published var advanced = false
    /// Port na Macu se dopočítává z cílového portu, dokud ho uživatel sám nezmění.
    var autoListen = true
}

/// Jeden uzel schématu tunelu (Mac / server / cíl).
private struct TunnelNode<Content: View>: View {
    let title: String
    let icon: String
    let caption: String
    let content: Content
    init(_ title: String, icon: String, caption: String, @ViewBuilder content: () -> Content) {
        self.title = title; self.icon = icon; self.caption = caption; self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: icon).font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
            content
            Text(caption).font(.system(size: 10)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.05)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.10), lineWidth: 1))
    }
}

/// Nastavení jednoho tunelu (editor serveru i okno Tunely): typ s vysvětlením, schéma Mac → server → cíl
/// s poli přímo v uzlech, předvolby služeb, výsledek „jak to použít“ a pokročilé volby.
struct ForwardEditorRow: View {
    @Binding var f: PortForward
    var server: String = ""
    @StateObject private var ui = ForwardRowUI()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Picker("", selection: $f.kind) {
                    ForEach(PortForward.Kind.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented).labelsHidden()
                if f.kind != .dynamic {
                    Menu("Předvolby") {
                        ForEach(PortForward.presets.indices, id: \.self) { i in
                            let p = PortForward.presets[i]
                            Button("\(p.0) – port \(p.1)") { applyPreset(p) }
                        }
                    }
                    .menuStyle(.borderlessButton).fixedSize()
                    .help("Vyplní cílový port a navrhne port na Macu")
                }
            }
            Text(f.kind.explanation).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)

            diagram

            TextField("", text: $f.note, prompt: Text("Název tunelu (nepovinné), např. Web firewallu"))
                .labelsHidden()

            if f.problem == nil {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "lightbulb").foregroundStyle(Color.accentColor)
                    Text(f.usage).font(.caption).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                    Spacer(minLength: 0)
                    if let u = f.webURL {
                        Button("Kopírovat adresu") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(u.absoluteString, forType: .string)
                        }
                        .buttonStyle(.borderless).font(.caption)
                    }
                }
            } else if f.listenPort != 0 || f.destPort != 0 || !f.destHost.isEmpty {
                Label(f.problem ?? "", systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(Color.orange)
            }
            if f.kind != .remote, PortForward.macPortBusy(f.listenPort) {
                Label("Port \(f.listenPort) na Macu je teď obsazený – buď už tento tunel běží (server je připojený), nebo ho používá jiná aplikace. V tom případě zvol jiný port.",
                      systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(Color.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }

            DisclosureGroup("Pokročilé", isExpanded: $ui.advanced) {
                VStack(alignment: .leading, spacing: 6) {
                    Toggle(f.kind == .remote ? "Povolit připojení k portu na serveru z jiných počítačů"
                                             : "Povolit připojení z jiných počítačů (ne jen z tohoto Macu)", isOn: $f.allowRemote)
                    if f.allowRemote {
                        Label(f.kind == .remote
                              ? "Port na serveru bude dostupný z celé jeho sítě (vyžaduje GatewayPorts na serveru) – vede do tvého Macu / sítě."
                              : "Port bude dostupný z celé sítě, ve které je Mac (Wi-Fi, VPN) – kdokoli se přes něj dostane přes server dál.",
                              systemImage: "exclamationmark.triangle").font(.caption).foregroundStyle(Color.orange)
                    }
                    Text("Odpovídá: ssh \(f.flag) \(f.spec)")
                        .font(.system(size: 10.5, design: .monospaced)).foregroundStyle(.secondary).textSelection(.enabled)
                }
                .padding(.top, 4)
            }
            .font(.caption)
        }
        .onAppear { ui.autoListen = f.listenPort == 0 || f.listenPort == PortForward.suggestListen(f.destPort) }
        .onChange(of: f.destPort) { d in
            if ui.autoListen, f.kind != .dynamic, d > 0 { f.listenPort = PortForward.suggestListen(d) }
        }
        .onChange(of: f.listenPort) { l in
            if l != PortForward.suggestListen(f.destPort) { ui.autoListen = false }
        }
        .onChange(of: f.kind) { k in
            if k == .dynamic, f.listenPort == 0 { f.listenPort = 1080 }
        }
    }

    private var serverName: String {
        let s = server.trimmingCharacters(in: .whitespaces)
        return s.isEmpty ? "server" : s
    }

    private func portField(_ v: Binding<Int>, _ prompt: String) -> some View {
        TextField("", value: v, format: .number.grouping(.never), prompt: Text(prompt))
            .labelsHidden().frame(width: 64).multilineTextAlignment(.trailing)
            .font(.system(.body, design: .monospaced))
    }

    private var hostField: some View {
        TextField("", text: $f.destHost, prompt: Text("10.0.0.5"))
            .labelsHidden().font(.system(.body, design: .monospaced)).frame(minWidth: 110)
    }

    private func arrow(_ t: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: "arrow.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
            if !t.isEmpty { Text(t).font(.system(size: 9)).foregroundStyle(.secondary) }
        }
        .fixedSize()
    }

    /// Schéma: odkud → přes co → kam, pole přímo v uzlech.
    @ViewBuilder private var diagram: some View {
        HStack(alignment: .center, spacing: 6) {
            switch f.kind {
            case .local:
                TunnelNode("Tento Mac", icon: "laptopcomputer", caption: "sem se připojíš (127.0.0.1)") {
                    portField($f.listenPort, "8443")
                }
                .frame(width: 140)
                arrow("SSH tunel")
                TunnelNode("Server", icon: "server.rack", caption: "tunel vede přes něj") {
                    Text(serverName).font(.system(.body, design: .monospaced)).lineLimit(1).truncationMode(.middle)
                }
                .frame(width: 140)
                arrow("")
                TunnelNode("Cíl", icon: "scope", caption: "adresa a port, jak je vidí server") {
                    HStack(spacing: 4) { hostField; Text(":"); portField($f.destPort, "443") }
                }
                .frame(minWidth: 230)
                .layoutPriority(1)
            case .remote:
                TunnelNode("Server", icon: "server.rack", caption: "port na serveru (\(serverName))") {
                    portField($f.listenPort, "9000")
                }
                .frame(width: 140)
                arrow("SSH tunel")
                TunnelNode("Tento Mac", icon: "laptopcomputer", caption: "tunel vede zpět přes Mac") {
                    Text("Mac").font(.system(.body, design: .monospaced))
                }
                .frame(width: 140)
                arrow("")
                TunnelNode("Cíl", icon: "scope", caption: "adresa a port, jak je vidí Mac") {
                    HStack(spacing: 4) { hostField; Text(":"); portField($f.destPort, "80") }
                }
                .frame(minWidth: 230)
                .layoutPriority(1)
            case .dynamic:
                TunnelNode("Tento Mac", icon: "laptopcomputer", caption: "port SOCKS proxy (127.0.0.1)") {
                    portField($f.listenPort, "1080")
                }
                .frame(width: 140)
                arrow("SSH tunel")
                TunnelNode("Server", icon: "server.rack", caption: "provoz jde do sítě serveru") {
                    Text(serverName).font(.system(.body, design: .monospaced)).lineLimit(1).truncationMode(.middle)
                }
                .frame(width: 140)
                arrow("")
                TunnelNode("Cíl", icon: "globe", caption: "podle aplikace") {
                    Text("kamkoli").foregroundStyle(.secondary)
                }
            }
        }
    }

    private func applyPreset(_ p: (String, Int)) {
        f.destPort = p.1
        if ui.autoListen || f.listenPort == 0 { f.listenPort = PortForward.suggestListen(p.1); ui.autoListen = true }
        if f.note.isEmpty { f.note = p.0 }
    }
}

/// Úprava jednoho tunelu v samostatném okně (z editoru serveru). Pracuje s kopií – Zrušit nic nezmění.
struct TunnelEditSheet: View {
    let title: String
    let server: String
    let onSave: (PortForward) -> Void
    @StateObject private var d: TunnelDraft
    @Environment(\.dismiss) private var dismiss

    init(title: String, initial: PortForward, server: String, onSave: @escaping (PortForward) -> Void) {
        self.title = title; self.server = server; self.onSave = onSave
        let draft = TunnelDraft(); draft.f = initial
        _d = StateObject(wrappedValue: draft)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(title).font(.headline)
                    ForwardEditorRow(f: $d.f, server: server)
                }
                .padding(20)
            }
            Divider()
            HStack {
                if let p = d.f.problem {
                    Label(p, systemImage: "exclamationmark.circle").font(.caption).foregroundStyle(Color.orange).lineLimit(1)
                }
                Spacer()
                Button("Zrušit") { dismiss() }.keyboardShortcut(.cancelAction).buttonStyle(SKButton())
                Button("Použít") { onSave(d.f); dismiss() }
                    .keyboardShortcut(.defaultAction).buttonStyle(SKButton(kind: .primary))
                    .disabled(d.f.problem != nil)
            }
            .padding(12)
        }
        .frame(width: 680, height: 470)
    }
}

/// Cíl okna úpravy tunelu (nový / existující).
struct TunnelSheetTarget: Identifiable {
    let id = UUID()
    let isNew: Bool
    let tunnel: PortForward
}
