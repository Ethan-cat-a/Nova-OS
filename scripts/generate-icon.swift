import AppKit
import Foundation

let logoURL = URL(fileURLWithPath: CommandLine.arguments[1])
let outputURL = URL(fileURLWithPath: CommandLine.arguments[2])
let canvasSize = 1024
let canvas = NSImage(size: NSSize(width: canvasSize, height: canvasSize))
canvas.lockFocus()

let bounds = NSRect(x: 0, y: 0, width: canvasSize, height: canvasSize)
guard let logo = NSImage(contentsOf: logoURL) else {
    fputs("Could not load Vaeltrio icon artwork.\n", stderr)
    exit(1)
}
logo.draw(in: bounds, from: .zero, operation: .copy, fraction: 1)

canvas.unlockFocus()
guard let tiff = canvas.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let png = bitmap.representation(using: .png, properties: [:]) else {
    fputs("Could not render Vaeltrio icon.\n", stderr)
    exit(1)
}
try png.write(to: outputURL, options: .atomic)
