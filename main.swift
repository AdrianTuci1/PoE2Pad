// PoE2Pad: a menu bar app for native controller support in Path of Exile 2 on macOS.
// Shows the detected controller and the current mode in the game (gamepadMode, written by the library in the game),
// sets the mode at game start (startGamepad, read by the library once), the button icon type (glyphType:
// 0 auto, 1 Xbox, 2 PlayStation) and the cursor in controller mode (cursorMode: 0 hidden, 1 hidden when the mouse
// is idle, 2 shown). Installs the library (bundled in Resources) into the game and removes it.

import AppKit
import IOKit.hid
import GameController
import UniformTypeIdentifiers

// Menu bar icon. Mouse mode shows the same glyph dimmed. When an action is needed, the badge (an SF Symbol name) is
// shown in a circle to the right of the wings. A template image: the system supplies the color.
func barIcon(gamepad on: Bool, badge: String? = nil) -> NSImage {
    let w: CGFloat = 30, h: CGFloat = 18, mx: CGFloat = 15, k: CGFloat = 0.82, cy: CGFloat = 8.2
    func p(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: mx + (x - 9) * k, y: cy + (y - 8) * k) }  // gamepad coordinates
    func poly(_ pts: [NSPoint]) -> NSBezierPath {
        let b = NSBezierPath(); b.move(to: pts[0]); for q in pts.dropFirst() { b.line(to: q) }; b.close(); return b
    }
    let full = NSImage(size: NSSize(width: w, height: h), flipped: false) { _ in
        NSColor.black.set()
        // Wings: three blades per side, the right side mirrored.
        let blades: [[(CGFloat, CGFloat)]] = [
            [(9.4, 12.3), (9.4, 10.8), (2.6, 13.3), (0.6, 15.6)],
            [(9.4, 9.9), (9.4, 8.4), (3.8, 10.5), (1.9, 12.6)],
            [(9.4, 7.5), (9.4, 6.0), (5.2, 7.6), (3.4, 9.6)],
        ]
        for mirror in [false, true] {
            for b in blades { poly(b.map { NSPoint(x: mirror ? w - $0.0 : $0.0, y: $0.1) }).fill() }
        }
        // Gamepad body.
        let body = NSBezierPath()
        body.move(to: p(5.5, 12.5)); body.line(to: p(12.5, 12.5))
        body.curve(to: p(17, 4.5), controlPoint1: p(15.5, 12.5), controlPoint2: p(17.5, 7.5))
        body.curve(to: p(12.5, 6.5), controlPoint1: p(16.6, 2.8), controlPoint2: p(14, 4.5))
        body.line(to: p(5.5, 6.5))
        body.curve(to: p(1, 4.5), controlPoint1: p(4, 4.5), controlPoint2: p(1.4, 2.8))
        body.curve(to: p(5.5, 12.5), controlPoint1: p(0.5, 7.5), controlPoint2: p(2.5, 12.5))
        body.close(); body.lineJoinStyle = .round
        // Gap between the wings and the body, then the body with the "II" cut out.
        NSGraphicsContext.current?.compositingOperation = .clear
        body.lineWidth = 3.2; body.stroke()
        NSGraphicsContext.current?.compositingOperation = .sourceOver
        body.lineWidth = 1.2; body.fill(); body.stroke()
        NSGraphicsContext.current?.compositingOperation = .clear
        poly([p(6.4, 11.8), p(8.4, 11.8), p(7.9, 6.8), p(6.9, 6.8)]).fill()
        poly([p(9.6, 11.8), p(11.6, 11.8), p(11.1, 6.8), p(10.1, 6.8)]).fill()
        NSGraphicsContext.current?.compositingOperation = .sourceOver
        return true
    }
    let img = NSImage(size: NSSize(width: badge == nil ? w : w + 9, height: h), flipped: false) { _ in
        full.draw(in: NSRect(x: 0, y: 0, width: w, height: h), from: .zero, operation: .sourceOver, fraction: on ? 1 : 0.35)
        if let badge, let sym = NSImage(systemSymbolName: badge, accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 6.2, weight: .black)) {
            let c = NSPoint(x: w + 4.4, y: 12.4), r: CGFloat = 4.4, s = sym.size
            NSColor.black.setFill()
            NSBezierPath(ovalIn: NSRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)).fill()
            sym.draw(in: NSRect(x: c.x - s.width / 2, y: c.y - s.height / 2, width: s.width, height: s.height), from: .zero,
                     operation: .destinationOut, fraction: 1)
        }
        return true
    }
    img.isTemplate = true
    return img
}

// ---------- Languages ----------
// UI strings are English and double as translation keys. Translations are in Resources/<code>.lproj/Localizable.strings
// (lang/ in the repository). The language is the one chosen in the menu (the "language" preference), otherwise the
// system's; without a translation the string stays English. Applies at once, no restart.
var langBundle = Bundle.main
func setLanguage(_ code: String?) {
    langBundle = code.flatMap { Bundle.main.path(forResource: $0, ofType: "lproj") }.flatMap { Bundle(path: $0) } ?? .main
}
func L(_ s: String) -> String { langBundle.localizedString(forKey: s, value: s, table: nil) }

