import AppKit
import CoreImage

/// The QR payload stays on this device until someone scans or copies it.
enum PhoneLink {
    static func allowed(_ url: URL) -> Bool {
        guard url.user == nil, url.password == nil, url.host?.isEmpty == false,
              ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return false }
        let hidden = ["token", "signature", "session", "password", "secret", "auth", "api_key", "apikey"]
        let names = (parts.queryItems ?? []).map { $0.name.lowercased() }
        let fragment = (parts.fragment ?? "").lowercased()
        return !names.contains("code") && !hidden.contains { key in
            names.contains(where: { $0.contains(key) }) || fragment.contains(key + "=")
        }
    }

    static func supportsTime(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        if host == "youtu.be" { return url.path.count > 1 }
        return ["youtube.com", "www.youtube.com", "m.youtube.com"].contains(host)
            && url.path == "/watch" && URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.contains(where: { $0.name == "v" && $0.value?.isEmpty == false }) == true
    }

    static func timed(_ url: URL, seconds: Double) -> URL? {
        guard allowed(url), supportsTime(url), seconds.isFinite, (1...604800).contains(seconds),
              var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        var items = (parts.queryItems ?? []).filter { !["t", "start", "time_continue"].contains($0.name) }
        items.append(URLQueryItem(name: "t", value: "\(Int(seconds))s"))
        parts.queryItems = items
        if parts.fragment?.hasPrefix("t=") == true { parts.fragment = nil }
        return parts.url
    }

    static func qr(_ url: URL) -> CGImage? {
        guard allowed(url), url.absoluteString.utf8.count <= 1200,
              let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(Data(url.absoluteString.utf8), forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let code = filter.outputImage else { return nil }
        let rect = code.extent.insetBy(dx: -4, dy: -4)
        let padded = code.composited(over: CIImage(color: .white).cropped(to: rect))
        let scale = floor(960 / rect.width)
        let output = padded.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        return CIContext().createCGImage(output, from: output.extent)
    }
}

@MainActor
final class PhonePanel: NSObject {
    private let url: URL
    private let timed: URL?
    private let includeTime = NSButton(checkboxWithTitle: "Include current playback time", target: nil, action: nil)
    private let image = NSImageView()
    private let address = NSTextField(labelWithString: "")
    private var selected: URL { includeTime.state == .on ? timed ?? url : url }

    init(url: URL, seconds: Double?) {
        self.url = url
        timed = seconds.flatMap { PhoneLink.timed(url, seconds: $0) }
        super.init()
    }

    func show() {
        let alert = NSAlert()
        alert.messageText = "Send to Phone"
        alert.informativeText = "Scan with your phone’s camera to open this link. Anyone who sees the code can read the full address."
        let panel = NSView(frame: NSRect(x: 0, y: 0, width: 330, height: 320))
        image.frame = NSRect(x: 43, y: 73, width: 244, height: 244)
        image.imageScaling = .scaleProportionallyUpOrDown
        image.setAccessibilityLabel("QR code for " + (url.host ?? "page"))
        address.frame = NSRect(x: 2, y: 37, width: 326, height: 21)
        address.alignment = .center
        address.isSelectable = true
        address.lineBreakMode = .byTruncatingMiddle
        address.textColor = .secondaryLabelColor
        includeTime.frame = NSRect(x: 46, y: 5, width: 266, height: 24)
        includeTime.target = self
        includeTime.action = #selector(render)
        includeTime.isHidden = timed == nil
        includeTime.state = timed == nil ? .off : .on
        for item in [image, address, includeTime] as [NSView] { panel.addSubview(item) }
        alert.accessoryView = panel
        alert.addButton(withTitle: "Done")
        alert.addButton(withTitle: "Copy Link")
        render()
        if alert.runModal() == .alertSecondButtonReturn {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(selected.absoluteString, forType: .string)
        }
    }

    @objc private func render() {
        address.stringValue = selected.absoluteString
        address.toolTip = selected.absoluteString
        if let cg = PhoneLink.qr(selected) {
            image.image = NSImage(cgImage: cg, size: NSSize(width: 244, height: 244))
        } else {
            image.image = nil
            address.stringValue = "Link too long for QR. Use Copy Link."
        }
    }
}

@MainActor
final class SnoozePicker: NSObject {
    private let picker = NSDatePicker()
    private let menu = NSPopUpButton(frame: .zero, pullsDown: false)
    private let presets = SnoozedTab.presets(now: Date())

    func choose(_ title: String, current: Date? = nil) -> Date? {
        let alert = NSAlert()
        alert.messageText = current == nil ? "Snooze Tab" : "Change Wake Time"
        alert.informativeText = current == nil
            ? "“\(String(title.prefix(70)))” will return in this Space. Only the address or search is saved. Finish any unsaved edits first."
            : "Choose when to bring “\(String(title.prefix(70)))” back to this Space."
        alert.addButton(withTitle: current == nil ? "Snooze" : "Save")
        alert.addButton(withTitle: "Cancel")
        let panel = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 84))
        menu.addItems(withTitles: presets.map(\.0) + ["Custom date and time"])
        menu.frame = NSRect(x: 0, y: 49, width: 320, height: 28)
        menu.target = self
        menu.action = #selector(changed)
        menu.setAccessibilityLabel("When to restore tab")
        picker.datePickerStyle = .textFieldAndStepper
        picker.datePickerElements = [.yearMonthDay, .hourMinute]
        picker.dateValue = current ?? presets[0].1
        picker.minDate = Date()
        picker.frame = NSRect(x: 4, y: 5, width: 312, height: 30)
        picker.setAccessibilityLabel("Wake date and time")
        if current != nil { menu.selectItem(at: presets.count) }
        changed()
        panel.addSubview(menu)
        panel.addSubview(picker)
        alert.accessoryView = panel
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        return picker.dateValue
    }

    @objc private func changed() {
        let index = menu.indexOfSelectedItem
        picker.isEnabled = index == presets.count
        if presets.indices.contains(index) { picker.dateValue = presets[index].1 }
    }
}
