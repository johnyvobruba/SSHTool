import AppKit

/// Rozpoznání známých chyb RDP z logu FreeRDP → srozumitelné okno s vysvětlením a nabídnutou opravou
/// (doplnit doménu, ověřit a přijmout nový certifikát…). Neznámé chyby dál ukazuje obecné okno s výpisem.
struct RDPDiagnosis {
    enum Kind {
        case logonFailure(suggestedDomain: String?)      // špatné jméno / heslo / chybí doména
        case accountLocked, accountDisabled, accountExpired
        case passwordExpired, passwordMustChange
        case accountRestriction, logonTypeNotGranted, insufficientPrivileges
        case certChanged                                 // certifikát serveru se od minula změnil (připojení odmítnuto)
        case dnsNotFound, unreachable
        case licensing
        case nlaRequired, tlsNotAllowed
    }
    let kind: Kind
    /// Certifikát se změnil (lze kombinovat s jinou chybou, např. přihlášením).
    let certChanged: Bool
    let fingerprint: String?
    let certCN: String?

    // MARK: Rozpoznání

    private static func first(_ log: String, _ pattern: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern),
              let m = re.firstMatch(in: log, range: NSRange(log.startIndex..., in: log)), m.numberOfRanges > 1,
              let r = Range(m.range(at: 1), in: log) else { return nil }
        return String(log[r]).trimmingCharacters(in: .whitespaces)
    }

    /// Doména z názvu v certifikátu (vINFRA02.pennycz.local → pennycz.local); nil pro IP nebo krátké jméno.
    static func domain(fromCN cn: String?) -> String? {
        guard let cn, cn.range(of: #"^[0-9.]+$"#, options: .regularExpression) == nil,
              let dot = cn.firstIndex(of: ".") else { return nil }
        let d = String(cn[cn.index(after: dot)...])
        return d.contains(".") || d.count >= 2 ? d : nil
    }

    static func diagnose(_ log: String, session s: SSHSession) -> RDPDiagnosis? {
        let changed = log.contains("REMOTE HOST IDENTIFICATION HAS CHANGED") || log.contains("Host key verification failed")
        let fp = first(log, #"fingerprint for the host key sent by the remote host is ([0-9a-fA-F:]+)"#)
        let cn = first(log, #"\]: CN = ([^\s/,]+)"#) ?? first(log, #"Common Name \(CN\):\s*\n?.*?\]:\s*([A-Za-z0-9._-]+)"#)
        func make(_ k: Kind) -> RDPDiagnosis { RDPDiagnosis(kind: k, certChanged: changed, fingerprint: fp, certCN: cn) }

        let has = { (m: String) in log.contains(m) }
        if has("ACCOUNT_LOCKED_OUT") { return make(.accountLocked) }
        if has("ACCOUNT_DISABLED") { return make(.accountDisabled) }
        if has("ACCOUNT_EXPIRED") { return make(.accountExpired) }
        if has("PASSWORD_MUST_CHANGE") { return make(.passwordMustChange) }
        if has("PASSWORD_EXPIRED") || has("PASSWORD_CERTAINLY_EXPIRED") { return make(.passwordExpired) }
        if has("ACCOUNT_RESTRICTION") { return make(.accountRestriction) }
        if has("LOGON_TYPE_NOT_GRANTED") { return make(.logonTypeNotGranted) }
        if has("INSUFFICIENT_PRIVILEGES") { return make(.insufficientPrivileges) }
        if has("LOGON_FAILURE") || has("WRONG_PASSWORD") || has("AUTHENTICATION_FAILED") {
            let user = s.user
            let noDomain = s.rdpDomain.trimmingCharacters(in: .whitespaces).isEmpty && !user.contains("\\") && !user.contains("@")
            return make(.logonFailure(suggestedDomain: noDomain && !changed ? domain(fromCN: cn) : nil))      // změněnému certifikátu nevěřit
        }
        // certifikát odmítnut a dál se nepokračovalo (nedošlo na NLA / přihlášení)
        if changed && !has("nla_recv") && !has("CONNECTION_STATE_NLA") { return make(.certChanged) }
        if has("DNS_NAME_NOT_FOUND") || has("getaddrinfo") { return make(.dnsNotFound) }
        if has("HYBRID_REQUIRED_BY_SERVER") { return make(.nlaRequired) }
        if has("SSL_NOT_ALLOWED_BY_SERVER") { return make(.tlsNotAllowed) }
        if has("ERRINFO_LICENSE") || has("LICENSE_NO_LICENSE") { return make(.licensing) }
        if has("ERRCONNECT_CONNECT_FAILED") || has("Connection refused") || has("Operation timed out")
            || has("No route to host") || has("connect failed") { return make(.unreachable) }
        return nil
    }

    // MARK: Texty

    var title: String {
        switch kind {
        case .logonFailure(let d): return d != nil ? "Přihlášení odmítnuto – chybí doména?" : "Přihlášení odmítnuto"
        case .accountLocked: return "Účet je zamčený"
        case .accountDisabled: return "Účet je zakázaný"
        case .accountExpired: return "Platnost účtu vypršela"
        case .passwordExpired: return "Heslo vypršelo"
        case .passwordMustChange: return "Heslo je potřeba změnit"
        case .accountRestriction: return "Přihlášení účtu je omezené"
        case .logonTypeNotGranted: return "Účet nemá právo na vzdálenou plochu"
        case .insufficientPrivileges: return "Nedostatečná oprávnění na serveru"
        case .certChanged: return "Certifikát serveru se změnil"
        case .dnsNotFound: return "Název serveru nejde najít"
        case .unreachable: return "Server není dostupný"
        case .licensing: return "Problém s licencí vzdálené plochy"
        case .nlaRequired: return "Server vyžaduje NLA"
        case .tlsNotAllowed: return "Server nepovoluje TLS"
        }
    }

    func text(for s: SSHSession, includeCert: Bool = true) -> String {
        var t: String
        switch kind {
        case .logonFailure(let d):
            if let d {
                t = "Windows odmítlo uživatele „\(s.user)“ bez domény. Server patří do domény „\(d)“ (podle certifikátu), " +
                    "takže se nejspíš ověřoval neexistující místní účet.\n\nDoplň doménu – tlačítkem níže, nebo v úpravě serveru (RDP → Doména)."
            } else {
                t = "Windows odmítlo jméno nebo heslo (ověření NLA). Zkontroluj:\n• uživatelské jméno a doménu (DOMÉNA\\jméno nebo jméno@doména)\n" +
                    "• uložené heslo (mohlo se mezitím změnit)\n• rozložení klávesnice / Caps Lock při psaní hesla"
            }
        case .accountLocked: t = "Po několika špatných pokusech doména účet zamkla. Odemkne ho správce (nebo se odemkne sám po nastavené době). Do té doby další pokusy nezkoušej."
        case .accountDisabled: t = "Správce účet zakázal. Obrať se na správce domény."
        case .accountExpired: t = "Účtu vypršela platnost. Prodloužit ji může správce domény."
        case .passwordExpired: t = "Heslu vypršela platnost. Změň ho (např. na jiném počítači v doméně nebo přes webový portál) a ulož nové heslo do serveru."
        case .passwordMustChange: t = "Účet má nastaveno „změnit heslo při příštím přihlášení“. Přes RDP s NLA to nejde dokončit – změň heslo jinde (jiný počítač v doméně, webový portál) nebo požádej správce."
        case .accountRestriction: t = "Účet se smí přihlásit jen v určitou dobu, na určitých počítačích, nebo má prázdné heslo. Obrať se na správce."
        case .logonTypeNotGranted: t = "Účet není ve skupině „Remote Desktop Users“ (nebo ho blokuje zásada „Deny log on through Remote Desktop Services“). Přidat ho musí správce serveru."
        case .insufficientPrivileges: t = "Server odmítl relaci kvůli oprávněním (účet nemá právo na vzdálenou plochu)."
        case .certChanged: t = "Server poslal jiný certifikát, než při minulém připojení. Obvykle jde o obnovení certifikátu (Windows ho mění zhruba jednou ročně, i po přeinstalaci), ale může jít i o útok typu man-in-the-middle.\n\nPřed přijetím ověř otisk se správcem serveru."
        case .dnsNotFound: t = "Název „\(s.host)“ nejde přeložit na adresu. Zkontroluj název, připojení k VPN a DNS – nebo použij IP adresu."
        case .unreachable: t = "Na \(s.host):\(s.port) se nepodařilo spojit. Zkontroluj VPN, firewall a zda je na serveru zapnutá vzdálená plocha (port \(s.port))."
        case .licensing: t = "Server vzdálené plochy (RDS) nemá dostupnou licenci nebo licenční server. Řeší správce serveru."
        case .nlaRequired: t = "Server vyžaduje ověření NLA, ale v nastavení serveru je zvolené jiné zabezpečení. V úpravě serveru nastav Zabezpečení na Automaticky nebo NLA."
        case .tlsNotAllowed: t = "Server nepovoluje TLS bez NLA. V úpravě serveru nastav Zabezpečení na Automaticky nebo NLA."
        }
        guard includeCert else { return t }
        var onlyCert = false
        if case .certChanged = kind { onlyCert = true }
        if certChanged && !onlyCert {
            t += "\n\nPozor: certifikát serveru se od minula změnil – ověř jeho otisk se správcem."
        }
        if let fp = fingerprint, certChanged {
            t += "\n\nOtisk nového certifikátu (SHA-256):\n\(fp)" + (certCN.map { "\nVystaven pro: \($0)" } ?? "")
        }
        return t
    }

    /// Uložený (přijatý) certifikát serveru u FreeRDP: ~/.config/freerdp/server/<host>_<port>.pem.
    /// Cesta se skládá z nastavení serveru – NE z logu (ten obsahuje i data od serveru, např. název v certifikátu).
    static func pinnedCertURL(for s: SSHSession) -> URL? {
        let host = s.host.trimmingCharacters(in: .whitespaces)     // FreeRDP použije název tak, jak je v /v:
        guard !host.isEmpty, host.range(of: #"^[A-Za-z0-9._-]+$"#, options: .regularExpression) != nil,
              !host.hasPrefix("."), !host.contains(".."), (1...65535).contains(s.port) else { return nil }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config/freerdp/server", isDirectory: true)
            .appendingPathComponent("\(host)_\(s.port).pem")
    }

    /// PowerShell pro správce: SHA-256 otisk RDP certifikátu na serveru (k porovnání).
    static let verifyCommand = """
    $c = (Get-ChildItem 'Cert:\\LocalMachine\\Remote Desktop')[0]; ([Security.Cryptography.SHA256]::Create().ComputeHash($c.RawData) | ForEach-Object { $_.ToString('x2') }) -join ':'
    """
}

extension RDPDiagnosis {
    var icon: String {
        switch kind {
        case .logonFailure: return "person.crop.circle.badge.xmark"
        case .accountLocked, .accountDisabled, .accountExpired: return "lock.circle.fill"
        case .passwordExpired, .passwordMustChange: return "key.fill"
        case .accountRestriction, .logonTypeNotGranted, .insufficientPrivileges: return "hand.raised.fill"
        case .certChanged: return "lock.trianglebadge.exclamationmark"
        case .dnsNotFound, .unreachable: return "network.slash"
        case .licensing: return "doc.text.magnifyingglass"
        case .nlaRequired, .tlsNotAllowed: return "shield.lefthalf.filled"
        }
    }
    var tone: ThemedDialog.Tone {
        switch kind {
        case .certChanged: return .security
        case .accountLocked, .accountDisabled, .accountExpired, .logonTypeNotGranted, .insufficientPrivileges,
             .accountRestriction, .dnsNotFound, .unreachable: return .error
        default: return .warning
        }
    }
    /// Bezpečnostní poznámka do okna (certifikát se změnil a zároveň jiná chyba).
    var certNote: String? {
        if case .certChanged = kind { return nil }
        return certChanged ? "Certifikát serveru se od minula změnil. Než se znovu přihlásíš, ověř jeho otisk se správcem serveru – mohlo by jít o útok typu man-in-the-middle." : nil
    }
    /// Technický detail: otisk certifikátu.
    var certDetails: String? {
        guard certChanged, let fp = fingerprint else { return nil }
        return "Otisk certifikátu (SHA-256):\n\(fp)" + (certCN.map { "\nVystaven pro: \($0)" } ?? "")
    }
}

extension RDPLauncher {
    /// Okno se srozumitelnou chybou a nabídnutou opravou. Vrací false, když chybu nezná (→ obecné okno).
    func showDiagnosis(_ log: String, session s: SSHSession) -> Bool {
        guard let d = RDPDiagnosis.diagnose(log, session: s) else { return false }

        enum Action { case none, fixDomain(String), acceptCert, copyVerify, showLog }
        var buttons: [ThemedDialogButton] = []
        var actions: [Action] = []
        if case .logonFailure(let dom?) = d.kind {
            buttons.append(ThemedDialogButton(title: "Doplnit doménu „\(dom)“ a připojit", role: .primary)); actions.append(.fixDomain(dom))
        }
        if case .certChanged = d.kind {
            buttons.append(ThemedDialogButton(title: "Ověřeno – přijmout nový certifikát", role: .danger)); actions.append(.acceptCert)
        }
        buttons.append(ThemedDialogButton(title: "Zavřít", role: .cancel)); actions.append(.none)
        if d.certChanged { buttons.append(ThemedDialogButton(title: "Kopírovat příkaz k ověření")); actions.append(.copyVerify) }
        buttons.append(ThemedDialogButton(title: "Zobrazit log")); actions.append(.showLog)

        let r = ThemedDialog.run(title: "RDP „\(s.name)“: \(d.title)", message: d.text(for: s, includeCert: false),
                                 icon: d.icon, tone: d.tone, note: d.certNote, details: d.certDetails, buttons: buttons)
        guard actions.indices.contains(r) else { return true }
        switch actions[r] {
        case .none: break
        case .showLog: NSWorkspace.shared.open(FreeRDP.logURL(for: s))
        case .copyVerify:
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(RDPDiagnosis.verifyCommand, forType: .string)
            ThemedDialog.run(title: "Příkaz zkopírován",
                             message: "Správce ho spustí v PowerShellu na serveru (jako správce). Výsledek musí odpovídat otisku níže.",
                             icon: "doc.on.clipboard.fill", tone: .info, details: d.fingerprint,
                             buttons: [ThemedDialogButton(title: "OK", role: .primary)])
        case .fixDomain(let dom):
            var n = s
            n.rdpDomain = dom
            if let st = AppStore.shared, let i = st.sessions.firstIndex(where: { $0.id == s.id }) { st.sessions[i].rdpDomain = dom }
            launch(n)
        case .acceptCert:
            // druhé potvrzení – přijetí změněného certifikátu je bezpečnostní rozhodnutí
            let c = ThemedDialog.run(title: "Opravdu přijmout nový certifikát?",
                                     message: "Pokračuj jen tehdy, když správce potvrdil, že otisk certifikátu na serveru je stejný jako níže.",
                                     icon: "lock.trianglebadge.exclamationmark", tone: .security, details: d.fingerprint,
                                     buttons: [ThemedDialogButton(title: "Zrušit", role: .cancel),
                                               ThemedDialogButton(title: "Přijmout a připojit", role: .danger)])
            guard c == 1 else { return true }
            // uložený starý certifikát právě tohoto serveru → při připojení FreeRDP nabídne nový k potvrzení
            guard let u = RDPDiagnosis.pinnedCertURL(for: s) else {
                ThemedDialog.run(title: "Uložený certifikát nejde automaticky odebrat",
                                 message: "Pro adresu „\(s.host)“ nejde bezpečně určit soubor v ~/.config/freerdp/server/. Odeber ho ručně (název obsahuje adresu a port serveru) a připoj se znovu.",
                                 icon: "exclamationmark.triangle.fill", tone: .warning,
                                 buttons: [ThemedDialogButton(title: "OK", role: .primary)])
                return true
            }
            if FileManager.default.fileExists(atPath: u.path) { try? FileManager.default.removeItem(at: u) }
            launch(s)
        }
        return true
    }
}
