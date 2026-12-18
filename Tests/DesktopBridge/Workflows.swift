import AppKit
import PDFKit

@main @MainActor
struct Workflows {
    static func main() throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let git = root.appendingPathComponent(".git")
        try FileManager.default.createDirectory(at: git, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let docx = root.appendingPathComponent("Guide.docx")
        let pdf = root.appendingPathComponent("Guide.pdf")
        let guide = "# Lecture notes\n\nA violet kite."
        try WordDocument.makeData(text: guide).write(to: docx)
        let text = try WordDocument.readText(from: docx)
        precondition(text.contains("violet kite"))
        try WordDocument.writePDF(text: guide, to: pdf)
        precondition(PDFDocument(url: pdf)?.string?.contains("violet kite") == true)
        print("Passed DOCX and PDF round trips")
        let head = git.appendingPathComponent("HEAD")
        try Data("ref: refs/heads/main\n".utf8).write(to: head)
        precondition(ProjectPatchEngine.gitHead(in: root) == "ref: refs/heads/main")
        let file = root.appendingPathComponent("Demo.swift")
        let original = Data("let a = 1\n".utf8)
        try original.write(to: file)
        let draft = try ProjectPatchEngine.makeDraft(for: root)
        let context = draft.context(including: ["Demo.swift"])
        let diff = "--- a/Demo.swift\n+++ b/Demo.swift\n@@ -1 +1 @@\n-let a = 1\n+let a = 2\n"
        try ProjectPatchEngine.validateForSending(context)
        do {
            try ProjectPatchEngine.validateForSending(draft.context(including: []))
            fatalError("Accepted an empty selection")
        } catch ProjectPatchError.noSelectedFiles {}
        let patches = try ProjectPatchEngine.proposePatches(from: diff, context: context)
        precondition(patches.count == 1 && (try? Data(contentsOf: file)) == original)
        do {
            _ = try ProjectPatchEngine.proposePatches(from: diff.replacingOccurrences(of: "Demo.swift", with: "../outside.swift"), context: context)
            fatalError("Accepted an out-of-project path")
        } catch is ProjectPatchError {}
        try Data("ref: refs/heads/changed\n".utf8).write(to: head)
        do {
            _ = try ProjectPatchEngine.apply(patches, context: context)
            fatalError("Accepted another branch")
        } catch ProjectPatchError.staleFile(_) {}
        try Data("ref: refs/heads/main\n".utf8).write(to: head)
        let changed = Data("let a = 3\n".utf8)
        try changed.write(to: file)
        do {
            try ProjectPatchEngine.validateForSending(context)
            fatalError("Would send an outdated snapshot")
        } catch ProjectPatchError.staleFile(_) {}
        do {
            _ = try ProjectPatchEngine.apply(patches, context: context)
            fatalError("Accepted an overlapping edit")
        } catch ProjectPatchError.staleFile(_) {}
        precondition((try? Data(contentsOf: file)) == changed)
        print("Passed patch preview, path rejection, branch and stale file checks")
    }
}