// ---------- Update check ----------
// As in YaMuPlus: releases/latest redirects to the page of the latest release, releases/tag/v1.2.3. The GitHub API
// would give the same, but it allows 60 requests an hour per IP address, which users behind a shared VPN address run
// out of.
let releasesLatest = URL(string: "https://github.com/coperius/PoE2Pad/releases/latest")!
let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
enum Update { case idle, checking, latest, failed(String), available(version: String, page: URL) }
func isNewer(_ a: String, than b: String) -> Bool {
    let x = a.split(separator: ".").map { Int($0) ?? 0 }, y = b.split(separator: ".").map { Int($0) ?? 0 }
    for i in 0..<max(x.count, y.count) where (i < x.count ? x[i] : 0) != (i < y.count ? y[i] : 0) {
        return (i < x.count ? x[i] : 0) > (i < y.count ? y[i] : 0)
    }
    return false
}
final class NoRedirect: NSObject, URLSessionTaskDelegate {  // the redirect itself is the answer
    func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse,
                    newRequest: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }
}

// ---------- Menu items that keep the menu open ----------
// A regular menu item closes the menu when chosen; an item with a view gets the click itself, so the menu stays open.
// Items that change something in place (toggles, choices, installation, the update check) use it; items that open a
// window or another app stay regular. The view shows its item's title, state and enabled state, plus a note under the
// title, and looks like a regular item: the system selection material when highlighted, the menu font, the checkmark
// column (kept in the menu by keepStateColumn), the metrics of macOS 26 menus.
final class StayOpenItemView: NSView {
    let title = NSTextField(labelWithString: ""), noteField = NSTextField(labelWithString: "")
    let check = NSImageView(image: NSImage(systemSymbolName: "checkmark", accessibilityDescription: nil)!
        .withSymbolConfiguration(.init(pointSize: 12, weight: .semibold))!)
    let selection = NSVisualEffectView()
    weak var item: NSMenuItem?
    var note: String?
    static let inset: CGFloat = 28, rowHeight: CGFloat = 24, noteRow: CGFloat = 12
    init(_ it: NSMenuItem) {
        item = it
        super.init(frame: NSRect(x: 0, y: 0, width: 100, height: Self.rowHeight))
        selection.material = .selection
        selection.state = .active
        selection.isEmphasized = true
        selection.wantsLayer = true
        selection.layer?.cornerRadius = 6
        selection.isHidden = true
        addSubview(selection)
        title.font = .menuFont(ofSize: 0)
        noteField.font = .menuFont(ofSize: NSFont.smallSystemFontSize)
        for v in [check, title, noteField] as [NSView] { addSubview(v) }
        autoresizingMask = .width
        it.view = self
    }
    required init?(coder: NSCoder) { fatalError() }
    var enabled: Bool { (item?.isEnabled ?? false) && item?.action != nil }
    // After the item's title, state, action or note changed: the size follows, also while the menu is open.
    func sync() {
        guard let it = item else { return }
        title.stringValue = it.title
        noteField.stringValue = note ?? ""
        noteField.isHidden = note == nil
        title.sizeToFit(); noteField.sizeToFit()
        let w = Self.inset + max(title.frame.width, note == nil ? 0 : noteField.frame.width) + 24
        // with a note: 6 pt more below it, so that it does not touch the next separator
        let size = NSSize(width: w, height: note == nil ? Self.rowHeight : Self.rowHeight + Self.noteRow + 6)
        needsLayout = true
        needsDisplay = true
        // The menu widens the view to its own width, so only a wider text or a new height is a change.
        if size.height != frame.height || size.width > frame.width {
            setFrameSize(NSSize(width: max(size.width, frame.width), height: size.height))
            // An open status item menu takes a new height only from a re-added item (after the current event).
            onMain { [weak it] in
                guard let it, let m = it.menu else { return }
                let i = m.index(of: it)
                m.removeItem(at: i)
                m.insertItem(it, at: i)
            }
        }
    }
    override func layout() {
        selection.frame = bounds.insetBy(dx: 5, dy: 0)
        // centers: the title 12 pt from the top, the note 14 pt below it, as a regular item's subtitle
        title.setFrameOrigin(NSPoint(x: Self.inset, y: bounds.height - 12 - title.frame.height / 2))
        noteField.setFrameOrigin(NSPoint(x: Self.inset, y: bounds.height - 26 - noteField.frame.height / 2))
        check.sizeToFit()
        check.setFrameOrigin(NSPoint(x: 16 - check.frame.width / 2, y: bounds.height - 12 - check.frame.height / 2))
    }
    override func draw(_ r: NSRect) {
        let on = (item?.isHighlighted ?? false) && enabled
        let text: NSColor = on ? .selectedMenuItemTextColor : enabled ? .labelColor : .tertiaryLabelColor
        selection.isHidden = !on
        title.textColor = text
        noteField.textColor = on ? .selectedMenuItemTextColor : .secondaryLabelColor
        check.contentTintColor = text
        check.isHidden = item?.state != .on
    }
    override func mouseUp(with e: NSEvent) {
        guard enabled, let it = item, let a = it.action else { return }
        NSApp.sendAction(a, to: it.target, from: it)
    }
}
// The checkmark column appears only if a regular item has a state: a blank state image as wide as the checkmark keeps
// it for the items above, which draw their checkmarks themselves.
func keepStateColumn(_ it: NSMenuItem) {
    it.mixedStateImage = NSImage(size: NSSize(width: 13, height: 1))
    it.state = .mixed
}
// Runs a block on the main thread also while a menu is open: the main dispatch queue is not served while the status
// item's menu tracks the mouse, the main run loop in its common modes is.
func onMain(_ block: @escaping () -> Void) {
    RunLoop.main.perform(inModes: [.common], block: block)
    CFRunLoopWakeUp(CFRunLoopGetMain())
}

