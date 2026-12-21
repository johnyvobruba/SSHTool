import Foundation
import AppKit
import Darwin

extension ProcessInfo {
    /// Prostředí pro spouštěné procesy bez DYLD_* (vložení knihoven do ssh / FreeRDP, které dostávají heslo).
    static var sanitizedEnvironment: [String: String] {
        processInfo.environment.filter { !$0.key.hasPrefix("DYLD_") }
    }
}

enum AskPass {
    static func run(sessionID: String, prompt: String) -> Never {
        // Heslo vydáme jen ssh, které spustila běžící aplikace SSHTool (ne libovolný proces s SSHTOOL_SESSION_ID).
        guard calledFromSSHTool() else {
            FileHandle.standardError.write(Data("sshtool: askpass odmítnut – nevolá ho ssh spuštěné z SSHTool\n".utf8))
            exit(1)
        }
        let p = prompt.lowercased()
        // Neznámý klíč serveru (StrictHostKeyChecking=ask): zeptat se uživatele dialogem s otiskem.
        // Dřív se kvůli askpass používalo accept-new = tichý souhlas → MITM při prvním připojení.
        if p.contains("continue connecting") || p.contains("authenticity of host") {
            let ok = confirmHostKey(prompt)
            FileHandle.standardOutput.write(Data((ok ? "yes\n" : "no\n").utf8))
            exit(ok ? 0 : 1)
        }
        // Odpovídáme jen na dotaz na heslo/passphrase. Cokoliv jiného (yes/no apod.) odmítneme.
        guard p.contains("password") || p.contains("passphrase") else {
            FileHandle.standardError.write(Data("sshtool: neznámý askpass dotaz: \(prompt)\n".utf8))
            exit(1)
        }
        // Přes jump host (ProxyJump) běží dvě přihlášení: uložené heslo patří jen cílovému serveru.
        // Výzvu jiného hostu (jump host – i podvržený z importovaného profilu) obslouží dialog na ruční zadání.
        let env = ProcessInfo.processInfo.environment
        // Kontroluje se vždy: jump host může být nastavený jen v ~/.ssh/config a SSHTool o něm neví.
        if p.contains("password") {
            let target = (env["SSHTOOL_TARGET"] ?? "").lowercased()
            let asked = promptHost(prompt)?.lowercased()
            if !isTarget(asked, target, jump: env["SSHTOOL_JUMP"] == "1") {
                let who = asked ?? "jiný server (jump host)"
                guard let typed = ExternalSecrets.askSecret("SSHTool – heslo pro \(who)",
                        "Výzva nepatří cílovému serveru relace, uložené heslo se proto nepoužije.\n\n\(prompt.trimmingCharacters(in: .whitespacesAndNewlines))") else {
                    FileHandle.standardError.write(Data("sshtool: heslo pro jiný host než cíl relace se nevydává\n".utf8))
                    exit(1)
                }
                FileHandle.standardOutput.write(Data((typed + "\n").utf8))
                exit(0)
            }
        }
        // Heslo z externího správce hesel (1Password / Bitwarden / KeePassXC) – ten si ověření řeší sám.
        if let ref = ProcessInfo.processInfo.environment["SSHTOOL_PASSWORD_REF"], !ref.isEmpty, p.contains("password") {
            switch ExternalSecrets.fetch(ref) {
            case .success(let secret):
                FileHandle.standardOutput.write(Data((secret + "\n").utf8)); exit(0)
            case .failure(let f):
                FileHandle.standardError.write(Data("sshtool: \(f.message)\n".utf8)); exit(1)
            }
        }
        // Session s ochranou: před vydáním hesla Touch ID / heslo macOS.
        // Chrání i proti tomu, že binárku v režimu askpass spustí jiný program – uvidíš nečekaný dialog a zrušíš ho.
        if KeychainStore.requiresAuth(for: sessionID) {
            let target = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
            guard UserAuth.authenticate(reason: "použít uložené heslo SSHTool (\(target))") else {
                FileHandle.standardError.write(Data("sshtool: ověření Touch ID / heslem Macu zrušeno nebo selhalo\n".utf8))
                exit(1)
            }
        }
        guard let secret = KeychainStore.password(for: sessionID) else { exit(1) }
        FileHandle.standardOutput.write(Data((secret + "\n").utf8))
        exit(0)
    }

    /// Patří výzva cílovému serveru relace? Alias z ~/.ssh/config se porovná se skutečným názvem (ssh -G).
    private static func isTarget(_ asked: String?, _ target: String, jump: Bool) -> Bool {
        if target.isEmpty { return false }
        if asked == target { return true }
        let cfg = sshConfig(target)
        if let asked { return cfg["hostname"]?.lowercased() == asked }
        // výzva bez názvu serveru: jen když v cestě žádný jump host není
        let viaJump = [cfg["proxyjump"], cfg["proxycommand"]].contains { v in v.map { !$0.isEmpty && $0 != "none" } ?? false }
        return !jump && !cfg.isEmpty && !viaJump
    }

