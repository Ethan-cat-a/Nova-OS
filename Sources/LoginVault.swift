import AppKit
import LocalAuthentication
import Security
import WebKit

// The file-based login Keychain supports the project's ad-hoc signed builds.
// LocalAuthentication gates each browser action separately from Keychain ACLs.
struct LoginVault {
    enum Failure: Error { case unavailable }
    let namespace: String
    init(namespace: String = "com.novaos.desktop.logins.v1") { self.namespace = namespace }

    private func query(_ origin: String, _ username: String? = nil) -> [String:Any] {
        var q: [String:Any] = [kSecClass as String: kSecClassGenericPassword,
                               kSecAttrService as String: namespace + "|" + origin,
                               kSecUseDataProtectionKeychain as String: false]
        if let username { q[kSecAttrAccount as String] = username }
        return q
    }

    func insert(_ login: SiteLogin) throws -> Bool {
        var q = query(login.origin, login.username)
        q[kSecValueData as String] = Data(login.password.utf8)
        q[kSecAttrLabel as String] = "Vaeltrio · " + login.origin
        let status = SecItemAdd(q as CFDictionary, nil)
        if status == errSecDuplicateItem { return false }
        guard status == errSecSuccess else { throw Failure.unavailable }
        return true
    }

    func accounts(_ origin: String) throws -> [String] {
        var q = query(origin)
        q[kSecReturnAttributes as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitAll
        var result: CFTypeRef?
        let status = SecItemCopyMatching(q as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess, let rows = result as? [[String:Any]] else { throw Failure.unavailable }
        return rows.compactMap { $0[kSecAttrAccount as String] as? String }.sorted()
    }

    func password(_ origin: String, _ username: String) throws -> String {
        var q = query(origin, username)
        q[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data, let password = String(data: data, encoding: .utf8)
        else { throw Failure.unavailable }
        return password
    }

    func remove(_ origin: String, _ username: String) throws {
        guard SecItemDelete(query(origin, username) as CFDictionary) == errSecSuccess else { throw Failure.unavailable }
    }

    @MainActor static func authenticate(_ reason: String) async throws {
        let context = LAContext()
        defer { context.invalidate() }
        guard try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        else { throw Failure.unavailable }
    }

    // Arguments are passed to an isolated world. Never interpolate credentials into script source.
    static let fillScript = #"""
    if (window !== window.top || location.origin !== origin || location.protocol !== 'https:') return false;
    function visible(el) {
        if (!el.getClientRects().length || el.matches(':disabled') || el.readOnly) return false;
        for (let node = el; node; node = node.parentElement) {
            const style = getComputedStyle(node);
            if (node.inert || style.visibility !== 'visible' || style.opacity === '0') return false;
        }
        return true;
    }
    const fields = [...document.querySelectorAll('input[type=password]')].filter(visible);
    if (fields.length !== 1) return false;
    const pass = fields[0], form = pass.form;
    const sameSite = target => {
        const url = new URL(target, document.baseURI);
        return url.protocol === 'https:' && url.origin === origin && !url.username && !url.password;
    };
    if (!form || pass.autocomplete.toLowerCase().includes('new-password') || form.method !== 'post'
        || typeof form.action !== 'string' || !sameSite(form.action) || pass.value) return false;
    for (const btn of document.querySelectorAll('[formaction],[formmethod]')) {
        if (btn.form !== form) continue;
        if (btn.hasAttribute('formaction') && !sameSite(btn.formAction)) return false;
        if (btn.hasAttribute('formmethod') && btn.formMethod !== 'post') return false;
    }
    const names = [...form.querySelectorAll('input')].filter(x => x.form === form &&
      ['text','email','tel'].includes(x.type) && !x.autocomplete.includes('one-time-code') && visible(x));
    const named = names.filter(x => x.autocomplete.includes('username') || x.type === 'email');
    const user = named.length === 1 ? named[0] : names.length === 1 ? names[0] : null;
    if (!user || (user.value && user.value !== username)) return false;
    user.value = username;
    pass.value = password;
    for (const el of [user, pass]) el.dispatchEvent(new Event('input', { bubbles: true }));
    return true;
    """#

    @MainActor static func fill(_ web: WKWebView, login: SiteLogin) async throws -> Bool {
        guard !web.isLoading, web.hasOnlySecureContent, let url = web.url,
              SiteLogin.origin(url) == login.origin else { return false }
        let args = ["origin":login.origin,"username":login.username,"password":login.password]
        let result: Any? = try await web.callAsyncJavaScript(fillScript, arguments: args, in: nil, contentWorld: .defaultClient)
        return result as? Bool == true
    }
}