// ---------- Installing the library into the game ----------
// The game loads libsteam_api.dylib from its Frameworks folder. The PoE2Pad library takes its place; the real one
// moves, unmodified, to steam_api_orig/libsteam_api.dylib (its signature is kept) and receives all Steam calls
// through a re-export. It keeps its file name: in a hardened process dyld loads a library only under the file name
// recorded in its install name. The PoE2Pad library is told from the real one by the string local.poe2pad inside it.
enum GameState { case noGame, original, current, outdated }

struct PadError: LocalizedError {
    let errorDescription: String?
    init(_ s: String) { errorDescription = s }
}

enum Game {
    static let fm = FileManager.default
    static let ours = Bundle.main.url(forResource: "libsteam_api", withExtension: "dylib")

    // The game's Frameworks folder: the app chosen in the menu (gameApp); otherwise the Steam game folder (the main
    // library and the extra ones from libraryfolders.vdf); otherwise the game app known to the system by its bundle
    // identifier (the standalone version). POE2PAD_GAME_DIR overrides the folder, to test installation on a copy.
    static var frameworks: URL? {
        if let d = ProcessInfo.processInfo.environment["POE2PAD_GAME_DIR"] { return URL(fileURLWithPath: d) }
        if let app = UserDefaults.standard.string(forKey: "gameApp") { return supported(URL(fileURLWithPath: app)) }
        let steam = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Steam")
        var roots = [steam.path]
        if let vdf = try? String(contentsOf: steam.appendingPathComponent("steamapps/libraryfolders.vdf"), encoding: .utf8) {
            for line in vdf.split(separator: "\n") {
                let f = line.components(separatedBy: "\"")  // \t\t"path"\t\t"/Volumes/…"
                if f.count >= 4 && f[1] == "path" { roots.append(f[3]) }
            }
        }
        if let fw = roots.lazy.compactMap({
            supported(URL(fileURLWithPath: $0).appendingPathComponent("steamapps/common/Path of Exile 2/PathOfExileClient.app"))
        }).first { return fw }
        return NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.GGG.PathOfExile2").flatMap(supported)
    }

    // Only an app that has libsteam_api.dylib can load the library.
    static func supported(_ app: URL) -> URL? {
        let fw = app.appendingPathComponent("Contents/Frameworks")
        return fm.fileExists(atPath: fw.appendingPathComponent("libsteam_api.dylib").path) ? fw : nil
    }
    static var app: URL? { frameworks?.deletingLastPathComponent().deletingLastPathComponent() }
    static var notFound: PadError { PadError(L("Path of Exile 2 was not found. Choose it in the PoE2Pad menu: “Choose Game…”.")) }

    static var state: GameState {
        guard let fw = frameworks, let cur = try? Data(contentsOf: fw.appendingPathComponent("libsteam_api.dylib")) else { return .noGame }
        guard cur.range(of: Data("local.poe2pad".utf8)) != nil else { return .original }
        return ours.flatMap { try? Data(contentsOf: $0) } == cur ? .current : .outdated
    }