    /// Výsledná konfigurace ssh pro server (`ssh -G`, nic nepřipojuje). Prázdné = nejde zjistit.
    private static func sshConfig(_ host: String) -> [String: String] {
        guard !host.hasPrefix("-") else { return [:] }
        let p = Process(), out = Pipe()
        p.executableURL = URL(fileURLWithPath: SSHBinary.system)
        p.arguments = ["-G", "--", host]
        var env = ProcessInfo.sanitizedEnvironment
        for k in ["SSH_ASKPASS", "SSHTOOL_SESSION_ID"] { env.removeValue(forKey: k) }
        p.environment = env
        p.standardOutput = out; p.standardError = FileHandle.nullDevice; p.standardInput = FileHandle.nullDevice
        do { try p.run() } catch { return [:] }
        let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        p.waitUntilExit()
        guard p.terminationStatus == 0 else { return [:] }
        var d: [String: String] = [:]
        for l in text.split(whereSeparator: \.isNewline) {
            let kv = l.split(separator: " ", maxSplits: 1).map(String.init)
            if kv.count == 2, d[kv[0].lowercased()] == nil { d[kv[0].lowercased()] = kv[1].trimmingCharacters(in: .whitespaces) }
        }
        return d
    }

    /// Host z výzvy ssh: „user@host's password:“ nebo „(user@host) Password:“; nil = výzva bez hostu.
    static func promptHost(_ prompt: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: #"[^\s@()']+@([^\s'()]+?)(?:'s password|\))"#, options: [.caseInsensitive]),
              let m = re.firstMatch(in: prompt, range: NSRange(prompt.startIndex..., in: prompt)),
              let r = Range(m.range(at: 1), in: prompt) else { return nil }
        return String(prompt[r])
    }

    // MARK: Ověření volajícího

    private static func path(of pid: pid_t) -> String? {
        var buf = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))     // PROC_PIDPATHINFO_MAXSIZE
        guard proc_pidpath(pid, &buf, UInt32(buf.count)) > 0 else { return nil }
        return URL(fileURLWithPath: String(cString: buf)).resolvingSymlinksInPath().path
    }

    private static func parent(of pid: pid_t) -> pid_t? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size else { return nil }
        return pid_t(info.pbi_ppid)
    }

    /// Řetězec rodičů: askpass ← ssh (← ssh u jump hostu …) ← hlavní aplikace SSHTool (stejná binárka).
    /// ssh musí být přesně klient nastavený v SSHTool (ne jen program jménem „ssh“) a důvěryhodný
    /// (vlastník root, bez zápisu pro ostatní) – podvržený klient by jinak dostal hesla z Klíčenky.
    static func calledFromSSHTool() -> Bool {
        guard let me = path(of: getpid()) else { return false }
        // klienta předává SSHTool v prostředí; bezpečné, protože se níž vyžaduje vlastník root (podvrh nepomůže)
        SSHBinary.custom = ProcessInfo.processInfo.environment["SSHTOOL_SSH_CLIENT"] ?? ""
        let allowed = Set([SSHBinary.resolved(SSHBinary.path), SSHBinary.resolved(SSHBinary.system)]
            .filter { SSHBinary.isTrusted($0) })
        var pid = getppid()
        guard let first = path(of: pid), allowed.contains(first) else { return false }
        for _ in 0..<6 {
            guard let pp = parent(of: pid), pp > 1, let p = path(of: pp) else { return false }
            if allowed.contains(p) { pid = pp; continue }                              // ProxyJump: ssh pod ssh
            return p == me && pp != getpid()
        }
        return false
    }

    /// Dialog „neznámý klíč serveru“ – výchozí volba je Odmítnout.
    private static func confirmHostKey(_ prompt: String) -> Bool {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        app.activate(ignoringOtherApps: true)
        let text = prompt
            .replacingOccurrences(of: "Are you sure you want to continue connecting (yes/no/[fingerprint])?", with: "")
            .replacingOccurrences(of: "Are you sure you want to continue connecting (yes/no)?", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let a = NSAlert()
        a.alertStyle = .warning
        a.messageText = "SSHTool: neznámý klíč serveru"
        a.informativeText = text + "\n\nPřipojuješ se k serveru poprvé (nebo nemá záznam v known_hosts). "
            + "Ověř otisk SHA256 se správcem nebo na konzoli zařízení (např. ssh-keygen -lf /etc/ssh/ssh_host_*_key.pub). "
            + "Přijmi jen při shodě – jinak může jít o útok typu man-in-the-middle."
        a.addButton(withTitle: "Odmítnout")
        a.addButton(withTitle: "Přijmout a uložit")
        a.window.level = .floating
        return a.runModal() == .alertSecondButtonReturn
    }
}
