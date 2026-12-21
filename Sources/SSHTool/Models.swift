import Foundation
import SwiftUI
import AppKit
import UniformTypeIdentifiers

enum AuthMethod: String, Codable, CaseIterable {
    case agent      // ssh-agent / ~/.ssh/config
    case key        // konkrétní klíč (-i)
    case password   // heslo z Keychainu přes SSH_ASKPASS
    case interactive // heslo / OTP zadané ručně v terminálu (nic se neukládá)
}

struct SSHSession: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var host: String
    var port: Int = 22
    var user: String = ""
    var group: String = "Default"
    var colorHex: String = "#8E8E93"
    var auth: AuthMethod = .agent
    var identityFile: String = ""
    var jumpHost: String = ""
    var extraArgs: String = ""
    /// Tunelování portů (-L / -R / -D), jen u SSH záložky.
    var forwards: [PortForward] = []
    /// Starší zařízení: povolit legacy algoritmy (ssh-rsa, SHA-1 KEX, CBC, hmac-sha1) jen pro tento server.
    var legacyAlgorithms = false
    /// X11 forwarding: "" vypnuto, "untrusted" (-X), "trusted" (-Y).
    var x11 = ""
    /// Poznámky k serveru (zobrazí se v tooltipu a v editoru).
    var notes = ""
    var hasStoredPassword = false
    /// Heslo z externího správce hesel (op://…, bw://…, kpxc://…); "" = Klíčenka.
    var passwordRef = ""
    /// Před použitím uloženého hesla vyžadovat Touch ID / heslo macOS (skutečný příznak je v Keychainu).
    var requireUserAuth = true
    /// SSH agent pro auth == .agent: "" = systémový (SSH_AUTH_SOCK / ~/.ssh/config), "bitwarden", jinak cesta k socketu.
    var agentSocket = ""
    /// auth == .key: passphrase klíče ukládat do Klíčenky macOS (UseKeychain + AddKeysToAgent).
    var useKeychain = true
    var favorite = false
    /// Produkční zařízení – nenápadný štítek PROD v seznamu, záložce a stavovém řádku.
    var production = false
    /// Prostředí: "" (žádné), "prod", "test", "dev" – štítek v seznamu, záložce a stavovém řádku.
    var environment = ""
    /// Pokročilé: ServerAliveInterval (s), ConnectTimeout (s), 0 = výchozí z ~/.ssh/config.
    var keepAlive = 0
    var connectTimeout = 0
    /// Politika ověření klíče serveru: "" = výchozí (ssh config), "ask", "yes" (striktní), "accept-new".
    /// Hodnota „no“ (ignorovat) se záměrně nenabízí.
    var hostKeyPolicy = ""
    /// Protokol: "ssh" (výchozí) nebo "rdp" (FreeRDP v samostatném okně).
    var proto = "ssh"
    /// Prohlížeč souborů u SSH: "" = SFTP, "scp" = SCP (zařízení bez SFTP subsystému).
    var fileTransfer = ""
    /// FTP: "" bez šifrování, "explicit" (FTPS, AUTH TLS), "implicit" (FTPS, port 990).
    var ftpTLS = "explicit"
    /// FTPS: nekontrolovat certifikát serveru (self-signed) – jen výslovně.
    var ftpInsecure = false
    var rdpDomain = ""
    var rdpGateway = ""                 // RD Gateway (user@gw nebo gw)
    var rdpSize = "dynamic"             // dynamic | fullscreen | 1920x1080 …
    var rdpMultiMon = false
    var rdpClipboard = true
    var rdpShareHome = false            // přesměrování domovské složky Macu do RDP relace
    var rdpFolders: [String] = []       // vybrané složky Macu sdílené do relace (\\tsclient\<název>)
    var rdpScale = 0                    // měřítko (DPI) ve Windows v %: 0 = automaticky, jinak 100–200
    var rdpAutoMonitor = true           // celá obrazovka: po přesunu okna na jiný monitor relaci automaticky přepojit
    var rdpMonitor = ""                 // celá obrazovka: "" = kde je okno SSHTool, jinak název monitoru (např. „DELL U2422HE“)
    /// Za běhu: ID monitoru podle `sdl-freerdp /list:monitor` (neukládá se – není v CodingKeys).
    var rdpMonitorID: Int? = nil
    var rdpMacKeys = true               // levý ⌘ → Ctrl (⌘C/⌘V/⌘A… ve Windows)
    var rdpAskFolder = false            // při každém připojení se zeptat (Finder), kterou složku sdílet
    var rdpCertPolicy = ""              // "" = zeptat se, "tofu" = důvěřovat při prvním připojení
    var rdpExtraArgs = ""
    var rdpSecurity = ""                // "" = automaticky, "nla", "tls", "rdp"
    var rdpBpp = 0                      // 0 = výchozí (32), 24, 16
    var rdpGfx = true                   // grafický kanál GFX (H.264/AVC, progressive)
    var rdpUDP = true                   // UDP multitransport
    var rdpAutoDetect = true            // při selhání zkusit kompatibilní režim a uložit ho
    var rdpDebugLog = false             // /log-level:DEBUG do logu relace

    var isRDP: Bool { proto == "rdp" }
    var isTelnet: Bool { proto == "telnet" }
    var isFTP: Bool { proto == "ftp" }

    /// X11 forwarding jen pro SSH záložku: -X (nedůvěryhodné, doporučené) / -Y (důvěryhodné).
    var x11Args: [String] { x11 == "trusted" ? ["-Y"] : x11 == "untrusted" ? ["-X"] : [] }

    var envTag: String { environment.isEmpty && production ? "prod" : environment }

    /// Barva pro zobrazení: "" = podle skupiny, "none" = bez barvy, jinak #RRGGBB.
    var resolvedColorHex: String {
        switch colorHex {
        case "": return GroupPalette.color(for: group)
        case "none": return "none"
        default: return colorHex
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, name, host, port, user, group, colorHex, auth, identityFile, jumpHost, extraArgs, forwards, legacyAlgorithms, x11, notes, hasStoredPassword, passwordRef, requireUserAuth, agentSocket, useKeychain, favorite, production, environment, keepAlive, connectTimeout, hostKeyPolicy,
             proto, fileTransfer, ftpTLS, ftpInsecure, rdpDomain, rdpGateway, rdpSize, rdpMultiMon, rdpClipboard, rdpShareHome, rdpFolders, rdpAskFolder, rdpMacKeys, rdpScale, rdpMonitor, rdpAutoMonitor, rdpCertPolicy, rdpExtraArgs,
             rdpSecurity, rdpBpp, rdpGfx, rdpUDP, rdpAutoDetect, rdpDebugLog
    }

    var usesStoredPassword: Bool { auth == .password && (hasStoredPassword || !passwordRef.isEmpty) }

    /// Volby společné pro ssh i sftp (klíč, jump host, heslo).
    private var commonOptions: [String] {
        var a: [String] = []
        if auth == .key, !identityFile.isEmpty {
            a += ["-i", (identityFile as NSString).expandingTildeInPath, "-o", "IdentitiesOnly=yes"]
            if useKeychain { a += ["-o", "UseKeychain=yes", "-o", "AddKeysToAgent=yes"] }
        }
        if auth == .agent, let sock = resolvedAgentSocket {
            a += ["-o", sock.contains(" ") ? "IdentityAgent=\"\(sock)\"" : "IdentityAgent=\(sock)"]
        }
        if !jumpHost.isEmpty { a += ["-J", jumpHost] }
        if auth == .password || auth == .interactive {
            a += ["-o", "PreferredAuthentications=password,keyboard-interactive",
                  "-o", "PubkeyAuthentication=no"]
        }
        if legacyAlgorithms { a += SSHBinary.legacyOptions }
        if keepAlive > 0 { a += ["-o", "ServerAliveInterval=\(keepAlive)"] }
        if connectTimeout > 0 { a += ["-o", "ConnectTimeout=\(connectTimeout)"] }
        if ["ask", "yes", "accept-new"].contains(hostKeyPolicy) {
            a += ["-o", "StrictHostKeyChecking=\(hostKeyPolicy)"]
        }
        // Uložené heslo: dotaz na neznámý klíč serveru zobrazí askpass jako dialog s otiskem (AskPass.swift),
        // nový klíč se už nepřijímá automaticky (dřív accept-new → riziko MITM při prvním připojení).
        return a
    }

    /// Skutečná cesta socketu agenta, nil = systémový.
    var resolvedAgentSocket: String? {
        switch agentSocket {
        case "": return nil
        case "bitwarden": return SSHKeys.bitwardenSocket
        default: return SSHKeys.expand(agentSocket)
        }
    }

    private var destination: String { user.isEmpty ? host : "\(user)@\(host)" }
    var destinationString: String { destination }

    /// Varování k „Dalším argumentům“ (neblokuje uložení).
    var extraArgsWarnings: [String] {
        let t = extraArgs.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return [] }
        var w: [String] = []
        if let f = extraTokens.first, !f.hasPrefix("-") { w.append("Argumenty mají začínat přepínačem (např. -o, -A, -L).") }
        if t.contains(where: { ";|&`$<>\n".contains($0) }) {
            w.append("Argumenty se nepředávají přes shell – znaky ; | & $ ` < > nemají očekávaný efekt.")
        }
        let low = t.lowercased()
        if low.contains("stricthostkeychecking=no") || low.contains("userknownhostsfile=/dev/null") {
            w.append("Bezpečnost: vypnutá kontrola klíče serveru umožňuje MITM útok.")
        }
        if low.contains("proxycommand") || low.contains("localcommand") || low.contains("permitlocalcommand") {
            w.append("ProxyCommand / LocalCommand spouští lokální příkazy – používej jen důvěryhodné hodnoty.")
        }
        if t.filter({ $0 == "\"" || $0 == "'" }).count > 0 {
            w.append("Uvozovky se neinterpretují – hodnoty s mezerou nejsou podporované.")
        }
        return w
    }

    private var extraTokens: [String] { extraArgs.split(separator: " ").map(String.init) }

    /// ssh s vlastním ControlMaster socketem (jeden na záložku) – pro monitor ve stavovém řádku.
    /// Vlastní socket na záložku = zavření jedné záložky nikdy neshodí jinou.
    func sshArguments(controlPath: String) -> [String] {
        ["-o", "ControlMaster=auto", "-o", "ControlPath=\(controlPath)", "-o", "ControlPersist=no"] + sshArguments()
    }

    func sshArguments() -> [String] {
        ["-p", String(port)] + commonOptions + extraTokens + ["--", destination]
    }

    /// sftp má port jako -P a nezná ssh-only přepínače (-t, -A, -L…) → z „Dalších argumentů“ bere jen -o volby.
    func sftpArguments() -> [String] {
        var extra: [String] = []
        var it = extraTokens.makeIterator()
        while let t = it.next() {
            if t == "-o", let v = it.next() { extra += ["-o", v] }
            else if t.hasPrefix("-o") { extra.append(t) }
        }
        return ["-P", String(port)] + commonOptions + extra + [destination]
    }

    /// https://<host> pro webové rozhraní zařízení (Gaia WebUI, Radware…); IPv6 v hranatých závorkách.
    var webURL: URL? {
        guard host != "localhost", !host.isEmpty else { return nil }
        let h = host.contains(":") ? "[\(host)]" : host
        return URL(string: "https://\(h)")
    }

    /// Název bez IP adresy (IP se zobrazuje zvlášť), např. „fw1 - 192.0.2.10“ → „fw1“.
    var displayName: String {
        guard !host.isEmpty, name.contains(host) else { return name }
        var n = name.replacingOccurrences(of: host, with: " ")
        n = n.replacingOccurrences(of: "\\s{2,}", with: " ", options: .regularExpression)
        n = n.trimmingCharacters(in: CharacterSet(charactersIn: " -–:|/,"))
        n = n.replacingOccurrences(of: " - - ", with: " - ")
        return n.isEmpty ? name : n
    }

    /// Ekvivalentní příkaz pro Terminál (pro „Kopírovat SSH příkaz“).
    var sshCommand: String {
        let quoted = (forwardArgs + sshArguments()).map { a -> String in
            a.contains(where: { " \"'$`\\".contains($0) }) ? "'" + a.replacingOccurrences(of: "'", with: "'\\''") + "'" : a
        }
        return "ssh " + quoted.joined(separator: " ")
    }

    /// Pseudo-session pro lokální terminál (bez přihlášení).
    static let local = SSHSession(name: "Lokální terminál", host: "localhost", group: "Lokální", colorHex: "#8E8E93")
}

