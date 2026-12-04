import SwiftUI

struct LyricStageView: View {
    let style: LyricStyle
    let line: LyricLine
    let previousLine: LyricLine?
    let nextLine: LyricLine?
    let allLyrics: [LyricLine]
    let currentLineIndex: Int
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let track: NowPlayingTrack?
    let artworkImage: NSImage?
    let isPreview: Bool
    var duetLeadMode: DuetLeadMode = .auto

    var body: some View {
        let stage = Group {
            switch style {
            case .depthRush:
                DepthRushView(
                    line: line,
                    allLyrics: allLyrics,
                    currentLineIndex: currentLineIndex,
                    wordProgress: wordProgress,
                    fontScale: fontScale,
                    isPreview: isPreview
                )
            case .constellation:
                ConstellationView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview
                )
            case .visual:
                Visual3DEmojiView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview
                )
            case .ship:
                Ship3DView(
                    line: line,
                    nextLine: nextLine,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview
                )
            case .fisheye:
                FisheyeView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview,
                    emojis: false
                )
            case .fisheyeVisual:
                FisheyeView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview,
                    emojis: true
                )
            case .codestyle:
                CodestyleView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview,
                    emojis: false
                )
            case .codestyleVisual:
                CodestyleView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview,
                    emojis: true
                )
            case .branches:
                BranchesView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview
                )
            case .web:
                WebView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    isPreview: isPreview
                )
            case .animeDuet:
                AnimeDuetView(
                    line: line,
                    allLyrics: allLyrics,
                    currentLineIndex: currentLineIndex,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    track: track,
                    isPreview: isPreview,
                    duetLeadMode: duetLeadMode
                )
            case .nativeMessages:
                NativeMessagesView(
                    line: line,
                    allLyrics: allLyrics,
                    currentLineIndex: currentLineIndex,
                    wordProgress: wordProgress,
                    fontScale: fontScale,
                    track: track,
                    artworkImage: artworkImage,
                    isPreview: isPreview
                )
            case .nativeMoney:
                NativeMoneyView(
                    line: line,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    track: track,
                    artworkImage: artworkImage,
                    isPreview: isPreview
                )
            case .nativeMap:
                NativeMapView(
                    line: line,
                    nextLine: nextLine,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    track: track,
                    isPreview: isPreview
                )
            case .nativeNotifications:
                NativeNotificationsView(
                    line: line,
                    allLyrics: allLyrics,
                    currentLineIndex: currentLineIndex,
                    wordProgress: wordProgress,
                    glowColors: glowColors,
                    fontScale: fontScale,
                    track: track,
                    artworkImage: artworkImage,
                    isPreview: isPreview
                )
            }
        }

        if style == .depthRush || style == .nativeMessages || style == .nativeNotifications || style == .animeDuet {
            // Skip .id(line.id) for continuous cross-line animation in .depthRush, .nativeMessages, .nativeNotifications, and .animeDuet
            stage
        } else {
            stage
                .id(line.id)
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .animation(.spring(response: 0.42, dampingFraction: 0.78), value: line.id)
        }
    }
}

// MARK: - Helpers & Continuous Cross-Line Top-Notch Z-Depth Conveyor

private func splitWords(_ text: String) -> [String] {
    let parts = text.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    return parts.isEmpty ? ["♪"] : parts
}

private func activeWordIndex(for words: [String], progress: Double) -> Int {
    guard !words.isEmpty else { return 0 }
    let clamped = min(max(progress, 0.0), 0.9999)
    return min(words.count - 1, Int(clamped * Double(words.count)))
}

private func deterministicHash(_ string: String) -> UInt64 {
    var hash: UInt64 = 14695981039346656037
    for byte in string.utf8 {
        hash ^= UInt64(byte)
        hash &*= 1099511628211
    }
    return hash
}

private func pseudoRandom(seed: UInt64, index: Int) -> Double {
    var x = seed &+ UInt64(index &* 2654435761)
    x ^= x >> 33
    x &*= 0xff51afd7ed558ccd
    x ^= x >> 33
    x &*= 0xc4ceb9fe1a85ec53
    x ^= x >> 33
    return Double(x % 10000) / 10000.0
}

// MARK: - 0. Depth Rush View (Exclusive Top-Notch Z-Depth Conveyor, Pure Typography)

private struct DepthRushGlobalWord: Identifiable {
    let globalIndex: Int
    let lineIndex: Int
    let wordIndexInLine: Int
    let word: String
    let lineSeed: UInt64

    var id: Int { globalIndex }
}

private struct DepthRushConveyor {
    let globalCursor: Double
    let visibleWords: [DepthRushGlobalWord]

    init(allLyrics: [LyricLine], fallbackLine: LyricLine, currentLineIndex: Int, wordProgress: Double) {
        let lines = allLyrics.isEmpty ? [fallbackLine] : allLyrics
        let safeIdx = min(max(0, currentLineIndex), lines.count - 1)

        var collected: [DepthRushGlobalWord] = []
        var lineStartOffsets: [Int] = []
        collected.reserveCapacity(lines.count * 6)
        lineStartOffsets.reserveCapacity(lines.count)

        for (lIdx, l) in lines.enumerated() {
            lineStartOffsets.append(collected.count)
            let seed = deterministicHash(l.text)
            let tokens = splitWords(l.text)
            for (wIdx, token) in tokens.enumerated() {
                collected.append(
                    DepthRushGlobalWord(
                        globalIndex: collected.count,
                        lineIndex: lIdx,
                        wordIndexInLine: wIdx,
                        word: token,
                        lineSeed: seed
                    )
                )
            }
        }

        let currentStart = lineStartOffsets[safeIdx]
        let currentEnd = (safeIdx + 1 < lineStartOffsets.count) ? lineStartOffsets[safeIdx + 1] : collected.count
        let currentCount = max(1, currentEnd - currentStart)
        let clampedProg = min(max(wordProgress, 0.0), 0.9999)
        let cursor = Double(currentStart) + clampedProg * Double(currentCount)
        self.globalCursor = cursor

        if collected.isEmpty {
            self.visibleWords = []
        } else {
            let floorC = Int(floor(cursor))
            let startG = max(0, floorC - 1)
            let endG = min(collected.count - 1, floorC + 4)
            self.visibleWords = startG <= endG ? Array(collected[startG...endG]) : []
        }
    }
}

struct DepthRushView: View {
    let line: LyricLine
    let allLyrics: [LyricLine]
    let currentLineIndex: Int
    let wordProgress: Double
    let fontScale: Double
    let isPreview: Bool

