import AppKit
import LocalAuthentication
import UniformTypeIdentifiers
import WebKit

@MainActor
final class EssentialsUI {
    private var busy = false
    private var generation = UUID()
    func invalidatePage() { generation = UUID() }

    private func perform(_ work: @escaping () async throws -> Void) {
        guard !busy else { NSSound.beep(); return }
        busy = true
        Task {
            defer { busy = false }
            do { try await work() }
            catch let error as LAError where [.userCancel, .systemCancel, .appCancel].contains(error.code) { return }
            catch is LoginVault.Failure { message("Keychain unavailable", "Check login Keychain access and try again. macOS may ask for access again after an update.") }
            catch is LAError { message("Unlock failed", "Use Touch ID or your Mac password and try again.") }
            catch BrowserImport.Failure.tooLarge { message("File too large", "Choose an export up to 8 MB.") }
            catch { message("Couldn’t complete this action", "Check the file format or reload the sign-in page and try again.") }
        }
    }

    @discardableResult
    private func message(_ title: String, _ detail: String, action: String? = nil, view: NSView? = nil) -> Bool {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.accessoryView = view
        if let action {
            alert.addButton(withTitle: action)
            alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
        }
        return alert.runModal() == .alertFirstButtonReturn
    }

    private func file(passwords: Bool) -> URL? {
        let panel = NSOpenPanel()
        panel.title = passwords ? "Choose an exported password CSV" : "Choose exported bookmarks"
        panel.message = passwords ? "Choose a UTF-8 CSV from Safari, Chrome or 1Password. The file contains plaintext passwords. Remove it after importing." : "Choose a Safari or Chrome HTML export. Folders will be flattened."
        panel.allowedContentTypes = passwords ? [.commaSeparatedText] : [.html]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        return panel.runModal() == .OK ? panel.url : nil
    }

    func importBookmarks(existing: Set<String>, save: @escaping ([(String,String)]) -> Int) {
        perform { [self] in
            guard let url = file(passwords:false) else { return }
            let batch = try await Task.detached {
                try BrowserImport.bookmarks(BrowserImport.read(url),existing:existing)
            }.value
            let summary = "\(batch.entries.count) new bookmarks. \(batch.skipped) duplicates or unsupported links skipped."
            guard !batch.entries.isEmpty else { message("No new bookmarks", summary); return }
            guard message("Import bookmarks?", summary, action:"Import") else { return }
            message("Bookmarks imported", "Added \(save(batch.entries)) to the Bookmarks menu.")
        }
    }

    func importPasswords() {
        perform { [self] in
            guard let url = file(passwords:true) else { return }
            try await LoginVault.authenticate("Import passwords into Vaeltrio on this Mac")
            let batch = try await Task.detached { try BrowserImport.logins(BrowserImport.read(url)) }.value
            let summary = "\(batch.entries.count) HTTPS logins. \(batch.skipped) duplicate, incomplete or unsupported rows skipped."
            guard !batch.entries.isEmpty else { message("No new logins",summary); return }
            let preview = Set(batch.entries.map(\.origin)).sorted().prefix(4).joined(separator:"\n")
            guard message("Save to the login Keychain?", summary + "\n\n" + preview + "\n\nExisting passwords stay unchanged. Only import files you trust. macOS may request Keychain access again after updates.", action:"Save Logins") else { return }
            let (saved,duplicates) = await Task.detached {
                var saved = 0, duplicates = 0
                let vault = LoginVault()
                for login in batch.entries {
                    do { if try vault.insert(login) { saved += 1 } else { duplicates += 1 } }
                    catch { break }
                }
                return (saved,duplicates)
            }.value
            let remaining = batch.entries.count - saved - duplicates
            let detail = remaining == 0 ? "Remove the plaintext CSV when you’re done." : "Keychain stopped the import. \(remaining) logins remain. You can retry safely."
            message("Saved \(saved) logins", "\(duplicates) already in Keychain. \(detail)")
        }
    }

    enum Action { case add, fill, remove }
    func manage(_ action: Action, page: @escaping () -> WKWebView?) {
        perform { [self] in
            guard let web = page(), let url = web.url, !web.isLoading, web.hasOnlySecureContent,
                  let origin = SiteLogin.origin(url) else {
                message("Open a secure page", "Wait for an HTTPS site to finish loading, then try again.")
                return
            }
            let token = generation
            @MainActor func current() -> Bool {
                let valid = token == generation && page() === web && web.url == url && !web.isLoading && web.hasOnlySecureContent
                if !valid { message("Page changed", "Select the original tab and try again.") }
                return valid
            }
            let vault = LoginVault()
            try await LoginVault.authenticate("Access Vaeltrio logins for " + origin)
            guard current() else { return }
            if action == .add {
                let fields = NSView(frame:NSRect(x:0,y:0,width:300,height:64))
                let name = NSTextField(frame:NSRect(x:0,y:36,width:300,height:24))
                let secret = NSSecureTextField(frame:NSRect(x:0,y:4,width:300,height:24))
                name.placeholderString = "Username or email"
                secret.placeholderString = "Password"
                fields.addSubview(name)
                fields.addSubview(secret)
                name.nextKeyView = secret
                defer { secret.stringValue = "" }
                guard message("Save login for \(origin)?","Stored locally in your login Keychain.",action:"Save",view:fields), current() else { return }
                let login = SiteLogin(origin:origin,username:name.stringValue,password:secret.stringValue)
                guard !login.username.isEmpty, !login.password.isEmpty else {
                    message("Missing login details", "Enter a username and password."); return
                }
                let added = try await Task.detached { try vault.insert(login) }.value
                message(added ? "Login saved" : "Login already exists", added ? "Choose Fill Login on this site when signing in." : "The existing password was kept.")
                return
            }
            let names = try await Task.detached { try vault.accounts(origin) }.value
            guard current() else { return }
            guard !names.isEmpty else { message("No login for \(origin)", "Use File → Save Login or Import Passwords."); return }
            let chooser = NSPopUpButton(frame:NSRect(x:0,y:0,width:300,height:28))
            chooser.addItems(withTitles:names)
            let remove = action == .remove
            let prompt = remove ? "Remove this account from Vaeltrio’s Keychain entries?" : "This site will receive the selected login. Review the form before signing in."
            guard message(origin,prompt,action:remove ? "Remove" : "Fill Login",view:chooser),
                  let name = chooser.titleOfSelectedItem, current() else { return }
            if remove {
                try await Task.detached { try vault.remove(origin,name) }.value
                message("Login removed",origin)
            } else {
                let password = try await Task.detached { try vault.password(origin,name) }.value
                guard current() else { return }
                let filled = try await LoginVault.fill(web, login: SiteLogin(origin:origin,username:name,password:password))
                if !filled { message("Couldn’t fill this form", "Choose a visible sign-in form with a username and an empty password field that submits directly to this site.") }
            }
        }
    }
}
