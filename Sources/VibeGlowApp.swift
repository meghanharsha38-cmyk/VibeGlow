import Cocoa
import Combine
import SwiftUI

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    private let engine = MusicEngine()
    private var overlayWindow: OverlayWindow?
    private var dashboardWindow: NSWindow?
    private var statusItem: NSStatusItem?
    private var cancellables = Set<AnyCancellable>()
    private var globalMonitor: Any?
    private var localMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)

        setupMainMenu()
        setupOverlayWindow()
        setupDashboardWindow()
        setupStatusBar()
        setupActivityMonitors()
        bindEngineUpdates()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        showDashboard()
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "About VibeGlow", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: ""))
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: "Hide VibeGlow", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h"))
        let hideOthers = NSMenuItem(title: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(hideOthers)
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(title: "Quit VibeGlow", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let windowMenuItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(NSMenuItem(title: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        windowMenu.addItem(NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"))
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        NSApp.mainMenu = mainMenu
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showDashboard()
        return true
    }

    // MARK: - Window Setup

    private func setupOverlayWindow() {
        let screenFrame = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let window = OverlayWindow(
            contentRect: screenFrame,
            styleMask: [.borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.engine = engine
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.level = .statusBar
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let hosting = NSHostingView(rootView: OverlayRootView(engine: engine))
        hosting.sizingOptions = []
        window.contentView = hosting
        window.setFrame(screenFrame, display: true)
        window.orderFrontRegardless()
        overlayWindow = window
    }

    private func setupDashboardWindow() {
        let rect = NSRect(x: 0, y: 0, width: 860, height: 610)
        let window = NSWindow(
            contentRect: rect,
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "VibeGlow"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.appearance = NSAppearance(named: .darkAqua)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.managed, .fullScreenAuxiliary]
        window.level = engine.isPinned ? .floating : .normal
        window.center()
        window.contentView = NSHostingView(rootView: DashboardView(engine: engine))
        dashboardWindow = window
    }

    @objc private func showDashboard() {
        NSApp.activate(ignoringOtherApps: true)
        dashboardWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func handleScreenChange() {
        let targetScreen = dashboardWindow?.screen ?? overlayWindow?.screen ?? NSScreen.main ?? NSScreen.screens.first
        guard let screenFrame = targetScreen?.frame else { return }
        overlayWindow?.setFrame(screenFrame, display: true)
    }

    private func bindEngineUpdates() {
        engine.$isScreenSaverMode
            .receive(on: RunLoop.main)
            .sink { [weak self] isSaver in
                guard let self, let overlay = self.overlayWindow else { return }
                let targetScreen = self.dashboardWindow?.screen ?? overlay.screen ?? NSScreen.main ?? NSScreen.screens.first
                if let screenFrame = targetScreen?.frame {
                    overlay.setFrame(screenFrame, display: true)
                }
                overlay.ignoresMouseEvents = !isSaver
                if isSaver {
                    overlay.level = .screenSaver
                    overlay.makeKeyAndOrderFront(nil)
                    NSApp.activate(ignoringOtherApps: true)
                } else {
                    overlay.level = .statusBar
                    overlay.orderFrontRegardless()
                }
                self.rebuildStatusMenu()
            }
            .store(in: &cancellables)

        engine.$isPinned
            .receive(on: RunLoop.main)
            .sink { [weak self] pinned in
                self?.dashboardWindow?.level = pinned ? .floating : .normal
            }
            .store(in: &cancellables)

        Publishers.CombineLatest4(
            engine.$currentTrack,
            engine.$currentStyle,
            engine.$autoTenglish,
            engine.$syncOffset
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] _, _, _, _ in
            self?.rebuildStatusMenu()
        }
        .store(in: &cancellables)

        Publishers.CombineLatest(engine.$showGlow, engine.$showLyrics)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in
                self?.rebuildStatusMenu()
            }
            .store(in: &cancellables)

        Publishers.CombineLatest(engine.$showDesktopClock, engine.$duetLeadMode)
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _ in
                self?.rebuildStatusMenu()
            }
            .store(in: &cancellables)
    }

    private func setupActivityMonitors() {
        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDown, .rightMouseDown, .keyDown, .scrollWheel]
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.engine.registerUserInteraction()
            }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { [weak self] event in
            Task { @MainActor [weak self] in
                self?.engine.registerUserInteraction()
            }
            return event
        }
    }

    // MARK: - NSStatusBar

    private func setupStatusBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "✨"
        statusItem = item
        rebuildStatusMenu()
    }

    private func rebuildStatusMenu() {
        let menu = NSMenu()

        if let track = engine.currentTrack {
            let statusLine = "\(track.isPlaying ? "♫" : "❚❚") \(track.title) — \(track.artist)"
            let trackItem = NSMenuItem(title: statusLine, action: nil, keyEquivalent: "")
            trackItem.isEnabled = false
            menu.addItem(trackItem)
            menu.addItem(.separator())
        } else {
            let idleItem = NSMenuItem(title: "No active playback", action: nil, keyEquivalent: "")
            idleItem.isEnabled = false
            menu.addItem(idleItem)
            menu.addItem(.separator())
        }

        let openItem = NSMenuItem(title: "Open Dashboard", action: #selector(showDashboard), keyEquivalent: "d")
        openItem.target = self
        menu.addItem(openItem)

        let saverTitle = engine.isScreenSaverMode ? "Exit Screen Saver" : "Screen Saver Mode"
        let saverItem = NSMenuItem(title: saverTitle, action: #selector(toggleScreenSaverFromMenu), keyEquivalent: "s")
        saverItem.target = self
        menu.addItem(saverItem)

        menu.addItem(.separator())

        // Styles Submenu
        let styleParent = NSMenuItem(title: "Lyric Style (\(engine.currentStyle.rawValue))", action: nil, keyEquivalent: "")
        let styleSubmenu = NSMenu()
        for style in LyricStyle.allCases {
            let styleItem = NSMenuItem(title: style.rawValue, action: #selector(selectStyleFromMenu(_:)), keyEquivalent: "")
            styleItem.target = self
            styleItem.representedObject = style.rawValue
            styleItem.state = (style == engine.currentStyle) ? .on : .off
            styleSubmenu.addItem(styleItem)
        }
        styleParent.submenu = styleSubmenu
        menu.addItem(styleParent)

        let voiceItem = NSMenuItem(
            title: "Voice: \(engine.duetLeadMode.rawValue)",
            action: #selector(cycleDuetVoiceFromMenu),
            keyEquivalent: "v"
        )
        voiceItem.target = self
        menu.addItem(voiceItem)

        let tenglishItem = NSMenuItem(title: "Tenglish / Hinglish Transliteration", action: #selector(toggleTenglishFromMenu), keyEquivalent: "t")
        tenglishItem.target = self
        tenglishItem.state = engine.autoTenglish ? .on : .off
        menu.addItem(tenglishItem)

        let glowItem = NSMenuItem(title: "Screen Edge Glow", action: #selector(toggleGlowFromMenu), keyEquivalent: "g")
        glowItem.target = self
        glowItem.state = engine.showGlow ? .on : .off
        menu.addItem(glowItem)

        let lyricsItem = NSMenuItem(title: "Lyrics Overlay", action: #selector(toggleLyricsFromMenu), keyEquivalent: "l")
        lyricsItem.target = self
        lyricsItem.state = engine.showLyrics ? .on : .off
        menu.addItem(lyricsItem)

        let clockItem = NSMenuItem(title: "Desktop Clock", action: #selector(toggleDesktopClockFromMenu), keyEquivalent: "k")
        clockItem.target = self
        clockItem.state = engine.showDesktopClock ? .on : .off
        menu.addItem(clockItem)

        menu.addItem(.separator())

        let offsetDisplay = String(format: "Sync Offset (%+.1fs)", engine.syncOffset)
        let offsetHeader = NSMenuItem(title: offsetDisplay, action: nil, keyEquivalent: "")
        offsetHeader.isEnabled = false
        menu.addItem(offsetHeader)

        let nudgeBack = NSMenuItem(title: "Nudge Sync -0.2s", action: #selector(nudgeSyncBack), keyEquivalent: "[")
        nudgeBack.target = self
        menu.addItem(nudgeBack)

        let nudgeForward = NSMenuItem(title: "Nudge Sync +0.2s", action: #selector(nudgeSyncForward), keyEquivalent: "]")
        nudgeForward.target = self
        menu.addItem(nudgeForward)

        let resetSync = NSMenuItem(title: "Reset Sync (0.0s)", action: #selector(resetSyncOffset), keyEquivalent: "")
        resetSync.target = self
        menu.addItem(resetSync)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "Quit VibeGlow", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    @objc private func toggleScreenSaverFromMenu() {
        engine.toggleScreenSaver()
    }

    @objc private func selectStyleFromMenu(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let style = LyricStyle(rawValue: raw) else { return }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
            engine.currentStyle = style
        }
    }

    @objc private func cycleDuetVoiceFromMenu() {
        engine.cycleDuetLeadMode()
    }

    @objc private func toggleTenglishFromMenu() {
        engine.autoTenglish.toggle()
    }

    @objc private func toggleGlowFromMenu() {
        engine.showGlow.toggle()
    }

    @objc private func toggleLyricsFromMenu() {
        engine.showLyrics.toggle()
    }

    @objc private func toggleDesktopClockFromMenu() {
        engine.showDesktopClock.toggle()
    }

    @objc private func nudgeSyncBack() {
        engine.nudgeSyncOffset(-0.2)
    }

    @objc private func nudgeSyncForward() {
        engine.nudgeSyncOffset(0.2)
    }

    @objc private func resetSyncOffset() {
        engine.syncOffset = 0.0
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}

// MARK: - Borderless Overlay NSWindow

final class OverlayWindow: NSWindow {
    weak var engine: MusicEngine?

    override var canBecomeKey: Bool {
        engine?.isScreenSaverMode ?? false
    }

    override var canBecomeMain: Bool {
        false
    }

    override func keyDown(with event: NSEvent) {
        if let engine, engine.isScreenSaverMode {
            engine.exitScreenSaver()
            return
        }
        super.keyDown(with: event)
    }
}

// MARK: - Overlay Root View

struct OverlayRootView: View {
    @ObservedObject var engine: MusicEngine

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if engine.isScreenSaverMode {
                    ScreenSaverView(engine: engine)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .transition(.opacity)
                } else {
                    if engine.showLyrics,
                       let track = engine.currentTrack,
                       track.isPlaying,
                       !engine.lyrics.isEmpty {
                        if engine.currentStyle == .depthRush || engine.currentStyle == .constellation || engine.currentStyle == .web || engine.currentStyle == .animeDuet {
                            OverlayLyricStageView(engine: engine, clock: engine.clock, track: track)
                                .frame(width: geo.size.width, height: geo.size.height)
                                .ignoresSafeArea()
                                .allowsHitTesting(false)
                        } else {
                            OverlayLyricStageView(engine: engine, clock: engine.clock, track: track)
                                .frame(maxWidth: geo.size.width * 0.9, maxHeight: 440)
                                .allowsHitTesting(false)
                        }
                    }

                    if engine.showDesktopClock {
                        VStack {
                            MinimalLockClockView(isCompact: true)
                                .padding(.top, 46)
                            Spacer()
                        }
                        .frame(width: geo.size.width, height: geo.size.height)
                        .allowsHitTesting(false)
                        .zIndex(15)
                    }
                }

                if engine.showGlow {
                    ScreenEdgeGlowView(colors: engine.glowColors, isScreenSaver: engine.isScreenSaverMode)
                        .frame(width: geo.size.width, height: geo.size.height)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: engine.isScreenSaverMode)
    }
}

// MARK: - Isolated Lyric Clock Leaf Views (Zero Chrome Rebuilds)

struct OverlayLyricStageView: View {
    @ObservedObject var engine: MusicEngine
    @ObservedObject var clock: LyricClock
    let track: NowPlayingTrack

    var body: some View {
        let count = engine.lyrics.count
        if count > 0 {
            let idx = min(max(0, clock.currentLineIndex), count - 1)
            let prevLine = idx > 0 ? engine.lyrics[idx - 1] : nil
            let nextLine = idx + 1 < count ? engine.lyrics[idx + 1] : nil

            LyricStageView(
                style: engine.currentStyle,
                line: engine.lyrics[idx],
                previousLine: prevLine,
                nextLine: nextLine,
                allLyrics: engine.lyrics,
                currentLineIndex: idx,
                wordProgress: clock.wordProgress,
                glowColors: engine.glowColors,
                fontScale: engine.fontScale,
                track: track,
                artworkImage: engine.artworkImage,
                isPreview: false,
                duetLeadMode: engine.duetLeadMode
            )
        }
    }
}

struct ScreenSaverLyricStageView: View {
    @ObservedObject var engine: MusicEngine
    @ObservedObject var clock: LyricClock

    var body: some View {
        if engine.lyrics.isEmpty {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let activeLyrics = MusicEngine.sampleLyrics
                let idx = Int(now / 4.0) % activeLyrics.count
                let prevLine = idx > 0 ? activeLyrics[idx - 1] : nil
                let nextLine = idx + 1 < activeLyrics.count ? activeLyrics[idx + 1] : nil
                let progress = now.truncatingRemainder(dividingBy: 4.0) / 4.0

                LyricStageView(
                    style: engine.currentStyle,
                    line: activeLyrics[idx],
                    previousLine: prevLine,
                    nextLine: nextLine,
                    allLyrics: activeLyrics,
                    currentLineIndex: idx,
                    wordProgress: progress,
                    glowColors: engine.glowColors,
                    fontScale: engine.fontScale,
                    track: engine.currentTrack,
                    artworkImage: engine.artworkImage,
                    isPreview: false,
                    duetLeadMode: engine.duetLeadMode
                )
            }
        } else {
            let count = engine.lyrics.count
            let idx = min(max(0, clock.currentLineIndex), count - 1)
            let prevLine = idx > 0 ? engine.lyrics[idx - 1] : nil
            let nextLine = idx + 1 < count ? engine.lyrics[idx + 1] : nil

            LyricStageView(
                style: engine.currentStyle,
                line: engine.lyrics[idx],
                previousLine: prevLine,
                nextLine: nextLine,
                allLyrics: engine.lyrics,
                currentLineIndex: idx,
                wordProgress: clock.wordProgress,
                glowColors: engine.glowColors,
                fontScale: engine.fontScale,
                track: engine.currentTrack,
                artworkImage: engine.artworkImage,
                isPreview: false,
                duetLeadMode: engine.duetLeadMode
            )
        }
    }
}

struct ScreenSaverProgressBar: View {
    @ObservedObject var clock: LyricClock
    let duration: TimeInterval
    let glowColors: [Color]

    var body: some View {
        let safeDuration = max(1, duration)
        let position = min(safeDuration, max(0, clock.trackPosition))
        let progress = position / safeDuration

        VStack(spacing: 4) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.16)).frame(height: 4)
                    Capsule()
                        .fill(LinearGradient(colors: glowColors, startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(4, geo.size.width * progress), height: 4)
                }
            }
            .frame(height: 4)

            HStack {
                Text(formatTimestamp(position))
                Spacer()
                Text(formatTimestamp(safeDuration))
            }
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundStyle(.white.opacity(0.55))
        }
    }

    private func formatTimestamp(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

struct DashboardPreviewStageView: View {
    @ObservedObject var engine: MusicEngine
    @ObservedObject var clock: LyricClock

    var body: some View {
        if engine.lyrics.isEmpty {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                let activeLyrics = MusicEngine.sampleLyrics
                let idx = Int(now / 3.6) % activeLyrics.count
                let prev = idx > 0 ? activeLyrics[idx - 1] : nil
                let next = idx + 1 < activeLyrics.count ? activeLyrics[idx + 1] : nil
                let progress = now.truncatingRemainder(dividingBy: 3.6) / 3.6

                LyricStageView(
                    style: engine.currentStyle,
                    line: activeLyrics[idx],
                    previousLine: prev,
                    nextLine: next,
                    allLyrics: activeLyrics,
                    currentLineIndex: idx,
                    wordProgress: progress,
                    glowColors: engine.glowColors,
                    fontScale: engine.fontScale,
                    track: engine.currentTrack,
                    artworkImage: engine.artworkImage,
                    isPreview: true,
                    duetLeadMode: engine.duetLeadMode
                )
            }
        } else {
            let count = engine.lyrics.count
            let idx = min(max(0, clock.currentLineIndex), count - 1)
            let prev = idx > 0 ? engine.lyrics[idx - 1] : nil
            let next = idx + 1 < count ? engine.lyrics[idx + 1] : nil

            LyricStageView(
                style: engine.currentStyle,
                line: engine.lyrics[idx],
                previousLine: prev,
                nextLine: next,
                allLyrics: engine.lyrics,
                currentLineIndex: idx,
                wordProgress: clock.wordProgress,
                glowColors: engine.glowColors,
                fontScale: engine.fontScale,
                track: engine.currentTrack,
                artworkImage: engine.artworkImage,
                isPreview: true,
                duetLeadMode: engine.duetLeadMode
            )
        }
    }
}

// MARK: - Screen-Edge Luminous Glow

struct ScreenEdgeGlowView: View {
    let colors: [Color]
    let isScreenSaver: Bool

    var body: some View {
        EdgeGlowLayerView(colors: colors, isScreenSaver: isScreenSaver)
            .ignoresSafeArea()
            .allowsHitTesting(false)
    }
}

private struct EdgeGlowLayerView: NSViewRepresentable {
    let colors: [Color]
    let isScreenSaver: Bool

    func makeNSView(context: Context) -> EdgeGlowNSView {
        let view = EdgeGlowNSView()
        view.update(colors: colors, isScreenSaver: isScreenSaver)
        return view
    }

    func updateNSView(_ nsView: EdgeGlowNSView, context: Context) {
        nsView.update(colors: colors, isScreenSaver: isScreenSaver)
    }
}

private final class EdgeGlowNSView: NSView {
    private let outerContainer = CALayer()
    private let outerGradient = CAGradientLayer()
    private let outerMask = CALayer()
    private let outerStrokes: [(layer: CAShapeLayer, lightWidth: CGFloat, saverWidth: CGFloat, alpha: CGFloat)] = [
        (CAShapeLayer(), 34, 42, 0.10),
        (CAShapeLayer(), 24, 30, 0.18),
        (CAShapeLayer(), 15, 20, 0.30),
        (CAShapeLayer(), 8, 11, 0.45)
    ]

    private let innerContainer = CALayer()
    private let innerGradient = CAGradientLayer()
    private let innerRimMask = CAShapeLayer()

    private var isConfigured = false
    private var currentScreenSaver = false
    private var lastBounds: CGRect = .zero

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layerContentsRedrawPolicy = .duringViewResize
        setupLayersIfNeeded()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        layerContentsRedrawPolicy = .duringViewResize
        setupLayersIfNeeded()
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        nil
    }

    private func setupLayersIfNeeded() {
        guard !isConfigured else { return }
        wantsLayer = true
        guard let root = layer else { return }
        isConfigured = true

        outerGradient.type = .conic
        outerGradient.startPoint = CGPoint(x: 0.5, y: 0.5)
        outerGradient.endPoint = CGPoint(x: 0.5, y: 0.0)
        outerContainer.addSublayer(outerGradient)

        for entry in outerStrokes {
            entry.layer.fillColor = nil
            entry.layer.strokeColor = NSColor.white.withAlphaComponent(entry.alpha).cgColor
            outerMask.addSublayer(entry.layer)
        }
        outerContainer.mask = outerMask

        innerGradient.type = .conic
        innerGradient.startPoint = CGPoint(x: 0.5, y: 0.5)
        innerGradient.endPoint = CGPoint(x: 0.5, y: 0.0)
        innerContainer.addSublayer(innerGradient)

        innerRimMask.fillColor = nil
        innerRimMask.strokeColor = NSColor.white.withAlphaComponent(0.82).cgColor
        innerRimMask.lineWidth = 2.5
        innerContainer.mask = innerRimMask

        root.addSublayer(outerContainer)
        root.addSublayer(innerContainer)

        attachSpin(to: outerGradient)
        attachSpin(to: innerGradient)
    }

    private func attachSpin(to gradient: CAGradientLayer) {
        let spin = CABasicAnimation(keyPath: "transform.rotation.z")
        spin.fromValue = 0.0
        spin.toValue = Double.pi * 2.0
        spin.duration = 12.8
        spin.repeatCount = .infinity
        spin.isRemovedOnCompletion = false
        gradient.add(spin, forKey: "edgeGlowSpin")
    }

    func update(colors: [Color], isScreenSaver: Bool) {
        setupLayersIfNeeded()
        let resolved = colors.isEmpty ? GlowPalette.curated[0].colors : colors
        let loop = resolved + [resolved[0]]
        let cgColors: [CGColor] = loop.map {
            NSColor($0).usingColorSpace(.sRGB)?.cgColor ?? NSColor($0).cgColor
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        outerGradient.colors = cgColors
        innerGradient.colors = cgColors
        outerContainer.opacity = isScreenSaver ? 0.85 : 0.65
        innerContainer.opacity = 0.82
        if currentScreenSaver != isScreenSaver {
            currentScreenSaver = isScreenSaver
            lastBounds = .zero
        }
        CATransaction.commit()
        needsLayout = true
    }

    override func layout() {
        super.layout()
        setupLayersIfNeeded()
        guard bounds.width > 1, bounds.height > 1 else { return }
        if lastBounds == bounds { return }
        lastBounds = bounds

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let diag = ceil(hypot(bounds.width, bounds.height))
        let squareBounds = CGRect(x: 0, y: 0, width: diag, height: diag)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)

        outerContainer.frame = bounds
        outerMask.frame = bounds
        outerGradient.bounds = squareBounds
        outerGradient.position = center

        innerContainer.frame = bounds
        innerGradient.bounds = squareBounds
        innerGradient.position = center

        let cornerRadius: CGFloat = currentScreenSaver ? 16 : 20
        let innerWidth: CGFloat = 2.5

        for entry in outerStrokes {
            let w = currentScreenSaver ? entry.saverWidth : entry.lightWidth
            entry.layer.frame = bounds
            entry.layer.lineWidth = w
            entry.layer.path = CGPath(
                roundedRect: bounds.insetBy(dx: w * 0.5, dy: w * 0.5),
                cornerWidth: cornerRadius,
                cornerHeight: cornerRadius,
                transform: nil
            )
        }

        innerRimMask.frame = bounds
        innerRimMask.path = CGPath(
            roundedRect: bounds.insetBy(dx: innerWidth * 0.5, dy: innerWidth * 0.5),
            cornerWidth: cornerRadius,
            cornerHeight: cornerRadius,
            transform: nil
        )

        CATransaction.commit()
    }
}

// MARK: - Minimal Lock-Screen Clock

struct MinimalLockClockView: View {
    let isCompact: Bool

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { clockTimeline in
            let now = clockTimeline.date
            VStack(spacing: isCompact ? 1 : 2) {
                Text(dateString(now).uppercased())
                    .font(.system(size: isCompact ? 11 : 16, weight: .semibold, design: .rounded))
                    .tracking(isCompact ? 1.6 : 2.2)
                    .foregroundStyle(.white.opacity(isCompact ? 0.70 : 0.78))

                Text(timeString(now))
                    .font(.system(size: isCompact ? 36 : 76, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(isCompact ? 0.88 : 0.96))
                    .shadow(color: .black.opacity(0.55), radius: isCompact ? 8 : 16, y: 3)
            }
        }
    }

    private func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "EEE d MMM"
        return f.string(from: date)
    }

    private func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }
}

// MARK: - Full-Screen Screen Saver View

struct ScreenSaverBackgroundLayer: View {
    let artworkImage: NSImage?
    let glowColors: [Color]

    var body: some View {
        GeometryReader { bgGeo in
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let kenBurnsScale = 1.14 + sin(t * 0.12) * 0.06
                let kenBurnsX = sin(t * 0.08) * 28.0
                let kenBurnsY = cos(t * 0.07) * 20.0

                Group {
                    if let art = artworkImage {
                        Image(nsImage: art)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: bgGeo.size.width, height: bgGeo.size.height)
                            .scaleEffect(kenBurnsScale)
                            .offset(x: kenBurnsX, y: kenBurnsY)
                            .blur(radius: 12)
                    } else {
                        LinearGradient(
                            colors: glowColors + [.black],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .frame(width: bgGeo.size.width, height: bgGeo.size.height)
                        .scaleEffect(kenBurnsScale)
                    }
                }
                .frame(width: bgGeo.size.width, height: bgGeo.size.height)
                .clipped()
            }
        }
        .ignoresSafeArea()
    }
}

struct ScreenSaverView: View {
    @ObservedObject var engine: MusicEngine
    @State private var isArtDocked = false
    @State private var isSideControlsOpen = false
    @State private var showMiniPlayer = false
    @State private var artDockTask: Task<Void, Never>?

    private var trackIdentity: String {
        guard let t = engine.currentTrack else { return "idle" }
        return "\(t.artist)::\(t.title)"
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Ken Burns softly blurred album art background (locked strictly to screen bounds)
                ScreenSaverBackgroundLayer(artworkImage: engine.artworkImage, glowColors: engine.glowColors)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()

                // Soft dark atmospheric gradient overlay
                Color.black.opacity(0.32)
                    .frame(width: geo.size.width, height: geo.size.height)
                RadialGradient(
                    colors: [Color.black.opacity(0.08), Color.black.opacity(0.45)],
                    center: .center,
                    startRadius: 140,
                    endRadius: 960
                )
                .frame(width: geo.size.width, height: geo.size.height)

                // Tap anywhere outside mini-player & docked artwork to wake
                Color.clear
                    .frame(width: geo.size.width, height: geo.size.height)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        engine.exitScreenSaver()
                    }

                // Always-visible top lock-screen Date & Time clock
                VStack {
                    MinimalLockClockView(isCompact: false)
                        .padding(.top, 54)
                    Spacer()
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .allowsHitTesting(false)
                .zIndex(20)

                // Depth Rush, Constellation, Web & Anime Duet span full screen; all other styles stay centered
                if engine.showLyrics {
                    if engine.currentStyle == .depthRush || engine.currentStyle == .constellation || engine.currentStyle == .web || engine.currentStyle == .animeDuet {
                        ScreenSaverLyricStageView(engine: engine, clock: engine.clock)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .allowsHitTesting(false)
                            .zIndex(10)
                    } else {
                        ScreenSaverLyricStageView(engine: engine, clock: engine.clock)
                            .frame(maxWidth: geo.size.width * 0.9, maxHeight: 440)
                            .allowsHitTesting(false)
                            .zIndex(10)
                    }
                }

                // Animated Album Art Photo Frame (190x190 center showcase -> clickable bottom-right dock with song controls)
                let frameSize: CGFloat = isArtDocked ? 58 : 190
                let cornerRadius: CGFloat = isArtDocked ? 14 : 22

                VStack {
                    if isArtDocked {
                        Spacer()
                    }
                    HStack {
                        if isArtDocked {
                            Spacer()
                        }

                        if isArtDocked {
                            HStack(spacing: isSideControlsOpen ? 10 : 0) {
                                Button {
                                    withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                                        isSideControlsOpen.toggle()
                                    }
                                } label: {
                                    ZStack(alignment: .bottomTrailing) {
                                        Group {
                                            if let art = engine.artworkImage {
                                                Image(nsImage: art)
                                                    .resizable()
                                                    .aspectRatio(contentMode: .fill)
                                            } else {
                                                ZStack {
                                                    LinearGradient(colors: engine.glowColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                                                    Image(systemName: "music.note")
                                                        .font(.system(size: 20, weight: .semibold))
                                                        .foregroundStyle(.white.opacity(0.9))
                                                }
                                            }
                                        }
                                        .frame(width: frameSize, height: frameSize)
                                        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))

                                        Image(systemName: isSideControlsOpen ? "chevron.right.circle.fill" : "music.note.list")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(.white)
                                            .padding(3)
                                            .background(Circle().fill(.black.opacity(0.65)))
                                            .padding(3)
                                    }
                                    .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                                }
                                .buttonStyle(.plain)
                                .help(isSideControlsOpen ? "Collapse track controls" : "Click to control / change songs")

                                if isSideControlsOpen {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(engine.currentTrack?.title ?? "Ready for Music")
                                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                            .lineLimit(1)

                                        Text(engine.currentTrack?.artist ?? "Spotify / Apple Music")
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(.white.opacity(0.70))
                                            .lineLimit(1)

                                        HStack(spacing: 12) {
                                            Button {
                                                engine.previousTrack()
                                            } label: {
                                                Image(systemName: "backward.fill")
                                                    .font(.system(size: 12))
                                                    .frame(width: 24, height: 24)
                                                    .background(Circle().fill(.white.opacity(0.12)))
                                            }
                                            .buttonStyle(.plain)
                                            .help("Previous song")

                                            Button {
                                                engine.playPause()
                                            } label: {
                                                Image(systemName: (engine.currentTrack?.isPlaying ?? false) ? "pause.fill" : "play.fill")
                                                    .font(.system(size: 13))
                                                    .frame(width: 26, height: 26)
                                                    .background(Circle().fill(.white.opacity(0.22)))
                                            }
                                            .buttonStyle(.plain)
                                            .help("Play / Pause")

                                            Button {
                                                engine.nextTrack()
                                            } label: {
                                                Image(systemName: "forward.fill")
                                                    .font(.system(size: 12))
                                                    .frame(width: 24, height: 24)
                                                    .background(Circle().fill(.white.opacity(0.12)))
                                            }
                                            .buttonStyle(.plain)
                                            .help("Next song")

                                            Button {
                                                withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                                                    showMiniPlayer.toggle()
                                                }
                                            } label: {
                                                Image(systemName: showMiniPlayer ? "chevron.down.circle.fill" : "slider.horizontal.3")
                                                    .font(.system(size: 11.5))
                                                    .foregroundStyle(.white.opacity(0.85))
                                                    .frame(width: 24, height: 24)
                                                    .background(Circle().fill(.white.opacity(0.10)))
                                            }
                                            .buttonStyle(.plain)
                                            .help("Toggle full player bar")
                                        }
                                        .foregroundStyle(.white)
                                    }
                                    .frame(width: 174, alignment: .leading)
                                    .padding(.trailing, 8)
                                    .transition(.opacity.combined(with: .scale(scale: 0.92, anchor: .trailing)))
                                }
                            }
                            .padding(isSideControlsOpen ? 8 : 0)
                            .background {
                                if isSideControlsOpen {
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(.ultraThinMaterial)
                                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.black.opacity(0.42)))
                                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.26), lineWidth: 1))
                                }
                            }
                            .overlay {
                                if !isSideControlsOpen {
                                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                        .stroke(.white.opacity(0.38), lineWidth: 1.2)
                                        .allowsHitTesting(false)
                                }
                            }
                            .shadow(color: .black.opacity(0.55), radius: 14, y: 5)
                        } else {
                            ZStack(alignment: .bottom) {
                                Button {
                                    withAnimation(.spring(response: 0.75, dampingFraction: 0.82)) {
                                        isArtDocked = true
                                    }
                                } label: {
                                    Group {
                                        if let art = engine.artworkImage {
                                            Image(nsImage: art)
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                        } else {
                                            ZStack {
                                                LinearGradient(colors: engine.glowColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                                                Image(systemName: "music.note")
                                                    .font(.system(size: 54, weight: .semibold))
                                                    .foregroundStyle(.white.opacity(0.9))
                                            }
                                        }
                                    }
                                    .frame(width: frameSize, height: frameSize)
                                }
                                .buttonStyle(.plain)

                                VStack(spacing: 4) {
                                    Text(engine.currentTrack?.title ?? "Ready for Music")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)

                                    Text(engine.currentTrack?.artist ?? "Spotify / Apple Music")
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundStyle(.white.opacity(0.72))
                                        .lineLimit(1)

                                    HStack(spacing: 14) {
                                        Button {
                                            engine.previousTrack()
                                        } label: {
                                            Image(systemName: "backward.fill")
                                                .font(.system(size: 10))
                                                .frame(width: 24, height: 22)
                                        }
                                        .buttonStyle(.plain)

                                        Button {
                                            engine.playPause()
                                        } label: {
                                            Image(systemName: (engine.currentTrack?.isPlaying ?? false) ? "pause.fill" : "play.fill")
                                                .font(.system(size: 12))
                                                .frame(width: 24, height: 22)
                                        }
                                        .buttonStyle(.plain)

                                        Button {
                                            engine.nextTrack()
                                        } label: {
                                            Image(systemName: "forward.fill")
                                                .font(.system(size: 10))
                                                .frame(width: 24, height: 22)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .foregroundStyle(.white)
                                    .padding(.top, 2)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .frame(maxWidth: .infinity)
                                .background(.ultraThinMaterial)
                                .overlay(Color.black.opacity(0.32))
                            }
                            .frame(width: frameSize, height: frameSize)
                            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                                    .stroke(.white.opacity(0.42), lineWidth: 1.8)
                            )
                            .shadow(color: .black.opacity(0.55), radius: 28, y: 10)
                        }
                    }
                }
                .padding(.trailing, isArtDocked ? 26 : 0)
                .padding(.bottom, isArtDocked ? 26 : 0)
                .frame(width: geo.size.width, height: geo.size.height)
                .zIndex(30)

                // Optional Sleek Glassmorphic Playback Bar (toggled via side controls)
                if showMiniPlayer {
                    VStack {
                        Spacer()
                        ScreenSaverMiniPlayer(engine: engine)
                            .padding(.bottom, 38)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(25)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .onAppear {
            triggerArtworkFrameShowcase()
        }
        .onChange(of: trackIdentity) { _ in
            if !isSideControlsOpen {
                triggerArtworkFrameShowcase()
            }
        }
        .onDisappear {
            artDockTask?.cancel()
        }
    }

    private func triggerArtworkFrameShowcase() {
        artDockTask?.cancel()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.84)) {
            isArtDocked = false
        }
        artDockTask = Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.spring(response: 0.75, dampingFraction: 0.82)) {
                    isArtDocked = true
                }
            }
        }
    }
}

