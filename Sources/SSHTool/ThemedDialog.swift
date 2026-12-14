import SwiftUI
import AppKit

/// Tlačítko dialogu v designu aplikace.
struct ThemedDialogButton {
    enum Role { case primary, normal, cancel, danger }
    let title: String
    var role: Role = .normal
}

/// Modální okno chyby / upozornění v barvách profilu (místo šedého systémového NSAlert):
/// barevná dlaždice s ikonou, nadpis, vysvětlení, volitelně bezpečnostní upozornění a technický detail.
@MainActor
enum ThemedDialog {
    enum Tone {
        case info, warning, error, security
        var color: SwiftUI.Color {
            switch self {
            case .info: return UI.accent
            case .warning: return UI.connecting
            case .error, .security: return UI.error
            }
        }
    }

    /// Vrací index stisknutého tlačítka; -1 = okno zavřeno křížkem.
    @discardableResult
    static func run(title: String, message: String, icon: String, tone: Tone,
                    note: String? = nil, details: String? = nil, buttons: [ThemedDialogButton]) -> Int {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 500, height: 220),
                         styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        w.titlebarAppearsTransparent = true
        w.titleVisibility = .hidden
        w.isMovableByWindowBackground = true
        w.isReleasedWhenClosed = false
        w.level = .modalPanel
        w.appearance = NSAppearance(named: ThemeStore.ui.isDark ? .darkAqua : .aqua)
        let view = ThemedDialogView(title: title, message: message, icon: icon, tone: tone, note: note, details: details,
                                    buttons: buttons) { i in NSApp.stopModal(withCode: NSApplication.ModalResponse(rawValue: 1000 + i)) }
        let host = NSHostingView(rootView: view)
        w.contentView = host
        w.setContentSize(host.fittingSize)
        w.center()
        let obs = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: w, queue: .main) { _ in
            MainActor.assumeIsolated { NSApp.stopModal(withCode: .cancel) }
        }
        NSApp.activate(ignoringOtherApps: true)
        let r = NSApp.runModal(for: w)
        NotificationCenter.default.removeObserver(obs)
        w.orderOut(nil)
        let i = r.rawValue - 1000
        return buttons.indices.contains(i) ? i : -1
    }
}

private struct ThemedDialogView: View {
    let title: String
    let message: String
    let icon: String
    let tone: ThemedDialog.Tone
    let note: String?
    let details: String?
    let buttons: [ThemedDialogButton]
    let onButton: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [tone.color, tone.color.opacity(0.72)], startPoint: .top, endPoint: .bottom))
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [SwiftUI.Color.white.opacity(Brand.vivid ? 0.28 : 0.1), .clear], startPoint: .top, endPoint: .center))
                        .padding(1)
                    Image(systemName: icon).font(.system(size: 21, weight: .semibold)).foregroundStyle(SwiftUI.Color.white)
                }
                .frame(width: 46, height: 46)
                .shadow(color: tone.color.opacity(Brand.vivid ? 0.45 : 0.2), radius: 8, y: 2)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(UI.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(message).font(.system(size: 12.5)).foregroundStyle(UI.textSecondary)
                        .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                }
                Spacer(minLength: 0)
            }
            if let note {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.shield.fill").foregroundStyle(UI.error)
                    Text(note).font(.system(size: 12)).foregroundStyle(UI.text).fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(UI.error.opacity(0.12)))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(UI.error.opacity(0.35), lineWidth: 1))
            }
            if let details, !details.isEmpty {
                Text(details).font(.system(size: 11, design: .monospaced)).foregroundStyle(UI.text)
                    .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(UI.card))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(UI.border, lineWidth: 1))
            }
            HStack(spacing: 8) {
                // nejdřív vedlejší akce, vpravo zavření a hlavní akce (jako v macOS)
                ForEach(buttons.indices.filter { buttons[$0].role == .normal }, id: \.self) { i in button(i) }
                Spacer(minLength: 12)
                ForEach(buttons.indices.filter { buttons[$0].role == .cancel }, id: \.self) { i in button(i) }
                ForEach(buttons.indices.filter { buttons[$0].role == .danger || buttons[$0].role == .primary }, id: \.self) { i in button(i) }
            }
        }
        .padding(.horizontal, 22).padding(.top, 30).padding(.bottom, 18)
        .frame(width: 500)
        .background(Modern.windowGradient)
    }

    @ViewBuilder private func button(_ i: Int) -> some View {
        let b = buttons[i]
        let kind: SKButton.Kind = b.role == .primary ? .primary : b.role == .danger ? .danger : .normal
        let base = Button(b.title) { onButton(i) }.buttonStyle(SKButton(kind: kind))
        switch b.role {
        case .primary: base.keyboardShortcut(.defaultAction)
        case .cancel: base.keyboardShortcut(.cancelAction)
        default: base
        }
    }
}