@MainActor
final class AppStore: ObservableObject {
    /// Pro místa mimo SwiftUI (monitor gest). Nastaví se v init.
    static weak var shared: AppStore?
    @Published var sessions: [SSHSession] = [] { didSet { save(sessions, to: "sessions.json") } }
    @Published var rules: [HighlightRule] = [] {
        didSet {
            save(rules, to: "rules.json")
            applyHighlight()
        }
    }

    @Published var trash: [TrashedSession] = [] { didSet { save(trash, to: "trash.json") } }

    @Published var snippets: [Snippet] = [] {
        didSet { save(snippets, to: "snippets.json") }
    }

    @Published var settings = AppSettings() {
        didSet {
            save(settings, to: "settings.json")
            Prefs.current = settings
            SSHBinary.custom = settings.sshPath
            GroupPalette.overrides = settings.groupColors
            if settings.scrollback != oldValue.scrollback {
                NotificationCenter.default.post(name: AppSettings.scrollbackChanged, object: nil)
            }
            if settings.fontSize != oldValue.fontSize || settings.fontName != oldValue.fontName
                || settings.lineSpacing != oldValue.lineSpacing || settings.optionAsMeta != oldValue.optionAsMeta {
                NotificationCenter.default.post(name: AppSettings.fontSizeChanged, object: nil)
            }
            if settings.highlightEnabled != oldValue.highlightEnabled
                || settings.disabledRuleGroups != oldValue.disabledRuleGroups { applyHighlight() }
            applyTheme()
        }
    }