struct ScreenSaverMiniPlayer: View {
    @ObservedObject var engine: MusicEngine

    var body: some View {
        let track = engine.currentTrack
        let duration = max(1, track?.duration ?? 180)

        VStack(spacing: 12) {
            HStack(spacing: 14) {
                Group {
                    if let art = engine.artworkImage {
                        Image(nsImage: art)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        ZStack {
                            LinearGradient(colors: engine.glowColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                            Image(systemName: "music.note")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .shadow(color: .black.opacity(0.35), radius: 8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(track?.title ?? "Ready for Music")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)

                    Text(track?.artist ?? "Play Spotify or Apple Music")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.68))
                        .lineLimit(1)
                }

                Spacer(minLength: 16)

                HStack(spacing: 14) {
                    Button {
                        engine.previousTrack()
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 15))
                    }
                    .buttonStyle(.plain)

                    Button {
                        engine.playPause()
                    } label: {
                        Image(systemName: (track?.isPlaying ?? false) ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 28))
                    }
                    .buttonStyle(.plain)

                    Button {
                        engine.nextTrack()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 15))
                    }
                    .buttonStyle(.plain)
                }
                .foregroundStyle(.white)

                Divider()
                    .frame(height: 26)
                    .overlay(.white.opacity(0.2))

                Menu {
                    ForEach(LyricStyle.allCases) { style in
                        Button {
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                                engine.currentStyle = style
                            }
                        } label: {
                            HStack {
                                Text(style.rawValue)
                                if style == engine.currentStyle {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: engine.currentStyle.symbolName)
                            .font(.system(size: 12))
                        Text(engine.currentStyle.rawValue)
                            .font(.system(size: 12, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(.white.opacity(0.14)))
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button {
                    engine.exitScreenSaver()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.white.opacity(0.65))
                }
                .buttonStyle(.plain)
                .help("Exit Screen Saver")
            }

            // Progress bar
            ScreenSaverProgressBar(clock: engine.clock, duration: duration, glowColors: engine.glowColors)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(width: 560)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.black.opacity(0.38))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(.white.opacity(0.22), lineWidth: 1)
                )
        )
        .shadow(color: .black.opacity(0.45), radius: 28, y: 10)
    }

    private func formatTimestamp(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Floating Glassmorphic Dashboard Window

struct DashboardView: View {
    @ObservedObject var engine: MusicEngine
    @State private var demoTick: Double = 0

    var body: some View {
        ZStack {
            // Frosted Dark Glass Background (supports smooth native window dragging)
            VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
                .overlay(Color.black.opacity(0.56))
                .overlay(
                    LinearGradient(
                        colors: [
                            (engine.glowColors.first ?? .purple).opacity(0.18),
                            Color.clear,
                            (engine.glowColors.last ?? .blue).opacity(0.16)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .allowsHitTesting(false)

            WindowDragArea()

            VStack(spacing: 16) {
                // Top Pill Controls (leaving left 76pt clear for native macOS traffic lights)
                topControlsBar

                // Middle Split Area: Left Style Details + Right Live Preview
                HStack(spacing: 22) {
                    leftStyleDetails
                        .frame(width: 285)

                    rightPreviewCard
                }
                .padding(.horizontal, 24)

                // Bottom Horizontal Style Selector Tray
                bottomStyleTray
            }
            .padding(.top, 10)
            .padding(.bottom, 16)
        }
        .frame(width: 860, height: 610)
    }

    private var topControlsBar: some View {
        HStack(spacing: 6) {
            HStack(spacing: 5) {
                Text("✨")
                Text("VibeGlow")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Capsule().fill(.white.opacity(0.1)))
            .fixedSize()
            .allowsHitTesting(false)

            Spacer(minLength: 4)

            // Font Size Pill
            HStack(spacing: 4) {
                Image(systemName: "textformat.size")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.7))
                Button {
                    engine.fontScale = max(0.7, (engine.fontScale - 0.1 * 1.0))
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(.plain)

                Text(String(format: "%.1fx", engine.fontScale))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .frame(width: 30)

                Button {
                    engine.fontScale = min(1.6, (engine.fontScale + 0.1))
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(.plain)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Capsule().fill(.white.opacity(0.11)))
            .fixedSize()

            // Tenglish / Hinglish Toggle Pill
            PillToggleButton(
                title: "Tenglish / Hinglish",
                icon: "character.bubble",
                isOn: engine.autoTenglish,
                accent: engine.glowColors.first ?? .cyan
            ) {
                engine.autoTenglish.toggle()
            }

            // Screen Saver Pill
            Button {
                engine.toggleScreenSaver()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "sparkles.tv")
                        .font(.system(size: 10.5))
                    Text("Screen Saver")
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(engine.isScreenSaverMode ? (engine.glowColors.first ?? .purple).opacity(0.45) : Color.white.opacity(0.11))
                        .overlay(Capsule().stroke(.white.opacity(0.18), lineWidth: 1))
                )
                .fixedSize()
            }
            .buttonStyle(.plain)

            // Palette Pill
            Button {
                engine.cyclePalette()
            } label: {
                HStack(spacing: 5) {
                    HStack(spacing: -3) {
                        ForEach(Array(engine.glowColors.prefix(3).enumerated()), id: \.offset) { _, color in
                            Circle()
                                .fill(color)
                                .frame(width: 8, height: 8)
                                .overlay(Circle().stroke(.black.opacity(0.4), lineWidth: 0.8))
                        }
                    }
                    Text("Palette")
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(Capsule().fill(.white.opacity(0.11)))
                .fixedSize()
            }
            .buttonStyle(.plain)

            // Clock Toggle Pill
            PillToggleButton(
                title: "Clock",
                icon: "clock",
                isOn: engine.showDesktopClock,
                accent: engine.glowColors.first ?? .blue
            ) {
                engine.showDesktopClock.toggle()
            }

            // Glow Toggle Pill
            PillToggleButton(
                title: "Glow",
                icon: "light.beacon.max",
                isOn: engine.showGlow,
                accent: engine.glowColors.first ?? .purple
            ) {
                engine.showGlow.toggle()
            }

            // Lyrics Toggle Pill
            PillToggleButton(
                title: "Lyrics",
                icon: "music.note.list",
                isOn: engine.showLyrics,
                accent: engine.glowColors.dropFirst().first ?? .pink
            ) {
                engine.showLyrics.toggle()
            }
        }
        .padding(.leading, 76)
        .padding(.trailing, 18)
        .padding(.top, 2)
    }

    private var leftStyleDetails: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(engine.currentStyle.category.rawValue.uppercased())
                .font(.system(size: 11, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(engine.glowColors.first ?? .cyan)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill((engine.glowColors.first ?? .cyan).opacity(0.18)))

            Text(engine.currentStyle.rawValue)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(2)

            Text(engine.currentStyle.description)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(.white.opacity(0.72))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()

            // Live Track Status Card
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    Group {
                        if let art = engine.artworkImage {
                            Image(nsImage: art)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else {
                            ZStack {
                                LinearGradient(colors: engine.glowColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                                Image(systemName: "waveform")
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .frame(width: 40, height: 40)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(engine.currentTrack?.title ?? "Preview Mode")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(engine.currentTrack?.artist ?? "Play Spotify or Apple Music")
                            .font(.system(size: 11))
                            .foregroundStyle(.white.opacity(0.6))
                            .lineLimit(1)
                    }

                    Spacer()

                    if engine.currentTrack != nil {
                        Button {
                            engine.playPause()
                        } label: {
                            Image(systemName: (engine.currentTrack?.isPlaying ?? false) ? "pause.fill" : "play.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(.white.opacity(0.14)))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if engine.currentTrack != nil {
                    HStack(spacing: 4) {
                        Button {
                            engine.nudgeSyncOffset(-1.0)
                        } label: {
                            Text("-1s")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.82))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(.white.opacity(0.10)))
                        }
                        .buttonStyle(.plain)

                        Button {
                            engine.nudgeSyncOffset(-0.2)
                        } label: {
                            Text("-0.2s")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.82))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(.white.opacity(0.10)))
                        }
                        .buttonStyle(.plain)
                        .help("Nudge lyrics earlier (-0.2s)")

                        Button {
                            engine.nudgeSyncOffset(0.2)
                        } label: {
                            Text("+0.2s")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.82))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(.white.opacity(0.10)))
                        }
                        .buttonStyle(.plain)
                        .help("Nudge lyrics later (+0.2s)")

                        Button {
                            engine.nudgeSyncOffset(1.0)
                        } label: {
                            Text("+1s")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.82))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(.white.opacity(0.10)))
                        }
                        .buttonStyle(.plain)

                        Text(String(format: "%+.1fs", engine.syncOffset))
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.55))

                        Spacer()

                        Button {
                            engine.retryLyricsSync()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 9, weight: .semibold))
                                Text("Re-Sync")
                                    .font(.system(size: 9.5, weight: .semibold))
                            }
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .background(Capsule().fill((engine.glowColors.first ?? .cyan).opacity(0.26)))
                        }
                        .buttonStyle(.plain)
                        .help("Re-fetch and align lyrics from alternate sources")
                    }
                }
            }
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white.opacity(0.08))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(.white.opacity(0.12), lineWidth: 1))
            )

            // Action Buttons: Screen Saver & Pin
            HStack(spacing: 10) {
                Button {
                    engine.toggleScreenSaver()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "play.rectangle.fill")
                        Text("Screen Saver")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(.white)
                    )
                }
                .buttonStyle(.plain)

                Button {
                    engine.isPinned.toggle()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: engine.isPinned ? "pin.fill" : "pin")
                        Text(engine.isPinned ? "Pinned" : "Pin")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(engine.isPinned ? (engine.glowColors.first ?? .blue).opacity(0.35) : Color.white.opacity(0.12))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(.white.opacity(0.18), lineWidth: 1))
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
    }

    private var rightPreviewCard: some View {
        let hasLive = !engine.lyrics.isEmpty
        let badgeColor: Color = {
            if engine.isFetchingLyrics { return .yellow }
            if hasLive { return engine.lyricsAreSynced ? .green : .orange }
            return .orange
        }()
        let badgeLabel: String = {
            if engine.isFetchingLyrics { return "SYNCING..." }
            if hasLive { return engine.lyricsAreSynced ? "LIVE SYNC" : "ESTIMATED" }
            return "DEMO PREVIEW"
        }()

        return ZStack {
            // Rich aesthetic style card background
            LinearGradient(
                colors: engine.currentStyle.cardColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay(Color.black.opacity(0.28))

            // Subtle animated ambient blob
            TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
                let now = timeline.date.timeIntervalSinceReferenceDate
                Circle()
                    .fill((engine.glowColors.first ?? .white).opacity(0.22))
                    .frame(width: 240, height: 240)
                    .blur(radius: 56)
                    .offset(x: sin(now * 0.7) * 60, y: cos(now * 0.6) * 40)
            }
            .allowsHitTesting(false)

            // Live animated style preview (isolated clock leaf)
            DashboardPreviewStageView(engine: engine, clock: engine.clock)

            // Left / Right navigation arrows
            HStack {
                Button {
                    engine.selectPreviousStyle()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(.ultraThinMaterial))
                        .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 1))
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    engine.selectNextStyle()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(.ultraThinMaterial))
                        .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)

            // Top badges: Duet Voice override pill (left, Anime Duet only) + Live status badge (right)
            VStack {
                HStack {
                    if engine.currentStyle == .animeDuet {
                        Button {
                            engine.cycleDuetLeadMode()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "person.2.wave.2.fill")
                                    .font(.system(size: 9.5, weight: .semibold))
                                Text("Voice: \(engine.duetLeadMode.rawValue)")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(.black.opacity(0.42))
                                    .overlay(Capsule().stroke((engine.glowColors.first ?? .white).opacity(0.45), lineWidth: 1))
                            )
                        }
                        .buttonStyle(.plain)
                        .help("Cycle active singer side (Auto / Male / Female / Swap Duet)")
                        .padding(12)
                    }

                    Spacer()

                    HStack(spacing: 5) {
                        Circle()
                            .fill(badgeColor)
                            .frame(width: 6, height: 6)
                        Text(badgeLabel)
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.black.opacity(0.35)))
                    .padding(12)
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.35), radius: 20, y: 8)
    }

    private var bottomStyleTray: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(LyricStyle.allCases) { style in
                        let isSelected = style == engine.currentStyle
                        Button {
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
                                engine.currentStyle = style
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                ZStack(alignment: .topTrailing) {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: style.cardColors,
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 118, height: 64)
                                        .overlay(
                                            Image(systemName: style.symbolName)
                                                .font(.system(size: 20, weight: .semibold))
                                                .foregroundStyle(.white.opacity(0.92))
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .stroke(isSelected ? Color.white : Color.white.opacity(0.16), lineWidth: isSelected ? 2 : 1)
                                        )

                                    if isSelected {
                                        Circle()
                                            .fill(Color.white)
                                            .frame(width: 8, height: 8)
                                            .padding(7)
                                    }
                                }

                                Text(style.rawValue)
                                    .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                                    .foregroundStyle(isSelected ? .white : .white.opacity(0.68))
                                    .lineLimit(1)
                                    .frame(width: 118, alignment: .leading)
                            }
                            .scaleEffect(isSelected ? 1.03 : 1.0)
                        }
                        .buttonStyle(.plain)
                        .id(style)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 6)
            }
            .onChange(of: engine.currentStyle) { newStyle in
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    proxy.scrollTo(newStyle, anchor: .center)
                }
            }
        }
        .frame(height: 102)
    }
}

// MARK: - Helper UI Components

struct PillToggleButton: View {
    let title: String
    let icon: String
    let isOn: Bool
    let accent: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(isOn ? .white : .white.opacity(0.6))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .fixedSize()
            .background(
                Capsule()
                    .fill(isOn ? accent.opacity(0.32) : Color.white.opacity(0.08))
                    .overlay(
                        Capsule()
                            .stroke(isOn ? accent.opacity(0.75) : Color.white.opacity(0.14), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

final class DraggableVisualEffectView: NSVisualEffectView {
    override var mouseDownCanMoveWindow: Bool { true }
}

struct VisualEffectBlur: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> DraggableVisualEffectView {
        let view = DraggableVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: DraggableVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

final class WindowDragNSView: NSView {
    override var mouseDownCanMoveWindow: Bool { true }

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }
}

struct WindowDragArea: NSViewRepresentable {
    func makeNSView(context: Context) -> WindowDragNSView {
        WindowDragNSView()
    }

    func updateNSView(_ nsView: WindowDragNSView, context: Context) {}
}
