import WebKit
import AppKit
let app = NSApplication.shared; app.setActivationPolicy(.prohibited)
let dir = URL(fileURLWithPath: CommandLine.arguments[1]); let names = Array(CommandLine.arguments.dropFirst(2)); var left = names.count
class S: NSObject, WKNavigationDelegate {
  let w: WKWebView; let n: String
  init(_ n: String) { self.n = n; w = WKWebView(frame: NSRect(x: 0, y: 0, width: 1920, height: 1080)); super.init(); w.navigationDelegate = self; w.loadFileURL(dir.appendingPathComponent(n + ".html"), allowingReadAccessTo: dir) }
  func webView(_ v: WKWebView, didFinish _: WKNavigation!) { DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { let c = WKSnapshotConfiguration(); c.snapshotWidth = 1920
    v.takeSnapshot(with: c) { i, e in if let i = i, let t = i.tiffRepresentation, let b = NSBitmapImageRep(data: t) { try? b.representation(using: .jpeg, properties: [.compressionFactor: 0.9])!.write(to: dir.appendingPathComponent(self.n + ".jpg")) } else { print("no", self.n, e as Any) }; left -= 1; if left == 0 { exit(0) } } } }
}
let all = names.map { S($0) }
DispatchQueue.main.asyncAfter(deadline: .now() + 25) { print("time out, left", left); exit(1) }
app.run()