    // Through a temporary file and a rename: a running game keeps the old copy mapped. The quarantine attribute is
    // removed, otherwise macOS may refuse to let the game load the library.
    static func put(_ src: URL, _ dst: URL) throws {
        let tmp = dst.deletingLastPathComponent().appendingPathComponent("." + dst.lastPathComponent + ".new")
        try? fm.removeItem(at: tmp)
        try fm.copyItem(at: src, to: tmp)
        removexattr(tmp.path, "com.apple.quarantine", 0)
        if rename(tmp.path, dst.path) != 0 {
            let e = errno
            try? fm.removeItem(at: tmp)
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(e))
        }
    }

    static func install() throws {
        guard let fw = frameworks else { throw notFound }
        guard let ours else { throw PadError(L("The app has no library for the game: the build is incomplete.")) }
                let lib = fw.appendingPathComponent("libsteam_api.dylib"), orig = original(fw)
        if state == .original {
            try fm.createDirectory(at: orig.deletingLastPathComponent(), withIntermediateDirectories: true)
            try put(lib, orig)
        }
        else if !fm.fileExists(atPath: orig.path) { throw restoreHint }  // the game does not start without the real library
        try put(ours, lib)
    }

    static func uninstall() throws {
        guard let fw = frameworks else { throw notFound }
        if state == .original { return }
                let orig = original(fw)
        guard fm.fileExists(atPath: orig.path) else { throw restoreHint }
        try put(orig, fw.appendingPathComponent("libsteam_api.dylib"))
        try fm.removeItem(at: orig.deletingLastPathComponent())
    }

    static func original(_ fw: URL) -> URL { fw.appendingPathComponent("steam_api_orig/libsteam_api.dylib") }

    static var restoreHint: PadError { PadError(L("There is no original Steam API library (steam_api_orig/libsteam_api.dylib) next to the game. Download the game app again "
        + "from pathofexile2.com, or in Steam choose “Properties → Installed Files → Verify integrity of game files”.")) }
}

