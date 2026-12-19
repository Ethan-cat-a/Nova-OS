import AppKit
import WebKit

@main struct EssentialsProbe {
    @MainActor static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let csv = "\u{feff}Title,URL,Username,Password,Notes\r\nA,https://EXAMPLE.org:443/login,name,\"a,\"\"b\r\nc\",note\r\nB,https://example.org,name,duplicate,\r\nC,http://example.org,test,unsafe,\r\nD,https://other.org,,blank,"
        let batch = try BrowserImport.logins(csv)
        precondition(batch.skipped == 3 && batch.entries == [SiteLogin(origin: "https://example.org",username:"name", password:"a,\"b\r\nc")])
        for header in ["name,url,username,password","Title,Url,Username,Password","Title,Website,Username,Password"] {
            let result = try BrowserImport.logins(header + "\nTest,https://example.org:8443/path,a, test ")
            precondition(result.entries.first?.origin == "https://example.org:8443" && result.entries.first?.password == " test ")
        }
        precondition((try? BrowserImport.logins("url,username,password\nhttps://a.org,b,\"x")) == nil)
        let html = """
        <!DOCTYPE NETSCAPE-Bookmark-file-1>
        <META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
        <DL><p><DT><H3>Favorites</H3><DL><p>
        <DT><A HREF="https://example.org/?a=1&amp;b=2">中文 &amp; Science</A>
        <DT><A HREF="https://example.org/?a=1&amp;b=2">Duplicate</A>
        <DT><A HREF="https://existing.org">Old</A>
        <DT><A HREF="javascript:alert(1)">Unsafe</A>
        </DL></DL>
        """
        let bookmarks = try BrowserImport.bookmarks(html, existing: ["https://existing.org"])
        precondition(bookmarks.entries.count == 1 && bookmarks.skipped == 3 && bookmarks.entries.first?.0 == "中文 & Science")
        print("PASS imports, Unicode, duplicates, HTTPS origins, malformed CSV")
        if CommandLine.arguments.contains("--keychain") {
            let vault = LoginVault(namespace: "Vaeltrio.test." + UUID().uuidString)
            let test = batch.entries[0]
            let inserted = try vault.insert(test)
            precondition(inserted)
            defer { try? vault.remove(test.origin, test.username) }
            let duplicate = try vault.insert(test)
            let accounts = try vault.accounts(test.origin)
            let password = try vault.password(test.origin, test.username)
            let other = try vault.accounts("https://sub.example.org")
            precondition(!duplicate && accounts == ["name"] && password == test.password && other.isEmpty)
            try vault.remove(test.origin, test.username)
            let cleared = try vault.accounts(test.origin)
            precondition(cleared.isEmpty)
            print("PASS disposable login Keychain insert, duplicate, lookup, isolation, delete")
        }
        let web = WKWebView(frame: NSRect(x:0,y:0,width:800,height:600))
        let origin = "https://example.org"
        let args = ["origin": origin,"username":"test","password":"synthetic"]
        for (form, allowed) in [
            ("<form method=post><input type=email><input type=password></form>",true),
            ("<form method=post action='https://other.org'><input><input type=password></form>",false),
            ("<form method=post><input><input type=password autocomplete=new-password></form>",false),
            ("<form method=post><input><input type=password hidden></form>",false),
            ("<form id=a method=post><input><input type=password></form><button form=a formaction='https://other.org'>Go</button>",false),
            ("<form method=post><input><input type=password><button formmethod=get>Submit</button></form>",false),
            ("<form method=post style='opacity:0'><input><input type=password></form>",false),
            ("<form method=post><input value=someone><input type=password></form>",false),
            ("<form><input><input type=password></form>",false),
            ("<iframe srcdoc='<form method=post><input><input type=password></form>'></iframe>",false)
        ] {
            web.loadHTMLString(form, baseURL: URL(string: origin))
            for _ in 0..<100 {
                try await Task.sleep(nanoseconds: 30_000_000)
                if !web.isLoading { break }
            }
            var mismatch = args
            mismatch["origin"] = "https://other.org"
            let refused: Any? = try await web.callAsyncJavaScript(LoginVault.fillScript, arguments:mismatch, in:nil, contentWorld:.defaultClient)
            precondition(refused as? Bool == false)
            let result: Any? = try await web.callAsyncJavaScript(LoginVault.fillScript, arguments:args, in:nil, contentWorld:.defaultClient)
            precondition(result as? Bool == allowed)
            let filled = try await web.evaluateJavaScript("document.querySelector('input[type=password]')?.value === 'synthetic'")
            precondition(filled as? Bool == allowed)
        }
        print("PASS WebKit fill and refusal cases")
    }
}
