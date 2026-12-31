// Lichtsprung – durchsichtiges Fenster über dem ganzen Bildschirm, in dem die Effekte laufen. Klicks gehen hindurch.
import AppKit
import WebKit

@MainActor final class Buehne: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
    let fenster: NSPanel, web: WKWebView
    private var fertig = false, warte: [String] = [], verstecken: DispatchWorkItem?
    var sichtbar: Bool { fenster.isVisible }
    init(html: String) {
        let k = WKWebViewConfiguration(); k.suppressesIncrementalRendering = false
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: 800, height: 500), configuration: k); web.setValue(false, forKey: "drawsBackground"); web.underPageBackgroundColor = .clear
        fenster = NSPanel(contentRect: web.frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        k.userContentController.add(self, name: "app"); web.configuration.userContentController.add(self, name: "buehne"); web.navigationDelegate = self
        fenster.isOpaque = false; fenster.backgroundColor = .clear; fenster.hasShadow = false; fenster.ignoresMouseEvents = true; fenster.level = .screenSaver; fenster.hidesOnDeactivate = false; fenster.isReleasedWhenClosed = false; fenster.animationBehavior = .none
        fenster.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]; fenster.contentView = web
        self.html = html; platz(); web.loadHTMLString(html, baseURL: nil)
    }
    private var html = ""
    private func platz() { let s = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens[0]; if fenster.frame != s.frame { fenster.setFrame(s.frame, display: true) } }
    func zeige() { verstecken?.cancel(); if !fenster.isVisible { platz() }; fenster.orderFrontRegardless() }
    func sag(_ m: [String: Any]) { guard let d = try? JSONSerialization.data(withJSONObject: m) else { return }; let j = "nachricht(\(String(decoding: d, as: UTF8.self)))"; if fertig { web.evaluateJavaScript(j) } else { warte.append(j) } }
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        switch m.body as? String {
        case "bereit": fertig = true; warte.forEach { web.evaluateJavaScript($0) }; warte = []
        case "ruhe": let w = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.fenster.orderOut(nil) } }; verstecken = w; DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: w)
        default: break
        }
    }
    func webViewWebContentProcessDidTerminate(_ w: WKWebView) { fertig = false; fenster.orderOut(nil); web.loadHTMLString(html, baseURL: nil) }
}