final class Pad: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var item: NSStatusItem!

    // HID fallback detection: after sleep the controller reconnects over Bluetooth and GameController sometimes
    // never reports it, while the HID device is visible.
    var hidName: String?
    var hidMgr: IOHIDManager?
    // Controller rows at the top of the menu, one per connected controller: the type icon (PlayStation, Xbox, otherwise
    // a generic controller: macOS has no Nintendo symbol) and bold name; below it (macOS 14.4 and later) the type and
    // battery. With none connected, one row with a hint. The items are enabled so that they
    // are not greyed out; clicking one opens the macOS controller settings. Rows are added and removed in place.
    func updatePadItems() {
        let gcs = GCController.controllers()
        // While the game runs, the library writes the model of each player's controller ("players"); the rows of those
        // models get "Player 1" / "Player 2". shortcut: matched by model, two controllers of one model may get each other's
        // label.
        var free = liveMode != nil ? players : []
        func playerLabel(_ model: String) -> String? {
            guard let k = free.firstIndex(of: model) else { return nil }
            free[k] = ""
            return String(format: L("Player %d"), k + 1)
        }
        var rows: [(name: String, info: [String], icon: String)] = gcs.map { c in
            let name = c.vendorName ?? c.productCategory
            var info = [String]()
            if c.productCategory != name { info.append(c.productCategory) }
            if let p = playerLabel(c.productCategory) { info.append(p) }
            if let b = c.battery, b.batteryState != .unknown {
                let pct = Int((b.batteryLevel * 100).rounded())
                info.append(String(format: L(b.batteryState == .charging ? "charging, %d%%" : "battery %d%%"), pct))
            }
            let pc = c.productCategory
            let icon = pc.contains("DualSense") || pc.contains("DualShock") ? "logo.playstation" : pc.contains("Xbox") ? "logo.xbox" : "gamecontroller.fill"
            return (name, info, icon)
        }
        // The Pro Controller read over HID: GameController sometimes does not report it after a Bluetooth reconnect.
        if let h = hidName, !gcs.contains(where: { $0.productCategory.contains("Pro Controller") }) {
            rows.append((h, [L("read directly over HID")] + [playerLabel("Switch Pro Controller")].compactMap { $0 }, "gamecontroller.fill"))
        }
        padCount = rows.count
        if rows.isEmpty { rows = [(L("Controller not found"), [L("Connect a controller via Bluetooth or USB")], "gamecontroller")] }
        guard let m = item.menu else { return }
        while padItems.count < rows.count {
            let it = NSMenuItem(title: "", action: #selector(openControllerSettings), keyEquivalent: "")
            it.target = self
            m.insertItem(it, at: padItems.count)
            padItems.append(it)
        }
        while padItems.count > rows.count { m.removeItem(padItems.removeLast()) }
        let font = NSFont.menuFont(ofSize: 0)
        let cfg = NSImage.SymbolConfiguration(pointSize: font.pointSize + 2, weight: .medium)
        for (it, r) in zip(padItems, rows) {
            // Reassigning the title of a row while the menu is open hides its subtitle until the row is hovered.
            let key = ([r.icon, r.name] + r.info).joined(separator: "\n")
            if it.representedObject as? String == key { continue }
            it.representedObject = key
            // macOS 27 does not draw menu item images: the icon goes into the title as an attachment, centered in a
            // cell of one width so that the names line up. A template image is not tinted inside text, so the cell is
            // painted with the label color when drawn (light or dark menu).
            let title = NSMutableAttributedString()
            if let img = NSImage(systemSymbolName: r.icon, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
                let w: CGFloat = 22, s = img.size
                let cell = NSImage(size: NSSize(width: w, height: s.height), flipped: false) { rect in
                    img.draw(in: NSRect(x: (w - s.width) / 2, y: 0, width: s.width, height: s.height))
                    NSColor.labelColor.set()
                    rect.fill(using: .sourceAtop)
                    return true
                }
                let a = NSTextAttachment()
                a.image = cell
                a.bounds = NSRect(x: 0, y: font.descender + 1, width: w, height: s.height)
                title.append(NSAttributedString(attachment: a))
                title.append(NSAttributedString(string: " "))
            }
            title.append(NSAttributedString(string: r.name, attributes: [.font: NSFont.systemFont(ofSize: font.pointSize, weight: .semibold)]))
            it.attributedTitle = title
            if #available(macOS 14.4, *) { it.subtitle = r.info.joined(separator: " · ") }
        }
    }
    @objc func openControllerSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Game-Controller-Settings.extension")!)
    }
    func setupHID() {
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerSetDeviceMatching(m, [kIOHIDVendorIDKey: 0x057E, kIOHIDProductIDKey: 0x2009] as CFDictionary)
        let me = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(m, { ctx, _, _, dev in
            let s = Unmanaged<Pad>.fromOpaque(ctx!).takeUnretainedValue()
            s.hidName = (IOHIDDeviceGetProperty(dev, kIOHIDProductKey as CFString) as? String) ?? "Pro Controller"
            s.updateMenu()
        }, me)
        IOHIDManagerRegisterDeviceRemovalCallback(m, { ctx, _, _, _ in
            let s = Unmanaged<Pad>.fromOpaque(ctx!).takeUnretainedValue()
            s.hidName = nil
            s.updateMenu()
        }, me)
        IOHIDManagerScheduleWithRunLoop(m, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone))
        hidMgr = m
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        // The mode changes in the game (the library writes gamepadMode) and the game starts and quits on its own:
        // re-check every 2 s.
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self, self.shownKey != self.modeKey else { return }
            self.updateMenu()
        }
        GCController.shouldMonitorBackgroundEvents = true
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateMenu()
        setupHID()
        // macOS connects controllers asynchronously: the menu is refreshed on these events and on every open.
        for n in [Notification.Name.GCControllerDidConnect, .GCControllerDidDisconnect] {
            NotificationCenter.default.addObserver(forName: n, object: nil, queue: .main) { [weak self] _ in self?.updateMenu() }
        }
        maintain()
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.maintain() }
    }

    // The library was installed (installed), but after a game update the real library is back, or a library from
    // an earlier PoE2Pad version is in place: install again, at launch and once a minute. The menu and the icon
    // badge are refreshed too: the game can be updated, moved or deleted while PoE2Pad runs.
    var installed: Bool {
        get { UserDefaults.standard.bool(forKey: "installed") }
        set { UserDefaults.standard.set(newValue, forKey: "installed") }
    }
    func maintain() {
        if installed, [.original, .outdated].contains(Game.state) { try? Game.install() }
        if lastCheck.map({ Date().timeIntervalSince($0) > 86400 }) ?? true { checkUpdate(manual: false) }
        updateMenu()
    }

    // Automatic (at launch and once a day, from maintain): only a newer version shows, as the badge and the menu item.
    // Manual (the menu item): the menu, closed by the click, opens again with the check and then its result under the
    // item; the latest version and a failure are cleared once the menu is closed.
    var update = Update.idle, lastCheck: Date?
    let updateSession = URLSession(configuration: .ephemeral, delegate: NoRedirect(), delegateQueue: nil)
    func checkUpdate(manual: Bool) {
        if case .checking = update { return }
        let before = update
        lastCheck = Date()
        update = .checking
        updateMenu()
        var req = URLRequest(url: releasesLatest, timeoutInterval: 15)
        req.httpMethod = "HEAD"
        updateSession.dataTask(with: req) { [weak self] _, resp, err in onMain { [weak self] in
            guard let self else { return }
            let http = resp as? HTTPURLResponse
            let to = http?.value(forHTTPHeaderField: "Location").flatMap { URL(string: $0, relativeTo: releasesLatest) }?.absoluteURL
            if let to, to.lastPathComponent.hasPrefix("v") {
                let v = String(to.lastPathComponent.dropFirst())
                self.update = isNewer(v, than: appVersion) ? .available(version: v, page: to) : manual ? .latest : .idle
            } else if case .available = before {
                self.update = before  // a failed check keeps a version found earlier
            } else {
                self.update = manual ? .failed(err?.localizedDescription ?? String(format: L("GitHub answered %d"), http?.statusCode ?? 0)) : .idle
            }
            self.updateMenu()
        } }.resume()
    }
    @objc func updateAction() {
        if case .available(_, let page) = update { item.menu?.cancelTracking(); NSWorkspace.shared.open(page) } else { checkUpdate(manual: true) }
    }

    @objc func toggleInstall() {
        do {
            if Game.state == .current { try Game.uninstall(); installed = false }
            else { try Game.install(); installed = true }
        } catch {
            item.menu?.cancelTracking()  // the item keeps the menu open; the alert needs it closed
            let ns = error as NSError
            let denied = ns.code == NSFileWriteNoPermissionError || (ns.domain == NSPOSIXErrorDomain && [EPERM, EACCES].contains(Int32(ns.code)))
            let a = NSAlert()
            a.messageText = L("Could not change the game files")
            a.informativeText = denied
                ? L("macOS did not allow PoE2Pad to change the files of another app. Turn on PoE2Pad in System Settings: "
                    + "“Privacy & Security → App Management”, then try again.")
                : error.localizedDescription
            if denied { a.addButton(withTitle: L("Open Settings")); a.addButton(withTitle: L("Cancel")) }
            NSApp.activate(ignoringOtherApps: true)
            if a.runModal() == .alertFirstButtonReturn && denied {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AppBundles")!)
            }
        }
        updateMenu()
    }

    // For when the game is not found automatically or there are several copies.
    @objc func chooseGame() {
        let p = NSOpenPanel()
        p.message = L("Choose the Path of Exile 2 app")
        p.prompt = L("Choose")
        p.allowedContentTypes = [.application]
        p.directoryURL = Game.app?.deletingLastPathComponent() ?? URL(fileURLWithPath: "/Applications")
        NSApp.activate(ignoringOtherApps: true)
        guard p.runModal() == .OK, let url = p.url else { return }
        guard Game.supported(url) != nil else {
            let a = NSAlert()
            a.messageText = L("This version of the game is not supported")
            a.informativeText = String(format: L("“%@” has no libsteam_api.dylib library, which PoE2Pad uses to connect to the game."), url.lastPathComponent)
            a.runModal()
            return
        }
        UserDefaults.standard.set(url.path, forKey: "gameApp")
        updateMenu()
    }

    // Mode at game start (startGamepad; if missing, gamepadMode from earlier versions). The library reads it once
    // at game start; during the game the mode changes in the game options and the library writes it to gamepadMode.
    var startGamepad: Bool {
        let d = UserDefaults.standard
        return d.object(forKey: "startGamepad") as? Bool ?? d.object(forKey: "gamepadMode") as? Bool ?? true
    }
    var gamepadMode: Bool { UserDefaults.standard.object(forKey: "gamepadMode") as? Bool ?? true }
    var gameRunning: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: "com.GGG.PathOfExile2").isEmpty }
    var supportInstalled = false  // as of the last menu update
    // Known only while the game is running with the library installed.
    var liveMode: Bool? { gameRunning && supportInstalled ? gamepadMode : nil }
    // The model of each player's controller, one per line ("" for no player), written by the library to a file: writing
    // the preferences from the game process made the game crash.
    var players: [String] {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/PoE2Pad/players")
        guard let s = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return s.components(separatedBy: "\n").prefix(2).map { String($0) }
    }
    var coopActive: Bool { liveMode != nil && players.count == 2 && !players[1].isEmpty }
    var modeKey: String { "\(String(describing: liveMode))\(startGamepad)\(liveMode != nil ? players.joined(separator: "|") : "")" }
    // The library swaps the players' controllers when this counter changes.
    @objc func swapPlayers() {
        let d = UserDefaults.standard
        d.set(d.integer(forKey: "swapPlayers") + 1, forKey: "swapPlayers")
        d.synchronize()
    }

    @objc func toggleStart() {
        UserDefaults.standard.set(!startGamepad, forKey: "startGamepad")
        UserDefaults.standard.synchronize()
        updateMenu()
    }

    // The log is written by the library in the game (the "logging" preference, off by default).
    let logURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/PoE2Pad/gamepad.log")
    var logging: Bool { UserDefaults.standard.object(forKey: "logging") as? Bool ?? false }
    @objc func toggleLog() {
        UserDefaults.standard.set(!logging, forKey: "logging")
        UserDefaults.standard.synchronize()
        updateMenu()
    }
    @objc func showLog() {
        let dir = logURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: logURL.path) { NSWorkspace.shared.activateFileViewerSelecting([logURL]) }
        else { NSWorkspace.shared.open(dir) }
    }

    // An item of a submenu with a numeric preference (button icons, cursor): the value is in representedObject.
    @objc func setChoice(_ sender: NSMenuItem) {
        guard let key = choiceItems.first(where: { $0.0 === sender })?.1 else { return }
        UserDefaults.standard.set(Int(sender.representedObject as? String ?? "") ?? 0, forKey: key)
        UserDefaults.standard.synchronize()
        updateMenu()
    }

    // The titles change in place (updateMenu): the menu keeps its items and stays open.
    @objc func setLang(_ sender: NSMenuItem) {
        let code = sender.representedObject as? String
        UserDefaults.standard.set(code, forKey: "language")
        setLanguage(code)
        updateMenu()
    }

    // The menu is built once and its items are updated in place: a recreated menu would close if it were open.
    var startItem: NSMenuItem!, liveItem: NSMenuItem!, logItem: NSMenuItem!, gameItem: NSMenuItem!, installItem: NSMenuItem!, updateItem: NSMenuItem!, quitItem: NSMenuItem!
    var stayItems = [NSMenuItem]()  // items that keep the menu open (StayOpenItemView)
    var fixedTitles = [(NSMenuItem, String)]()  // items whose title is a fixed string, set in the current language
    func fixed(_ it: NSMenuItem, _ key: String) -> NSMenuItem { fixedTitles.append((it, key)); return it }
    func stay(_ it: NSMenuItem) -> NSMenuItem { _ = StayOpenItemView(it); stayItems.append(it); return it }
    var padItems = [NSMenuItem]()  // controller rows at the top of the menu
    var padCount = 0  // connected controllers, as of the last menu update
    var swapItem: NSMenuItem!, swapSeparator: NSMenuItem!  // shown in local co-op only
    var shownKey: String?
    var choiceItems = [(NSMenuItem, String)](), langItems = [NSMenuItem]()  // choiceItems: (item, preference key)
    func updateMenu() {
        if item.menu == nil { buildMenu() }
        let st = Game.state
        supportInstalled = st == .current || st == .outdated
        shownKey = modeKey
        let live = liveMode
        let shown = live ?? startGamepad  // the mode in the game, or the start mode when the game is not running
        let stateText = L([.noGame: "Path of Exile 2 not found", .original: "Game support: not installed",
                           .current: "Game support: installed", .outdated: "Game support: previous version"][st]!)
        // Action needed: install, update, or choose the game; otherwise a newer PoE2Pad.
        var badge = [.noGame: "questionmark", .original: "arrow.down", .outdated: "arrow.clockwise"][st]
        let modeText = shown ? L("PoE2Pad: controller in game") : L("PoE2Pad: mouse and keyboard")
        var why = stateText  // what the badge is for
        if badge == nil, case .available(let v, _) = update { badge = "arrow.up"; why = String(format: L("PoE2Pad %@ is available"), v) }
        item.button?.title = ""
        item.button?.image = barIcon(gamepad: shown, badge: badge)
        item.button?.toolTip = badge == nil ? modeText : modeText + "\n" + why
        item.button?.setAccessibilityLabel(badge == nil ? modeText : modeText + ". " + why)
        updatePadItems()
        startItem.state = startGamepad ? .on : .off
        liveItem.title = live == true ? L("In game now: controller") : L("In game now: mouse and keyboard")
        liveItem.isHidden = live == nil
        // Local co-op: swap the players' controllers; one player in controller mode: move to the next controller.
        let canSwitch = coopActive || (live == true && padCount >= 2)
        swapItem.title = L(coopActive ? "Swap Players' Controllers" : "Switch Controller")
        swapItem.isHidden = !canSwitch
        swapSeparator.isHidden = !canSwitch
        logItem.state = logging ? .on : .off
        for (it, key) in choiceItems {
            let cur = String(UserDefaults.standard.integer(forKey: key))
            it.state = (it.representedObject as? String) == cur ? .on : .off
        }
        let lang = UserDefaults.standard.string(forKey: "language")
        for it in langItems { it.state = (it.representedObject as? String) == lang ? .on : .off }
        gameItem.title = stateText
        let loc = Game.app.map { ($0.path as NSString).abbreviatingWithTildeInPath }  // path of the selected game
        gameItem.toolTip = loc
        if #available(macOS 14.4, *) { gameItem.subtitle = loc }
        installItem.title = L(st == .current ? "Remove from Game" : st == .outdated ? "Update in Game" : "Install in Game")
        installItem.isHidden = st == .noGame
        var title = L("Check for Updates…"), note: String? = String(format: L("Version %@"), appVersion)  // under the title
        switch update {
        case .idle: break
        case .checking: note = L("Checking…")
        case .latest: note = String(format: L("Latest version: %@"), appVersion)
        case .failed(let why): note = L("Could not check: ") + why
        case .available(let v, _): title = String(format: L("Download Version %@…"), v)
        }
        updateItem.title = title
        if case .checking = update { updateItem.action = nil } else { updateItem.action = #selector(updateAction) }  // disabled while checking
        (updateItem.view as? StayOpenItemView)?.note = note
        for (it, key) in fixedTitles where it.title != L(key) { it.title = L(key) }
        for it in stayItems { (it.view as? StayOpenItemView)?.sync() }
    }

    func buildMenu() {
        choiceItems = []; langItems = []; padItems = []; stayItems = []; fixedTitles = []
        let m = NSMenu()
        m.addItem(.separator())  // the controller rows go above it (updatePadItems)
        swapItem = NSMenuItem(title: L("Swap Players' Controllers"), action: #selector(swapPlayers), keyEquivalent: "")
        swapItem.target = self
        m.addItem(stay(swapItem))
        swapSeparator = .separator()
        m.addItem(swapSeparator)
        startItem = fixed(NSMenuItem(title: "", action: #selector(toggleStart), keyEquivalent: ""), "Controller at Game Start")
        startItem.target = self
        m.addItem(stay(startItem))
        liveItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        m.addItem(liveItem)
        func choice(_ title: String, _ key: String, _ options: [(String, String)]) {
            let ct = fixed(NSMenuItem(title: "", action: nil, keyEquivalent: ""), title)
            let sub = NSMenu()
            for (v, name) in options {
                let it = fixed(NSMenuItem(title: "", action: #selector(setChoice(_:)), keyEquivalent: ""), name)
                it.target = self; it.representedObject = v
                sub.addItem(stay(it))
                choiceItems.append((it, key))
            }
            ct.submenu = sub
            m.addItem(ct)
        }
        choice("Button Icons", "glyphType", [("0", "Auto"), ("1", "Xbox"), ("2", "PlayStation")])
        choice("Cursor in Controller Mode", "cursorMode",
               [("0", "Hide"), ("1", "Hide When the Mouse Is Idle for 5 Seconds"), ("2", "Show")])
        // One language per translation folder in the app, each named in its own language.
        let lt = fixed(NSMenuItem(title: "", action: nil, keyEquivalent: ""), "Language")
        let lsub = NSMenu()
        let codes = Bundle.main.localizations.filter { $0 != "Base" }
        func native(_ c: String) -> String {
            Locale(identifier: c).localizedString(forLanguageCode: c)?.capitalized(with: Locale(identifier: c)) ?? c
        }
        let entries: [(String?, String)] = [(nil, "System")] + codes.map { (Optional($0), native($0)) }.sorted { $0.1 < $1.1 }
        for (code, name) in entries {
            // "System" follows the menu language; the languages are named in their own
            let it = code == nil ? fixed(NSMenuItem(title: "", action: #selector(setLang(_:)), keyEquivalent: ""), name)
                                 : NSMenuItem(title: name, action: #selector(setLang(_:)), keyEquivalent: "")
            it.target = self; it.representedObject = code
            lsub.addItem(stay(it))
            langItems.append(it)
        }
        lt.submenu = lsub
        m.addItem(lt)
        m.addItem(.separator())
        gameItem = m.addItem(withTitle: "", action: nil, keyEquivalent: "")
        installItem = NSMenuItem(title: "", action: #selector(toggleInstall), keyEquivalent: "")
        installItem.target = self
        m.addItem(stay(installItem))
        let choose = fixed(NSMenuItem(title: "", action: #selector(chooseGame), keyEquivalent: ""), "Choose Game…")
        choose.target = self
        m.addItem(choose)
        m.addItem(.separator())
        logItem = fixed(NSMenuItem(title: "", action: #selector(toggleLog), keyEquivalent: ""), "Keep Log")
        logItem.target = self
        m.addItem(stay(logItem))
        let show = fixed(NSMenuItem(title: "", action: #selector(showLog), keyEquivalent: ""), "Show Log")
        show.target = self
        m.addItem(show)
        m.addItem(.separator())
        updateItem = NSMenuItem(title: "", action: #selector(updateAction), keyEquivalent: "")
        updateItem.target = self
        m.addItem(stay(updateItem))
        m.addItem(.separator())
        quitItem = fixed(NSMenuItem(title: "", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"), "Quit")
        keepStateColumn(quitItem)
        m.addItem(quitItem)
        m.delegate = self
        item.menu = m
        m.update()  // validates the new items: an item without an action is disabled
    }

    func menuWillOpen(_ menu: NSMenu) { updateMenu() }
    func menuDidClose(_ menu: NSMenu) {  // a shown result of a manual check is not kept
        switch update { case .latest, .failed: update = .idle; updateMenu(); default: break }
    }
}

setLanguage(UserDefaults.standard.string(forKey: "language"))

// Without the menu: PoE2Pad --install | --uninstall (used by build.sh install).
if let cmd = CommandLine.arguments.dropFirst().first, cmd == "--install" || cmd == "--uninstall" {
    do {
        if cmd == "--install" { try Game.install() } else { try Game.uninstall() }
        UserDefaults.standard.set(cmd == "--install", forKey: "installed")
        print(L(cmd == "--install" ? "Installed into" : "Removed from"), Game.frameworks?.path ?? "?")
        exit(0)
    } catch {
        FileHandle.standardError.write(Data((String(format: L("Error: %@"), error.localizedDescription) + "\n").utf8))
        exit(1)
    }
}

let app = NSApplication.shared
let delegate = Pad()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