    /// ~/Library/Application Support/SSHTool/
    let directory: URL

    init() {
        directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SSHTool", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true,
                                                 attributes: [.posixPermissions: 0o700])
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: directory.path)
        sessions = loadList("sessions.json", backups: true)
        trash = loadList("trash.json")
        if let r: [HighlightRule] = load("rules.json") {
            rules = r
        } else {
            rules = HighlightRule.defaults
            save(rules, to: "rules.json")
        }
        settings = load("settings.json") ?? AppSettings()
        Prefs.current = settings
        SSHBinary.custom = settings.sshPath
        let snapshot = settings
        DispatchQueue.global(qos: .utility).async { LogRetention.prune(snapshot) }   // retence logů
        purgeOldTrash()                                                               // koš: starší 30 dní pryč
        DispatchQueue.global(qos: .utility).async { SFTPBrowser.cleanupEditCopies() }  // staré pracovní kopie úprav
        save(trash, to: "trash.json")                                                 // didSet se v init nevolá
        GroupPalette.overrides = settings.groupColors
        snippets = FileManager.default.fileExists(atPath: directory.appendingPathComponent("snippets.json").path)
            ? loadList("snippets.json") : Snippet.defaults
        AppStore.shared = self
        if !loadProblems.isEmpty {
            let text = loadProblems.joined(separator: "\n\n")
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { AppStore.info("Část uložených dat nešla přečíst", text) }
        }
        applyHighlight()                         // didSet se v init nevolá
        applyTheme()
        // „Podle macOS“: reagovat na přepnutí tmavého/světlého režimu systému
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("AppleInterfaceThemeChangedNotification"), object: nil, queue: .main) { _ in
            Task { @MainActor in AppStore.shared?.applyTheme() }
        }
    }

    func session(_ id: UUID) -> SSHSession? { sessions.first { $0.id == id } }

    func upsert(_ s: SSHSession, password: String?) {
        var s = s
        let old = session(s.id)
        // Vypnutí ochrany smí jen vlastník Macu.
        if let old, old.hasStoredPassword, old.requireUserAuth, !s.requireUserAuth,
           !UserAuth.authenticate(reason: "vypnout ochranu uloženého hesla pro „\(s.name)“") {
            s.requireUserAuth = true
        }
        if let password {
            do {
                try KeychainStore.setPassword(password, for: s.id.uuidString, requireAuth: s.requireUserAuth)
                s.hasStoredPassword = true
            } catch {
                NSLog("Keychain error: \(error)")
                let text = "\(error)\n\nServer se uloží bez hesla – při připojení ho zadáš ručně."
                DispatchQueue.main.async { AppStore.info("Heslo nejde uložit do Klíčenky", text) }
            }
        } else if s.hasStoredPassword, old?.requireUserAuth != s.requireUserAuth {
            do { try KeychainStore.setRequireAuth(s.requireUserAuth, for: s.id.uuidString) }
            catch {
                NSLog("Keychain error: \(error)")
                let text = "\(error)"
                DispatchQueue.main.async { AppStore.info("Ochranu hesla nejde změnit", text) }
                s.requireUserAuth = old?.requireUserAuth ?? s.requireUserAuth
            }
        }
        if let i = sessions.firstIndex(where: { $0.id == s.id }) { sessions[i] = s } else { sessions.append(s) }
    }

    func duplicate(_ s: SSHSession) {
        var c = s
        c.id = UUID()
        c.name += " (kopie)"
        c.hasStoredPassword = false
        sessions.append(c)
    }

    /// Smazání = přesun do koše (uložené heslo zůstává, dokud se koš nevysype / neuplyne 30 dní).
    func delete(_ id: UUID) {
        guard let s = session(id) else { return }
        trash.removeAll { $0.session.id == id }
        trash.insert(TrashedSession(session: s, deletedAt: Date()), at: 0)
        sessions.removeAll { $0.id == id }
    }

    func restore(_ id: UUID) {
        guard let i = trash.firstIndex(where: { $0.session.id == id }) else { return }
        var s = trash[i].session
        trash.remove(at: i)
        if sessions.contains(where: { $0.id == s.id }) { s.id = UUID(); s.hasStoredPassword = false }
        sessions.append(s)
    }

    /// Trvalé smazání z koše včetně hesla v Klíčence.
    func purge(_ id: UUID) {
        KeychainStore.delete(id.uuidString)
        trash.removeAll { $0.session.id == id }
    }

    func emptyTrash() { for t in trash { KeychainStore.delete(t.session.id.uuidString) }; trash = [] }

    /// Položky starší 30 dní se při spuštění smažou trvale.
    func purgeOldTrash() {
        let limit = Date().addingTimeInterval(-30 * 86_400)
        for t in trash where t.deletedAt < limit { purge(t.session.id) }
    }

    /// Session seskupené podle skupiny (abecedně), uvnitř podle názvu.
    var groupedSessions: [(group: String, items: [SSHSession])] {
        Dictionary(grouping: sessions, by: \.group)
            .sorted { Self.folderLess($0.key, $1.key) }
            .map { ($0.key, $0.value.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }) }
    }

    // MARK: Import / export

    /// Import session z JSON (formát sessions.json). Session se stejným id se přeskočí – existující úpravy se nepřepíšou.
    /// Problém v polích, který by umožnil podstrčit volbu / argument (nil = v pořádku).
    static func fieldProblem(_ s: SSHSession) -> String? {
        let ctrl: (String) -> Bool = { $0.unicodeScalars.contains { $0.value < 32 || $0.value == 127 } }
        let fields = [("Název", s.name), ("Host", s.host), ("Uživatel", s.user), ("Jump host", s.jumpHost),
                      ("Doména", s.rdpDomain), ("RD Gateway", s.rdpGateway)]
        if let f = fields.first(where: { ctrl($0.1) }) { return "\(f.0) obsahuje řídicí znaky (např. konec řádku)." }
        for (n, v) in [("Host", s.host), ("Uživatel", s.user), ("Jump host", s.jumpHost), ("RD Gateway", s.rdpGateway)] {
            if v.hasPrefix("-") || (v.hasPrefix("/") && n != "Uživatel") { return "\(n) nesmí začínat znakem „\(v.prefix(1))“." }
            if v.contains(where: \.isWhitespace) { return "\(n) nesmí obsahovat mezery." }
        }
        return nil
    }

    /// Volby ssh, které spouštějí lokální příkazy, načítají kód nebo vypínají kontrolu klíče serveru.
    static let dangerousSSHOptions = ["proxycommand", "localcommand", "permitlocalcommand", "knownhostscommand",
                                      "match", "include", "pkcs11provider", "securitykeyprovider",
                                      "stricthostkeychecking", "userknownhostsfile", "globalknownhostsfile"]

    /// Volby ssh, které smí obsahovat importovaný profil (vše ostatní se zahodí).
    static let safeImportedOptions: Set<String> = [
        "serveralivecountmax", "serveraliveinterval", "connecttimeout", "connectionattempts", "compression",
        "loglevel", "tcpkeepalive", "addressfamily", "requesttty",
        "kexalgorithms", "ciphers", "macs", "hostkeyalgorithms", "pubkeyacceptedalgorithms", "pubkeyacceptedkeytypes",
    ]

    /// Parsování jako ssh (getopt): povolené jsou jen tokeny „-o volba=hodnota“ / „-ovolba=hodnota“ s volbou
    /// z allowlistu. Jakýkoli jiný přepínač (i spojený -vo…, -A, -R, -L, -D, -Y, -F, -J…) = nebezpečné.
    static func importedExtraArgsAreSafe(_ args: String) -> Bool {
        var it = args.split(whereSeparator: \.isWhitespace).map(String.init).makeIterator()
        while let t = it.next() {
            let value: String
            if t == "-o" {
                guard let v = it.next() else { return false }
                value = v
            } else if t.hasPrefix("-o"), t.count > 2 {
                value = String(t.dropFirst(2))
            } else {
                return false
            }
            let key = value.split(whereSeparator: { $0 == "=" || $0.isWhitespace }).first.map { $0.lowercased() } ?? ""
            guard safeImportedOptions.contains(key) else { return false }
            // hodnota nesmí obsahovat substituce / řídicí znaky (u bezpečných voleb nemají smysl)
            if value.contains(where: { "$`%;|&<>".contains($0) }) || value.unicodeScalars.contains(where: { $0.value < 32 }) { return false }
        }
        return true
    }

    /// Importovaný profil je cizí obsah: odstraní nastavení, která by při připojení spustila příkaz na Macu
    /// nebo zpřístupnila jeho soubory. Vrací seznam odstraněného (pro hlášku).
    static func sanitizeImported(_ s: inout SSHSession) -> [String] {
        var removed: [String] = []
        // další argumenty ssh z cizího profilu: jen allowlist bezpečných voleb -o (denylist šel obejít
        // spojenými přepínači podle getopt, např. -voProxyCommand=… → spuštění příkazu na Macu)
        if !s.extraArgs.trimmingCharacters(in: .whitespaces).isEmpty, !importedExtraArgsAreSafe(s.extraArgs) {
            removed.append("další argumenty ssh („\(s.extraArgs)“) – povolené jsou jen bezpečné volby -o, ostatní doplň ručně")
            s.extraArgs = ""
        }
        // tiché přijetí klíče serveru (accept-new) z cizího profilu ne – první připojení ukáže otisk
        if s.hostKeyPolicy == "accept-new" { removed.append("přijetí nového klíče serveru bez dotazu"); s.hostKeyPolicy = "ask" }
        // RDP: důvěřovat certifikátu při prvním připojení (TOFU) z cizího profilu ne
        if s.rdpCertPolicy == "tofu" { removed.append("automatické přijetí certifikátu RDP"); s.rdpCertPolicy = "" }
        // tunely z cizího profilu: vypnout a omezit na tento Mac (vzdálený tunel by otevřel cestu do Macu / sítě)
        if s.forwards.contains(where: { $0.enabled || $0.allowRemote }) {
            removed.append("tunely vypnuty (\(s.forwards.count)) – zapni je ručně v editoru")
            for i in s.forwards.indices { s.forwards[i].enabled = false; s.forwards[i].allowRemote = false }
        }
        // důvěryhodné X11 (-Y) dává serveru plný přístup k displeji (zachytávání kláves) – z cizího profilu ne
        if s.x11 == "trusted" { removed.append("důvěryhodné X11 → nedůvěryhodné"); s.x11 = "untrusted" }
        // odkaz na správce hesel z cizího profilu by po připojení poslal tvoje heslo na cizí server
        if !s.passwordRef.isEmpty { removed.append("odkaz na správce hesel"); s.passwordRef = "" }
        if s.ftpInsecure { removed.append("FTPS bez kontroly certifikátu"); s.ftpInsecure = false }
        if s.rdpShareHome { removed.append("sdílení domovské složky"); s.rdpShareHome = false }
        if !s.rdpFolders.isEmpty { removed.append("sdílené složky (\(s.rdpFolders.count))"); s.rdpFolders = [] }
        if !s.rdpExtraArgs.isEmpty { removed.append("další argumenty FreeRDP („\(s.rdpExtraArgs)“)"); s.rdpExtraArgs = "" }
        return removed
    }

    func importSessionsPanel() {
        let panel = NSOpenPanel()
        panel.title = "Importovat servery"
        panel.message = "SSHTool JSON, iTerm2 (JSON), RDCMan (.rdg), mRemoteNG (confCons.xml), CSV, soubory .rdp – lze vybrat více souborů"
        panel.allowedContentTypes = ServerImporter.contentTypes
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK, !panel.urls.isEmpty else { return }
        do {
            let incoming = try ServerImporter.load(panel.urls)
            let known = Set(sessions.map(\.id))
            // duplicita = stejné id, nebo stejný název + skupina + host + port (vzor bez id lze nahrát opakovaně)
            func key(_ s: SSHSession) -> String { "\(s.name.lowercased())|\(s.group.lowercased())|\(s.host.lowercased())|\(s.port)" }
            var seen = Set(sessions.map(key))
            var added: [SSHSession] = []
            var invalid = 0
            var sanitized: [String] = []
            for var s in incoming {
                guard !known.contains(s.id), !seen.contains(key(s)) else { continue }
                s.name = s.name.trimmingCharacters(in: .whitespaces)
                s.host = s.host.trimmingCharacters(in: .whitespaces)
                guard !s.name.isEmpty, !s.host.isEmpty, (1...65535).contains(s.port) else { invalid += 1; continue }
                // host / uživatel / jump host začínající „-“ by ssh vzal jako volbu (injekce argumentů)
                if Self.fieldProblem(s) != nil { invalid += 1; continue }
                let removed = Self.sanitizeImported(&s)
                if !removed.isEmpty { sanitized.append("• \(s.name): " + removed.joined(separator: ", ")) }
                s.hasStoredPassword = false                       // hesla se neimportují
                if !["", "prod", "stage", "test", "dev"].contains(s.environment) { s.environment = "" }
                if s.environment == "prod" { s.production = true }
                if !["", "ask", "yes", "accept-new"].contains(s.hostKeyPolicy) { s.hostKeyPolicy = "" }   // „no“ se nepřijme
                seen.insert(key(s))
                added.append(s)
            }
            sessions.append(contentsOf: added)
            let skipped = incoming.count - added.count - invalid
            Self.info("Import session", "Přidáno: \(added.count), přeskočeno (už existují): \(skipped)"
                      + (invalid > 0 ? ", neplatné (chybí název/host nebo špatný port): \(invalid)" : "") + "."
                      + (added.contains { $0.auth == .password } ? "\nU serverů s heslem zadej heslo v editoru (Upravit)." : "")
                      + (sanitized.isEmpty ? "" : "\n\nZ bezpečnostních důvodů odstraněno (nastav znovu ručně, pokud ho potřebuješ):\n"
                         + sanitized.prefix(15).joined(separator: "\n") + (sanitized.count > 15 ? "\n…" : "")))
        } catch {
            Self.info("Import session selhal", Self.describeImportError(error))
        }
    }

    func importRulesPanel() {
        guard let url = Self.openJSON(title: "Importovat pravidla") else { return }
        do {
            var incoming = try JSONDecoder().decode([HighlightRule].self, from: Data(contentsOf: url))
            // vnořené kvantifikátory typu (a+)+ / (.*)* a extrémně dlouhé vzory by mohly zamrznout terminál
            let nested = #"\([^()]*[+*][^()]*\)\s*[+*{]"#
            var dropped: [String] = []
            incoming.removeAll { r in
                let bad = r.isRegex && (r.pattern.count > 500 || r.pattern.range(of: nested, options: .regularExpression) != nil)
                if bad { dropped.append(r.pattern) }
                return bad
            }
            rules = incoming
            if !dropped.isEmpty {
                Self.info("Import pravidel", "Vynecháno \(dropped.count) pravidel s rizikovým regulárním výrazem (vnořené kvantifikátory nebo délka nad 500 znaků):\n"
                          + dropped.prefix(5).map { "• " + String($0.prefix(80)) }.joined(separator: "\n"))
            }
        } catch {
            Self.info("Import pravidel selhal", "\(error.localizedDescription)")
        }
    }

    func exportRulesPanel() {
        let panel = NSSavePanel()
        panel.title = "Exportovat pravidla"
        panel.nameFieldStringValue = "sshtool-rules.json"
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        do { try enc.encode(rules).write(to: url, options: .atomic) }
        catch { Self.info("Export selhal", "\(error.localizedDescription)") }
    }

    func resetRules() { rules = HighlightRule.defaults }

    func changeFontSize(by delta: Double) {
        let r = AppSettings.fontSizeRange
        settings.fontSize = min(max(settings.fontSize + delta, r.lowerBound), r.upperBound)
    }

    func resetFontSize() { settings.fontSize = AppSettings().fontSize }

    /// Klíč aktuálního motivu – při změně se okno přebuduje (relace v TabManageru zůstávají).
    @Published private(set) var themeKey = ""

    func applyTheme() {
        let r = ThemeStore.resolve(settings)
        let key = r.ui.id + "/" + r.terminal.id + "/" + Brand.styleKey
        guard key != themeKey else { return }
        ThemeStore.ui = r.ui
        ThemeStore.terminal = r.terminal
        themeKey = key
        NotificationCenter.default.post(name: ThemeStore.changed, object: nil)
        ThemedIcon.apply(r.ui)
    }

    var isDarkUI: Bool { ThemeStore.ui.isDark }

    /// Výběr profilu z menu / palety (světlý profil přepne režim na světlý a naopak).
    func selectTheme(_ id: String) {
        let t = Theme.byID(id)
        settings.themeID = id
        if !t.isDark { settings.appearance = "light" }
        else if settings.appearance == "light" { settings.appearance = "dark" }
        offerRuleColors(for: id)
    }

    /// Profily Walnut / Sandstone: nabídne přebarvení pravidel zvýraznění do odstínů profilu (původní se zálohují).
    func offerRuleColors(for id: String) {
        guard let palette = RulePalette.forTheme(id) else { return }
        let changes = HighlightRule.recolor(rules, palette)
        guard changes.count > 0 else { return }
        let name = Theme.byID(id).name
        let a = NSAlert()
        a.messageText = "Přebarvit zvýraznění pro profil \(name)?"
        a.informativeText = "Upraví barvy \(changes.count) pravidel (ACTIVE, STANDBY, BOOTING, IP adresy, hostname, rozhraní, TX/RX, chyby) do odstínů profilu. Původní pravidla se uloží do rules-before-\(id).json ve složce dat aplikace."
        a.addButton(withTitle: "Přebarvit"); a.addButton(withTitle: "Ponechat")
        guard a.runModal() == .alertFirstButtonReturn else { return }
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        let backup = directory.appendingPathComponent("rules-before-\(id).json")
        if !FileManager.default.fileExists(atPath: backup.path), let d = try? enc.encode(rules) {
            try? d.write(to: backup, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backup.path)
        }
        rules = changes.rules
    }

    /// Zvýrazňování lze vypnout – výstup se pak vykresluje přesně, jak ho poslal server.
    func applyHighlight() {
        let off = Set(settings.disabledRuleGroups)
        HighlightCenter.shared.setRules(settings.highlightEnabled ? rules.filter { !off.contains($0.group) } : [])
    }

    /// Názvy existujících skupin (pro výběr v editoru a „Přesunout do skupiny“).
    // MARK: Složky (stromová struktura: skupina = cesta „A/B/C“)

    /// Normalizovaná cesta složky: bez prázdných částí a mezer kolem „/“.
    static func normPath(_ p: String) -> String {
        p.split(separator: "/").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }.joined(separator: "/")
    }

    /// Všechny složky včetně nadřazených a prázdných, seřazené.
    var groupNames: [String] {
        var set = Set<String>()
        for g in sessions.map(\.group) + settings.folders {
            let parts = g.split(separator: "/").map(String.init)
            for i in parts.indices { set.insert(parts[...i].joined(separator: "/")) }
        }
        return set.sorted(by: Self.folderLess)
    }

    /// Pořadí složek: abecedně, „Nezařazené“ (servery z lokálního terminálu) vždy na konci.
    nonisolated static func folderLess(_ a: String, _ b: String) -> Bool {
        let g = LocalSSHCapture.group
        let ua = a == g || a.hasPrefix(g + "/"), ub = b == g || b.hasPrefix(g + "/")
        if ua != ub { return ub }
        return a.localizedStandardCompare(b) == .orderedAscending
    }

    /// Je cesta `p` v podstromu složky `root` (včetně jí samotné)?
    static func inSubtree(_ p: String, _ root: String) -> Bool { p == root || p.hasPrefix(root + "/") }

    func createFolder(_ path: String) {
        let p = Self.normPath(path)
        guard !p.isEmpty, !groupNames.contains(p) else { return }
        settings.folders.append(p)
        let parts = p.split(separator: "/").map(String.init)      // rozbalit cestu k nové složce
        for i in parts.indices.dropLast() {
            let a = parts[...i].joined(separator: "/")
            if isGroupCollapsed(a) { toggleGroup(a) }
        }
    }

    /// Přesune složku (s celým obsahem) do jiné složky; nil = do kořene.
    func moveFolder(_ path: String, into parent: String?) {
        if let parent, Self.inSubtree(parent, path) { NSSound.beep(); return }   // ne do sebe / svého potomka
        let leaf = path.split(separator: "/").last.map(String.init) ?? path
        renameGroup(path, to: parent.map { $0 + "/" + leaf } ?? leaf)
        if let parent, isGroupCollapsed(parent) { toggleGroup(parent) }
    }

    /// Smaže složku – jen když v ní (ani v podsložkách) nejsou servery.
    @discardableResult
    func deleteFolder(_ path: String) -> Bool {
        guard !sessions.contains(where: { Self.inSubtree($0.group, path) }) else { return false }
        settings.folders.removeAll { Self.inSubtree($0, path) }
        return true
    }

    /// Barvy skupin (ruční nebo automatické) – pro výběr skupiny v editoru.
    var groupColors: [String: String] {
        var d: [String: String] = [:]
        for g in groupNames { d[g] = GroupPalette.color(for: g) }
        return d
    }

    func setGroupColor(_ g: String, _ hex: String?) {
        if let hex { settings.groupColors[g] = hex } else { settings.groupColors.removeValue(forKey: g) }
    }

    /// Přejmenuje skupinu u všech serverů (včetně barvy a sbalení).
    func renameGroup(_ old: String, to new: String) {
        let n = Self.normPath(new)
        guard !n.isEmpty, n != old else { return }
        // přejmenuje složku i celý její podstrom (A/B → X/B)
        func remap(_ g: String) -> String { Self.inSubtree(g, old) ? n + g.dropFirst(old.count) : g }
        for i in sessions.indices where Self.inSubtree(sessions[i].group, old) { sessions[i].group = remap(sessions[i].group) }
        var s = settings
        s.folders = Array(Set(s.folders.map(remap)))
        var colors: [String: String] = [:]
        for (k, v) in s.groupColors { colors[remap(k)] = v }
        s.groupColors = colors
        s.collapsedGroups = s.collapsedGroups.map(remap)
        settings = s
    }

    /// Skupiny pravidel zvýraznění v pořadí prvního výskytu.
    var ruleGroups: [String] {
        var seen: [String] = []
        for r in rules where !seen.contains(r.group) { seen.append(r.group) }
        return seen
    }

    func move(_ id: UUID, toGroup g: String) {
        if let i = sessions.firstIndex(where: { $0.id == id }) { sessions[i].group = g }
    }

    func collapseAll(_ collapse: Bool) {
        settings.collapsedGroups = collapse ? groupNames + ["★"] : []
    }

    /// Export serverů bez hesel a bez cest ke klíčům (bezpečné ke sdílení).
    func exportSessionsPanel() {
        let panel = NSSavePanel()
        panel.title = "Exportovat servery"
        panel.nameFieldStringValue = "sshtool-servers.json"
        panel.allowedContentTypes = [.json]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let clean = sessions.map { s -> SSHSession in
            var c = s
            c.hasStoredPassword = false
            c.requireUserAuth = false
            c.identityFile = ""
            return c
        }
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        do { try enc.encode(clean).write(to: url, options: .atomic) }
        catch { Self.info("Export selhal", "\(error.localizedDescription)") }
    }

    func toggleFavorite(_ id: UUID) {
        if let i = sessions.firstIndex(where: { $0.id == id }) { sessions[i].favorite.toggle() }
    }

    func isGroupCollapsed(_ g: String) -> Bool { settings.collapsedGroups.contains(g) }

    func toggleGroup(_ g: String) {
        if let i = settings.collapsedGroups.firstIndex(of: g) { settings.collapsedGroups.remove(at: i) }
        else { settings.collapsedGroups.append(g) }
    }

    func serialBaud(for port: SerialPort) -> Int { settings.serialBaud[port.path] ?? SerialConfig.defaultBaud }
    func setSerialBaud(_ baud: Int, for port: SerialPort) { settings.serialBaud[port.path] = baud }

    func chooseLogDirectory() {
        let panel = NSOpenPanel()
        panel.title = "Složka pro logy session"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = settings.logDirectoryURL
        guard panel.runModal() == .OK, let url = panel.url else { return }
        settings.logDirectory = (url.path as NSString).abbreviatingWithTildeInPath
    }

    private static func openJSON(title: String) -> URL? {
        let panel = NSOpenPanel()
        panel.title = title
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        return panel.runModal() == .OK ? panel.url : nil
    }

    static func info(_ title: String, _ text: String) {
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }

    private func load<T: Decodable>(_ name: String) -> T? {
        guard let data = readFile(name) else { return nil }
        if let v = try? JSONDecoder().decode(T.self, from: data) { return v }
        setAside(name, "Použije se výchozí nastavení.")
        return nil
    }

    // MARK: Ochrana dat – nečitelný soubor se nikdy nepřepíše

    /// Hlášky pro uživatele po spuštění.
    private var loadProblems: [String] = []
    /// Soubory, do kterých se nesmí zapisovat (původní nešel přečíst ani odložit stranou).
    private var writeBlocked = Set<String>()
    private var saveErrorShown = false

    /// Prvek pole, který se smí nepovést – jeden vadný záznam nesmí znamenat ztrátu celého seznamu.
    private struct Lossy<T: Decodable>: Decodable {
        let value: T?
        init(from decoder: Decoder) throws { value = try? T(from: decoder) }
    }

    /// nil = soubor neexistuje (první spuštění), nebo nejde číst (pak je zápis zablokovaný).
    private func readFile(_ name: String) -> Data? {
        let url = directory.appendingPathComponent(name)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do { return try Data(contentsOf: url) } catch {
            writeBlocked.insert(name)
            loadProblems.append("\(name): soubor nejde číst (\(error.localizedDescription)). Změny se do něj neuloží, dokud problém trvá.")
            return nil
        }
    }

    /// Kopie nečitelného souboru vedle originálu; když nejde vytvořit, zápis se zablokuje.
    private func setAside(_ name: String, _ what: String) {
        let df = DateFormatter(); df.locale = Locale(identifier: "en_US_POSIX"); df.dateFormat = "yyyyMMdd-HHmmss"
        let copy = (name as NSString).deletingPathExtension + ".poskozeny-" + df.string(from: Date()) + ".json"
        do {
            try FileManager.default.copyItem(at: directory.appendingPathComponent(name), to: directory.appendingPathComponent(copy))
            loadProblems.append("\(name): \(what)\nPůvodní soubor je uložený jako \(directory.appendingPathComponent(copy).path)")
        } catch {
            writeBlocked.insert(name)
            loadProblems.append("\(name): \(what)\nPůvodní soubor nešlo zkopírovat, proto se do něj nebude zapisovat (\(error.localizedDescription)).")
        }
    }

    private func decodeList<T: Decodable>(_ data: Data) -> (items: [T], bad: Int)? {
        guard let l = try? JSONDecoder().decode([Lossy<T>].self, from: data) else { return nil }
        let ok = l.compactMap(\.value)
        return (ok, l.count - ok.count)
    }

    /// Načte seznam po jednotlivých položkách. backups = denní zálohy (5 posledních) a obnova z nich.
    private func loadList<T: Decodable>(_ name: String, backups: Bool = false) -> [T] {
        guard let data = readFile(name) else { return [] }
        if let r: (items: [T], bad: Int) = decodeList(data) {
            if r.bad > 0 { setAside(name, "\(r.bad) záznamů nešlo přečíst a chybí v seznamu, ostatní (\(r.items.count)) jsou načtené.") }
            else if backups, !r.items.isEmpty { backup(name) }
            return r.items
        }
        if backups {
            for u in backupFiles(name).reversed() {
                if let d = try? Data(contentsOf: u), let r: (items: [T], bad: Int) = decodeList(d), !r.items.isEmpty {
                    setAside(name, "Soubor je poškozený. Obnoveno ze zálohy \(u.lastPathComponent) (\(r.items.count) záznamů).")
                    return r.items
                }
            }
        }
        setAside(name, "Soubor je poškozený, seznam je prázdný.")
        return []
    }

    private var backupDir: URL { directory.appendingPathComponent("zalohy", isDirectory: true) }

    /// Zálohy souboru od nejstarší: sessions-RRRRMMDD.json
    private func backupFiles(_ name: String) -> [URL] {
        let base = (name as NSString).deletingPathExtension + "-"
        let l = (try? FileManager.default.contentsOfDirectory(at: backupDir, includingPropertiesForKeys: nil)) ?? []
        return l.filter { $0.lastPathComponent.range(of: "^" + base + #"\d{8}\.json$"#, options: .regularExpression) != nil }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// Jednou denně při spuštění, jen z úplně čitelného souboru; ponechá se 5 posledních.
    private func backup(_ name: String) {
        let fm = FileManager.default
        try? fm.createDirectory(at: backupDir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let df = DateFormatter(); df.locale = Locale(identifier: "en_US_POSIX"); df.dateFormat = "yyyyMMdd"
        let to = backupDir.appendingPathComponent((name as NSString).deletingPathExtension + "-" + df.string(from: Date()) + ".json")
        guard !fm.fileExists(atPath: to.path) else { return }
        guard (try? fm.copyItem(at: directory.appendingPathComponent(name), to: to)) != nil else { return }
        try? fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: to.path)
        for u in backupFiles(name).dropLast(5) { try? fm.removeItem(at: u) }
    }

    private func save<T: Encodable>(_ value: T, to name: String) {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        let url = directory.appendingPathComponent(name)
        guard !writeBlocked.contains(name) else { return }
        do {
            try enc.encode(value).write(to: url, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)   // inventář serverů
        } catch {
            NSLog("SSHTool: \(name) nejde uložit: \(error)")
            guard !saveErrorShown else { return }                  // jednou za běh, ne při každé změně
            saveErrorShown = true
            let text = "\(name): \(error.localizedDescription)\n\nZměny platí jen do ukončení aplikace. Zkontroluj volné místo a práva složky \(directory.path)."
            DispatchQueue.main.async { AppStore.info("Změny nejdou uložit", text) }
        }
    }
}

/// Tolerantní dekódování – chybějící klíče dostanou výchozí hodnotu (import z jiných zdrojů).
extension SSHSession {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decode(String.self, forKey: .name)
        host = try c.decode(String.self, forKey: .host)
        port = try c.decodeIfPresent(Int.self, forKey: .port) ?? 22
        user = try c.decodeIfPresent(String.self, forKey: .user) ?? ""
        group = try c.decodeIfPresent(String.self, forKey: .group) ?? "Default"
        colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? "#8E8E93"
        auth = (try? c.decodeIfPresent(AuthMethod.self, forKey: .auth)) ?? .agent      // neznámá hodnota (novější verze) → agent
        identityFile = try c.decodeIfPresent(String.self, forKey: .identityFile) ?? ""
        jumpHost = try c.decodeIfPresent(String.self, forKey: .jumpHost) ?? ""
        extraArgs = try c.decodeIfPresent(String.self, forKey: .extraArgs) ?? ""
        forwards = try c.decodeIfPresent([PortForward].self, forKey: .forwards) ?? []
        legacyAlgorithms = try c.decodeIfPresent(Bool.self, forKey: .legacyAlgorithms) ?? false
        let x = try c.decodeIfPresent(String.self, forKey: .x11) ?? ""
        x11 = ["untrusted", "trusted"].contains(x) ? x : ""
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        hasStoredPassword = try c.decodeIfPresent(Bool.self, forKey: .hasStoredPassword) ?? false
        let ref = try c.decodeIfPresent(String.self, forKey: .passwordRef) ?? ""
        passwordRef = ExternalSecrets.kind(of: ref) != nil ? ref : ""
        // starší záznamy: položky Keychainu příznak nemají → false (odpovídá skutečnosti)
        requireUserAuth = try c.decodeIfPresent(Bool.self, forKey: .requireUserAuth) ?? false
        agentSocket = try c.decodeIfPresent(String.self, forKey: .agentSocket) ?? ""
        useKeychain = try c.decodeIfPresent(Bool.self, forKey: .useKeychain) ?? true
        favorite = try c.decodeIfPresent(Bool.self, forKey: .favorite) ?? false
        production = try c.decodeIfPresent(Bool.self, forKey: .production) ?? false
        environment = try c.decodeIfPresent(String.self, forKey: .environment) ?? (production ? "prod" : "")
        keepAlive = try c.decodeIfPresent(Int.self, forKey: .keepAlive) ?? 0
        connectTimeout = try c.decodeIfPresent(Int.self, forKey: .connectTimeout) ?? 0
        hostKeyPolicy = try c.decodeIfPresent(String.self, forKey: .hostKeyPolicy) ?? ""
        let pr = try c.decodeIfPresent(String.self, forKey: .proto) ?? "ssh"
        proto = ["rdp", "telnet", "ftp"].contains(pr) ? pr : "ssh"
        fileTransfer = (try c.decodeIfPresent(String.self, forKey: .fileTransfer)) == "scp" ? "scp" : ""
        let tls = try c.decodeIfPresent(String.self, forKey: .ftpTLS) ?? "explicit"
        ftpTLS = ["", "explicit", "implicit"].contains(tls) ? tls : "explicit"
        ftpInsecure = try c.decodeIfPresent(Bool.self, forKey: .ftpInsecure) ?? false
        rdpDomain = try c.decodeIfPresent(String.self, forKey: .rdpDomain) ?? ""
        rdpGateway = try c.decodeIfPresent(String.self, forKey: .rdpGateway) ?? ""
        rdpSize = try c.decodeIfPresent(String.self, forKey: .rdpSize) ?? "dynamic"
        rdpMultiMon = try c.decodeIfPresent(Bool.self, forKey: .rdpMultiMon) ?? false
        rdpClipboard = try c.decodeIfPresent(Bool.self, forKey: .rdpClipboard) ?? true
        rdpShareHome = try c.decodeIfPresent(Bool.self, forKey: .rdpShareHome) ?? false
        rdpFolders = try c.decodeIfPresent([String].self, forKey: .rdpFolders) ?? []
        rdpAskFolder = try c.decodeIfPresent(Bool.self, forKey: .rdpAskFolder) ?? false
        rdpMacKeys = try c.decodeIfPresent(Bool.self, forKey: .rdpMacKeys) ?? true
        rdpMonitor = try c.decodeIfPresent(String.self, forKey: .rdpMonitor) ?? ""
        rdpAutoMonitor = try c.decodeIfPresent(Bool.self, forKey: .rdpAutoMonitor) ?? true
        let sc = try c.decodeIfPresent(Int.self, forKey: .rdpScale) ?? 0
        rdpScale = (100...300).contains(sc) ? sc : 0
        rdpCertPolicy = (try c.decodeIfPresent(String.self, forKey: .rdpCertPolicy)) == "tofu" ? "tofu" : ""
        rdpExtraArgs = try c.decodeIfPresent(String.self, forKey: .rdpExtraArgs) ?? ""
        let sec = try c.decodeIfPresent(String.self, forKey: .rdpSecurity) ?? ""
        rdpSecurity = ["nla", "tls", "rdp"].contains(sec) ? sec : ""
        let bpp = try c.decodeIfPresent(Int.self, forKey: .rdpBpp) ?? 0
        rdpBpp = [32, 24, 16].contains(bpp) ? bpp : 0
        rdpGfx = try c.decodeIfPresent(Bool.self, forKey: .rdpGfx) ?? true
        rdpUDP = try c.decodeIfPresent(Bool.self, forKey: .rdpUDP) ?? true
        rdpAutoDetect = try c.decodeIfPresent(Bool.self, forKey: .rdpAutoDetect) ?? true
        rdpDebugLog = try c.decodeIfPresent(Bool.self, forKey: .rdpDebugLog) ?? false
    }
}

// MARK: - Web

/// Otevře webové rozhraní session v Safari (nová záložka); bez Safari ve výchozím prohlížeči.
@MainActor
enum WebOpener {
    static func open(_ session: SSHSession) {
        guard let url = session.webURL else { return }
        let cfg = NSWorkspace.OpenConfiguration()
        cfg.activates = true
        if let safari = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari") {
            NSWorkspace.shared.open([url], withApplicationAt: safari, configuration: cfg)
        } else {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - Barvy

struct RGBColor {
    let r, g, b: UInt8
    init?(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        r = UInt8(v >> 16 & 0xFF); g = UInt8(v >> 8 & 0xFF); b = UInt8(v & 0xFF)
    }

    /// Světlá barva → na ní tmavé písmo (vnímaný jas, ITU-R BT.601).
    var isLight: Bool { (0.299 * Double(r) + 0.587 * Double(g) + 0.114 * Double(b)) / 255 > 0.6 }
}

extension Color {
    init?(hex: String) {
        guard let c = RGBColor(hex: hex) else { return nil }
        self.init(red: Double(c.r) / 255, green: Double(c.g) / 255, blue: Double(c.b) / 255)
    }

    var hexString: String {
        let c = NSColor(self).usingColorSpace(.sRGB) ?? NSColor(srgbRed: 0.5, green: 0.5, blue: 0.5, alpha: 1)
        return String(format: "#%02X%02X%02X",
                      Int((c.redComponent * 255).rounded()),
                      Int((c.greenComponent * 255).rounded()),
                      Int((c.blueComponent * 255).rounded()))
    }
}

/// Smazaný server v koši.
struct TrashedSession: Codable, Identifiable, Hashable {
    var session: SSHSession
    var deletedAt: Date
    var id: UUID { session.id }
}
