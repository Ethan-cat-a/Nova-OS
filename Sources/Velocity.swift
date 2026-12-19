import AppKit
import WebKit

@MainActor
final class VelocityStack: NSStackView {
    override var isFlipped: Bool { true }
}

enum Velocity {
    static let sleepKey = "Vaeltrio.sleepIdleTabs"
    static let preloadKey = "Vaeltrio.preloadOnHover"
    static let themeKey = "Vaeltrio.adaptiveAccent"
    static let layoutKey = "Vaeltrio.tabLayout"
    static let minutesKey = "Vaeltrio.idleMinutes"
    static let durations = [5, 10, 20, 30, 60]
    static var idleMinutes: Int {
        let value = UserDefaults.standard.integer(forKey: minutesKey)
        return durations.contains(value) ? value : 20
    }
    static var idleTime: TimeInterval { TimeInterval(idleMinutes * 60) }

    // Use an isolated world so a site cannot accidentally overwrite the flag.
    static let editTracker = WKUserScript(source: """
        for (const name of ['input','change','beforeinput','submit']) {
            addEventListener(name, () => { globalThis.vaeltrioEdited = true }, true);
        }
        """, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .defaultClient)

    static let safeToSleep = """
        !globalThis.vaeltrioEdited && !document.designMode.match(/on/i)
        && !document.querySelector('iframe,frame,textarea,[contenteditable],input[type=password],video,audio')
        && !Array.from(document.querySelectorAll('input')).some(e => e.value !== e.defaultValue || e.checked !== e.defaultChecked)
        """

    static func memory() -> String {
        var info = mach_task_basic_info()
        var size = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<integer_t>.size)
        let count = Int(size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: count) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &size)
            }
        }
        guard result == KERN_SUCCESS else { return "Unavailable" }
        return ByteCountFormatter.string(fromByteCount: Int64(info.resident_size), countStyle: .memory)
    }
}

@MainActor
final class VelocityPanel: NSObject, NSPopoverDelegate {
    private let popover = NSPopover()
    private var timer: Timer?
    private let stats = NSTextField(labelWithString: "")
    private let memory = NSTextField(labelWithString: "")
    private var metrics: (() -> (Int, Int, Int))?
    private var action: ((String) -> Void)?

    func show(anchor: NSView, metrics: @escaping () -> (Int, Int, Int), action: @escaping (String) -> Void) {
        if popover.isShown { popover.close(); return }
        self.metrics = metrics
        self.action = action
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        let title = NSTextField(labelWithString: "Performance")
        title.font = .systemFont(ofSize: 19, weight: .bold)
        stack.addArrangedSubview(title)
        stats.font = .monospacedDigitSystemFont(ofSize: 13, weight: .semibold)
        stats.textColor = .systemIndigo
        stack.addArrangedSubview(stats)
        stack.addArrangedSubview(memory)
        let hint = NSTextField(labelWithString: "Main process only. WebKit pages run separately.")
        hint.font = .systemFont(ofSize: 11)
        hint.textColor = .secondaryLabelColor
        stack.addArrangedSubview(hint)
        for (name, key) in [("Automatically sleep idle tabs", Velocity.sleepKey),
                            ("Load restored sites on hover", Velocity.preloadKey),
                            ("Use the current website’s accent", Velocity.themeKey)] {
            let button = NSButton(checkboxWithTitle: name, target: self, action: #selector(toggle(_:)))
            button.identifier = NSUserInterfaceItemIdentifier(key)
            button.state = UserDefaults.standard.bool(forKey: key) ? .on : .off
            stack.addArrangedSubview(button)
        }
        let duration = NSPopUpButton(frame: .zero, pullsDown: false)
        for minutes in Velocity.durations {
            duration.addItem(withTitle: "After \(minutes) minutes")
            duration.lastItem?.tag = minutes
        }
        duration.selectItem(withTag: Velocity.idleMinutes)
        duration.target = self
        duration.action = #selector(changeDuration(_:))
        duration.setAccessibilityLabel("Idle time before sleeping tabs")
        stack.insertArrangedSubview(duration, at: 5)
        let note = NSTextField(wrappingLabelWithString: "Hovering for half a second requests the saved page. Pin tabs to keep them awake. Sleeping pages may reload when reopened.")
        note.widthAnchor.constraint(equalToConstant: 310).isActive = true
        note.font = .systemFont(ofSize: 12)
        note.textColor = .secondaryLabelColor
        stack.addArrangedSubview(note)
        let sleep = NSButton(title: "Sleep eligible background tabs", target: self, action: #selector(sleepNow))
        stack.addArrangedSubview(sleep)
        let controller = NSViewController()
        controller.view = stack
        controller.preferredContentSize = NSSize(width: 360, height: stack.fittingSize.height)
        popover.contentViewController = controller
        popover.delegate = self
        popover.behavior = .transient
        refresh()
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
        timer = Timer.scheduledTimer(timeInterval: 2, target: self, selector: #selector(refresh), userInfo: nil, repeats: true)
    }

    @objc private func refresh() {
        guard let (awake, asleep, waiting) = metrics?() else { return }
        stats.stringValue = "\(awake) loaded   ·   \(asleep) sleeping   ·   \(waiting) waiting"
        memory.stringValue = "Browser memory    " + Velocity.memory()
    }

    @objc private func changeDuration(_ sender: NSPopUpButton) {
        UserDefaults.standard.set(sender.selectedTag(), forKey: Velocity.minutesKey)
    }

    @objc private func toggle(_ sender: NSButton) {
        guard let key = sender.identifier?.rawValue else { return }
        UserDefaults.standard.set(sender.state == .on, forKey: key)
        action?(key)
    }
    @objc private func sleepNow() { action?("sleepNow") }
    func popoverDidClose(_ notification: Notification) {
        timer?.invalidate()
        timer = nil
        metrics = nil
        action = nil
        popover.contentViewController = nil
    }
}
