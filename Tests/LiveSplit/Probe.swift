import AppKit
import WebKit

// swiftc Sources/LiveSplit.swift Tests/LiveSplit/Probe.swift -o /tmp/test-split && /tmp/test-split
@main
struct SplitProbe {
    @MainActor static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let host = NSView(frame: NSRect(x: 0, y: 0, width: 1000, height: 600))
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        let split = LiveSplit()
        let left = (UUID(), WKWebView(frame: host.bounds))
        let right = (UUID(), WKWebView(frame: host.bounds))
        for (id, page) in [left, right] {
            page.loadHTMLString("<input>", baseURL: nil)
            for _ in 0..<200 {
                try await Task.sleep(nanoseconds: 50_000_000)
                if !page.isLoading { break }
            }
            precondition(!page.isLoading)
            _ = try await page.evaluateJavaScript("document.querySelector('input').value = '\(id)'")
        }
        for _ in 0..<5 {
            split.show(in: host, left: left, right: right) { _ in }
            host.layoutSubtreeIfNeeded()
            precondition(split.other(left.0) == right.0 && split.other(right.0) == left.0)
            precondition(left.1.bounds.width > 450 && right.1.bounds.width > 450)
            let divider = host.subviews.first as! NSSplitView
            divider.setPosition(320, ofDividerAt: 0)
            try await Task.sleep(nanoseconds: 100_000_000)
            host.layoutSubtreeIfNeeded()
            precondition(left.1.bounds.width < 330 && right.1.bounds.width > 600)
            split.highlight(right.0)
            let layout = split.layout!
            precondition(layout.left == left.0 && layout.right == right.0 && abs(layout.fraction - 0.32) < 0.01)
            split.close()
            split.show(in: host, left: left, right: right, fraction: layout.fraction) { _ in }
            try await Task.sleep(nanoseconds: 50_000_000)
            host.layoutSubtreeIfNeeded()
            precondition(abs(split.layout!.fraction - layout.fraction) < 0.01)
            split.close()
            precondition(!split.isOpen && host.subviews.isEmpty)
            for (id, page) in [left, right] {
                precondition(page.superview == nil)
                let value = try await page.evaluateJavaScript("document.querySelector('input').value")
                precondition(value as? String == id.uuidString)
            }
        }
        print("PASS: two pages, resize, five split cycles, independent form state")
    }
}