    var body: some View {
        let conveyor = DepthRushConveyor(
            allLyrics: allLyrics,
            fallbackLine: line,
            currentLineIndex: currentLineIndex,
            wordProgress: wordProgress
        )
        let baseFont = (isPreview ? 34.0 : 72.0) * fontScale
        let spreadX = isPreview ? 28.0 : 68.0

        GeometryReader { geo in
            let notchY = isPreview ? -geo.size.height * 0.42 : -geo.size.height * 0.48
            let focalY: CGFloat = isPreview ? 22.0 : 52.0

            ZStack {
                ForEach(conveyor.visibleWords) { item in
                    let delta = Double(item.globalIndex) - conveyor.globalCursor
                    let baseX = CGFloat((pseudoRandom(seed: item.lineSeed, index: item.wordIndexInLine) - 0.5) * spreadX)

                    if delta > 0.0 {
                        let t = min(1.0, delta / 4.0)
                        let yOffset = focalY + CGFloat(t) * (notchY - focalY)
                        let xOffset = baseX * CGFloat(1.0 - t)
                        let scale = CGFloat(max(0.14, pow(0.64, delta)))
                        let opacity = max(0.0, 1.0 - delta * 0.22)

                        Text(item.word)
                            .font(.system(size: baseFont, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .shadow(color: .black.opacity(0.65), radius: isPreview ? 8 : 16, y: 4)
                            .scaleEffect(scale)
                            .blur(radius: 0.0)
                            .opacity(opacity)
                            .offset(x: xOffset, y: yOffset)
                            .zIndex(100.0 - delta)
                    } else {
                        let exitT = -delta
                        let yOffset = focalY + CGFloat(exitT) * (isPreview ? 44.0 : 110.0)
                        let scale = CGFloat(1.0 + exitT * 1.25)
                        let blur = CGFloat(exitT) * 16.0
                        let opacity = max(0.0, 1.0 - pow(exitT, 1.25) * 1.2)

                        Text(item.word)
                            .font(.system(size: baseFont, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .shadow(color: .black.opacity(0.65), radius: isPreview ? 8 : 16, y: 4)
                            .scaleEffect(scale)
                            .blur(radius: blur)
                            .opacity(opacity)
                            .offset(x: baseX, y: yOffset)
                            .zIndex(100.0 - delta)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }
}

// MARK: - 1. Constellation View

struct ConstellationView: View {
    let line: LyricLine
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let isPreview: Bool

    var body: some View {
        let words = splitWords(line.text)
        let activeIdx = activeWordIndex(for: words, progress: wordProgress)
        let accent = glowColors.first ?? .cyan
        let secondary = glowColors.dropFirst().first ?? .purple

        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                let points = starPositions(for: words, seedText: line.text, size: geo.size)
                let reticlePoint = interpolatedReticle(points: points, wordsCount: words.count, progress: wordProgress)

                ZStack {
                    // Ambient twinkling starfield + constellation edges
                    Canvas { ctx, size in
                        let bgSeed = deterministicHash(line.text + "_bg")
                        let starCount = isPreview ? 24 : 55
                        for i in 0..<starCount {
                            let sx = pseudoRandom(seed: bgSeed, index: i * 2) * size.width
                            let sy = pseudoRandom(seed: bgSeed, index: i * 2 + 1) * size.height
                            let twinkle = 0.25 + 0.55 * abs(sin(t * 1.4 + Double(i) * 0.9))
                            let r = (i % 3 == 0 ? 2.2 : 1.3)
                            let rect = CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)
                            ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(twinkle * 0.55)))
                        }

                        // Connecting geometric constellation lines
                        if points.count > 1 {
                            var fullPath = Path()
                            fullPath.move(to: points[0])
                            for pt in points.dropFirst() {
                                fullPath.addLine(to: pt)
                            }
                            ctx.stroke(
                                fullPath,
                                with: .color(.white.opacity(0.18)),
                                style: StrokeStyle(lineWidth: 1.1, dash: [4, 5])
                            )

                            // Glowing lit path up to reticle
                            var litPath = Path()
                            litPath.move(to: points[0])
                            let litEnd = min(activeIdx, points.count - 1)
                            if litEnd >= 1 {
                                for i in 1...litEnd {
                                    litPath.addLine(to: points[i])
                                }
                            }
                            litPath.addLine(to: reticlePoint)
                            ctx.stroke(
                                litPath,
                                with: .linearGradient(
                                    Gradient(colors: [accent, secondary]),
                                    startPoint: points.first ?? .zero,
                                    endPoint: reticlePoint
                                ),
                                style: StrokeStyle(lineWidth: isPreview ? 1.8 : 2.5, lineCap: .round, lineJoin: .round)
                            )
                        }
                    }

                    // Word star nodes
                    ForEach(Array(words.enumerated()), id: \.offset) { idx, word in
                        let pt = points[idx]
                        let isActive = idx == activeIdx
                        let isSung = idx < activeIdx
                        let baseFont = (isPreview ? 15.0 : 28.0) * fontScale
                        let floatY = sin(t * 1.8 + Double(idx) * 1.1) * (isPreview ? 2.5 : 5.0)
                        let wordEmoji = WordEmojiMapper.emoji(for: word)

                        VStack(spacing: isPreview ? 3 : 6) {
                            Circle()
                                .fill(isActive ? Color.white : (isSung ? accent : Color.white.opacity(0.45)))
                                .frame(width: isActive ? (isPreview ? 9 : 13) : 6, height: isActive ? (isPreview ? 9 : 13) : 6)
                                .shadow(color: isActive ? accent : (isSung ? accent.opacity(0.7) : .clear), radius: isActive ? 10 : 5)

                            HStack(spacing: isPreview ? 3 : 6) {
                                Text(word)
                                    .font(.system(size: isActive ? baseFont * 1.24 : baseFont * 0.92, weight: isActive ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(
                                        isActive ? Color.white : (isSung ? Color.white.opacity(0.88) : Color.white.opacity(0.42))
                                    )
                                    .shadow(color: isActive ? accent.opacity(0.95) : .black.opacity(0.75), radius: isActive ? 12 : 4)

                                if let wordEmoji {
                                    Text(wordEmoji)
                                        .font(.system(size: isActive ? baseFont * 1.05 : baseFont * 0.8))
                                        .opacity(isActive || isSung ? 1.0 : 0.65)
                                }
                            }
                        }
                        .scaleEffect(isActive ? 1.12 : (isSung ? 1.0 : 0.92))
                        .position(x: pt.x, y: pt.y + floatY)
                        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: activeIdx)
                    }

                    // Animated ⊕ Crosshair Reticle gliding star-to-star
                    ZStack {
                        Circle()
                            .stroke(accent.opacity(0.65), lineWidth: 1.5)
                            .frame(width: isPreview ? 24 : 36, height: isPreview ? 24 : 36)
                        Text("⊕")
                            .font(.system(size: isPreview ? 18 : 26, weight: .light))
                            .foregroundStyle(Color.white)
                            .shadow(color: accent, radius: 10)
                    }
                    .rotationEffect(.degrees(t * 28))
                    .position(x: reticlePoint.x, y: reticlePoint.y - (isPreview ? 8 : 14))
                    .animation(.spring(response: 0.36, dampingFraction: 0.8), value: reticlePoint.x)
                    .animation(.spring(response: 0.36, dampingFraction: 0.8), value: reticlePoint.y)
                }
            }
        }
    }

    private func starPositions(for words: [String], seedText: String, size: CGSize) -> [CGPoint] {
        let count = words.count
        guard count > 0 else { return [] }
        let safeW = max(120.0, size.width)
        let safeH = max(120.0, size.height)

        let seed = deterministicHash(seedText)
        let padX = min(max(56.0, safeW * 0.14), safeW * 0.4)
        let topPad = min(max(46.0, safeH * 0.18), safeH * 0.35)
        let bottomPad = min(max(46.0, safeH * (isPreview ? 0.18 : 0.22)), safeH * 0.35)
        let maxX = max(padX + 10.0, safeW - padX)
        let maxY = max(topPad + 10.0, safeH - bottomPad)
        let usableW = maxX - padX
        let usableH = maxY - topPad

        var points: [CGPoint] = []
        for i in 0..<count {
            let rx = pseudoRandom(seed: seed, index: i * 3 + 1)
            let ry = pseudoRandom(seed: seed, index: i * 3 + 2)
            let flowBias = count > 1 ? Double(i) / Double(count - 1) : 0.5
            let mixedX = (flowBias * 0.45 + rx * 0.55)
            points.append(CGPoint(x: padX + mixedX * usableW, y: topPad + ry * usableH))
        }

        let minDist = isPreview ? min(safeW, safeH) * 0.24 : min(safeW, safeH) * 0.18
        for _ in 0..<18 {
            for i in 0..<points.count {
                for j in (i + 1)..<points.count {
                    var dx = points[j].x - points[i].x
                    var dy = points[j].y - points[i].y
                    var dist = hypot(dx, dy)
                    if dist < 1.0 {
                        dx = 12
                        dy = 8
                        dist = hypot(dx, dy)
                    }
                    if dist < minDist {
                        let push = (minDist - dist) * 0.5
                        let ux = dx / dist
                        let uy = dy / dist
                        points[i].x = min(max(padX, points[i].x - ux * push), maxX)
                        points[i].y = min(max(topPad, points[i].y - uy * push), maxY)
                        points[j].x = min(max(padX, points[j].x + ux * push), maxX)
                        points[j].y = min(max(topPad, points[j].y + uy * push), maxY)
                    }
                }
            }
        }
        return points
    }

    private func interpolatedReticle(points: [CGPoint], wordsCount: Int, progress: Double) -> CGPoint {
        guard !points.isEmpty else { return .zero }
        if points.count == 1 { return points[0] }
        let scaled = min(max(progress, 0), 0.9999) * Double(wordsCount)
        let idx = min(points.count - 1, Int(scaled))
        let frac = scaled - Double(idx)
        let nextIdx = min(points.count - 1, idx + 1)
        let p1 = points[idx]
        let p2 = points[nextIdx]
        let smooth = frac * frac * (3 - 2 * frac)
        return CGPoint(x: p1.x + (p2.x - p1.x) * smooth, y: p1.y + (p2.y - p1.y) * smooth)
    }
}

// MARK: - 2. Visual 3D Emoji View

struct Visual3DEmojiView: View {
    let line: LyricLine
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let isPreview: Bool

    var body: some View {
        let words = splitWords(line.text)
        let activeIdx = activeWordIndex(for: words, progress: wordProgress)
        let accent = glowColors.first ?? .pink
        let secondary = glowColors.dropFirst().first ?? .orange

        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let tiltX = sin(t * 1.1) * 7.0
            let tiltY = cos(t * 0.9) * 11.0
            let baseFont = (isPreview ? 20.0 : 40.0) * fontScale

            VStack(spacing: isPreview ? 6 : 12) {
                let windowStart = max(0, activeIdx - 2)
                let windowEnd = min(words.count - 1, activeIdx + 2)
                ForEach(windowStart...windowEnd, id: \.self) { idx in
                    let word = words[idx]
                    let isActive = idx == activeIdx
                    let emoji = WordEmojiMapper.emoji(for: word)

                    HStack(spacing: isPreview ? 8 : 14) {
                        Text(word)
                            .font(.system(size: isActive ? baseFont : baseFont * 0.72, weight: isActive ? .heavy : .semibold, design: .rounded))
                            .foregroundStyle(isActive ? Color.white : Color.white.opacity(0.42))

                        if let emoji {
                            Text(emoji)
                                .font(.system(size: isActive ? baseFont * 1.05 : baseFont * 0.72))
                                .rotation3DEffect(.degrees(sin(t * 2.5 + Double(idx)) * 16), axis: (x: 0.2, y: 1.0, z: 0.1))
                                .scaleEffect(isActive ? 1.18 : 0.88)
                        }
                    }
                    .padding(.horizontal, isActive ? (isPreview ? 14 : 24) : 10)
                    .padding(.vertical, isActive ? (isPreview ? 6 : 10) : 2)
                    .background {
                        if isActive {
                            Capsule()
                                .fill(.ultraThinMaterial)
                                .overlay(
                                    Capsule()
                                        .fill(Color.black.opacity(0.32))
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(
                                            LinearGradient(colors: [accent.opacity(0.85), secondary.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                            lineWidth: 1.5
                                        )
                                )
                                .shadow(color: accent.opacity(0.45), radius: 16, y: 4)
                        }
                    }
                    .scaleEffect(isActive ? 1.04 : 0.92)
                    .opacity(isActive ? 1.0 : 0.6)
                }
            }
            .rotation3DEffect(.degrees(tiltX), axis: (x: 1, y: 0, z: 0))
            .rotation3DEffect(.degrees(tiltY), axis: (x: 0, y: 1, z: 0))
            .animation(.spring(response: 0.42, dampingFraction: 0.78), value: activeIdx)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - 3. Ship 3D View

struct Ship3DView: View {
    let line: LyricLine
    let nextLine: LyricLine?
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let isPreview: Bool

    var body: some View {
        let words = splitWords(line.text)
        let activeIdx = activeWordIndex(for: words, progress: wordProgress)
        let accent = glowColors.first ?? .cyan
        let secondary = glowColors.dropFirst().first ?? .mint
        let baseFont = (isPreview ? 20.0 : 42.0) * fontScale

        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                let maxWidth = geo.size.width * 0.84
                VStack(spacing: isPreview ? 12 : 22) {
                    FlowWordsLayout(spacing: isPreview ? 8 : 16, lineSpacing: isPreview ? 8 : 14) {
                        ForEach(Array(words.enumerated()), id: \.offset) { idx, word in
                            let revealed = idx <= activeIdx
                            let isActive = idx == activeIdx
                            let emoji = WordEmojiMapper.emoji(for: word)

                            HStack(spacing: isPreview ? 4 : 8) {
                                Text(word.uppercased())
                                    .font(.system(size: baseFont, weight: .black, design: .rounded))
                                    .tracking(1.1)
                                    .foregroundStyle(
                                        isActive
                                        ? AnyShapeStyle(LinearGradient(colors: [.white, accent], startPoint: .top, endPoint: .bottom))
                                        : AnyShapeStyle(Color.white.opacity(revealed ? 0.90 : 0.24))
                                    )
                                    .shadow(color: isActive ? accent.opacity(0.9) : .black.opacity(0.6), radius: isActive ? 16 : 4)

                                if let emoji, revealed {
                                    Text(emoji)
                                        .font(.system(size: baseFont * 0.9))
                                        .scaleEffect(isActive ? 1.18 : 0.95)
                                        .transition(.scale.combined(with: .opacity))
                                }
                            }
                            .offset(y: revealed ? 0 : (isPreview ? 10 : 18))
                            .scaleEffect(isActive ? 1.07 : (revealed ? 1.0 : 0.90))
                            .opacity(revealed ? 1.0 : 0.28)
                        }
                    }
                    .frame(maxWidth: maxWidth)

                    if let next = nextLine {
                        let nextEmoji = WordEmojiMapper.emojis(in: next.text).first
                        HStack(spacing: isPreview ? 5 : 8) {
                            Text(next.text)
                                .font(.system(size: baseFont * 0.52, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.55))
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                            if let nextEmoji {
                                Text(nextEmoji)
                                    .font(.system(size: baseFont * 0.50))
                                    .opacity(0.65)
                            }
                        }
                        .frame(maxWidth: maxWidth * 0.85)
                        .blur(radius: isPreview ? 1.3 : 2.0)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .rotation3DEffect(.degrees(10 + sin(t * 0.7) * 2.5), axis: (x: 1, y: -0.25, z: 0.04), perspective: 0.7)
                .animation(.spring(response: 0.38, dampingFraction: 0.82), value: activeIdx)
                .frame(width: geo.size.width, height: geo.size.height)
                .shadow(color: secondary.opacity(0.32), radius: 22)
            }
        }
    }
}

// MARK: - 4 & 5. Fisheye & Fisheye Emoji View (8mm Optical Barrel Lens)

struct FisheyeView: View {
    let line: LyricLine
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let isPreview: Bool
    let emojis: Bool

    var body: some View {
        let words = splitWords(line.text)
        let activeIdx = activeWordIndex(for: words, progress: wordProgress)
        let accent = glowColors.first ?? .cyan
        let secondary = glowColors.dropFirst().first ?? .purple
        let baseFont = (isPreview ? 29.0 : 64.0) * fontScale
        let lensDiameter: CGFloat = isPreview ? 236 : 418
        let lensRadius: CGFloat = lensDiameter * 0.5

        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let breathe = 1.0 + sin(t * 1.4) * 0.025

            ZStack {
                // Optical 8mm Fisheye glass aperture with geodesic barrel grid & chromatic lens flare
                Canvas { ctx, size in
                    let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                    let r = min(size.width, size.height) * 0.46 * CGFloat(breathe)
                    let circleRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)

                    // Subtle dark tinted concave optical glass fill
                    ctx.fill(
                        Path(ellipseIn: circleRect),
                        with: .radialGradient(
                            Gradient(colors: [
                                accent.opacity(0.14),
                                secondary.opacity(0.08),
                                Color.black.opacity(0.45)
                            ]),
                            center: center,
                            startRadius: 4,
                            endRadius: r
                        )
                    )

                    // Geodesic curved spherical lens longitude & latitude distortion arcs
                    ctx.drawLayer { layerCtx in
                        layerCtx.clip(to: Path(ellipseIn: circleRect))
                        let gridCount = 5
                        for i in -gridCount...gridCount {
                            if i == 0 { continue }
                            let frac = CGFloat(i) / CGFloat(gridCount)
                            let offset = frac * r * 0.88
                            let bulge = frac * r * 0.44

                            var vCurve = Path()
                            vCurve.move(to: CGPoint(x: center.x + offset * 0.55, y: center.y - r))
                            vCurve.addQuadCurve(
                                to: CGPoint(x: center.x + offset * 0.55, y: center.y + r),
                                control: CGPoint(x: center.x + offset + bulge, y: center.y)
                            )
                            layerCtx.stroke(vCurve, with: .color(.white.opacity(0.09)), lineWidth: 0.9)

                            var hCurve = Path()
                            hCurve.move(to: CGPoint(x: center.x - r, y: center.y + offset * 0.55))
                            hCurve.addQuadCurve(
                                to: CGPoint(x: center.x + r, y: center.y + offset * 0.55),
                                control: CGPoint(x: center.x, y: center.y + offset + bulge)
                            )
                            layerCtx.stroke(hCurve, with: .color(.white.opacity(0.09)), lineWidth: 0.9)
                        }

                        // Rotating top specular glass highlight crescent
                        let sheenAngle = CGFloat(sin(t * 0.7) * 0.18 - 0.65)
                        let sheenCenter = CGPoint(
                            x: center.x + cos(sheenAngle) * r * 0.38,
                            y: center.y + sin(sheenAngle) * r * 0.38
                        )
                        let sheenRect = CGRect(x: sheenCenter.x - r * 0.55, y: sheenCenter.y - r * 0.32, width: r * 1.1, height: r * 0.64)
                        layerCtx.fill(
                            Path(ellipseIn: sheenRect),
                            with: .linearGradient(
                                Gradient(colors: [.white.opacity(0.18), .clear]),
                                startPoint: CGPoint(x: sheenCenter.x, y: sheenRect.minY),
                                endPoint: CGPoint(x: sheenCenter.x, y: sheenRect.maxY)
                            )
                        )
                    }

                    // Chromatic aberration dual outer optical rim
                    ctx.stroke(
                        Path(ellipseIn: circleRect.insetBy(dx: -2, dy: -2)),
                        with: .color(Color.cyan.opacity(0.45)),
                        lineWidth: 1.4
                    )
                    ctx.stroke(
                        Path(ellipseIn: circleRect.insetBy(dx: 2, dy: 2)),
                        with: .color(Color.pink.opacity(0.40)),
                        lineWidth: 1.4
                    )
                    ctx.stroke(
                        Path(ellipseIn: circleRect),
                        with: .linearGradient(
                            Gradient(colors: [.white.opacity(0.75), accent.opacity(0.55), .white.opacity(0.35)]),
                            startPoint: CGPoint(x: circleRect.minX, y: circleRect.minY),
                            endPoint: CGPoint(x: circleRect.maxX, y: circleRect.maxY)
                        ),
                        lineWidth: 2.0
                    )

                    // Inner aperture ring + focal reticle brackets
                    let innerRect = circleRect.insetBy(dx: r * 0.28, dy: r * 0.28)
                    ctx.stroke(
                        Path(ellipseIn: innerRect),
                        with: .color(.white.opacity(0.16)),
                        style: StrokeStyle(lineWidth: 1.0, dash: [4, 6])
                    )

                    let tickLen: CGFloat = isPreview ? 10 : 18
                    let boxW: CGFloat = r * 0.78
                    let boxH: CGFloat = r * 0.26
                    for sx in [-1.0, 1.0] {
                        for sy in [-1.0, 1.0] {
                            let cx = center.x + CGFloat(sx) * boxW
                            let cy = center.y + CGFloat(sy) * boxH
                            var corner = Path()
                            corner.move(to: CGPoint(x: cx - CGFloat(sx) * tickLen, y: cy))
                            corner.addLine(to: CGPoint(x: cx, y: cy))
                            corner.addLine(to: CGPoint(x: cx, y: cy - CGFloat(sy) * tickLen))
                            ctx.stroke(corner, with: .color(.white.opacity(0.45)), lineWidth: 1.6)
                        }
                    }
                }
                .frame(width: lensDiameter, height: lensDiameter)
                .allowsHitTesting(false)

                // Spherical dome curved word depth stack (centered, no notch drop)
                ForEach(Array(words.enumerated()), id: \.offset) { idx, word in
                    let delta = idx - activeIdx
                    if abs(delta) <= 2 {
                        let isActive = delta == 0
                        let scale: CGFloat = isActive ? 1.08 : (abs(delta) == 1 ? 0.60 : 0.36)
                        let yOffset: CGFloat = CGFloat(delta) * (isPreview ? 44.0 : 92.0)
                        let pitchDeg = Double(delta) * -22.0
                        let blurRadius: CGFloat = isActive ? 0.0 : (abs(delta) == 1 ? 2.6 : 5.6)
                        let opacity: Double = isActive ? 1.0 : (abs(delta) == 1 ? 0.56 : 0.24)
                        let emoji = emojis ? WordEmojiMapper.emoji(for: word) : nil

                        HStack(spacing: isPreview ? 8 : 16) {
                            ZStack {
                                if isActive {
                                    Text(word)
                                        .font(.system(size: baseFont, weight: .black, design: .rounded))
                                        .foregroundStyle(Color.cyan.opacity(0.65))
                                        .offset(x: -1.6, y: -0.6)
                                    Text(word)
                                        .font(.system(size: baseFont, weight: .black, design: .rounded))
                                        .foregroundStyle(Color.pink.opacity(0.65))
                                        .offset(x: 1.6, y: 0.6)
                                }
                                Text(word)
                                    .font(.system(size: baseFont, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                    .shadow(color: isActive ? accent.opacity(0.85) : .black.opacity(0.6), radius: isActive ? 16 : 6)
                            }

                            if let emoji {
                                Text(emoji)
                                    .font(.system(size: baseFont * 0.94))
                                    .rotation3DEffect(.degrees(sin(t * 2.4) * 18), axis: (x: 0.2, y: 1, z: 0.1))
                                    .offset(y: sin(t * 3.0) * (isPreview ? 3 : 6))
                                    .shadow(color: accent.opacity(0.45), radius: 10)
                            }
                        }
                        .padding(.horizontal, isActive ? (isPreview ? 14 : 24) : 0)
                        .padding(.vertical, isActive ? (isPreview ? 5 : 8) : 0)
                        .background {
                            if isActive {
                                Capsule()
                                    .fill(.ultraThinMaterial.opacity(0.55))
                                    .overlay(Capsule().stroke(.white.opacity(0.26), lineWidth: 1))
                            }
                        }
                        .rotation3DEffect(.degrees(pitchDeg), axis: (x: 1, y: 0, z: 0), perspective: 0.65)
                        .scaleEffect(scale)
                        .offset(y: yOffset)
                        .blur(radius: blurRadius)
                        .opacity(opacity)
                        .zIndex(isActive ? 10 : Double(5 - abs(delta)))
                    }
                }
                .frame(width: lensRadius * 2.2)
            }
            .animation(.spring(response: 0.40, dampingFraction: 0.78), value: activeIdx)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - 6 & 7. Codestyle & Codestyle Emoji View

struct CodestyleView: View {
    let line: LyricLine
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let isPreview: Bool
    let emojis: Bool

    var body: some View {
        let accent = glowColors.first ?? .green
        let secondary = glowColors.dropFirst().first ?? .cyan
        let baseFont = (isPreview ? 15.0 : 30.0) * fontScale
        let fullChars = Array(line.text)
        let revealedCount = max(1, min(fullChars.count, Int(ceil(wordProgress * Double(fullChars.count)))))
        let typedText = String(fullChars.prefix(revealedCount))
        let inlineEmojis = emojis ? WordEmojiMapper.emojis(in: typedText) : []

        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let cursorOn = sin(t * 6.5) > -0.15

            VStack(alignment: .leading, spacing: isPreview ? 6 : 10) {
                HStack(spacing: 6) {
                    Circle().fill(Color(red: 1.0, green: 0.38, blue: 0.34)).frame(width: isPreview ? 7 : 10, height: isPreview ? 7 : 10)
                    Circle().fill(Color(red: 1.0, green: 0.76, blue: 0.24)).frame(width: isPreview ? 7 : 10, height: isPreview ? 7 : 10)
                    Circle().fill(Color(red: 0.24, green: 0.84, blue: 0.40)).frame(width: isPreview ? 7 : 10, height: isPreview ? 7 : 10)
                    Text("vibeglow.lyrics")
                        .font(.system(size: isPreview ? 10 : 13, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.5))
                        .padding(.leading, 4)
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(">")
                        .font(.system(size: baseFont, weight: .bold, design: .monospaced))
                        .foregroundStyle(accent)

                    (
                        Text(typedText)
                            .foregroundColor(.white)
                        + Text(cursorOn ? " ▋" : "  ")
                            .foregroundColor(accent)
                    )
                    .font(.system(size: baseFont, weight: .semibold, design: .monospaced))
                    .multilineTextAlignment(.leading)

                    if !inlineEmojis.isEmpty {
                        HStack(spacing: 4) {
                            ForEach(Array(inlineEmojis.enumerated()), id: \.offset) { _, em in
                                Text(em)
                                    .font(.system(size: baseFont * 0.95))
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, isPreview ? 16 : 28)
            .padding(.vertical, isPreview ? 14 : 22)
            .background(
                RoundedRectangle(cornerRadius: isPreview ? 16 : 24, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: isPreview ? 16 : 24, style: .continuous)
                            .fill(Color.black.opacity(0.55))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: isPreview ? 16 : 24, style: .continuous)
                            .stroke(
                                LinearGradient(colors: [accent.opacity(0.8), secondary.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 1.5
                            )
                    )
            )
            .shadow(color: accent.opacity(0.35), radius: 20, y: 6)
            .padding(.horizontal, isPreview ? 18 : 64)
            .animation(.spring(response: 0.42, dampingFraction: 0.78), value: revealedCount)
        }
    }
}

// MARK: - 8. Branches View (Motion Scene)

struct BranchesView: View {
    let line: LyricLine
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let isPreview: Bool

    var body: some View {
        let words = splitWords(line.text)
        let activeIdx = activeWordIndex(for: words, progress: wordProgress)
        let accent = glowColors.first ?? .green
        let secondary = glowColors.dropFirst().first ?? .teal
        let baseFont = (isPreview ? 15.0 : 28.0) * fontScale
        let seed = deterministicHash(line.text)

        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let nodes = branchNodes(count: words.count, width: w, height: h, seed: seed)

            ZStack {
                branchPath(nodes: nodes)
                    .stroke(Color.white.opacity(0.14), style: StrokeStyle(lineWidth: 2, lineCap: .round))

                branchPath(nodes: nodes)
                    .trim(from: 0, to: max(0.05, min(1.0, wordProgress)))
                    .stroke(
                        LinearGradient(colors: [accent, secondary, .white], startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: isPreview ? 3 : 4.5, lineCap: .round)
                    )
                    .shadow(color: accent.opacity(0.8), radius: 10)
                    .animation(.spring(response: 0.42, dampingFraction: 0.78), value: wordProgress)

                ForEach(Array(words.enumerated()), id: \.offset) { idx, word in
                    let pt = nodes[idx]
                    let isLit = idx <= activeIdx
                    let isActive = idx == activeIdx
                    let above = idx % 2 == 0
                    let wordEmoji = WordEmojiMapper.emoji(for: word)

                    ZStack {
                        Circle()
                            .fill(isLit ? accent : Color.white.opacity(0.28))
                            .frame(width: isActive ? (isPreview ? 13 : 18) : (isPreview ? 8 : 11), height: isActive ? (isPreview ? 13 : 18) : (isPreview ? 8 : 11))
                            .shadow(color: isLit ? accent : .clear, radius: 12)
                            .position(pt)

                        HStack(spacing: isPreview ? 3 : 5) {
                            Text(word)
                                .font(.system(size: isActive ? baseFont * 1.18 : baseFont * 0.9, weight: isActive ? .bold : .medium, design: .rounded))
                                .foregroundStyle(isLit ? Color.white : Color.white.opacity(0.4))
                            if let wordEmoji {
                                Text(wordEmoji)
                                    .font(.system(size: isActive ? baseFont * 1.05 : baseFont * 0.8))
                                    .opacity(isLit ? 1.0 : 0.55)
                            }
                        }
                        .shadow(color: isActive ? accent : .black.opacity(0.7), radius: isActive ? 10 : 3)
                        .position(x: pt.x, y: pt.y + (above ? (isPreview ? -20 : -34) : (isPreview ? 20 : 34)))
                    }
                    .animation(.spring(response: 0.42, dampingFraction: 0.78), value: activeIdx)
                }
            }
        }
    }

    private func branchNodes(count: Int, width: CGFloat, height: CGFloat, seed: UInt64) -> [CGPoint] {
        let padX = max(44.0, width * 0.12)
        let usableW = max(40.0, width - padX * 2)
        return (0..<count).map { i in
            let frac = count > 1 ? Double(i) / Double(count - 1) : 0.5
            let x = padX + frac * usableW
            let wave = (pseudoRandom(seed: seed, index: i) - 0.5) * height * 0.42
            let y = height * 0.5 + wave
            return CGPoint(x: x, y: y)
        }
    }

    private func branchPath(nodes: [CGPoint]) -> Path {
        var path = Path()
        guard nodes.count > 1, let first = nodes.first else { return path }
        path.move(to: first)
        for i in 1..<nodes.count {
            let prev = nodes[i - 1]
            let curr = nodes[i]
            let midX = (prev.x + curr.x) * 0.5
            path.addCurve(to: curr, control1: CGPoint(x: midX, y: prev.y), control2: CGPoint(x: midX, y: curr.y))
        }
        return path
    }
}

// MARK: - 9. Web View (Spider-Man Full-Screen Web Shooter)

struct WebView: View {
    let line: LyricLine
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let isPreview: Bool

    private static let spideyRed = Color(red: 0.90, green: 0.12, blue: 0.18)
    private static let spideyBlue = Color(red: 0.12, green: 0.36, blue: 0.86)

    var body: some View {
        let words = splitWords(line.text)
        let activeIdx = activeWordIndex(for: words, progress: wordProgress)
        let baseFont = (isPreview ? 15.0 : 30.0) * fontScale
        let seed = deterministicHash(line.text)
        let continuousCursor = min(max(wordProgress, 0.0), 0.9999) * Double(words.count)

        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let targets = webTargetPoints(for: words, width: w, height: h, seed: seed)
                let origins = webShooterOrigins(for: words.count, width: w, height: h, seed: seed)

                ZStack {
                    Canvas { ctx, size in
                        let hub = CGPoint(
                            x: size.width * CGFloat(0.44 + pseudoRandom(seed: seed, index: 91) * 0.12),
                            y: size.height * CGFloat(0.44 + pseudoRandom(seed: seed, index: 92) * 0.12)
                        )
                        let reach = hypot(size.width, size.height) * 0.68
                        let spokeCount = 14
                        let ringCount = 6

                        // Full-screen scalloped background Spider-Man cobweb lattice
                        var spokeAngles: [Double] = []
                        spokeAngles.reserveCapacity(spokeCount)
                        for s in 0..<spokeCount {
                            let jitter = (pseudoRandom(seed: seed, index: 200 + s) - 0.5) * 0.09
                            let angle = (Double(s) / Double(spokeCount)) * (.pi * 2) + jitter
                            spokeAngles.append(angle)
                            let end = CGPoint(x: hub.x + CGFloat(cos(angle)) * reach, y: hub.y + CGFloat(sin(angle)) * reach)
                            var spoke = Path()
                            spoke.move(to: hub)
                            spoke.addLine(to: end)
                            ctx.stroke(spoke, with: .color(.white.opacity(0.14)), lineWidth: 1.0)
                        }

                        for r in 1...ringCount {
                            let frac = pow(Double(r) / Double(ringCount), 1.08)
                            let radius = reach * CGFloat(frac * (0.98 + sin(t * 1.4 + Double(r) * 0.5) * 0.015))
                            var webRing = Path()
                            for s in 0..<spokeCount {
                                let a1 = spokeAngles[s]
                                let a2 = spokeAngles[(s + 1) % spokeCount]
                                let p1 = CGPoint(x: hub.x + CGFloat(cos(a1)) * radius, y: hub.y + CGFloat(sin(a1)) * radius)
                                let p2 = CGPoint(x: hub.x + CGFloat(cos(a2)) * radius, y: hub.y + CGFloat(sin(a2)) * radius)
                                let midA = a1 + (a2 > a1 ? (a2 - a1) * 0.5 : (a2 + .pi * 2 - a1) * 0.5)
                                let sagR = radius * 0.86
                                let ctrl = CGPoint(x: hub.x + CGFloat(cos(midA)) * sagR, y: hub.y + CGFloat(sin(midA)) * sagR)
                                if s == 0 {
                                    webRing.move(to: p1)
                                }
                                webRing.addQuadCurve(to: p2, control: ctrl)
                            }
                            ctx.stroke(webRing, with: .color(.white.opacity(0.12 + Double(ringCount - r) * 0.015)), lineWidth: 1.0)
                        }

                        // Silk shots fired from random screen corners/edges to each lyric target
                        for idx in 0..<words.count {
                            let shot = webShotProgress(index: idx, cursor: continuousCursor)
                            guard shot > 0.01 else { continue }

                            let origin = origins[idx]
                            let target = targets[idx]
                            let shotF = CGFloat(shot)
                            let curEnd = CGPoint(
                                x: origin.x + (target.x - origin.x) * shotF,
                                y: origin.y + (target.y - origin.y) * shotF
                            )
                            let isActive = idx == activeIdx

                            // Twin braided Spider-Man silk strands whipping across the screen
                            let dx = curEnd.x - origin.x
                            let dy = curEnd.y - origin.y
                            let len = max(1.0, hypot(dx, dy))
                            let nx = -dy / len
                            let ny = dx / len
                            let whip = CGFloat(sin(shot * .pi) * (1.0 - shot)) * (isPreview ? 8.0 : 18.0)

                            var mainSilk = Path()
                            mainSilk.move(to: origin)
                            mainSilk.addQuadCurve(
                                to: curEnd,
                                control: CGPoint(x: (origin.x + curEnd.x) * 0.5 + nx * whip, y: (origin.y + curEnd.y) * 0.5 + ny * whip)
                            )
                            ctx.stroke(
                                mainSilk,
                                with: .linearGradient(
                                    Gradient(colors: [
                                        Self.spideyRed.opacity(isActive ? 0.95 : 0.42),
                                        .white.opacity(isActive ? 0.95 : 0.55)
                                    ]),
                                    startPoint: origin,
                                    endPoint: curEnd
                                ),
                                style: StrokeStyle(lineWidth: isActive ? (isPreview ? 1.8 : 2.8) : 1.15, lineCap: .round)
                            )

                            var twinSilk = Path()
                            twinSilk.move(to: origin)
                            twinSilk.addQuadCurve(
                                to: curEnd,
                                control: CGPoint(x: (origin.x + curEnd.x) * 0.5 - nx * (whip * 0.65 + 4), y: (origin.y + curEnd.y) * 0.5 - ny * (whip * 0.65 + 4))
                            )
                            ctx.stroke(twinSilk, with: .color(.white.opacity(isActive ? 0.55 : 0.22)), lineWidth: 0.8)

                            // Flying web tip burst before impact
                            if shot < 0.98 {
                                let tipRect = CGRect(x: curEnd.x - 5, y: curEnd.y - 5, width: 10, height: 10)
                                ctx.fill(Path(ellipseIn: tipRect), with: .color(.white))
                                ctx.stroke(Path(ellipseIn: tipRect.insetBy(dx: -3, dy: -3)), with: .color(Self.spideyRed.opacity(0.85)), lineWidth: 1.5)
                            } else {
                                // Mini impact cobweb anchored at the random target point
                                let burstR: CGFloat = isActive ? (isPreview ? 34 : 74) : (isPreview ? 22 : 48)
                                let miniSpokes = 7
                                let phaseOffset = pseudoRandom(seed: seed, index: 400 + idx) * 0.8
                                for ms in 0..<miniSpokes {
                                    let ma = (Double(ms) / Double(miniSpokes)) * (.pi * 2) + phaseOffset
                                    var mPath = Path()
                                    mPath.move(to: target)
                                    mPath.addLine(to: CGPoint(x: target.x + CGFloat(cos(ma)) * burstR, y: target.y + CGFloat(sin(ma)) * burstR))
                                    ctx.stroke(mPath, with: .color(.white.opacity(isActive ? 0.42 : 0.20)), lineWidth: 0.9)
                                }
                                var miniRing = Path()
                                for ms in 0..<miniSpokes {
                                    let ma1 = (Double(ms) / Double(miniSpokes)) * (.pi * 2) + phaseOffset
                                    let ma2 = (Double((ms + 1) % miniSpokes) / Double(miniSpokes)) * (.pi * 2) + phaseOffset
                                    let mr = burstR * 0.62
                                    let mp1 = CGPoint(x: target.x + CGFloat(cos(ma1)) * mr, y: target.y + CGFloat(sin(ma1)) * mr)
                                    let mp2 = CGPoint(x: target.x + CGFloat(cos(ma2)) * mr, y: target.y + CGFloat(sin(ma2)) * mr)
                                    let mid = ma1 + (ma2 > ma1 ? (ma2 - ma1) * 0.5 : (ma2 + .pi * 2 - ma1) * 0.5)
                                    let mc = CGPoint(x: target.x + CGFloat(cos(mid)) * mr * 0.82, y: target.y + CGFloat(sin(mid)) * mr * 0.82)
                                    if ms == 0 { miniRing.move(to: mp1) }
                                    miniRing.addQuadCurve(to: mp2, control: mc)
                                }
                                ctx.stroke(miniRing, with: .color(isActive ? Self.spideyRed.opacity(0.65) : .white.opacity(0.22)), lineWidth: 1.0)
                            }

                            // Connect consecutive landed words with taut web strands
                            if idx > 0 {
                                let prevShot = webShotProgress(index: idx - 1, cursor: continuousCursor)
                                if prevShot >= 0.85 && shot >= 0.95 {
                                    var bridge = Path()
                                    bridge.move(to: targets[idx - 1])
                                    bridge.addLine(to: target)
                                    ctx.stroke(bridge, with: .color(Self.spideyBlue.opacity(0.38)), lineWidth: 1.1)
                                }
                            }
                        }

                        // Crisp geometric spider silhouette clinging on active shooter web
                        if activeIdx < words.count {
                            let activeOrigin = origins[activeIdx]
                            let activeTarget = targets[activeIdx]
                            let spiderPt = CGPoint(
                                x: activeOrigin.x + (activeTarget.x - activeOrigin.x) * 0.16,
                                y: activeOrigin.y + (activeTarget.y - activeOrigin.y) * 0.16
                            )
                            let sScale: CGFloat = isPreview ? 0.65 : 1.0
                            let bodyRect = CGRect(x: spiderPt.x - 4 * sScale, y: spiderPt.y - 5 * sScale, width: 8 * sScale, height: 10 * sScale)
                            ctx.fill(Path(ellipseIn: bodyRect), with: .color(Self.spideyRed))
                            for legSide in [-1.0, 1.0] {
                                let sideF = CGFloat(legSide)
                                for l in 0..<4 {
                                    let dy = CGFloat(Double(l) - 1.5) * 4.5 * sScale
                                    var leg = Path()
                                    leg.move(to: CGPoint(x: spiderPt.x, y: spiderPt.y + dy * 0.4))
                                    leg.addLine(to: CGPoint(x: spiderPt.x + sideF * 8 * sScale, y: spiderPt.y + dy * 0.9 - 2 * sScale))
                                    leg.addLine(to: CGPoint(x: spiderPt.x + sideF * 13 * sScale, y: spiderPt.y + dy * 1.4))
                                    ctx.stroke(leg, with: .color(Self.spideyRed.opacity(0.92)), lineWidth: 1.4 * sScale)
                                }
                            }
                        }
                    }

                    // Lyric words sticking to random web impact points across the screen
                    ForEach(Array(words.enumerated()), id: \.offset) { idx, word in
                        let shot = webShotProgress(index: idx, cursor: continuousCursor)
                        let pt = targets[idx]
                        let isActive = idx == activeIdx
                        let isLanded = shot >= 0.72
                        let wordEmoji = WordEmojiMapper.emoji(for: word)

                        HStack(spacing: isPreview ? 4 : 6) {
                            Text(word)
                                .font(.system(size: isActive ? baseFont * 1.18 : baseFont * 0.90, weight: isActive ? .black : .bold, design: .rounded))
                                .foregroundStyle(.white)
                            if let wordEmoji {
                                Text(wordEmoji)
                                    .font(.system(size: isActive ? baseFont : baseFont * 0.82))
                            }
                        }
                        .padding(.horizontal, isActive ? (isPreview ? 10 : 16) : (isPreview ? 6 : 10))
                        .padding(.vertical, isActive ? (isPreview ? 5 : 8) : (isPreview ? 3 : 5))
                        .background(
                            Capsule()
                                .fill(isActive ? Self.spideyBlue.opacity(0.45) : Color.black.opacity(0.42))
                                .overlay(
                                    Capsule()
                                        .stroke(isActive ? Self.spideyRed : Color.white.opacity(0.32), lineWidth: isActive ? 1.6 : 0.9)
                                )
                        )
                        .shadow(color: isActive ? Self.spideyRed.opacity(0.85) : .black.opacity(0.75), radius: isActive ? 14 : 5)
                        .scaleEffect(isActive ? 1.08 : (isLanded ? 1.0 : 0.35))
                        .opacity(isLanded ? (isActive ? 1.0 : 0.86) : 0.0)
                        .position(pt)
                        .animation(.spring(response: 0.34, dampingFraction: 0.72), value: isLanded)
                        .animation(.spring(response: 0.34, dampingFraction: 0.78), value: activeIdx)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
    }

    private func webShotProgress(index: Int, cursor: Double) -> Double {
        if index == 0 {
            return min(1.0, max(0.0, (cursor + 0.16) / 0.24))
        }
        let raw = min(1.0, max(0.0, (cursor - Double(index) + 0.34) / 0.34))
        return 1.0 - pow(1.0 - raw, 2.2)
    }

    private func webShooterOrigins(for count: Int, width: CGFloat, height: CGFloat, seed: UInt64) -> [CGPoint] {
        (0..<count).map { idx in
            let edge = (Int(seed % 4) + idx) % 4
            let frac = 0.14 + pseudoRandom(seed: seed, index: 600 + idx) * 0.72
            switch edge {
            case 0: return CGPoint(x: width * frac, y: -12)
            case 1: return CGPoint(x: width + 12, y: height * frac)
            case 2: return CGPoint(x: width * frac, y: height + 12)
            default: return CGPoint(x: -12, y: height * frac)
            }
        }
    }

    private func webTargetPoints(for words: [String], width: CGFloat, height: CGFloat, seed: UInt64) -> [CGPoint] {
        let count = words.count
        guard count > 0 else { return [] }
        let safeW = max(140.0, width)
        let safeH = max(140.0, height)

        let padX = min(max(62.0, safeW * 0.14), safeW * 0.36)
        let topPad = min(max(44.0, safeH * 0.16), safeH * 0.32)
        let bottomPad = min(max(44.0, safeH * 0.16), safeH * 0.32)
        let maxX = max(padX + 10.0, safeW - padX)
        let maxY = max(topPad + 10.0, safeH - bottomPad)
        let usableW = maxX - padX
        let usableH = maxY - topPad

        var points: [CGPoint] = (0..<count).map { i in
            let rx = pseudoRandom(seed: seed, index: i * 5 + 11)
            let ry = pseudoRandom(seed: seed, index: i * 5 + 12)
            return CGPoint(x: padX + rx * usableW, y: topPad + ry * usableH)
        }

        let minDist = isPreview ? min(safeW, safeH) * 0.24 : min(safeW, safeH) * 0.19
        for _ in 0..<18 {
            for i in 0..<points.count {
                for j in (i + 1)..<points.count {
                    var dx = points[j].x - points[i].x
                    var dy = points[j].y - points[i].y
                    var dist = hypot(dx, dy)
                    if dist < 1.0 {
                        dx = 14
                        dy = 10
                        dist = hypot(dx, dy)
                    }
                    if dist < minDist {
                        let push = (minDist - dist) * 0.5
                        let ux = dx / dist
                        let uy = dy / dist
                        points[i].x = min(max(padX, points[i].x - ux * push), maxX)
                        points[i].y = min(max(topPad, points[i].y - uy * push), maxY)
                        points[j].x = min(max(padX, points[j].x + ux * push), maxX)
                        points[j].y = min(max(topPad, points[j].y + uy * push), maxY)
                    }
                }
            }
        }
        return points
    }
}

// MARK: - 9b. Anime Duet View (Hand-Sketched Duet + Active Listener + Random Kid Cameos)

enum DuetSinger {
    case male
    case female
    case duet
}

enum DuetEmotion {
    case normal
    case love
    case blush
    case cry
    case anger
    case happy
}

struct DuetLineAnalysis {
    let singer: DuetSinger
    let emotion: DuetEmotion
    let mainText: String
    let mainWords: [String]
    let mainActiveIndex: Int
    let isKidActive: Bool
    let kidText: String
    let kidWords: [String]
    let kidActiveIndex: Int
    let kidProgress: Double
    let kidVariant: Int

    private static let explicitTagRegex = try? NSRegularExpression(
        pattern: #"(?:(?:\[|\()(?:male|female|boy|girl|both|duet|f|m)(?:\]|\))|\b(?:female|male|girl|boy|f|m)\s*:)"#,
        options: [.caseInsensitive]
    )
    private static let parenRegex = try? NSRegularExpression(pattern: #"\(([^)]+)\)"#, options: [])

    private static let femaleArtistKeywords: [String] = [
        "ariana", "taylor", "billie", "dua lipa", "olivia", "adele", "rihanna", "beyonce",
        "sza", "lana", "doja", "sabrina", "selena", "lady gaga", "gaga", "katy", "miley",
        "shakira", "sia", "chappell", "gracie", "tate", "camila", "celine", "whitney",
        "shreya", "sunitha", "chinmayi", "chitra", "chithra", "jonita", "neha kakkar",
        "sunidhi", "alka", "lata", "asha", "geetha madhuri", "mangli", "ramya behara",
        "shilpa rao", "asees", "palak", "tulsi", "dhvani", "rashmeet", "harini",
        "saindhavi", "shakthisree", "janaki", "susheela", "shweta", "swetha", "kalyani",
        "andrea", "karthika", "lisa", "jennie", "jisoo", "indila"
    ]

    private static let loveWords: Set<String> = [
        "love", "heart", "kiss", "baby", "darling", "prema", "preminchu", "hrudayam",
        "pyaar", "pyar", "ishq", "mohabbat", "dil", "jaan", "sanam"
    ]
    private static let blushWords: Set<String> = [
        "blush", "shy", "cute", "sweet", "smile", "secret", "eyes", "beautiful",
        "navvu", "andam", "kannulu", "muskurahat", "naina", "chandni", "deewana"
    ]
    private static let cryWords: Set<String> = [
        "cry", "tears", "sad", "hurt", "pain", "broken", "alone", "miss",
        "edupu", "kanneeru", "baadha", "aansu", "rona", "dard", "gham", "toota", "tanha", "yaad"
    ]
    private static let angerWords: Set<String> = [
        "mad", "angry", "hate", "fight", "fire", "burn", "devil",
        "kopam", "nippu", "rakshasudu", "gussa", "aag", "shaitaan"
    ]
    private static let happyWords: Set<String> = [
        "happy", "dance", "party", "shine", "laugh", "santhosham", "khushi", "naach", "jhoom"
    ]

    static func analyze(
        line: LyricLine,
        allLyrics: [LyricLine],
        currentLineIndex: Int,
        wordProgress: Double,
        track: NowPlayingTrack?,
        duetLeadMode: DuetLeadMode = .auto
    ) -> DuetLineAnalysis {
        let raw = line.text

        // 1. Explicit lyric speaker marker check ([female], (female), female:, (girl), [f], etc.)
        let explicitSinger = explicitTagSinger(in: raw)

        // Remove explicit speaker tags before checking parenthetical kid cameos
        let strippedTags: String = {
            guard let regex = explicitTagRegex else { return raw }
            let range = NSRange(raw.startIndex..<raw.endIndex, in: raw)
            return regex.stringByReplacingMatches(in: raw, options: [], range: range, withTemplate: "")
                .replacingOccurrences(of: #" {2,}"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }()

        // 2. Detect parenthetical (...) segments for Random Kid Cameo (never sets duet singer)
        let nsStripped = strippedTags as NSString
        let parenMatches = parenRegex?.matches(in: strippedTags, range: NSRange(location: 0, length: nsStripped.length)) ?? []

        struct SpanSegment {
            let text: String
            let isParen: Bool
            let wordStart: Int
            let wordEnd: Int
        }

        var segments: [SpanSegment] = []
        var cursorLoc = 0
        var totalWordCount = 0

        func addSeg(_ chunk: String, isParen: Bool) {
            let trimmed = chunk.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            let words = trimmed.split(whereSeparator: { $0.isWhitespace }).map(String.init)
            guard !words.isEmpty else { return }
            let start = totalWordCount
            totalWordCount += words.count
            segments.append(SpanSegment(text: trimmed, isParen: isParen, wordStart: start, wordEnd: totalWordCount))
        }

        for m in parenMatches {
            if m.range.location > cursorLoc {
                let before = nsStripped.substring(with: NSRange(location: cursorLoc, length: m.range.location - cursorLoc))
                addSeg(before, isParen: false)
            }
            let inner = nsStripped.substring(with: m.range(at: 1))
            addSeg(inner, isParen: true)
            cursorLoc = m.range.location + m.range.length
        }
        if cursorLoc < nsStripped.length {
            addSeg(nsStripped.substring(from: cursorLoc), isParen: false)
        }

        let clampedProgress = min(max(wordProgress, 0.0), 0.9999)
        let globalWordIdx = totalWordCount > 0 ? min(totalWordCount - 1, Int(clampedProgress * Double(totalWordCount))) : 0

        let mainSegments = segments.filter { !$0.isParen }
        let parenSegments = segments.filter { $0.isParen }
        let isFullParen = mainSegments.isEmpty && !parenSegments.isEmpty

        let activeParenSeg = parenSegments.first { globalWordIdx >= $0.wordStart && globalWordIdx < $0.wordEnd }
        let isKidActive = isFullParen || (activeParenSeg != nil)

        let chosenKidSeg = activeParenSeg ?? parenSegments.first
        let kidText = chosenKidSeg?.text ?? ""
        let kidWords = kidText.isEmpty ? [] : splitWords(kidText)
        let kidActiveIndex: Int = {
            guard let seg = activeParenSeg, !kidWords.isEmpty else { return isFullParen && !kidWords.isEmpty ? min(kidWords.count - 1, globalWordIdx) : 0 }
            return min(kidWords.count - 1, max(0, globalWordIdx - seg.wordStart))
        }()
        let kidProgress: Double = {
            guard let seg = activeParenSeg, seg.wordEnd > seg.wordStart else {
                return isFullParen ? clampedProgress : 0.0
            }
            let spanStart = Double(seg.wordStart) / Double(max(1, totalWordCount))
            let spanEnd = Double(seg.wordEnd) / Double(max(1, totalWordCount))
            let span = max(0.05, spanEnd - spanStart)
            return min(max((clampedProgress - spanStart) / span, 0.0), 1.0)
        }()

        let mainText = mainSegments.map(\.text).joined(separator: " ")
        let mainWords = mainText.isEmpty ? [] : splitWords(mainText)
        let mainActiveIndex: Int = {
            guard !mainWords.isEmpty else { return 0 }
            if mainSegments.count == 1 && parenSegments.isEmpty {
                return min(mainWords.count - 1, globalWordIdx)
            }
            var mainIdx = 0
            for seg in mainSegments {
                let count = seg.wordEnd - seg.wordStart
                if globalWordIdx < seg.wordStart { break }
                if globalWordIdx < seg.wordEnd {
                    return min(mainWords.count - 1, mainIdx + (globalWordIdx - seg.wordStart))
                }
                mainIdx += count
            }
            return max(0, mainWords.count - 1)
        }()

        // 3. Resolve lead / verse singer priority
        let singer = resolveSinger(
            strippedLower: strippedTags.lowercased(),
            explicitSinger: explicitSinger,
            allLyrics: allLyrics,
            currentLineIndex: currentLineIndex,
            track: track,
            duetLeadMode: duetLeadMode
        )

        // 4. Real-time Emotion detection across English + Tenglish + Hinglish tokens
        let emotion = detectEmotion(in: strippedTags)
        let kidVariant = Int(deterministicHash(raw) % 4)

        return DuetLineAnalysis(
            singer: singer,
            emotion: emotion,
            mainText: mainText,
            mainWords: mainWords,
            mainActiveIndex: mainActiveIndex,
            isKidActive: isKidActive,
            kidText: kidText,
            kidWords: kidWords,
            kidActiveIndex: kidActiveIndex,
            kidProgress: kidProgress,
            kidVariant: kidVariant
        )
    }

    static func resolveSinger(
        strippedLower: String,
        explicitSinger: DuetSinger?,
        allLyrics: [LyricLine],
        currentLineIndex: Int,
        track: NowPlayingTrack?,
        duetLeadMode: DuetLeadMode
    ) -> DuetSinger {
        // 1. Manual Override
        if duetLeadMode == .male { return .male }
        if duetLeadMode == .female { return .female }

        // 2. Explicit Lyric Tags
        if let explicitSinger { return explicitSinger }

        let artistLower = (track?.artist ?? "").lowercased()
        let isDuetArtist = isDuetArtistString(artistLower)

        // 3. Female Solo Artist Detection (skip if multi-artist duet)
        if !isDuetArtist, !artistLower.isEmpty,
           femaleArtistKeywords.contains(where: { matchesWordOrPhrase(artistLower, keyword: $0) }) {
            return .female
        }

        let hasExplicitTagsInSong = allLyrics.contains { explicitTagSinger(in: $0.text) != nil }

        // 4. Duet Verse Switching (Multi-Artist Tracks / tag-annotated songs)
        if isDuetArtist || hasExplicitTagsInSong {
            if strippedLower.contains("together") || strippedLower.contains("hum dono") {
                return .duet
            }

            var sectionIndex = 0
            var vocalLinesInSection = 0
            let cappedIdx = max(0, min(currentLineIndex, max(0, allLyrics.count - 1)))

            if !allLyrics.isEmpty {
                for i in 0...cappedIdx {
                    let trimmed = allLyrics[i].text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed == "♪" || trimmed.isEmpty {
                        if vocalLinesInSection > 0 {
                            sectionIndex += 1
                            vocalLinesInSection = 0
                        }
                    } else {
                        if vocalLinesInSection >= 4 {
                            sectionIndex += 1
                            vocalLinesInSection = 0
                        }
                        if i < cappedIdx {
                            vocalLinesInSection += 1
                        }
                    }
                }
            }

            let baseSinger: DuetSinger = (sectionIndex % 2 == 0) ? .male : .female
            if duetLeadMode == .swapped {
                return baseSinger == .male ? .female : .male
            }
            return baseSinger
        }

        return duetLeadMode == .swapped ? .female : .male
    }

    private static func explicitTagSinger(in text: String) -> DuetSinger? {
        let lower = text.lowercased()
        if lower.contains("[both]") || lower.contains("[duet]") || lower.contains("(both)") || lower.contains("(duet)") {
            return .duet
        }
        if lower.contains("[female]") || lower.contains("(female)") || lower.contains("(girl)")
            || lower.contains("[f]") || lower.contains("(f)")
            || lower.range(of: #"\b(?:female|girl|f)\s*:"#, options: .regularExpression) != nil {
            return .female
        }
        if lower.contains("[male]") || lower.contains("(male)") || lower.contains("(boy)")
            || lower.contains("[m]") || lower.contains("(m)")
            || lower.range(of: #"\b(?:male|boy|m)\s*:"#, options: .regularExpression) != nil {
            return .male
        }
        return nil
    }

    private static func isDuetArtistString(_ artistLower: String) -> Bool {
        if artistLower.contains(",") || artistLower.contains("&") || artistLower.contains("/") {
            return true
        }
        return artistLower.range(
            of: #"\b(?:feat|ft)\b\.?|\b(?:with|x)\b"#,
            options: .regularExpression
        ) != nil
    }

    private static func matchesWordOrPhrase(_ haystack: String, keyword: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: keyword)
        return haystack.range(
            of: "(?:^|[^a-z0-9])\(escaped)(?:$|[^a-z0-9])",
            options: .regularExpression
        ) != nil
    }

    private static func detectEmotion(in text: String) -> DuetEmotion {
        let tokens = text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        if tokens.contains(where: { loveWords.contains($0) }) { return .love }
        if tokens.contains(where: { blushWords.contains($0) }) { return .blush }
        if tokens.contains(where: { cryWords.contains($0) }) { return .cry }
        if tokens.contains(where: { angerWords.contains($0) }) { return .anger }
        if tokens.contains(where: { happyWords.contains($0) }) { return .happy }
        return .normal
    }
}

private enum AnimeDuetImageCache {
    static let cache = NSCache<NSString, NSImage>()
}

private func loadBundledAnimeImage(named name: String) -> NSImage? {
    if let cached = AnimeDuetImageCache.cache.object(forKey: name as NSString) {
        return cached
    }

    var candidateURL: URL?

    // 1. Check main app bundle resources first
    let mainChecks: [URL?] = [
        Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "VibeGlow_VibeGlow.bundle"),
        Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Resources"),
        Bundle.main.url(forResource: name, withExtension: "png")
    ]
    candidateURL = mainChecks.compactMap { $0 }.first

    // 2. Check packaged SwiftPM resource bundle next to main bundle / Resources / executable
    if candidateURL == nil {
        let bundleDirs: [URL] = [
            Bundle.main.bundleURL.appendingPathComponent("VibeGlow_VibeGlow.bundle"),
            Bundle.main.resourceURL?.appendingPathComponent("VibeGlow_VibeGlow.bundle"),
            Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("VibeGlow_VibeGlow.bundle")
        ].compactMap { $0 }

        for dir in bundleDirs {
            guard FileManager.default.fileExists(atPath: dir.path),
                  let bundle = Bundle(url: dir) else { continue }
            if let url = bundle.url(forResource: name, withExtension: "png")
                ?? bundle.url(forResource: name, withExtension: "png", subdirectory: "Resources") {
                candidateURL = url
                break
            }
        }
    }

    // 3. Safely check SwiftPM Bundle.module only when its bundle is confirmed present (avoids fatalError)
    #if SWIFT_PACKAGE
    if candidateURL == nil {
        if let loaded = Bundle.allBundles.first(where: { $0.bundleURL.lastPathComponent == "VibeGlow_VibeGlow.bundle" }) {
            candidateURL = loaded.url(forResource: name, withExtension: "png")
                ?? loaded.url(forResource: name, withExtension: "png", subdirectory: "Resources")
        } else {
            let safeBundleURLs: [URL] = [
                Bundle.main.bundleURL.appendingPathComponent("VibeGlow_VibeGlow.bundle"),
                Bundle.main.executableURL?.deletingLastPathComponent().appendingPathComponent("VibeGlow_VibeGlow.bundle")
            ].compactMap { $0 }
            if safeBundleURLs.contains(where: { FileManager.default.fileExists(atPath: $0.path) }) {
                candidateURL = Bundle.module.url(forResource: name, withExtension: "png")
            }
        }
    }
    #endif

    guard let url = candidateURL, let img = NSImage(contentsOf: url) else {
        return nil
    }
    AnimeDuetImageCache.cache.setObject(img, forKey: name as NSString)
    return img
}

struct AnimeDuetView: View {
    let line: LyricLine
    let allLyrics: [LyricLine]
    let currentLineIndex: Int
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let track: NowPlayingTrack?
    let isPreview: Bool
    var duetLeadMode: DuetLeadMode = .auto

    var body: some View {
        let analysis = DuetLineAnalysis.analyze(
            line: line,
            allLyrics: allLyrics,
            currentLineIndex: currentLineIndex,
            wordProgress: wordProgress,
            track: track,
            duetLeadMode: duetLeadMode
        )
        let accent = glowColors.first ?? Color(red: 0.96, green: 0.68, blue: 0.48)
        let secondary = glowColors.dropFirst().first ?? Color(red: 0.62, green: 0.72, blue: 0.98)
        let kidAccent = Color(red: 1.0, green: 0.76, blue: 0.42)
        let baseFont = (isPreview ? 14.5 : 30.0) * fontScale

        let maleSinging = !analysis.isKidActive && (analysis.singer == .male || analysis.singer == .duet)
        let femaleSinging = !analysis.isKidActive && (analysis.singer == .female || analysis.singer == .duet)

        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height

                let adultH = h * (isPreview ? 0.56 : 0.44)
                let kidH = h * (isPreview ? 0.32 : 0.26)
                let kidBounce = analysis.isKidActive ? CGFloat(abs(sin(t * 7.2)) * (isPreview ? 2.5 : 5.5)) : 0
                let kidBeatScale = analysis.isKidActive
                    ? (1.0 + 0.028 * abs(sin(analysis.kidProgress * Double(max(1, analysis.kidWords.count)) * .pi)))
                    : 1.0

                ZStack {
                    // Subtle musical staff ribbon across the stage
                    Canvas { ctx, size in
                        AnimeDuetSketchRenderer.drawMusicalStaffWave(
                            ctx: &ctx,
                            size: size,
                            t: t,
                            accent: accent,
                            secondary: secondary,
                            isPreview: isPreview
                        )
                    }
                    .allowsHitTesting(false)

                    // Bundled Adult Duet Characters anchored directly to bottom-left (male) & bottom-right (female)
                    VStack {
                        Spacer()
                        HStack(alignment: .bottom, spacing: 0) {
                            AnimeDuetCharacterView(
                                baseImageName: "anime_male",
                                singingImageName: "anime_male_singing",
                                facingRight: true,
                                height: adultH,
                                glowAccent: accent,
                                isSinging: maleSinging,
                                isKidActive: analysis.isKidActive,
                                emotion: analysis.emotion,
                                wordProgress: wordProgress,
                                wordCount: analysis.mainWords.count,
                                t: t,
                                isPreview: isPreview,
                                phaseOffset: 0.0
                            )

                            Spacer()

                            AnimeDuetCharacterView(
                                baseImageName: "anime_female",
                                singingImageName: "anime_female_singing",
                                facingRight: false,
                                height: adultH,
                                glowAccent: secondary,
                                isSinging: femaleSinging,
                                isKidActive: analysis.isKidActive,
                                emotion: analysis.emotion,
                                wordProgress: wordProgress,
                                wordCount: analysis.mainWords.count,
                                t: t,
                                isPreview: isPreview,
                                phaseOffset: 0.9
                            )
                        }
                    }
                    .frame(width: w, height: h, alignment: .bottom)
                    .opacity(analysis.isKidActive ? 0.80 : 1.0)
                    .animation(.easeInOut(duration: 0.25), value: analysis.isKidActive)
                    .allowsHitTesting(false)

                    // Random Sketched Kid Pop-Up Cameo anchored bottom-center for ( ... ) lines
                    VStack {
                        Spacer()
                        if let kidImg = (analysis.isKidActive ? loadBundledAnimeImage(named: "anime_kid_singing") : nil)
                            ?? loadBundledAnimeImage(named: "anime_kid") {
                            Image(nsImage: kidImg)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(height: kidH)
                                .overlay {
                                    if analysis.isKidActive {
                                        Canvas { ctx, size in
                                            AnimeDuetSketchRenderer.drawKidDoodles(
                                                ctx: &ctx,
                                                anchor: CGPoint(x: size.width * 0.50, y: size.height * 0.01),
                                                t: t,
                                                isPreview: isPreview
                                            )
                                        }
                                    }
                                }
                                .shadow(
                                    color: kidAccent.opacity(analysis.isKidActive ? 0.55 : 0.22),
                                    radius: analysis.isKidActive ? 18 : 10
                                )
                                .scaleEffect(kidBeatScale, anchor: .bottom)
                                .rotationEffect(.degrees(analysis.isKidActive ? sin(t * 5.2) * 1.6 : 0), anchor: .bottom)
                                .offset(y: analysis.isKidActive ? -kidBounce : h * 0.35)
                        }
                    }
                    .frame(width: w, height: h, alignment: .bottom)
                    .opacity(analysis.isKidActive ? 1.0 : 0.0)
                    .animation(.spring(response: 0.34, dampingFraction: 0.68), value: analysis.isKidActive)
                    .allowsHitTesting(false)

                    // Single Centered Lyric Stage (Male, Female & Duet centered between both characters)
                    VStack(spacing: 0) {
                        if !analysis.mainWords.isEmpty {
                            let singerAccent: Color = (analysis.singer == .female) ? secondary : accent
                            duetLyricBlock(
                                words: analysis.mainWords,
                                activeIndex: analysis.mainActiveIndex,
                                baseFont: baseFont,
                                accent: singerAccent,
                                dimmed: analysis.isKidActive
                            )
                            .frame(maxWidth: isPreview ? w * 0.78 : w * 0.62, alignment: .center)
                            .multilineTextAlignment(.center)
                        }

                        Spacer(minLength: 0)
                    }
                    .frame(width: w)
                    .padding(.top, isPreview ? 26 : h * 0.28)
                    .frame(width: w, height: h, alignment: .top)
                    .allowsHitTesting(false)

                    // Playful Centered Kid (...) Lyrics cleanly above the popped-up kid cameo
                    if analysis.isKidActive && !analysis.kidWords.isEmpty {
                        duetLyricBlock(
                            words: analysis.kidWords,
                            activeIndex: analysis.kidActiveIndex,
                            baseFont: baseFont * 0.88,
                            accent: kidAccent,
                            dimmed: false
                        )
                        .frame(maxWidth: isPreview ? w * 0.70 : w * 0.50, alignment: .center)
                        .multilineTextAlignment(.center)
                        .position(x: w * 0.50, y: h * (isPreview ? 0.55 : 0.60))
                        .transition(.opacity.combined(with: .scale(scale: 0.92)))
                        .allowsHitTesting(false)
                    }
                }
                .frame(width: w, height: h)
            }
        }
    }

    @ViewBuilder
    private func duetLyricBlock(
        words: [String],
        activeIndex: Int,
        baseFont: CGFloat,
        accent: Color,
        dimmed: Bool
    ) -> some View {
        FlowWordsLayout(spacing: isPreview ? 5 : 10, lineSpacing: isPreview ? 5 : 10, centered: true) {
            ForEach(Array(words.enumerated()), id: \.offset) { idx, word in
                let isActive = idx == activeIndex
                let isSung = idx < activeIndex

                Text(word)
                    .font(.system(size: isActive ? baseFont * 1.06 : baseFont * 0.94, weight: isActive ? .heavy : .semibold, design: .rounded))
                    .foregroundStyle(isActive ? Color.white : (isSung ? Color.white.opacity(0.86) : Color.white.opacity(0.45)))
                    .padding(.horizontal, isActive ? (isPreview ? 6 : 11) : 2)
                    .padding(.vertical, isActive ? (isPreview ? 2 : 4) : 1)
                    .overlay {
                        if isActive {
                            Capsule()
                                .stroke(
                                    LinearGradient(colors: [.white.opacity(0.85), accent.opacity(0.9)], startPoint: .leading, endPoint: .trailing),
                                    lineWidth: isPreview ? 1.2 : 2.0
                                )
                                .rotationEffect(.degrees(-1.2))
                        }
                    }
                    .shadow(color: isActive ? accent.opacity(0.85) : .black.opacity(0.75), radius: isActive ? 12 : 4)
            }
        }
        .opacity(dimmed ? 0.35 : 1.0)
        .animation(.spring(response: 0.28, dampingFraction: 0.8), value: activeIndex)
    }
}

private struct AnimeDuetCharacterView: View {
    let baseImageName: String
    let singingImageName: String
    let facingRight: Bool
    let height: CGFloat
    let glowAccent: Color
    let isSinging: Bool
    let isKidActive: Bool
    let emotion: DuetEmotion
    let wordProgress: Double
    let wordCount: Int
    let t: TimeInterval
    let isPreview: Bool
    let phaseOffset: Double

    var body: some View {
        let isActiveListener = !isSinging && !isKidActive
        let nsImg = (isSinging ? loadBundledAnimeImage(named: singingImageName) : nil)
            ?? loadBundledAnimeImage(named: baseImageName)

        // 60fps continuous breathing & beat sway
        let breathScaleY = 1.009 + 0.009 * sin(t * 1.9 + phaseOffset)
        let swayTiltDeg = sin(t * 2.1 + phaseOffset) * 1.4

        // Active singing rhythmic bounce + slight forward lean toward lyrics
        let beatWave = isSinging ? abs(sin(wordProgress * Double(max(1, wordCount)) * .pi)) : 0.0
        let singScale = 1.0 + beatWave * 0.024
        let forwardLeanDeg = isSinging ? (facingRight ? 1.4 : -1.4) : 0.0
        let forwardShiftX: CGFloat = isSinging
            ? (facingRight ? (isPreview ? 2.0 : 5.0) : (isPreview ? -2.0 : -5.0))
            : 0.0

        // Active listener subtle posture shifts driven by DuetEmotion
        let listenerTiltDeg: Double = {
            guard isActiveListener else { return 0.0 }
            switch emotion {
            case .blush, .love:
                return facingRight ? -1.1 : 1.1
            case .cry:
                return facingRight ? 1.8 : -1.8
            case .anger:
                return sin(t * 22.0) * 0.85
            case .happy, .normal:
                return sin(t * 3.8 + phaseOffset) * 0.65
            }
        }()

        let listenerOffset: CGSize = {
            guard isActiveListener else { return .zero }
            switch emotion {
            case .anger:
                return CGSize(width: sin(t * 28.0) * (isPreview ? 1.2 : 2.6), height: 0)
            case .cry:
                return CGSize(width: 0, height: isPreview ? 1.5 : 3.5)
            case .happy, .normal:
                return CGSize(width: 0, height: abs(sin(t * 3.8 + phaseOffset)) * (isPreview ? 1.0 : 2.4))
            case .blush, .love:
                return .zero
            }
        }()

        if let nsImg {
            Image(nsImage: nsImg)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(height: height)
                .overlay {
                    if isActiveListener {
                        Canvas { ctx, size in
                            let cheekPt = facingRight
                                ? CGPoint(x: size.width * 0.71, y: size.height * 0.42)
                                : CGPoint(x: size.width * 0.36, y: size.height * 0.355)
                            let eyePt = facingRight
                                ? CGPoint(x: size.width * 0.67, y: size.height * 0.365)
                                : CGPoint(x: size.width * 0.39, y: size.height * 0.30)
                            let templePt = facingRight
                                ? CGPoint(x: size.width * 0.56, y: size.height * 0.25)
                                : CGPoint(x: size.width * 0.44, y: size.height * 0.19)
                            let doodleAnchor = facingRight
                                ? CGPoint(x: size.width * 0.68, y: size.height * 0.02)
                                : CGPoint(x: size.width * 0.32, y: size.height * 0.02)

                            switch emotion {
                            case .blush, .love:
                                AnimeDuetSketchRenderer.drawCheekBlush(
                                    ctx: &ctx,
                                    at: cheekPt,
                                    size: size,
                                    facingRight: facingRight
                                )
                            case .cry:
                                AnimeDuetSketchRenderer.drawTearDropGlint(
                                    ctx: &ctx,
                                    eyeCorner: eyePt,
                                    size: size,
                                    t: t + phaseOffset,
                                    isPreview: isPreview
                                )
                            case .anger:
                                let sparkScale = 0.92 + 0.14 * sin(t * 9.0)
                                AnimeDuetSketchRenderer.drawAngerSpark(
                                    ctx: &ctx,
                                    at: templePt,
                                    radius: size.width * 0.052 * CGFloat(sparkScale),
                                    lw: isPreview ? 1.3 : 2.2
                                )
                            case .happy, .normal:
                                break
                            }

                            AnimeDuetSketchRenderer.drawReactionDoodles(
                                ctx: &ctx,
                                anchor: doodleAnchor,
                                t: t + (facingRight ? 0.0 : 0.7),
                                emotion: emotion,
                                accent: glowAccent,
                                isPreview: isPreview
                            )
                        }
                    }
                }
                .shadow(
                    color: glowAccent.opacity(isSinging ? 0.55 : 0.22),
                    radius: isSinging ? 18 : 10
                )
                .scaleEffect(x: singScale, y: breathScaleY * singScale, anchor: .bottom)
                .rotationEffect(.degrees(swayTiltDeg + forwardLeanDeg + listenerTiltDeg), anchor: .bottom)
                .offset(x: forwardShiftX + listenerOffset.width, y: listenerOffset.height)
        }
    }
}

private enum AnimeDuetSketchRenderer {
    static func drawMusicalStaffWave(
        ctx: inout GraphicsContext,
        size: CGSize,
        t: TimeInterval,
        accent: Color,
        secondary: Color,
        isPreview: Bool
    ) {
        let baseY = size.height * (isPreview ? 0.45 : 0.56)
        for lineIdx in 0..<3 {
            var wave = Path()
            let dy = CGFloat(lineIdx - 1) * (isPreview ? 4.5 : 8.5)
            let steps = 28
            for s in 0...steps {
                let frac = CGFloat(s) / CGFloat(steps)
                let x = size.width * (0.14 + frac * 0.72)
                let amp = CGFloat(sin(Double(frac) * .pi)) * (isPreview ? 8.0 : 16.0)
                let y = baseY + dy + CGFloat(sin(t * 1.4 + Double(frac) * 5.2 + Double(lineIdx) * 0.5)) * amp * 0.45
                if s == 0 {
                    wave.move(to: CGPoint(x: x, y: y))
                } else {
                    wave.addLine(to: CGPoint(x: x, y: y))
                }
            }
            ctx.stroke(
                wave,
                with: .linearGradient(
                    Gradient(colors: [.clear, accent.opacity(0.22), .white.opacity(0.18), secondary.opacity(0.22), .clear]),
                    startPoint: CGPoint(x: size.width * 0.14, y: baseY),
                    endPoint: CGPoint(x: size.width * 0.86, y: baseY)
                ),
                lineWidth: isPreview ? 0.7 : 1.1
            )
        }
    }

    static func drawCheekBlush(
        ctx: inout GraphicsContext,
        at cheekCenter: CGPoint,
        size: CGSize,
        facingRight: Bool
    ) {
        let blushW = size.width * 0.15
        let blushH = size.height * 0.068
        let oval = Path(ellipseIn: CGRect(
            x: cheekCenter.x - blushW * 0.5,
            y: cheekCenter.y - blushH * 0.5,
            width: blushW,
            height: blushH
        ))
        ctx.fill(
            oval,
            with: .radialGradient(
                Gradient(colors: [
                    Color(red: 1.0, green: 0.44, blue: 0.62).opacity(0.58),
                    Color(red: 1.0, green: 0.52, blue: 0.70).opacity(0.22),
                    .clear
                ]),
                center: cheekCenter,
                startRadius: 1,
                endRadius: blushW * 0.55
            )
        )

        let dir: CGFloat = facingRight ? -1 : 1
        let strokeColor = Color(red: 0.96, green: 0.36, blue: 0.54).opacity(0.68)
        for i in -1...1 {
            let start = CGPoint(x: cheekCenter.x + CGFloat(i) * blushW * 0.22, y: cheekCenter.y - blushH * 0.24)
            let end = CGPoint(x: start.x + dir * blushW * 0.14, y: start.y + blushH * 0.52)
            var slash = Path()
            slash.move(to: start)
            slash.addLine(to: end)
            ctx.stroke(slash, with: .color(strokeColor), style: StrokeStyle(lineWidth: max(1.0, size.width * 0.0055), lineCap: .round))
        }
    }

    static func drawTearDropGlint(
        ctx: inout GraphicsContext,
        eyeCorner: CGPoint,
        size: CGSize,
        t: TimeInterval,
        isPreview: Bool
    ) {
        let phase = (t * 0.85).truncatingRemainder(dividingBy: 1.0)
        let fallY = CGFloat(phase) * size.height * 0.075
        let alpha = sin(phase * .pi)
        let dropW = size.width * (isPreview ? 0.036 : 0.030)
        let dropH = dropW * 1.45
        let cx = eyeCorner.x
        let cy = eyeCorner.y + fallY

        var tear = Path()
        tear.move(to: CGPoint(x: cx, y: cy - dropH * 0.5))
        tear.addQuadCurve(to: CGPoint(x: cx, y: cy + dropH * 0.5), control: CGPoint(x: cx - dropW * 0.75, y: cy + dropH * 0.28))
        tear.addQuadCurve(to: CGPoint(x: cx, y: cy - dropH * 0.5), control: CGPoint(x: cx + dropW * 0.75, y: cy + dropH * 0.28))
        ctx.fill(tear, with: .color(Color.cyan.opacity(0.82 * alpha)))
        ctx.stroke(tear, with: .color(Color.white.opacity(0.92 * alpha)), lineWidth: max(0.8, size.width * 0.004))

        // Subtle shimmering highlight locked at outer corner of eye
        let glintR = dropW * 0.45
        let glintRect = CGRect(x: eyeCorner.x - glintR, y: eyeCorner.y - glintR, width: glintR * 2, height: glintR * 2)
        ctx.fill(Path(ellipseIn: glintRect), with: .color(Color.white.opacity(0.68)))
    }

    static func drawReactionDoodles(
        ctx: inout GraphicsContext,
        anchor: CGPoint,
        t: TimeInterval,
        emotion: DuetEmotion,
        accent: Color,
        isPreview: Bool
    ) {
        let symbols: [String]
        let tint: Color
        switch emotion {
        case .love, .blush:
            symbols = ["♡", "✨", "♡"]
            tint = Color(red: 1.0, green: 0.58, blue: 0.72)
        case .cry:
            symbols = ["💧", "💧"]
            tint = Color.cyan
        case .anger:
            symbols = ["💢", "⚡"]
            tint = Color(red: 1.0, green: 0.42, blue: 0.36)
        case .happy:
            symbols = ["♪", "✨", "♫"]
            tint = accent
        case .normal:
            symbols = ["♪"]
            tint = accent.opacity(0.85)
        }

        for (i, sym) in symbols.enumerated() {
            let phase = (t * 0.48 + Double(i) * 0.34).truncatingRemainder(dividingBy: 1.0)
            let rise = CGFloat(phase) * (isPreview ? 24.0 : 54.0)
            let driftX = CGFloat(sin(phase * .pi * 2 + Double(i)) * (isPreview ? 6.0 : 14.0))
            let alpha = sin(phase * .pi) * 0.85
            let fontSize: CGFloat = (isPreview ? 10 : 18)
            let text = Text(sym).font(.system(size: fontSize, weight: .bold)).foregroundColor(tint.opacity(alpha))
            let spacing = symbols.count == 1 ? 0 : CGFloat(i - 1) * (isPreview ? 12 : 24)
            ctx.draw(text, at: CGPoint(x: anchor.x + driftX + spacing, y: anchor.y - rise))
        }
    }

    static func drawKidDoodles(
        ctx: inout GraphicsContext,
        anchor: CGPoint,
        t: TimeInterval,
        isPreview: Bool
    ) {
        let symbols = ["♪", "✨", "!"]
        for (i, sym) in symbols.enumerated() {
            let phase = (t * 0.8 + Double(i) * 0.33).truncatingRemainder(dividingBy: 1.0)
            let rise = CGFloat(phase) * (isPreview ? 18.0 : 38.0)
            let spread = CGFloat(i - 1) * (isPreview ? 18 : 34)
            let alpha = sin(phase * .pi)
            let text = Text(sym)
                .font(.system(size: isPreview ? 10 : 17, weight: .black))
                .foregroundColor(Color(red: 1.0, green: 0.82, blue: 0.42).opacity(alpha))
            ctx.draw(text, at: CGPoint(x: anchor.x + spread, y: anchor.y - rise))
        }
    }

    static func drawAngerSpark(ctx: inout GraphicsContext, at center: CGPoint, radius: CGFloat, lw: CGFloat) {
        let red = Color(red: 0.95, green: 0.26, blue: 0.26)
        for q in 0..<4 {
            let a = Double(q) * (.pi / 2) + .pi / 4
            var arc = Path()
            let p1 = CGPoint(x: center.x + CGFloat(cos(a - 0.3)) * radius, y: center.y + CGFloat(sin(a - 0.3)) * radius)
            let p2 = CGPoint(x: center.x + CGFloat(cos(a + 0.3)) * radius, y: center.y + CGFloat(sin(a + 0.3)) * radius)
            arc.move(to: p1)
            arc.addQuadCurve(to: p2, control: center)
            ctx.stroke(arc, with: .color(red), style: StrokeStyle(lineWidth: lw, lineCap: .round))
        }
    }
}

// MARK: - 10. Native Messages View (Glossy Translucent Two-Sided WhatsApp Chat)

private struct WhatsAppChatTurn: Identifiable {
    let id: String
    let time: TimeInterval
    let text: String
    let isReceived: Bool
    let isCurrentLine: Bool
    let wordOffset: Int
}

struct NativeMessagesView: View {
    let line: LyricLine
    let allLyrics: [LyricLine]
    let currentLineIndex: Int
    let wordProgress: Double
    let fontScale: Double
    let track: NowPlayingTrack?
    let artworkImage: NSImage?
    let isPreview: Bool

    private static let parenRegex = try? NSRegularExpression(pattern: #"\([^)]+\)"#, options: [])

    private func formatChatTime(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private func buildChatTurns(from lines: [LyricLine], currentID: UUID) -> [WhatsAppChatTurn] {
        var result: [WhatsAppChatTurn] = []
        for item in lines {
            let isCurrent = item.id == currentID
            let raw = item.text
            let ns = raw as NSString
            let matches = Self.parenRegex?.matches(in: raw, range: NSRange(location: 0, length: ns.length)) ?? []

            if matches.isEmpty {
                result.append(
                    WhatsAppChatTurn(
                        id: "\(item.id.uuidString)-0",
                        time: item.time,
                        text: raw,
                        isReceived: false,
                        isCurrentLine: isCurrent,
                        wordOffset: 0
                    )
                )
                continue
            }

            var cursorLoc = 0
            var segIndex = 0
            var runningWords = 0

            func appendSegment(_ text: String, isReceived: Bool) {
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }
                let segWords = splitWords(trimmed)
                result.append(
                    WhatsAppChatTurn(
                        id: "\(item.id.uuidString)-\(segIndex)",
                        time: item.time,
                        text: trimmed,
                        isReceived: isReceived,
                        isCurrentLine: isCurrent,
                        wordOffset: runningWords
                    )
                )
                runningWords += segWords.count
                segIndex += 1
            }

            for m in matches {
                if m.range.location > cursorLoc {
                    let before = ns.substring(with: NSRange(location: cursorLoc, length: m.range.location - cursorLoc))
                    appendSegment(before, isReceived: false)
                }
                let parenPart = ns.substring(with: m.range)
                appendSegment(parenPart, isReceived: true)
                cursorLoc = m.range.location + m.range.length
            }

            if cursorLoc < ns.length {
                appendSegment(ns.substring(from: cursorLoc), isReceived: false)
            }
        }
        return result
    }

    var body: some View {
        let lines = allLyrics.isEmpty ? [line] : allLyrics
        let safeIdx = min(max(0, currentLineIndex), lines.count - 1)
        let historyStart = max(0, safeIdx - 24)
        let historySlice = Array(lines[historyStart...safeIdx])
        let currentItemID = lines[safeIdx].id
        let chatTurns = buildChatTurns(from: historySlice, currentID: currentItemID)

        let baseFont = (isPreview ? 12.5 : 18.0) * fontScale
        let activeWords = splitWords(lines[safeIdx].text)
        let activeIdx = activeWordIndex(for: activeWords, progress: wordProgress)

        let bgDark = Color(red: 0.035, green: 0.088, blue: 0.105)
        let headerGlass = Color(red: 0.110, green: 0.175, blue: 0.210)
        let receivedTop = Color(red: 0.165, green: 0.225, blue: 0.265)
        let receivedBottom = Color(red: 0.095, green: 0.135, blue: 0.165)
        let waGreenTop = Color(red: 0.015, green: 0.500, blue: 0.400)
        let waGreenBottom = Color(red: 0.000, green: 0.340, blue: 0.270)
        let waAccent = Color(red: 0.000, green: 0.720, blue: 0.560)
        let waBlueTick = Color(red: 0.400, green: 0.820, blue: 0.990)
        let waOnline = Color(red: 0.160, green: 0.860, blue: 0.440)

        ZStack {
            // Glossy ultra-translucent WhatsApp glass card backdrop
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(bgDark.opacity(0.32))
                .overlay(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.24), location: 0.0),
                            .init(color: .white.opacity(0.06), location: 0.26),
                            .init(color: .clear, location: 0.56),
                            .init(color: waAccent.opacity(0.10), location: 1.0)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            VStack(spacing: 0) {
                // Glossy Translucent WhatsApp Top Contact Bar
                HStack(spacing: isPreview ? 8 : 11) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: isPreview ? 11 : 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.82))

                    ZStack(alignment: .bottomTrailing) {
                        Group {
                            if let artworkImage {
                                Image(nsImage: artworkImage)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            } else {
                                ZStack {
                                    Circle().fill(waAccent.gradient)
                                    Image(systemName: "music.note")
                                        .font(.system(size: isPreview ? 11 : 15, weight: .bold))
                                        .foregroundStyle(.white)
                                }
                            }
                        }
                        .frame(width: isPreview ? 26 : 36, height: isPreview ? 26 : 36)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(.white.opacity(0.42), lineWidth: 1))

                        Circle()
                            .fill(waOnline)
                            .frame(width: isPreview ? 7 : 9, height: isPreview ? 7 : 9)
                            .overlay(Circle().stroke(headerGlass, lineWidth: 1.5))
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text(track?.title ?? "VibeGlow")
                            .font(.system(size: isPreview ? 11.5 : 14.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text((track?.isPlaying ?? false) ? "\(track?.artist ?? "Lyrics") • typing..." : (track?.artist ?? "online"))
                            .font(.system(size: isPreview ? 9.5 : 11.5, weight: .medium))
                            .foregroundStyle((track?.isPlaying ?? false) ? waOnline : .white.opacity(0.7))
                            .lineLimit(1)
                    }

                    Spacer()

                    HStack(spacing: isPreview ? 10 : 14) {
                        Image(systemName: "video.fill")
                        Image(systemName: "phone")
                        Image(systemName: "ellipsis")
                    }
                    .font(.system(size: isPreview ? 11 : 13))
                    .foregroundStyle(.white.opacity(0.8))
                }
                .padding(.horizontal, isPreview ? 11 : 16)
                .padding(.vertical, isPreview ? 8 : 11)
                .background(
                    ZStack {
                        Rectangle().fill(.ultraThinMaterial)
                        headerGlass.opacity(0.36)
                        LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: .bottom)
                    }
                )
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(.white.opacity(0.22))
                        .frame(height: 0.8)
                }

                // Continuous Scrolling Glossy Two-Sided Chat Thread
                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(alignment: .leading, spacing: isPreview ? 7 : 10) {
                            if historyStart == 0 {
                                HStack {
                                    Spacer()
                                    Text("TODAY")
                                        .font(.system(size: isPreview ? 8.5 : 10, weight: .semibold))
                                        .tracking(0.6)
                                        .foregroundStyle(.white.opacity(0.78))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 3)
                                        .background(
                                            Capsule()
                                                .fill(.ultraThinMaterial)
                                                .overlay(Capsule().fill(Color.black.opacity(0.22)))
                                                .overlay(Capsule().stroke(.white.opacity(0.24), lineWidth: 0.8))
                                        )
                                    Spacer()
                                }
                                .padding(.top, 2)
                            }

                            ForEach(chatTurns) { turn in
                                let turnWords = turn.isCurrentLine ? splitWords(turn.text) : []
                                let bubbleEmoji = WordEmojiMapper.emojis(in: turn.text).first
                                let isRead = !turn.isCurrentLine || wordProgress >= 0.82
                                let bubbleMaxW: CGFloat = isPreview ? 245 : 380

                                HStack {
                                    if !turn.isReceived {
                                        Spacer(minLength: isPreview ? 36 : 72)
                                    }

                                    ZStack(alignment: turn.isReceived ? .bottomTrailing : .bottomLeading) {
                                        VStack(alignment: .trailing, spacing: 2) {
                                            if turn.isCurrentLine {
                                                FlowWordsLayout(spacing: isPreview ? 4 : 6, lineSpacing: 3, centered: false) {
                                                    ForEach(Array(turnWords.enumerated()), id: \.offset) { wIdx, word in
                                                        let lit = (wIdx + turn.wordOffset) <= activeIdx
                                                        Text(word)
                                                            .font(.system(size: baseFont, weight: lit ? .bold : .medium, design: .rounded))
                                                            .foregroundStyle(lit ? .white : .white.opacity(0.58))
                                                    }
                                                }
                                                .frame(maxWidth: bubbleMaxW, alignment: .leading)
                                            } else {
                                                Text(turn.text)
                                                    .font(.system(size: baseFont * 0.94, weight: .regular, design: .rounded))
                                                    .foregroundStyle(.white.opacity(0.94))
                                                    .multilineTextAlignment(.leading)
                                                    .frame(maxWidth: bubbleMaxW, alignment: .leading)
                                            }

                                            HStack(spacing: 3) {
                                                Text(formatChatTime(turn.time))
                                                    .font(.system(size: isPreview ? 8 : 10, weight: .regular))
                                                    .foregroundStyle(.white.opacity(0.68))
                                                    .monospacedDigit()

                                                if !turn.isReceived {
                                                    HStack(spacing: -4) {
                                                        Image(systemName: "checkmark")
                                                        Image(systemName: "checkmark")
                                                    }
                                                    .font(.system(size: isPreview ? 7.5 : 9, weight: .bold))
                                                    .foregroundStyle(isRead ? waBlueTick : .white.opacity(0.65))
                                                }
                                            }
                                        }
                                        .padding(.horizontal, isPreview ? 10 : 14)
                                        .padding(.vertical, isPreview ? 6 : 8)
                                        .background(
                                            ZStack(alignment: turn.isReceived ? .topLeading : .topTrailing) {
                                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                    .fill(.ultraThinMaterial)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                            .fill(
                                                                LinearGradient(
                                                                    colors: turn.isReceived
                                                                        ? [receivedTop.opacity(0.54), receivedBottom.opacity(0.64)]
                                                                        : [waGreenTop.opacity(0.62), waGreenBottom.opacity(0.72)],
                                                                    startPoint: .top,
                                                                    endPoint: .bottom
                                                                )
                                                            )
                                                    )
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                            .fill(
                                                                LinearGradient(
                                                                    colors: [.white.opacity(turn.isCurrentLine ? 0.30 : 0.18), .white.opacity(0.03), .clear],
                                                                    startPoint: .top,
                                                                    endPoint: .bottom
                                                                )
                                                            )
                                                    )

                                                Path { path in
                                                    if turn.isReceived {
                                                        path.move(to: CGPoint(x: 10, y: 0))
                                                        path.addLine(to: CGPoint(x: 0, y: 0))
                                                        path.addQuadCurve(to: CGPoint(x: 6, y: 8), control: CGPoint(x: 3, y: 3))
                                                        path.closeSubpath()
                                                    } else {
                                                        path.move(to: CGPoint(x: -4, y: 0))
                                                        path.addLine(to: CGPoint(x: 6, y: 0))
                                                        path.addQuadCurve(to: CGPoint(x: 0, y: 8), control: CGPoint(x: 3, y: 3))
                                                        path.closeSubpath()
                                                    }
                                                }
                                                .fill(turn.isReceived ? receivedTop.opacity(0.60) : waGreenTop.opacity(0.68))
                                                .frame(width: 6, height: 8)
                                                .offset(x: turn.isReceived ? -4 : 4, y: 0)
                                            }
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                    .stroke(
                                                        LinearGradient(
                                                            colors: [.white.opacity(turn.isCurrentLine ? 0.48 : 0.26), .white.opacity(0.10)],
                                                            startPoint: .topLeading,
                                                            endPoint: .bottomTrailing
                                                        ),
                                                        lineWidth: turn.isCurrentLine ? 1.2 : 0.9
                                                    )
                                            )
                                        )
                                        .padding(turn.isReceived ? .leading : .trailing, 4)
                                        .shadow(color: .black.opacity(turn.isCurrentLine ? 0.28 : 0.14), radius: turn.isCurrentLine ? 10 : 5, y: 3)

                                        if let emoji = bubbleEmoji {
                                            Text(emoji)
                                                .font(.system(size: isPreview ? 11 : 14))
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 2)
                                                .background(
                                                    Capsule()
                                                        .fill(.ultraThinMaterial)
                                                        .overlay(Capsule().fill(headerGlass.opacity(0.62)))
                                                        .overlay(Capsule().stroke(.white.opacity(0.32), lineWidth: 0.9))
                                                )
                                                .offset(x: turn.isReceived ? 6 : -6, y: 8)
                                        }
                                    }
                                    .padding(.bottom, bubbleEmoji != nil ? 7 : 0)

                                    if turn.isReceived {
                                        Spacer(minLength: isPreview ? 36 : 72)
                                    }
                                }
                                .id(turn.id)
                                .transition(.asymmetric(
                                    insertion: .move(edge: .bottom).combined(with: .opacity),
                                    removal: .opacity
                                ))
                            }

                            Color.clear
                                .frame(height: 2)
                                .id("whatsapp-bottom")
                        }
                        .padding(.horizontal, isPreview ? 10 : 16)
                        .padding(.vertical, isPreview ? 8 : 12)
                    }
                    .mask(
                        LinearGradient(
                            stops: [
                                .init(color: .clear, location: 0.0),
                                .init(color: .black, location: 0.09),
                                .init(color: .black, location: 1.0)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .onAppear {
                        proxy.scrollTo("whatsapp-bottom", anchor: .bottom)
                    }
                    .onChange(of: currentItemID) { _ in
                        DispatchQueue.main.async {
                            withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) {
                                proxy.scrollTo("whatsapp-bottom", anchor: .bottom)
                            }
                        }
                    }
                }

                // Glossy Translucent Bottom WhatsApp Composer Bar
                HStack(spacing: isPreview ? 6 : 9) {
                    HStack(spacing: isPreview ? 6 : 8) {
                        Image(systemName: "face.smiling")
                            .foregroundStyle(.white.opacity(0.68))
                        Text((track?.isPlaying ?? false) ? "Syncing lyrics live..." : "Message")
                            .font(.system(size: isPreview ? 10 : 12.5))
                            .foregroundStyle(.white.opacity(0.55))
                        Spacer()
                        Image(systemName: "paperclip")
                            .foregroundStyle(.white.opacity(0.6))
                        Image(systemName: "camera.fill")
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .font(.system(size: isPreview ? 10.5 : 13))
                    .padding(.horizontal, isPreview ? 10 : 13)
                    .padding(.vertical, isPreview ? 6 : 8)
                    .background(
                        Capsule()
                            .fill(.ultraThinMaterial)
                            .overlay(Capsule().fill(headerGlass.opacity(0.42)))
                            .overlay(Capsule().stroke(.white.opacity(0.28), lineWidth: 1))
                    )

                    Circle()
                        .fill(LinearGradient(colors: [waAccent.opacity(0.88), waGreenTop.opacity(0.92)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: isPreview ? 24 : 32, height: isPreview ? 24 : 32)
                        .overlay(Circle().stroke(.white.opacity(0.42), lineWidth: 1))
                        .overlay(
                            Image(systemName: (track?.isPlaying ?? false) ? "waveform" : "mic.fill")
                                .font(.system(size: isPreview ? 10 : 13, weight: .semibold))
                                .foregroundStyle(.white)
                        )
                        .shadow(color: waAccent.opacity(0.45), radius: 8, y: 2)
                }
                .padding(.horizontal, isPreview ? 10 : 14)
                .padding(.vertical, isPreview ? 7 : 10)
                .background(
                    ZStack {
                        Rectangle().fill(.ultraThinMaterial)
                        bgDark.opacity(0.30)
                    }
                    .overlay(alignment: .top) {
                        Rectangle().fill(.white.opacity(0.18)).frame(height: 0.8)
                    }
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: isPreview ? 18 : 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: isPreview ? 18 : 24, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.45), .white.opacity(0.14), .white.opacity(0.28)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
        )
        .shadow(color: .black.opacity(0.38), radius: 22, y: 10)
        .frame(maxWidth: isPreview ? 390 : 560, maxHeight: isPreview ? 295 : 420)
        .padding(.horizontal, isPreview ? 12 : 24)
        .animation(.spring(response: 0.42, dampingFraction: 0.85), value: safeIdx)
    }
}

// MARK: - 11. Native Money View

struct NativeMoneyView: View {
    let line: LyricLine
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let track: NowPlayingTrack?
    let artworkImage: NSImage?
    let isPreview: Bool

    var body: some View {
        let accent = glowColors.first ?? .green
        let gold = Color(red: 0.95, green: 0.78, blue: 0.30)
        let baseFont = (isPreview ? 15.0 : 28.0) * fontScale
        let words = splitWords(line.text)
        let activeIdx = activeWordIndex(for: words, progress: wordProgress)
        let cardEmoji = WordEmojiMapper.emojis(in: line.text).first

        VStack(alignment: .leading, spacing: isPreview ? 10 : 16) {
            HStack {
                HStack(spacing: 8) {
                    if let artworkImage {
                        Image(nsImage: artworkImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: isPreview ? 26 : 38, height: isPreview ? 26 : 38)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    } else {
                        Image(systemName: "creditcard.fill")
                            .font(.system(size: isPreview ? 14 : 20))
                            .foregroundStyle(gold)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(track?.artist ?? "Apple Cash • VibeGlow")
                            .font(.system(size: isPreview ? 11 : 14, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(track?.title ?? "Live Lyric Transfer")
                            .font(.system(size: isPreview ? 9 : 12))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                Spacer()
                if let cardEmoji {
                    Text(cardEmoji)
                        .font(.system(size: isPreview ? 16 : 24))
                }
                Text("+\(Int(wordProgress * 100))%")
                    .font(.system(size: isPreview ? 13 : 18, weight: .bold, design: .rounded))
                    .foregroundStyle(accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(accent.opacity(0.18)))
            }

            Divider().overlay(.white.opacity(0.14))

            FlowWordsLayout(spacing: isPreview ? 5 : 9, lineSpacing: 5) {
                ForEach(Array(words.enumerated()), id: \.offset) { idx, word in
                    Text(word)
                        .font(.system(size: baseFont, weight: idx == activeIdx ? .heavy : .semibold, design: .rounded))
                        .foregroundStyle(idx <= activeIdx ? .white : .white.opacity(0.38))
                }
            }
        }
        .padding(isPreview ? 16 : 26)
        .frame(maxWidth: isPreview ? 330 : 620)
        .background(
            RoundedRectangle(cornerRadius: isPreview ? 20 : 28, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: isPreview ? 20 : 28, style: .continuous)
                        .fill(LinearGradient(colors: [Color.black.opacity(0.55), Color.black.opacity(0.35)], startPoint: .topLeading, endPoint: .bottomTrailing))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: isPreview ? 20 : 28, style: .continuous)
                        .stroke(LinearGradient(colors: [gold.opacity(0.65), accent.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.4)
                )
        )
        .shadow(color: accent.opacity(0.28), radius: 24, y: 8)
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: activeIdx)
    }
}

// MARK: - 12. Native Map View

struct NativeMapView: View {
    let line: LyricLine
    let nextLine: LyricLine?
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let track: NowPlayingTrack?
    let isPreview: Bool

    var body: some View {
        let accent = glowColors.first ?? .mint
        let baseFont = (isPreview ? 15.0 : 26.0) * fontScale
        let words = splitWords(line.text)
        let activeIdx = activeWordIndex(for: words, progress: wordProgress)
        let remaining = max(0, Int((track?.duration ?? 180) - (track?.position ?? 0)))
        let routeEmoji = WordEmojiMapper.emojis(in: line.text).first

        VStack(alignment: .leading, spacing: isPreview ? 10 : 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(accent.opacity(0.24))
                        .frame(width: isPreview ? 36 : 52, height: isPreview ? 36 : 52)
                    Image(systemName: "arrow.turn.up.right")
                        .font(.system(size: isPreview ? 16 : 24, weight: .bold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text("\(remaining / 60):\(String(format: "%02d", remaining % 60)) remaining")
                            .font(.system(size: isPreview ? 10 : 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(accent)
                        Spacer()
                        if let routeEmoji {
                            Text(routeEmoji)
                                .font(.system(size: isPreview ? 14 : 20))
                        }
                    }

                    FlowWordsLayout(spacing: isPreview ? 5 : 8, lineSpacing: 4) {
                        ForEach(Array(words.enumerated()), id: \.offset) { idx, word in
                            Text(word)
                                .font(.system(size: baseFont, weight: idx == activeIdx ? .bold : .medium, design: .rounded))
                                .foregroundStyle(idx <= activeIdx ? .white : .white.opacity(0.42))
                        }
                    }
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.16)).frame(height: 5)
                    Capsule()
                        .fill(LinearGradient(colors: [accent, .white], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(8, geo.size.width * wordProgress), height: 5)
                }
            }
            .frame(height: 5)

            if let nextLine {
                HStack(spacing: 6) {
                    Text("Then")
                        .font(.system(size: isPreview ? 10 : 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.55))
                    Text(nextLine.text)
                        .font(.system(size: isPreview ? 10 : 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                }
            }
        }
        .padding(isPreview ? 16 : 24)
        .frame(maxWidth: isPreview ? 340 : 640)
        .background(
            RoundedRectangle(cornerRadius: isPreview ? 20 : 26, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: isPreview ? 20 : 26, style: .continuous).fill(Color.black.opacity(0.45)))
                .overlay(RoundedRectangle(cornerRadius: isPreview ? 20 : 26, style: .continuous).stroke(.white.opacity(0.22), lineWidth: 1))
        )
        .shadow(color: .black.opacity(0.35), radius: 22, y: 8)
        .animation(.spring(response: 0.42, dampingFraction: 0.78), value: activeIdx)
    }
}

// MARK: - 13. Native Notifications View (Stacked macOS Notification Center Banners)

struct NativeNotificationsView: View {
    let line: LyricLine
    let allLyrics: [LyricLine]
    let currentLineIndex: Int
    let wordProgress: Double
    let glowColors: [Color]
    let fontScale: Double
    let track: NowPlayingTrack?
    let artworkImage: NSImage?
    let isPreview: Bool

    private func relativeTimeLabel(for itemTime: TimeInterval, currentTime: TimeInterval, isTop: Bool) -> String {
        if isTop { return "now" }
        let delta = max(1, Int((currentTime - itemTime).rounded()))
        return "\(delta)s ago"
    }

    var body: some View {
        let accent = glowColors.first ?? .pink
        let baseFont = (isPreview ? 13.5 : 22.0) * fontScale
        let lines = allLyrics.isEmpty ? [line] : allLyrics
        let safeIdx = min(max(0, currentLineIndex), lines.count - 1)
        let currentItem = lines[safeIdx]
        let stackStart = max(0, safeIdx - (isPreview ? 2 : 4))
        let stackItems = Array(lines[stackStart...safeIdx].reversed())
        let activeWords = splitWords(currentItem.text)
        let activeIdx = activeWordIndex(for: activeWords, progress: wordProgress)

        VStack(spacing: isPreview ? 6 : 10) {
            if stackItems.count > 1 {
                HStack {
                    Text("Notification Center")
                        .font(.system(size: isPreview ? 9.5 : 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.65))
                    Spacer()
                    Text("\(stackItems.count) lyrics")
                        .font(.system(size: isPreview ? 9 : 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.white.opacity(0.10)))
                }
                .padding(.horizontal, 4)
            }

            ForEach(Array(stackItems.enumerated()), id: \.element.id) { depth, item in
                let isTop = depth == 0
                let itemEmoji = WordEmojiMapper.emojis(in: item.text).first
                let scale = max(0.84, 1.0 - CGFloat(depth) * 0.045)
                let cardOpacity = max(0.32, 1.0 - Double(depth) * 0.17)

                HStack(alignment: .top, spacing: isPreview ? 10 : 13) {
                    Group {
                        if let artworkImage {
                            Image(nsImage: artworkImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else {
                            ZStack {
                                LinearGradient(colors: [accent, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                                Image(systemName: "music.note")
                                    .foregroundStyle(.white)
                            }
                        }
                    }
                    .frame(width: isTop ? (isPreview ? 34 : 46) : (isPreview ? 26 : 34), height: isTop ? (isPreview ? 34 : 46) : (isPreview ? 26 : 34))
                    .clipShape(RoundedRectangle(cornerRadius: isTop ? 10 : 8, style: .continuous))

                    VStack(alignment: .leading, spacing: isTop ? 4 : 2) {
                        HStack {
                            Text(track?.title ?? "VibeGlow")
                                .font(.system(size: isPreview ? 10.5 : (isTop ? 13.5 : 12), weight: .bold))
                                .foregroundStyle(.white.opacity(isTop ? 1.0 : 0.78))
                                .lineLimit(1)
                            Spacer()
                            Text(relativeTimeLabel(for: item.time, currentTime: currentItem.time, isTop: isTop))
                                .font(.system(size: isPreview ? 9.5 : 11.5))
                                .foregroundStyle(.white.opacity(isTop ? 0.65 : 0.48))
                        }

                        if isTop {
                            FlowWordsLayout(spacing: isPreview ? 4 : 7, lineSpacing: 3, centered: false) {
                                ForEach(Array(activeWords.enumerated()), id: \.offset) { idx, word in
                                    Text(word)
                                        .font(.system(size: baseFont, weight: idx == activeIdx ? .bold : .medium, design: .rounded))
                                        .foregroundStyle(idx <= activeIdx ? .white : .white.opacity(0.5))
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        } else {
                            Text(item.text)
                                .font(.system(size: baseFont * 0.74, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.84))
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    if let itemEmoji {
                        Text(itemEmoji)
                            .font(.system(size: isTop ? (isPreview ? 17 : 24) : (isPreview ? 13 : 18)))
                            .opacity(isTop ? 1.0 : 0.8)
                    }
                }
                .padding(isTop ? (isPreview ? 12 : 18) : (isPreview ? 9 : 13))
                .background(
                    RoundedRectangle(cornerRadius: isTop ? (isPreview ? 18 : 24) : (isPreview ? 14 : 18), style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: isTop ? (isPreview ? 18 : 24) : (isPreview ? 14 : 18), style: .continuous)
                                .fill(Color.black.opacity(isTop ? 0.42 : 0.54))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: isTop ? (isPreview ? 18 : 24) : (isPreview ? 14 : 18), style: .continuous)
                                .stroke(.white.opacity(isTop ? 0.28 : 0.14), lineWidth: 1)
                        )
                )
                .shadow(color: isTop ? accent.opacity(0.32) : .black.opacity(0.28), radius: isTop ? 16 : 8, y: isTop ? 7 : 3)
                .scaleEffect(scale)
                .opacity(cardOpacity)
                .zIndex(Double(10 - depth))
                .transition(.asymmetric(
                    insertion: .move(edge: .top).combined(with: .opacity),
                    removal: .move(edge: .bottom).combined(with: .opacity)
                ))
            }
        }
        .frame(maxWidth: isPreview ? 350 : 620)
        .padding(.horizontal, isPreview ? 10 : 20)
        .animation(.spring(response: 0.44, dampingFraction: 0.84), value: safeIdx)
    }
}

// MARK: - Custom Flow Layout for Kinetic Words

struct FlowWordsLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8
    var centered: Bool = true
    var trailing: Bool = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                totalWidth = max(totalWidth, currentX - spacing)
                currentX = 0
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }
            currentX += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        totalWidth = max(totalWidth, max(0, currentX - spacing))
        return CGSize(width: totalWidth, height: currentY + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var rows: [[(LayoutSubviews.Element, CGSize)]] = [[]]
        var currentX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > bounds.width {
                rows.append([])
                currentX = 0
            }
            rows[rows.count - 1].append((subview, size))
            currentX += size.width + spacing
        }

        var y = bounds.minY
        for row in rows {
            let rowWidth = row.reduce(0) { $0 + $1.1.width } + CGFloat(max(0, row.count - 1)) * spacing
            let rowHeight = row.reduce(0) { max($0, $1.1.height) }
            var x: CGFloat
            if trailing {
                x = bounds.maxX - rowWidth
            } else if centered {
                x = bounds.minX + max(0, (bounds.width - rowWidth) * 0.5)
            } else {
                x = bounds.minX
            }
            for (subview, size) in row {
                let itemY = y + (rowHeight - size.height) * 0.5
                subview.place(at: CGPoint(x: x, y: itemY), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += rowHeight + lineSpacing
        }
    }
}
