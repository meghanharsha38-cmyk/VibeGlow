import Cocoa
import Combine
import SwiftUI

enum MusicPlayerApp: String {
    case spotify = "Spotify"
    case music = "Music"

    var bundleIdentifier: String {
        switch self {
        case .spotify: return "com.spotify.client"
        case .music: return "com.apple.Music"
        }
    }
}

enum DuetLeadMode: String, CaseIterable {
    case auto = "Auto"
    case male = "Male"
    case female = "Female"
    case swapped = "Swap Duet"
}

@MainActor
final class LyricClock: ObservableObject {
    @Published var trackPosition: TimeInterval = 0
    @Published var currentLineIndex: Int = 0
    @Published var wordProgress: Double = 0.0
}

@MainActor
final class MusicEngine: ObservableObject {
    let clock = LyricClock()

    @Published var currentTrack: NowPlayingTrack?
    @Published var artworkImage: NSImage?
    @Published var lyrics: [LyricLine] = []
    @Published var lyricsAreSynced: Bool = false
    @Published var autoTenglish: Bool = true {
        didSet {
            applyTenglishSetting()
        }
    }
    @Published var syncOffset: TimeInterval = 0.0 {
        didSet {
            if !isRestoringSyncOffset, !lastTrackKey.isEmpty {
                UserDefaults.standard.set(syncOffset, forKey: Self.syncOffsetStorageKey(for: lastTrackKey))
            }
        }
    }
    @Published var duetLeadMode: DuetLeadMode = .auto {
        didSet {
            if !isRestoringDuetLeadMode, !lastTrackKey.isEmpty {
                UserDefaults.standard.set(duetLeadMode.rawValue, forKey: Self.duetLeadModeStorageKey(for: lastTrackKey))
            }
        }
    }
    @Published var showGlow: Bool = true
    @Published var showLyrics: Bool = true
    @Published var showDesktopClock: Bool = true
    @Published var isScreenSaverMode: Bool = false
    @Published var currentStyle: LyricStyle = .depthRush
    @Published var fontScale: Double = 1.0
    @Published var isPinned: Bool = false
    @Published var glowColors: [Color] = GlowPalette.curated[0].colors
    @Published var selectedPaletteIndex: Int = 0
    @Published var activePlayer: MusicPlayerApp?
    @Published var isFetchingLyrics: Bool = false

    var trackPosition: TimeInterval {
        get { clock.trackPosition }
        set { clock.trackPosition = newValue }
    }

    var currentLineIndex: Int {
        get { clock.currentLineIndex }
        set { clock.currentLineIndex = newValue }
    }

    var wordProgress: Double {
        get { clock.wordProgress }
        set { clock.wordProgress = newValue }
    }

    private var rawLyrics: [LyricLine] = []
    private var lastTrackKey: String = ""
    private var lastArtworkKey: String = ""
    private var isRestoringSyncOffset = false
    private var isRestoringDuetLeadMode = false

    private var pollTimer: Timer?
    private var interpolationTimer: Timer?
    private var isPollingInFlight = false
    private let appleScriptQueue = DispatchQueue(label: "com.harsha.vibeglow.applescript", qos: .userInitiated)

    private var lastPolledPosition: TimeInterval = 0
    private var lastPolledWallTime: Date = Date()
    private var lastUserInteractionTime: Date = Date()
    private var autoScreenSaverTriggeredForIdle = false

    private var artworkTask: Task<Void, Never>?
    private var lyricsTask: Task<Void, Never>?

    init() {
        startPolling()
        startInterpolation()
    }

    deinit {
        pollTimer?.invalidate()
        interpolationTimer?.invalidate()
        artworkTask?.cancel()
        lyricsTask?.cancel()
    }

    // MARK: - User Activity & Screen Saver

    func registerUserInteraction() {
        lastUserInteractionTime = Date()
        autoScreenSaverTriggeredForIdle = false
    }

    func toggleScreenSaver() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.84)) {
            isScreenSaverMode.toggle()
        }
        if !isScreenSaverMode {
            registerUserInteraction()
        }
    }

    func exitScreenSaver() {
        guard isScreenSaverMode else { return }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.85)) {
            isScreenSaverMode = false
        }
        registerUserInteraction()
    }

    // MARK: - Controls

    func cyclePalette() {
        selectedPaletteIndex = (selectedPaletteIndex + 1) % GlowPalette.curated.count
        if let image = artworkImage, selectedPaletteIndex == 0 {
            let extracted = Self.extractDominantColors(from: image)
            withAnimation(.easeInOut(duration: 0.7)) {
                glowColors = extracted ?? GlowPalette.curated[selectedPaletteIndex].colors
            }
        } else {
            withAnimation(.easeInOut(duration: 0.7)) {
                glowColors = GlowPalette.curated[selectedPaletteIndex].colors
            }
        }
    }

    func applyCurrentPaletteOrArtwork() {
        if let image = artworkImage, let extracted = Self.extractDominantColors(from: image) {
            withAnimation(.easeInOut(duration: 0.8)) {
                glowColors = extracted
            }
        } else {
            withAnimation(.easeInOut(duration: 0.8)) {
                glowColors = GlowPalette.curated[selectedPaletteIndex].colors
            }
        }
    }

    private static func syncOffsetStorageKey(for trackKey: String) -> String {
        "vibeglow.syncOffset.\(trackKey)"
    }

    private static func duetLeadModeStorageKey(for trackKey: String) -> String {
        "vibeglow.duetLeadMode.\(trackKey)"
    }

    func cycleDuetLeadMode() {
        let all = DuetLeadMode.allCases
        guard let idx = all.firstIndex(of: duetLeadMode) else { return }
        duetLeadMode = all[(idx + 1) % all.count]
    }

    func nudgeSyncOffset(_ delta: TimeInterval) {
        syncOffset = (syncOffset + delta).rounded(toPlaces: 2)
        updateCurrentLyricProgress()
    }

    func retryLyricsSync() {
        guard let track = currentTrack else { return }
        rawLyrics = []
        lyrics = []
        currentLineIndex = 0
        wordProgress = 0
        fetchLyrics(for: track, alternateSearch: true)
    }

    func selectNextStyle() {
        let all = LyricStyle.allCases
        guard let idx = all.firstIndex(of: currentStyle) else { return }
        let next = all[(idx + 1) % all.count]
        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
            currentStyle = next
        }
    }

    func selectPreviousStyle() {
        let all = LyricStyle.allCases
        guard let idx = all.firstIndex(of: currentStyle) else { return }
        let prev = all[(idx - 1 + all.count) % all.count]
        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) {
            currentStyle = prev
        }
    }

    // MARK: - Playback Control via AppleScript

    func playPause() {
        runPlayerCommand("playpause")
    }

    func nextTrack() {
        runPlayerCommand("next track")
    }

    func previousTrack() {
        runPlayerCommand("previous track")
    }

    private func runPlayerCommand(_ command: String) {
        let target = activePlayer ?? runningMusicPlayer()
        guard let player = target else { return }
        let scriptText = """
        tell application "\(player.rawValue)"
            \(command)
        end tell
        """
        appleScriptQueue.async {
            let script = NSAppleScript(source: scriptText)
            var error: NSDictionary?
            script?.executeAndReturnError(&error)
        }
    }

    // MARK: - Tenglish & Hinglish Transliteration

    func transliterateIndicToRoman(_ text: String) -> String {
        let hasTelugu = text.unicodeScalars.contains { (0x0C00...0x0C7F).contains($0.value) }
        let hasHindi = text.unicodeScalars.contains { (0x0900...0x097F).contains($0.value) }
        guard hasTelugu || hasHindi else { return text }

        let mutable = NSMutableString(string: text)
        CFStringTransform(mutable, nil, kCFStringTransformToLatin, false)
        var latin = (mutable as String).precomposedStringWithCanonicalMapping

        // Map Telugu & Devanagari ICU Latin diacritics to natural Tenglish / Hinglish before stripping marks
        let rSyllable = (hasHindi && !hasTelugu) ? "ri" : "ru"
        let preMap: [(String, String)] = [
            ("ś", "sh"), ("Ś", "Sh"),
            ("ṣ", "sh"), ("Ṣ", "Sh"),
            ("ṁ", "m"), ("Ṁ", "M"),
            ("ṃ", "m"), ("Ṃ", "M"),
            ("ḥ", "h"), ("Ḥ", "H"),
            ("r̥̄", rSyllable), ("r̥", rSyllable), ("ṛ", rSyllable), ("ṝ", rSyllable),
            ("l̥̄", "lu"), ("l̥", "lu"), ("ḷ", "l"),
            ("ṅ", "n"), ("Ṅ", "N"),
            ("ñ", "n"), ("Ñ", "N"),
            ("ṇ", "n"), ("Ṇ", "N"),
            ("ṭ", "t"), ("Ṭ", "T"),
            ("ḍ", "d"), ("Ḍ", "D"),
            ("ḻ", "l")
        ]
        for (src, dst) in preMap {
            // Use .literal so Foundation never matches e.g. 'ṝ' against 'rā'
            latin = latin.replacingOccurrences(of: src, with: dst, options: .literal)
        }

        // Convert standalone 'c' (not already 'ch') to 'ch' for natural Telugu & Hindi phonetics
        if let regex = try? NSRegularExpression(pattern: "c(?!h)", options: []) {
            let range = NSRange(latin.startIndex..<latin.endIndex, in: latin)
            latin = regex.stringByReplacingMatches(in: latin, options: [], range: range, withTemplate: "ch")
        }
        if let upperRegex = try? NSRegularExpression(pattern: "C(?!h|H)", options: []) {
            let range = NSRange(latin.startIndex..<latin.endIndex, in: latin)
            latin = upperRegex.stringByReplacingMatches(in: latin, options: [], range: range, withTemplate: "Ch")
        }

        // Strip remaining macron / vowel diacritics
        let strippedMutable = NSMutableString(string: latin)
        CFStringTransform(strippedMutable, nil, kCFStringTransformStripDiacritics, false)
        var cleaned = strippedMutable as String

        // Clean up stray ICU marks or non-chat symbols while keeping natural punctuation
        let allowed = CharacterSet.alphanumerics
            .union(.whitespacesAndNewlines)
            .union(CharacterSet(charactersIn: ",.!?-'\"()"))
        cleaned = String(cleaned.unicodeScalars.filter { allowed.contains($0) })

        // Collapse multiple spaces cleanly
        while cleaned.contains("  ") {
            cleaned = cleaned.replacingOccurrences(of: "  ", with: " ")
        }

        return cleaned.trimmingCharacters(in: .whitespaces)
    }

    private func applyTenglishSetting() {
        if autoTenglish {
            lyrics = rawLyrics.map {
                LyricLine(id: $0.id, time: $0.time, text: transliterateIndicToRoman($0.text))
            }
        } else {
            lyrics = rawLyrics
        }
        updateCurrentLyricProgress()
    }

    // MARK: - Polling & Interpolation

    private func startPolling() {
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.pollPlayers()
            }
        }
        if let pollTimer {
            RunLoop.main.add(pollTimer, forMode: .common)
        }
    }

    private func startInterpolation() {
        interpolationTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 45.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickInterpolation()
            }
        }
        if let interpolationTimer {
            RunLoop.main.add(interpolationTimer, forMode: .common)
        }
    }

    private func tickInterpolation() {
        if let track = currentTrack, track.isPlaying {
            let elapsed = Date().timeIntervalSince(lastPolledWallTime)
            let interpolatedPos = min(max(0, lastPolledPosition + elapsed), max(track.duration, lastPolledPosition + elapsed))
            if abs(interpolatedPos - trackPosition) > 0.012 {
                trackPosition = interpolatedPos
            }
            updateCurrentLyricProgress()

            // Auto-start Screen Saver after 2 minutes of idle playback
            if !isScreenSaverMode && !autoScreenSaverTriggeredForIdle {
                if Date().timeIntervalSince(lastUserInteractionTime) >= 120.0 {
                    autoScreenSaverTriggeredForIdle = true
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
                        isScreenSaverMode = true
                    }
                }
            }
        }
    }

    nonisolated private func runningMusicPlayer() -> MusicPlayerApp? {
        let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
        if running.contains(MusicPlayerApp.spotify.bundleIdentifier) {
            return .spotify
        }
        if running.contains(MusicPlayerApp.music.bundleIdentifier) {
            return .music
        }
        return nil
    }

    private func pollPlayers() {
        guard !isPollingInFlight else { return }
        isPollingInFlight = true

        appleScriptQueue.async { [weak self] in
            guard let self else { return }
            let payload: (result: (MusicPlayerApp, NowPlayingTrack)?, sampledAt: Date) = autoreleasepool {
                let running = Set(NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier))
                let hasSpotify = running.contains(MusicPlayerApp.spotify.bundleIdentifier)
                let hasMusic = running.contains(MusicPlayerApp.music.bundleIdentifier)

                var result: (MusicPlayerApp, NowPlayingTrack)?

                if hasSpotify, let track = Self.querySpotify() {
                    result = (.spotify, track)
                }
                if (result == nil || result?.1.isPlaying == false), hasMusic, let musicTrack = Self.queryAppleMusic() {
                    if result == nil || musicTrack.isPlaying {
                        result = (.music, musicTrack)
                    }
                }
                return (result, Date())
            }

            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isPollingInFlight = false
                self.handlePollResult(payload.result, sampledAt: payload.sampledAt)
            }
        }
    }

    nonisolated private static func querySpotify() -> NowPlayingTrack? {
        let scriptSource = """
        tell application "Spotify"
            set pState to player state as string
            if pState is "stopped" then return "STOPPED"
            set tName to ""
            try
                set tName to name of current track
            end try
            if tName is "" then return "STOPPED"
            set tArtist to ""
            try
                set tArtist to artist of current track
            end try
            set tAlbum to ""
            try
                set tAlbum to album of current track
            end try
            set tDur to 180000
            try
                set tDur to duration of current track
            end try
            set tPos to 0
            try
                set tPos to player position
            end try
            set tArt to ""
            try
                set tArt to artwork url of current track
            end try
            return pState & "|||" & tName & "|||" & tArtist & "|||" & tAlbum & "|||" & tDur & "|||" & tPos & "|||" & tArt
        end tell
        """
        return executeTrackScript(scriptSource, isSpotify: true)
    }

    nonisolated private static func queryAppleMusic() -> NowPlayingTrack? {
        let scriptSource = """
        tell application "Music"
            set pState to player state as string
            if pState is "stopped" then return "STOPPED"
            set tName to ""
            try
                set tName to name of current track
            end try
            if tName is "" then return "STOPPED"
            set tArtist to ""
            try
                set tArtist to artist of current track
            end try
            set tAlbum to ""
            try
                set tAlbum to album of current track
            end try
            set tDur to 180
            try
                set tDur to duration of current track
            end try
            set tPos to 0
            try
                set tPos to player position
            end try
            return pState & "|||" & tName & "|||" & tArtist & "|||" & tAlbum & "|||" & tDur & "|||" & tPos & "|||"
        end tell
        """
        return executeTrackScript(scriptSource, isSpotify: false)
    }

    private final class CompiledScriptCache: @unchecked Sendable {
        private let lock = NSLock()
        private var scripts: [String: NSAppleScript] = [:]

        func execute(_ source: String) -> NSAppleEventDescriptor? {
            lock.lock()
            defer { lock.unlock() }
            let script: NSAppleScript
            if let existing = scripts[source] {
                script = existing
            } else {
                guard let compiled = NSAppleScript(source: source) else { return nil }
                compiled.compileAndReturnError(nil)
                scripts[source] = compiled
                script = compiled
            }
            var error: NSDictionary?
            let result = script.executeAndReturnError(&error)
            return error == nil ? result : nil
        }
    }

    nonisolated private static let scriptCache = CompiledScriptCache()

    nonisolated private static func executeTrackScript(_ source: String, isSpotify: Bool) -> NowPlayingTrack? {
        guard let descriptor = scriptCache.execute(source),
              let output = descriptor.stringValue,
              output != "STOPPED" else {
            return nil
        }

        let parts = output.components(separatedBy: "|||")
        guard parts.count >= 6 else { return nil }

        let state = parts[0].lowercased()
        let isPlaying = state.contains("playing")
        let title = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
        let artist = parts[2].trimmingCharacters(in: .whitespacesAndNewlines)
        let album = parts[3].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return nil }

        let rawDuration = Double(parts[4].replacingOccurrences(of: ",", with: ".")) ?? 0
        let duration = isSpotify ? (rawDuration / 1000.0) : rawDuration
        let position = Double(parts[5].replacingOccurrences(of: ",", with: ".")) ?? 0
        let artURLString = parts.count >= 7 ? parts[6].trimmingCharacters(in: .whitespacesAndNewlines) : ""
        let artworkURL = URL(string: artURLString)

        return NowPlayingTrack(
            title: title,
            artist: artist,
            album: album,
            duration: max(duration, 1.0),
            position: max(position, 0.0),
            isPlaying: isPlaying,
            artworkURL: artworkURL
        )
    }

    private func handlePollResult(_ result: (MusicPlayerApp, NowPlayingTrack)?, sampledAt: Date) {
        guard let (player, track) = result else {
            if currentTrack != nil {
                activePlayer = nil
                currentTrack = nil
                trackPosition = 0
                artworkImage = nil
                rawLyrics = []
                lyrics = []
                lyricsAreSynced = false
                lastTrackKey = ""
                lastArtworkKey = ""
                currentLineIndex = 0
                wordProgress = 0
                isRestoringDuetLeadMode = true
                duetLeadMode = .auto
                isRestoringDuetLeadMode = false
                withAnimation(.easeInOut(duration: 0.8)) {
                    glowColors = GlowPalette.curated[selectedPaletteIndex].colors
                }
            }
            return
        }

        activePlayer = player
        let trackKey = "\(track.artist.lowercased())::\(track.title.lowercased())"
        let isNewTrack = trackKey != lastTrackKey
        let playStateChanged = currentTrack?.isPlaying != track.isPlaying
        let predictedPos = max(0, lastPolledPosition + sampledAt.timeIntervalSince(lastPolledWallTime))
        let drift = track.position - predictedPos

        if isNewTrack || playStateChanged || !track.isPlaying || abs(drift) > 0.16 {
            // Snap clock on track switch, play/pause, or scrub/seek
            lastPolledPosition = track.position
            lastPolledWallTime = sampledAt
            trackPosition = track.position
        } else {
            // Bidirectional smooth phase lock so positive or negative jitter converges cleanly to 0ms error
            let corrected = max(0, predictedPos + drift * 0.45)
            lastPolledPosition = corrected
            lastPolledWallTime = sampledAt
            trackPosition = corrected
        }

        // Only publish currentTrack when metadata or play state changes (prevents redundant menu/UI rebuilds)
        let metadataChanged = currentTrack?.title != track.title
            || currentTrack?.artist != track.artist
            || currentTrack?.album != track.album
            || currentTrack?.isPlaying != track.isPlaying
            || currentTrack?.artworkURL != track.artworkURL
            || abs((currentTrack?.duration ?? 0) - track.duration) > 0.5
        if metadataChanged {
            currentTrack = track
        }

        if isNewTrack {
            lastTrackKey = trackKey
            currentLineIndex = 0
            wordProgress = 0

            isRestoringSyncOffset = true
            let savedOffset = UserDefaults.standard.object(forKey: Self.syncOffsetStorageKey(for: trackKey)) as? Double
            syncOffset = savedOffset ?? 0.0
            isRestoringSyncOffset = false

            isRestoringDuetLeadMode = true
            if let savedModeRaw = UserDefaults.standard.string(forKey: Self.duetLeadModeStorageKey(for: trackKey)),
               let savedMode = DuetLeadMode(rawValue: savedModeRaw) {
                duetLeadMode = savedMode
            } else {
                duetLeadMode = .auto
            }
            isRestoringDuetLeadMode = false

            fetchLyrics(for: track, alternateSearch: false)
        }

        let artKey = "\(trackKey)::\(track.artworkURL?.absoluteString ?? "")"
        if artKey != lastArtworkKey {
            lastArtworkKey = artKey
            fetchArtwork(for: track)
        }

        updateCurrentLyricProgress()
    }

    // MARK: - Artwork & Color Extraction

    private func fetchArtwork(for track: NowPlayingTrack) {
        artworkTask?.cancel()
        artworkTask = Task { [weak self] in
            var image: NSImage?

            if let url = track.artworkURL {
                image = await Self.downloadImage(from: url)
            }

            if image == nil {
                if let fallbackURL = await Self.fetchITunesArtworkURL(artist: track.artist, title: track.title) {
                    image = await Self.downloadImage(from: fallbackURL)
                }
            }

            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self else { return }
                self.artworkImage = image
                self.applyCurrentPaletteOrArtwork()
            }
        }
    }

    nonisolated private static func downloadImage(from url: URL) async -> NSImage? {
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            return NSImage(data: data)
        } catch {
            return nil
        }
    }

    nonisolated private static func fetchITunesArtworkURL(artist: String, title: String) async -> URL? {
        let query = "\(artist) \(title)".trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty,
              var components = URLComponents(string: "https://itunes.apple.com/search") else {
            return nil
        }
        components.queryItems = [
            URLQueryItem(name: "term", value: query),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "1")
        ]
        guard let url = components.url else { return nil }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            struct ITunesResponse: Decodable {
                struct Item: Decodable {
                    let artworkUrl100: String?
                }
                let results: [Item]
            }
            let decoded = try JSONDecoder().decode(ITunesResponse.self, from: data)
            if let art100 = decoded.results.first?.artworkUrl100 {
                let art600 = art100.replacingOccurrences(of: "100x100", with: "600x600")
                return URL(string: art600)
            }
        } catch {
            return nil
        }
        return nil
    }

    nonisolated static func extractDominantColors(from image: NSImage) -> [Color]? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }

        let size = 24
        let bytesPerPixel = 4
        let bytesPerRow = size * bytesPerPixel
        var rawData = [UInt8](repeating: 0, count: size * size * bytesPerPixel)

        guard let context = CGContext(
            data: &rawData,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))

        struct Bucket {
            var count: Int = 0
            var rSum: Double = 0
            var gSum: Double = 0
            var bSum: Double = 0
            var score: Double = 0
        }

        var buckets: [Int: Bucket] = [:]

        for y in 0..<size {
            for x in 0..<size {
                let offset = (y * size + x) * bytesPerPixel
                let r = Double(rawData[offset]) / 255.0
                let g = Double(rawData[offset + 1]) / 255.0
                let b = Double(rawData[offset + 2]) / 255.0
                let a = Double(rawData[offset + 3]) / 255.0
                guard a > 0.4 else { continue }

                let maxC = max(r, max(g, b))
                let minC = min(r, min(g, b))
                let delta = maxC - minC
                let saturation = maxC > 0 ? delta / maxC : 0
                let brightness = maxC

                // Filter out overly dark or washed out pixels
                if brightness < 0.14 || (brightness > 0.94 && saturation < 0.12) {
                    continue
                }

                let qr = Int(r * 5)
                let qg = Int(g * 5)
                let qb = Int(b * 5)
                let key = (qr << 8) | (qg << 4) | qb

                var bucket = buckets[key] ?? Bucket()
                bucket.count += 1
                bucket.rSum += r
                bucket.gSum += g
                bucket.bSum += b
                bucket.score += (0.4 + saturation * 1.8) * (0.4 + brightness * 0.6)
                buckets[key] = bucket
            }
        }

        let sorted = buckets.values.sorted { $0.score > $1.score }
        var picked: [(r: Double, g: Double, b: Double)] = []

        for bucket in sorted {
            let avgR = bucket.rSum / Double(bucket.count)
            let avgG = bucket.gSum / Double(bucket.count)
            let avgB = bucket.bSum / Double(bucket.count)

            let isDistinct = picked.allSatisfy { existing in
                let dr = existing.r - avgR
                let dg = existing.g - avgG
                let db = existing.b - avgB
                return (dr * dr + dg * dg + db * db) > 0.045
            }

            if isDistinct {
                picked.append((avgR, avgG, avgB))
                if picked.count == 4 { break }
            }
        }

        guard !picked.isEmpty else { return nil }

        // Boost vibrancy slightly for aesthetic screen-edge glow
        let colors: [Color] = picked.map { rgb in
            let nsColor = NSColor(srgbRed: rgb.r, green: rgb.g, blue: rgb.b, alpha: 1.0)
            var h: CGFloat = 0
            var s: CGFloat = 0
            var b: CGFloat = 0
            var a: CGFloat = 1
            nsColor.usingColorSpace(.sRGB)?.getHue(&h, saturation: &s, brightness: &b, alpha: &a)
            let boostedS = min(1.0, max(s * 1.18, 0.48))
            let boostedB = min(1.0, max(b * 1.08, 0.52))
            return Color(hue: Double(h), saturation: Double(boostedS), brightness: Double(boostedB))
        }

        if colors.count == 1 {
            return [colors[0], colors[0].opacity(0.8), colors[0], colors[0].opacity(0.9)]
        }
        return colors
    }

    // MARK: - LRC Lyrics Fetching & Parsing

    private func fetchLyrics(for track: NowPlayingTrack, alternateSearch: Bool = false) {
        lyricsTask?.cancel()
        isFetchingLyrics = true
        lyricsAreSynced = false
        rawLyrics = []
        lyrics = []

        lyricsTask = Task { [weak self] in
            let outcome = await Self.fetchAndParseLRC(
                artist: track.artist,
                title: track.title,
                album: track.album,
                duration: track.duration,
                alternateSearch: alternateSearch
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                guard let self else { return }
                self.isFetchingLyrics = false
                self.lyricsAreSynced = outcome.isSynced
                self.rawLyrics = outcome.lines
                self.applyTenglishSetting()
            }
        }
    }

    nonisolated private static func alignTimestampsIfNeeded(
        _ lines: [LyricLine],
        sourceDuration: Double?,
        trackDuration: TimeInterval
    ) -> [LyricLine] {
        guard !lines.isEmpty,
              let lastTime = lines.last?.time,
              let srcDur = sourceDuration,
              srcDur > 30,
              trackDuration > 30 else {
            return lines
        }
        // Only scale if lyrics genuinely extend past the playing audio (avoid scaling when extra duration is outro silence)
        guard lastTime > trackDuration + 4.0 else {
            return lines
        }
        let ratio = trackDuration / srcDur
        guard ratio >= 0.85 && ratio <= 1.05 else {
            return lines
        }
        return lines.map { line in
            let scaled = min(max(0, line.time * ratio), trackDuration)
            return LyricLine(id: line.id, time: scaled, text: line.text)
        }
    }

    nonisolated private static func synthesizeTimedLyrics(from plain: String, duration: TimeInterval) -> [LyricLine] {
        let rawLines = plain
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { line in
                guard !line.isEmpty else { return false }
                // Filter out section headers like [Chorus], [Verse 1]
                if line.hasPrefix("[") && line.hasSuffix("]") { return false }
                return true
            }
        guard !rawLines.isEmpty else { return [] }

        let totalDur = max(duration, Double(rawLines.count) * 3.0)
        let introLead = min(14.0, totalDur * 0.06)
        let outroTail = min(16.0, totalDur * 0.08)
        let vocalWindow = max(Double(rawLines.count) * 1.5, totalDur - introLead - outroTail)

        let weights = rawLines.map { Double(max(6, $0.count)) }
        let totalWeight = max(1.0, weights.reduce(0, +))

        var cursor = introLead
        var result: [LyricLine] = []
        for (idx, text) in rawLines.enumerated() {
            result.append(LyricLine(time: cursor, text: text))
            cursor += (weights[idx] / totalWeight) * vocalWindow
        }
        return result
    }

    nonisolated private static func fetchLyricsOVH(artist: String, title: String, duration: TimeInterval) async -> [LyricLine] {
        struct OVHResponse: Decodable {
            let lyrics: String?
        }
        struct OVHSuggestResponse: Decodable {
            struct Item: Decodable {
                struct Artist: Decodable {
                    let name: String?
                }
                let title: String?
                let title_short: String?
                let duration: Double?
                let artist: Artist?
            }
            let data: [Item]?
        }

        func fetchV1(artist: String, title: String) async -> String? {
            let encArtist = artist.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? artist
            let encTitle = title.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? title
            guard let url = URL(string: "https://api.lyrics.ovh/v1/\(encArtist)/\(encTitle)") else { return nil }
            var req = URLRequest(url: url)
            req.timeoutInterval = 7
            req.setValue("VibeGlow/1.0 (macOS)", forHTTPHeaderField: "User-Agent")
            guard let (data, resp) = try? await URLSession.shared.data(for: req),
                  let http = resp as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let decoded = try? JSONDecoder().decode(OVHResponse.self, from: data),
                  let text = decoded.lyrics,
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return nil
            }
            return text
        }

        if let direct = await fetchV1(artist: artist, title: title) {
            let timed = synthesizeTimedLyrics(from: direct, duration: duration)
            if !timed.isEmpty { return timed }
        }

        // Use api.lyrics.ovh/suggest to resolve exact artist/title spelling
        for query in ["\(title) \(artist)", title] {
            let encQuery = query.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? query
            guard let url = URL(string: "https://api.lyrics.ovh/suggest/\(encQuery)") else { continue }
            var req = URLRequest(url: url)
            req.timeoutInterval = 7
            req.setValue("VibeGlow/1.0 (macOS)", forHTTPHeaderField: "User-Agent")
            guard let (data, resp) = try? await URLSession.shared.data(for: req),
                  let http = resp as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let decoded = try? JSONDecoder().decode(OVHSuggestResponse.self, from: data),
                  let items = decoded.data else {
                continue
            }

            let sorted = items.sorted { a, b in
                let da = abs((a.duration ?? duration) - duration)
                let db = abs((b.duration ?? duration) - duration)
                return da < db
            }
            for item in sorted.prefix(3) {
                guard let itemArtist = item.artist?.name else { continue }
                for candidateTitle in [item.title_short, item.title].compactMap({ $0 }) {
                    if let text = await fetchV1(artist: itemArtist, title: candidateTitle) {
                        let timed = synthesizeTimedLyrics(from: text, duration: duration)
                        if !timed.isEmpty { return timed }
                    }
                }
            }
        }

        return []
    }

    nonisolated private static func fetchITunesSingerName(artist: String, title: String) async -> String? {
        let query = "\(artist) \(title)".trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty,
              var components = URLComponents(string: "https://itunes.apple.com/search") else {
            return nil
        }
        components.queryItems = [
            URLQueryItem(name: "term", value: query),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: "1")
        ]
        guard let url = components.url,
              let (data, _) = try? await URLSession.shared.data(from: url) else {
            return nil
        }
        struct Resp: Decodable {
            struct Item: Decodable { let artistName: String? }
            let results: [Item]
        }
        return (try? JSONDecoder().decode(Resp.self, from: data))?.results.first?.artistName
    }

    nonisolated private static func cleanTrackMetadata(_ text: String) -> String {
        var cleaned = text
        let patterns = [
            #"\s*\((?:From|from|Original|Remaster|Feat|feat|ft\.|featuring|With|with|Live|Acoustic|Lyrical|Audio|Video|Version)[^)]*\)"#,
            #"\s*\[[^\]]*\]"#,
            #"\s*-\s*(?:From|Remaster|Single|EP|Deluxe|Live|Acoustic|Telugu|Hindi|Tamil|Lyrical|Official|Original Motion Picture Soundtrack).*$"#
        ]
        for pattern in patterns {
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(cleaned.startIndex..<cleaned.endIndex, in: cleaned)
                cleaned = regex.stringByReplacingMatches(in: cleaned, options: [], range: range, withTemplate: "")
            }
        }
        return cleaned
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: ".…-"))
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    nonisolated private static func fetchAndParseLRC(
        artist: String,
        title: String,
        album: String,
        duration: TimeInterval,
        alternateSearch: Bool
    ) async -> (lines: [LyricLine], isSynced: Bool) {
        struct LRCLibTrack: Decodable {
            let trackName: String?
            let artistName: String?
            let albumName: String?
            let duration: Double?
            let syncedLyrics: String?
            let plainLyrics: String?
        }

        func requestSingle(_ url: URL) async -> LRCLibTrack? {
            var request = URLRequest(url: url)
            request.timeoutInterval = 8
            request.setValue("VibeGlow/1.0 (macOS)", forHTTPHeaderField: "User-Agent")
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                    return nil
                }
                return try JSONDecoder().decode(LRCLibTrack.self, from: data)
            } catch {
                return nil
            }
        }

        @Sendable func requestSearch(_ queryItems: [URLQueryItem]) async -> [LRCLibTrack] {
            guard var components = URLComponents(string: "https://lrclib.net/api/search") else { return [] }
            components.queryItems = queryItems
            guard let url = components.url else { return [] }
            var request = URLRequest(url: url)
            request.timeoutInterval = 8
            request.setValue("VibeGlow/1.0 (macOS)", forHTTPHeaderField: "User-Agent")
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                    return []
                }
                return try JSONDecoder().decode([LRCLibTrack].self, from: data)
            } catch {
                return []
            }
        }

        let cleanTitle = cleanTrackMetadata(title)
        let baseTitle = cleanTitle.components(separatedBy: " - ").first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? cleanTitle
        let cleanAlbum = cleanTrackMetadata(album)
        let primaryArtist = artist.components(separatedBy: CharacterSet(charactersIn: ",&"))
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? artist

        // 1. Exact /api/get lookup with duration (only short-circuit if duration matches tightly)
        if !alternateSearch, var components = URLComponents(string: "https://lrclib.net/api/get") {
            var items = [
                URLQueryItem(name: "artist_name", value: artist),
                URLQueryItem(name: "track_name", value: title)
            ]
            if !album.isEmpty {
                items.append(URLQueryItem(name: "album_name", value: album))
            }
            if duration > 10 {
                items.append(URLQueryItem(name: "duration", value: String(Int(duration.rounded()))))
            }
            components.queryItems = items
            if let url = components.url, let result = await requestSingle(url), let synced = result.syncedLyrics {
                let durDiff = abs((result.duration ?? duration) - duration)
                if duration <= 10 || durDiff <= 6.0 {
                    let lines = parseLRC(synced)
                    if !lines.isEmpty {
                        return (alignTimestampsIfNeeded(lines, sourceDuration: result.duration, trackDuration: duration), true)
                    }
                }
            }
        }

        // 2. Concurrent multi-strategy search across LRCLIB so we find the closest duration-matched synced LRC
        async let albumSearchTask: [LRCLibTrack] = !cleanAlbum.isEmpty
            ? requestSearch([
                URLQueryItem(name: "track_name", value: cleanTitle),
                URLQueryItem(name: "album_name", value: cleanAlbum)
            ])
            : []
        async let artistTitleTask = requestSearch([
            URLQueryItem(name: "q", value: "\(primaryArtist) \(cleanTitle)")
        ])
        async let titleSearchTask = requestSearch([
            URLQueryItem(name: "track_name", value: cleanTitle)
        ])

        var candidates = await (albumSearchTask + artistTitleTask + titleSearchTask)

        // If no synced lyrics yet, also try iTunes singer name + broader q search
        if alternateSearch || candidates.allSatisfy({ ($0.syncedLyrics ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            if let itunesSinger = await fetchITunesSingerName(artist: primaryArtist, title: cleanTitle) {
                let singerFirst = itunesSinger.components(separatedBy: CharacterSet(charactersIn: ",&"))
                    .first?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? itunesSinger
                candidates += await requestSearch([
                    URLQueryItem(name: "q", value: "\(singerFirst) \(cleanTitle)")
                ])
            }
            candidates += await requestSearch([
                URLQueryItem(name: "q", value: cleanTitle)
            ])
            if baseTitle != cleanTitle && !baseTitle.isEmpty {
                candidates += await requestSearch([
                    URLQueryItem(name: "q", value: "\(primaryArtist) \(baseTitle)")
                ])
                candidates += await requestSearch([
                    URLQueryItem(name: "track_name", value: baseTitle)
                ])
            }
        }

        let normTitle = cleanTitle.lowercased()
        let normAlbum = cleanAlbum.lowercased()
        let normArtist = primaryArtist.lowercased()
        let variantWords = ["reprise", "instrumental", "karaoke", "lofi", "slowed", "reverb"]

        func score(_ item: LRCLibTrack) -> Double {
            let itemTitle = cleanTrackMetadata(item.trackName ?? "").lowercased()
            let itemAlbum = cleanTrackMetadata(item.albumName ?? "").lowercased()
            let itemArtist = (item.artistName ?? "").lowercased()

            var s = 0.0
            let hasSynced = !(item.syncedLyrics ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let hasPlain = !(item.plainLyrics ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

            if hasSynced {
                s += 300.0
            } else if hasPlain {
                s -= 200.0
            } else {
                return -2000.0
            }

            if itemTitle == normTitle {
                s += 55.0
            } else if itemTitle.contains(normTitle) || normTitle.contains(itemTitle) {
                s += 22.0
            } else {
                s -= 35.0
            }

            if !normAlbum.isEmpty && !itemAlbum.isEmpty {
                if itemAlbum == normAlbum {
                    s += 50.0
                } else if itemAlbum.contains(normAlbum) || normAlbum.contains(itemAlbum) {
                    s += 30.0
                }
            }

            if !normArtist.isEmpty && !itemArtist.isEmpty {
                if itemArtist.contains(normArtist) || normArtist.contains(itemArtist) {
                    s += 45.0
                }
            }

            if let d = item.duration, duration > 10 {
                let diff = abs(d - duration)
                if diff <= 4.0 {
                    s += 95.0
                } else if diff <= 8.0 {
                    s += 35.0
                } else if diff <= 15.0 {
                    s += 5.0
                } else {
                    s -= min(140.0, diff * 1.5)
                }
            }

            for vw in variantWords {
                if itemTitle.contains(vw) && !normTitle.contains(vw) {
                    s -= 55.0
                }
            }
            return s
        }

        let ranked = candidates.sorted { score($0) > score($1) }
        for best in ranked {
            if let synced = best.syncedLyrics {
                let lines = parseLRC(synced)
                if !lines.isEmpty {
                    return (alignTimestampsIfNeeded(lines, sourceDuration: best.duration, trackDuration: duration), true)
                }
            }
        }
        // Only use plainLyrics when ZERO synced LRC results exist across all queries
        for best in ranked {
            if let plain = best.plainLyrics {
                let timed = synthesizeTimedLyrics(from: plain, duration: duration)
                if !timed.isEmpty { return (timed, false) }
            }
        }

        // 3. Online fallback (lyrics.ovh) if LRCLIB has nothing
        let ovhLines = await fetchLyricsOVH(artist: primaryArtist, title: cleanTitle, duration: duration)
        if !ovhLines.isEmpty {
            return (ovhLines, false)
        }
        if baseTitle != cleanTitle && !baseTitle.isEmpty {
            let baseOvhLines = await fetchLyricsOVH(artist: primaryArtist, title: baseTitle, duration: duration)
            if !baseOvhLines.isEmpty {
                return (baseOvhLines, false)
            }
        }

        return ([], false)
    }

    nonisolated static func parseLRC(_ lrc: String) -> [LyricLine] {
        var parsed: [LyricLine] = []
        let pattern = #"\[(\d{1,3}):(\d{2})(?:\.(\d{1,3}))?\]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let inlineTagRegex = try? NSRegularExpression(pattern: #"<\d{1,3}:\d{2}(?:\.\d{1,3})?>"#, options: [])

        for rawLine in lrc.components(separatedBy: .newlines) {
            let nsLine = rawLine as NSString
            let matches = regex.matches(in: rawLine, range: NSRange(location: 0, length: nsLine.length))
            guard !matches.isEmpty else { continue }

            let lastEnd = matches.last!.range.location + matches.last!.range.length
            var text = nsLine.substring(from: lastEnd)
            if let inlineTagRegex {
                let r = NSRange(text.startIndex..<text.endIndex, in: text)
                text = inlineTagRegex.stringByReplacingMatches(in: text, options: [], range: r, withTemplate: "")
            }
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)

            for match in matches {
                let minStr = nsLine.substring(with: match.range(at: 1))
                let secStr = nsLine.substring(with: match.range(at: 2))
                let fracRange = match.range(at: 3)
                let fracStr = fracRange.location != NSNotFound ? nsLine.substring(with: fracRange) : "0"

                let minutes = Double(minStr) ?? 0
                let seconds = Double(secStr) ?? 0
                let fraction: Double
                switch fracStr.count {
                case 1: fraction = (Double(fracStr) ?? 0) / 10.0
                case 2: fraction = (Double(fracStr) ?? 0) / 100.0
                case 3: fraction = (Double(fracStr) ?? 0) / 1000.0
                default: fraction = 0
                }

                let time = minutes * 60.0 + seconds + fraction
                let displayText = text.isEmpty ? "♪" : text
                parsed.append(LyricLine(time: time, text: displayText))
            }
        }

        let sorted = parsed.sorted { $0.time < $1.time }
        // Collapse consecutive instrumental markers and trailing blank marker
        var cleaned: [LyricLine] = []
        for line in sorted {
            if line.text == "♪" && (cleaned.isEmpty || cleaned.last?.text == "♪") {
                continue
            }
            cleaned.append(line)
        }
        if let first = cleaned.first, first.time > 3.0 && first.text != "♪" {
            cleaned.insert(LyricLine(time: 0.0, text: "♪"), at: 0)
        }
        return cleaned
    }

    // MARK: - Sync Progress

    private func updateCurrentLyricProgress() {
        guard let track = currentTrack, !lyrics.isEmpty else {
            currentLineIndex = 0
            wordProgress = 0
            return
        }

        let effectiveTime = trackPosition + syncOffset

        var idx = 0
        for i in 0..<lyrics.count {
            if lyrics[i].time <= effectiveTime {
                idx = i
            } else {
                break
            }
        }

        if idx != currentLineIndex {
            currentLineIndex = idx
        }

        if lyrics[idx].text == "♪" {
            if idx + 1 < lyrics.count {
                let timeUntilNext = lyrics[idx + 1].time - effectiveTime
                let nextProg = timeUntilNext < 1.0 ? min(max(1.0 - timeUntilNext, 0.0), 0.99) : 0.0
                if abs(nextProg - wordProgress) > 0.001 {
                    wordProgress = nextProg
                }
            } else {
                wordProgress = 0.0
            }
            return
        }

        let start = lyrics[idx].time
        let nextTime: TimeInterval
        if idx + 1 < lyrics.count {
            let upcoming = lyrics[idx + 1]
            if upcoming.text == "♪" {
                nextTime = upcoming.time
            } else {
                nextTime = min(upcoming.time, start + 10.0)
            }
        } else {
            nextTime = min(track.duration, start + 6.0)
        }

        let span = max(0.8, (nextTime - start) * 0.92)
        let rawProgress = (effectiveTime - start) / span
        let clampedProgress = min(max(rawProgress, 0.0), 1.0)
        if abs(clampedProgress - wordProgress) > 0.001 {
            wordProgress = clampedProgress
        }
    }

    // MARK: - Demo Fallback for Dashboard Preview

    static let sampleLyrics: [LyricLine] = [
        LyricLine(time: 0, text: "Nuvvu vennela raatri lo star la shine"),
        LyricLine(time: 4, text: "Varsham chinuku lo prema fire tonight"),
        LyricLine(time: 8, text: "Chandamama sky lo dreams fly high")
    ]
}

private extension Double {
    func rounded(toPlaces places: Int) -> Double {
        let divisor = pow(10.0, Double(places))
        return (self * divisor).rounded() / divisor
    }
}
