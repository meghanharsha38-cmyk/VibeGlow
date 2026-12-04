import Cocoa
import SwiftUI

enum LyricCategory: String, CaseIterable, Identifiable {
    case kinetic = "Kinetic Type"
    case motion = "Motion Scenes"
    case native = "Native Design"

    var id: String { rawValue }
}

enum LyricStyle: String, CaseIterable, Identifiable {
    case depthRush = "Depth Rush"
    case constellation = "Constellation"
    case visual = "Visual 3D Emoji"
    case ship = "Ship 3D"
    case fisheye = "Fisheye"
    case fisheyeVisual = "Fisheye Emoji"
    case codestyle = "Codestyle"
    case codestyleVisual = "Codestyle Emoji"
    case branches = "Branches"
    case web = "Web"
    case animeDuet = "Anime Duet"
    case nativeMessages = "Native Design"
    case nativeMoney = "Native Design Money"
    case nativeMap = "Native Design Map"
    case nativeNotifications = "Native Design Notifications"

    var id: String { rawValue }

    var category: LyricCategory {
        switch self {
        case .depthRush, .constellation, .visual, .ship, .fisheye, .fisheyeVisual, .codestyle, .codestyleVisual:
            return .kinetic
        case .branches, .web, .animeDuet:
            return .motion
        case .nativeMessages, .nativeMoney, .nativeMap, .nativeNotifications:
            return .native
        }
    }

    var description: String {
        switch self {
        case .depthRush:
            return "Exact Z-axis depth tunnel where words rush forward from the center into sharp focal clarity and blur past the lens."
        case .constellation:
            return "Words scatter across a living star map, linked by luminous geometry and tracked by an animated reticle."
        case .visual:
            return "Floating 3D word stack with continuous spatial tilt, frosted active highlight, and popping Apple emojis."
        case .ship:
            return "Perspective-tilted 3D wall where uppercase typography and expressive emojis drop in on every beat."
        case .fisheye:
            return "8mm optical glass barrel lens with geodesic distortion, chromatic edges, and curved focus depth."
        case .fisheyeVisual:
            return "8mm optical glass lens paired with floating 3D full-color emojis alongside key lyrics."
        case .codestyle:
            return "Monospace terminal typing with character-by-character reveals and a pulsing neon cursor."
        case .codestyleVisual:
            return "Terminal-style kinetic typing enriched with inline popping emojis inside a frosted pill."
        case .branches:
            return "Organic Bezier curves drawing smoothly across the canvas, igniting glowing lyric nodes on the beat."
        case .web:
            return "Spider-Man web shooters fire silk across random spots on your screen, snapping each lyric onto a full-screen cobweb."
        case .animeDuet:
            return "Hand-sketched adult male and female anime characters in the bottom corners facing each other—mouthing lyrics on their own side with real-time emotional expressions and active listener reactions."
        case .nativeMessages:
            return "Glossy translucent WhatsApp chat where normal lyrics appear as sent messages and ( ) lyrics appear as received."
        case .nativeMoney:
            return "Sleek Apple Pay & Wallet-inspired glassmorphic transaction card synced to the current verse."
        case .nativeMap:
            return "Translucent navigation HUD card plotting lyrics like live turn-by-turn route waypoints."
        case .nativeNotifications:
            return "Stacked macOS Notification Center banners cascading previous lyrics neatly underneath the live line."
        }
    }

    var cardColors: [Color] {
        switch self {
        case .depthRush:
            return [Color(red: 0.06, green: 0.06, blue: 0.08), Color(red: 0.16, green: 0.17, blue: 0.22), Color(red: 0.28, green: 0.30, blue: 0.36)]
        case .constellation:
            return [Color(red: 0.08, green: 0.10, blue: 0.28), Color(red: 0.24, green: 0.14, blue: 0.48), Color(red: 0.05, green: 0.36, blue: 0.56)]
        case .visual:
            return [Color(red: 0.38, green: 0.11, blue: 0.45), Color(red: 0.80, green: 0.22, blue: 0.44), Color(red: 0.95, green: 0.52, blue: 0.24)]
        case .ship:
            return [Color(red: 0.10, green: 0.16, blue: 0.26), Color(red: 0.16, green: 0.42, blue: 0.52), Color(red: 0.32, green: 0.72, blue: 0.74)]
        case .fisheye:
            return [Color(red: 0.12, green: 0.08, blue: 0.22), Color(red: 0.46, green: 0.16, blue: 0.62), Color(red: 0.16, green: 0.52, blue: 0.88)]
        case .fisheyeVisual:
            return [Color(red: 0.20, green: 0.08, blue: 0.32), Color(red: 0.68, green: 0.18, blue: 0.58), Color(red: 0.96, green: 0.46, blue: 0.56)]
        case .codestyle:
            return [Color(red: 0.05, green: 0.12, blue: 0.10), Color(red: 0.07, green: 0.32, blue: 0.24), Color(red: 0.14, green: 0.68, blue: 0.48)]
        case .codestyleVisual:
            return [Color(red: 0.07, green: 0.10, blue: 0.20), Color(red: 0.12, green: 0.36, blue: 0.46), Color(red: 0.22, green: 0.80, blue: 0.64)]
        case .branches:
            return [Color(red: 0.10, green: 0.18, blue: 0.14), Color(red: 0.22, green: 0.46, blue: 0.30), Color(red: 0.56, green: 0.78, blue: 0.38)]
        case .web:
            return [Color(red: 0.72, green: 0.08, blue: 0.14), Color(red: 0.08, green: 0.16, blue: 0.42), Color(red: 0.86, green: 0.92, blue: 0.98)]
        case .animeDuet:
            return [Color(red: 0.08, green: 0.08, blue: 0.14), Color(red: 0.24, green: 0.16, blue: 0.36), Color(red: 0.42, green: 0.22, blue: 0.46)]
        case .nativeMessages:
            return [Color(red: 0.04, green: 0.16, blue: 0.14), Color(red: 0.00, green: 0.36, blue: 0.29), Color(red: 0.15, green: 0.68, blue: 0.48)]
        case .nativeMoney:
            return [Color(red: 0.08, green: 0.14, blue: 0.12), Color(red: 0.14, green: 0.38, blue: 0.28), Color(red: 0.85, green: 0.68, blue: 0.24)]
        case .nativeMap:
            return [Color(red: 0.08, green: 0.22, blue: 0.28), Color(red: 0.14, green: 0.46, blue: 0.52), Color(red: 0.34, green: 0.78, blue: 0.66)]
        case .nativeNotifications:
            return [Color(red: 0.22, green: 0.12, blue: 0.32), Color(red: 0.54, green: 0.22, blue: 0.56), Color(red: 0.90, green: 0.44, blue: 0.48)]
        }
    }

    var symbolName: String {
        switch self {
        case .depthRush: return "view.3d"
        case .constellation: return "sparkles"
        case .visual: return "cube.transparent"
        case .ship: return "rectangle.3.group"
        case .fisheye: return "circle.circle"
        case .fisheyeVisual: return "camera.aperture"
        case .codestyle: return "chevron.left.forwardslash.chevron.right"
        case .codestyleVisual: return "terminal"
        case .branches: return "point.topleft.down.curvedto.point.bottomright.up"
        case .web: return "circle.hexagongrid"
        case .animeDuet: return "person.2.wave.2"
        case .nativeMessages: return "bubble.left.and.bubble.right.fill"
        case .nativeMoney: return "creditcard.fill"
        case .nativeMap: return "map.fill"
        case .nativeNotifications: return "bell.badge.fill"
        }
    }
}

struct LyricLine: Identifiable, Equatable {
    let id: UUID
    let time: TimeInterval
    let text: String

    init(id: UUID = UUID(), time: TimeInterval, text: String) {
        self.id = id
        self.time = time
        self.text = text
    }
}

struct NowPlayingTrack: Equatable {
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
    let position: TimeInterval
    let isPlaying: Bool
    let artworkURL: URL?
}

struct GlowPalette: Identifiable, Equatable {
    let id: String
    let name: String
    let colors: [Color]

    static let curated: [GlowPalette] = [
        GlowPalette(
            id: "aurora",
            name: "Aurora",
            colors: [
                Color(red: 0.24, green: 0.92, blue: 0.76),
                Color(red: 0.30, green: 0.56, blue: 0.98),
                Color(red: 0.68, green: 0.32, blue: 0.96),
                Color(red: 0.96, green: 0.38, blue: 0.68)
            ]
        ),
        GlowPalette(
            id: "sunset",
            name: "Velvet Sunset",
            colors: [
                Color(red: 0.98, green: 0.42, blue: 0.28),
                Color(red: 0.96, green: 0.24, blue: 0.54),
                Color(red: 0.64, green: 0.22, blue: 0.86),
                Color(red: 0.98, green: 0.72, blue: 0.30)
            ]
        ),
        GlowPalette(
            id: "cyber",
            name: "Cyber Neon",
            colors: [
                Color(red: 0.08, green: 0.94, blue: 0.98),
                Color(red: 0.98, green: 0.16, blue: 0.78),
                Color(red: 0.48, green: 0.24, blue: 0.98),
                Color(red: 0.18, green: 0.96, blue: 0.58)
            ]
        ),
        GlowPalette(
            id: "pastel",
            name: "Dream Pastel",
            colors: [
                Color(red: 0.98, green: 0.68, blue: 0.82),
                Color(red: 0.74, green: 0.76, blue: 0.99),
                Color(red: 0.64, green: 0.94, blue: 0.88),
                Color(red: 0.99, green: 0.86, blue: 0.66)
            ]
        )
    ]
}

enum WordEmojiMapper {
    // MARK: - Layer 1: Automatic Full-Keyboard Apple Emoji Indexing

    private static let emojiUnicodeRanges: [ClosedRange<UInt32>] = [
        0x1F300...0x1F5FF,
        0x1F600...0x1F64F,
        0x1F680...0x1F6FF,
        0x1F700...0x1F77F,
        0x1F780...0x1F7FF,
        0x1F800...0x1F8FF,
        0x1F900...0x1F9FF,
        0x1FA00...0x1FA6F,
        0x1FA70...0x1FAFF,
        0x2600...0x26FF,
        0x2700...0x27BF
    ]

    private static let fillerWords: Set<String> = [
        "face", "with", "symbol", "sign", "button", "of", "and",
        "light", "medium", "dark", "skin", "tone", "the", "in",
        "on", "at", "a", "an", "for", "to", "or", "by"
    ]

    private static let blockedAutoKeywords: Set<String> = [
        "man", "woman", "person", "people", "back", "up", "down",
        "left", "right", "top", "end", "on", "off", "new", "free",
        "cool", "soon", "one", "two", "three", "ok", "id", "sos",
        "atm", "vs", "ab", "cl", "ng", "wc", "info", "input",
        "smiling", "grinning", "frowning", "crying", "sleeping",
        "angry", "pouting", "winking", "kissing", "neutral",
        "expressionless", "unamused", "confused", "thinking",
        "lying", "drooling", "dizzy", "exploding", "partying",
        "pleading", "yawning", "loudly", "slightly", "upside",
        "waving", "raising", "clapping", "face", "hand", "arrow"
    ]

    private static let unicodeLibrary: (emojis: [String], keywords: [String: String]) = {
        var collected: [String] = []
        var exactNouns: [String: String] = [:]

        for range in emojiUnicodeRanges {
            for code in range {
                // Exclude skin-tone modifiers and regional indicator letters
                if (0x1F3FB...0x1F3FF).contains(code) || (0x1F1E6...0x1F1FF).contains(code) {
                    continue
                }
                guard let scalar = UnicodeScalar(code),
                      scalar.properties.isEmojiPresentation else {
                    continue
                }

                let emoji = String(scalar)
                collected.append(emoji)

                let mutable = NSMutableString(string: emoji)
                CFStringTransform(mutable, nil, kCFStringTransformToUnicodeName, false)
                var rawName = (mutable as String).lowercased()

                if rawName.hasPrefix("\\n{") && rawName.hasSuffix("}") {
                    rawName = String(rawName.dropFirst(3).dropLast(1))
                } else {
                    rawName = rawName
                        .replacingOccurrences(of: "\\n{", with: "")
                        .replacingOccurrences(of: "}", with: "")
                }

                // Strictly exact noun registration:
                // 1) Clean unambiguous single-word noun (e.g. "VOLCANO", "PIZZA", "GUITAR", "CROWN")
                // 2) Direct "<NOUN> FACE" (e.g. "UNICORN FACE", "TIGER FACE", "LION FACE")
                let rawParts = rawName
                    .components(separatedBy: CharacterSet.alphanumerics.inverted)
                    .filter { !$0.isEmpty }

                var exactNoun: String?
                if rawParts.count == 1 {
                    exactNoun = rawParts[0]
                } else if rawParts.count == 2 && rawParts[1] == "face" {
                    exactNoun = rawParts[0]
                }

                if let noun = exactNoun,
                   noun.count >= 3,
                   !fillerWords.contains(noun),
                   !blockedAutoKeywords.contains(noun),
                   exactNouns[noun] == nil {
                    exactNouns[noun] = emoji
                }
            }
        }

        return (collected, exactNouns)
    }()

    static var allAppleEmojis: [String] {
        unicodeLibrary.emojis
    }

    static var unicodeKeywordMap: [String: String] {
        unicodeLibrary.keywords
    }

    // MARK: - Layer 2: Curated Priority Dictionary (English + Tenglish + Hinglish)

    static let curatedMap: [String: String] = [
        // English Priority & Song Vibes
        "love": "❤️",
        "loving": "💖",
        "loved": "❤️",
        "heart": "❤️",
        "hearts": "💕",
        "heartbeat": "💓",
        "broken": "💔",
        "heartbreak": "💔",
        "hurt": "💔",
        "pain": "🩹",
        "heal": "🌿",
        "fire": "🔥",
        "flame": "🔥",
        "flames": "🔥",
        "burn": "🔥",
        "burning": "🔥",
        "rain": "🌧️",
        "raining": "🌧️",
        "umbrella": "☔",
        "storm": "⛈️",
        "thunder": "⚡",
        "lightning": "⚡",
        "tears": "😢",
        "tear": "💧",
        "cry": "😭",
        "crying": "😭",
        "moon": "🌙",
        "moonlight": "🌕",
        "night": "🌃",
        "midnight": "🌌",
        "tonight": "🌃",
        "stars": "✨",
        "star": "⭐",
        "shine": "✨",
        "bright": "🌟",
        "glow": "✨",
        "sun": "☀️",
        "sunshine": "☀️",
        "sunrise": "🌅",
        "sunset": "🌇",
        "sky": "🌌",
        "clouds": "☁️",
        "cloud": "☁️",
        "rainbow": "🌈",
        "ocean": "🌊",
        "sea": "🌊",
        "wave": "🌊",
        "waves": "🌊",
        "water": "💧",
        "wind": "🍃",
        "breeze": "🌬️",
        "dream": "💭",
        "dreams": "💭",
        "dreaming": "✨",
        "kiss": "💋",
        "lips": "💋",
        "angel": "👼",
        "angels": "👼",
        "devil": "😈",
        "ghost": "👻",
        "skull": "💀",
        "clown": "🤡",
        "robot": "🤖",
        "alien": "👽",
        "mask": "😷",
        "money": "💸",
        "cash": "💵",
        "rich": "💰",
        "gold": "🪙",
        "golden": "✨",
        "dance": "💃",
        "dancing": "🕺",
        "eyes": "👀",
        "eye": "👁️",
        "time": "⏰",
        "clock": "🕰️",
        "moment": "⏱️",
        "forever": "♾️",
        "wait": "⏳",
        "waiting": "⏳",
        "fly": "🕊️",
        "flying": "🪽",
        "wings": "🪽",
        "drive": "🚗",
        "driving": "🚗",
        "car": "🏎️",
        "bike": "🏍️",
        "bus": "🚌",
        "train": "🚂",
        "flight": "✈️",
        "rocket": "🚀",
        "boat": "⛵",
        "road": "🛣️",
        "highway": "🛣️",
        "cold": "❄️",
        "ice": "🧊",
        "snow": "❄️",
        "freeze": "🥶",
        "crown": "👑",
        "king": "👑",
        "queen": "👸",
        "diamond": "💎",
        "diamonds": "💎",
        "ring": "💍",
        "music": "🎵",
        "song": "🎶",
        "sing": "🎤",
        "singing": "🎤",
        "beat": "🥁",
        "rhythm": "🎶",
        "guitar": "🎸",
        "piano": "🎹",
        "drum": "🥁",
        "party": "🪩",
        "smile": "😊",
        "laugh": "😂",
        "happy": "🥳",
        "sad": "😔",
        "angry": "😡",
        "shock": "😱",
        "surprise": "😱",
        "wink": "😉",
        "sleep": "😴",
        "crazy": "🤪",
        "dizzy": "😵‍💫",
        "cool": "😎",
        "miss": "🥺",
        "alone": "🥀",
        "together": "🫂",
        "couple": "👩‍❤️‍👨",
        "friend": "🫂",
        "run": "🏃",
        "running": "🏃",
        "walk": "🚶",
        "hand": "🤝",
        "hands": "🙌",
        "touch": "🫶",
        "hold": "🫂",
        "soul": "🕊️",
        "spirit": "✨",
        "mind": "🧠",
        "brain": "🧠",
        "world": "🌍",
        "earth": "🌎",
        "planet": "🪐",
        "universe": "🌌",
        "galaxy": "🌌",
        "space": "🚀",
        "flower": "🌸",
        "flowers": "💐",
        "rose": "🌹",
        "tree": "🌳",
        "leaf": "🍂",
        "butterfly": "🦋",
        "bird": "🕊️",
        "peacock": "🦚",
        "parrot": "🦜",
        "lion": "🦁",
        "tiger": "🐯",
        "wolf": "🐺",
        "horse": "🐎",
        "dog": "🐶",
        "cat": "🐱",
        "snake": "🐍",
        "coffee": "☕",
        "tea": "🫖",
        "wine": "🍷",
        "drink": "🍸",
        "bottle": "🥤",
        "sweet": "🍯",
        "honey": "🍯",
        "cake": "🍰",
        "chocolate": "🍫",
        "candy": "🍬",
        "apple": "🍎",
        "mango": "🥭",
        "banana": "🍌",
        "grape": "🍇",
        "strawberry": "🍓",
        "lemon": "🍋",
        "chili": "🌶️",
        "pizza": "🍕",
        "burger": "🍔",
        "biryani": "🍛",
        "rice": "🍛",
        "home": "🏠",
        "city": "🌆",
        "phone": "📱",
        "call": "📞",
        "letter": "💌",
        "message": "💬",
        "gift": "🎁",
        "sword": "⚔️",
        "shield": "🛡️",
        "key": "🗝️",
        "lock": "🔒",
        "mirror": "🪞",
        "lamp": "🪔",
        "candle": "🕯️",
        "book": "📖",
        "pen": "✒️",
        "camera": "📸",
        "photo": "📸",
        "trophy": "🏆",
        "medal": "🥇",
        "firecracker": "🎆",
        "light": "💡",
        "shadow": "🌑",
        "dark": "🌑",
        "darkness": "🌑",
        "wake": "🌅",
        "morning": "🌤️",
        "heaven": "☁️",
        "hell": "🔥",
        "prayer": "🙏",
        "pray": "🙏",
        "hope": "🌟",
        "wish": "🌠",
        "secret": "🤫",
        "blood": "🩸",
        "breath": "😮‍💨",
        "breathe": "🌬️",
        "smoke": "💨",
        "door": "🚪",
        "fall": "🍂",
        "falling": "🌠",
        "magic": "🪄",
        "wild": "🐆",
        "neon": "🟣",
        "baby": "👶",
        "boy": "👦",
        "girl": "👧",
        "summer": "☀️",
        "winter": "❄️",
        "spring": "🌸",
        "autumn": "🍂",
        "blue": "💙",
        "red": "❤️",
        "pink": "🩷",
        "white": "🤍",
        "black": "🖤",

        // Tenglish (Romanized Telugu)
        "prema": "❤️",
        "preminchu": "💖",
        "premincha": "💖",
        "premistunna": "💖",
        "premistunnanu": "💖",
        "hrudayam": "❤️‍🔥",
        "gunde": "💓",
        "manasu": "💭",
        "varsham": "🌧️",
        "chinuku": "💧",
        "chinukulu": "🌧️",
        "gaalivaana": "⛈️",
        "nenu": "🙋",
        "nuvvu": "🫵",
        "ninnu": "🫶",
        "manam": "🫂",
        "chandamama": "🌙",
        "chandra": "🌙",
        "vennela": "✨",
        "raatri": "🌃",
        "cheekati": "🌑",
        "kalalu": "💭",
        "kala": "✨",
        "navvu": "😊",
        "navvulu": "😂",
        "muddu": "😘",
        "kopam": "😡",
        "picchi": "🤪",
        "kannulu": "👀",
        "kallu": "👀",
        "kanneeru": "😢",
        "edupu": "😭",
        "gaali": "🍃",
        "nippu": "🔥",
        "manta": "🔥",
        "suryudu": "☀️",
        "enda": "☀️",
        "aakasam": "🌌",
        "ningi": "🌌",
        "indradhanussu": "🌈",
        "samudram": "🌊",
        "ala": "🌊",
        "neellu": "💧",
        "puvvu": "🌸",
        "puvvulu": "💐",
        "roja": "🌹",
        "chettu": "🌳",
        "aaku": "🍂",
        "seethakokachiluka": "🦋",
        "devatha": "👼",
        "rakshasudu": "😈",
        "dayyam": "👻",
        "pranam": "🕊️",
        "oopiri": "🌬️",
        "swasa": "😮‍💨",
        "lokam": "🌍",
        "prapancham": "🌍",
        "bhoomi": "🌎",
        "paata": "🎶",
        "paatalu": "🎵",
        "sangeetam": "🎵",
        "dappu": "🥁",
        "dabbu": "💸",
        "raaju": "👑",
        "rani": "👸",
        "papa": "👶",
        "abbayi": "👦",
        "ammayi": "👧",
        "mitrudu": "🫂",
        "janta": "👩‍❤️‍👨",
        "samayam": "⏰",
        "gadiyaram": "🕰️",
        "nimisham": "🕒",
        "kshanam": "⏱️",
        "aagu": "⏳",
        "sneham": "🤝",
        "sneha": "🤝",
        "baadha": "😔",
        "santhosham": "🥳",
        "aasha": "🌟",
        "nammakam": "🤞",
        "chukkalu": "✨",
        "nakshatram": "⭐",
        "cheyi": "🤝",
        "pedavulu": "💋",
        "maata": "💬",
        "uttaram": "💌",
        "andam": "✨",
        "andala": "✨",
        "bangaram": "🪙",
        "bangaru": "🪙",
        "vajram": "💎",
        "ungaram": "💍",
        "bahumati": "🎁",
        "mutyam": "🦪",
        "velugu": "💡",
        "deepam": "🪔",
        "addam": "🪞",
        "mabbu": "☁️",
        "mabbulo": "☁️",
        "merupu": "⚡",
        "urumu": "⛈️",
        "manchu": "❄️",
        "chali": "🥶",
        "nadhi": "🏞️",
        "konda": "⛰️",
        "pitta": "🕊️",
        "chilaka": "🦜",
        "nemali": "🦚",
        "simham": "🦁",
        "puli": "🐯",
        "gurram": "🐎",
        "kukka": "🐶",
        "pilli": "🐱",
        "paamu": "🐍",
        "mamidi": "🥭",
        "nimma": "🍋",
        "mirchi": "🌶️",
        "mitai": "🍬",
        "laddu": "🍯",
        "thene": "🍯",
        "bandi": "🚗",
        "railu": "🚂",
        "vimanam": "✈️",
        "padava": "⛵",
        "daari": "🛣️",
        "illu": "🏠",
        "patnam": "🌆",
        "vindu": "🪩",
        "katti": "⚔️",
        "taalam": "🗝️",
        "pustakam": "📖",
        "gelupu": "🏆",
        "pataka": "🎆",
        "parugu": "🏃",
        "nadaka": "🚶",
        "nidra": "😴",
        "melukuva": "🌅",
        "seethakaalam": "❄️",
        "oosupodu": "💭",
        "amma": "🤍",
        "nanna": "🙏",
        "cheli": "💐",
        "priya": "💖",
        "swaram": "🎵",
        "raagham": "🎶",
        "thalam": "🥁",
        "dooram": "🌌",
        "daggara": "🫂",
        "chiru": "🍃",
        "chinni": "💫",
        "kotha": "✨",
        "shanthi": "🕊️",
        "ammayantu": "💃",

        // Hinglish (Romanized Hindi)
        "pyaar": "❤️",
        "pyar": "❤️",
        "ishq": "💖",
        "mohabbat": "❤️‍🔥",
        "dil": "❤️",
        "dhadkan": "💓",
        "jaan": "💖",
        "jaanu": "💕",
        "sanam": "🫶",
        "mehboob": "💘",
        "yaad": "🥺",
        "yaadein": "💭",
        "intezaar": "⏳",
        "khushi": "🥳",
        "gham": "😔",
        "dard": "💔",
        "toota": "💔",
        "aansu": "😢",
        "rona": "😭",
        "muskurahat": "😊",
        "hasi": "😂",
        "chumma": "😘",
        "gussa": "😡",
        "neend": "😴",
        "khwab": "💭",
        "sapna": "✨",
        "sapne": "💭",
        "deewana": "😍",
        "deewani": "😍",
        "pagal": "🤪",
        "dimag": "🧠",
        "saath": "🫂",
        "judai": "🥀",
        "tanha": "🥀",
        "akele": "🥀",
        "dost": "🫂",
        "yaar": "🫂",
        "jodi": "👩‍❤️‍👨",
        "ladka": "👦",
        "ladki": "👧",
        "main": "🙋",
        "tum": "🫵",
        "tu": "🫵",
        "hum": "🫂",
        "chaand": "🌙",
        "chand": "🌙",
        "chandni": "✨",
        "raat": "🌃",
        "andhera": "🌑",
        "subah": "🌅",
        "suraj": "☀️",
        "dhoop": "☀️",
        "roshni": "💡",
        "sitare": "✨",
        "taare": "⭐",
        "aasmaan": "🌌",
        "aasman": "🌌",
        "badal": "☁️",
        "baarish": "🌧️",
        "barish": "🌧️",
        "boond": "💧",
        "paani": "💧",
        "samundar": "🌊",
        "lehrein": "🌊",
        "hawa": "🍃",
        "toofan": "⛈️",
        "bijli": "⚡",
        "aag": "🔥",
        "shola": "🔥",
        "barf": "❄️",
        "phool": "🌸",
        "gulab": "🌹",
        "khushboo": "💐",
        "ped": "🌳",
        "patta": "🍂",
        "titli": "🦋",
        "parinda": "🕊️",
        "mor": "🦚",
        "tota": "🦜",
        "sher": "🦁",
        "baagh": "🐯",
        "ghoda": "🐎",
        "kutta": "🐶",
        "billi": "🐱",
        "saamp": "🐍",
        "duniya": "🌍",
        "zameen": "🌎",
        "jannat": "☁️",
        "khuda": "🙏",
        "dua": "🙏",
        "farishta": "👼",
        "shaitaan": "😈",
        "bhoot": "👻",
        "gaana": "🎶",
        "geet": "🎵",
        "sangeet": "🎶",
        "dhol": "🥁",
        "naach": "💃",
        "jhoom": "🕺",
        "mehfil": "🪩",
        "chai": "🫖",
        "sharab": "🍷",
        "jaam": "🥂",
        "shahad": "🍯",
        "aam": "🥭",
        "nasha": "😵‍💫",
        "aankhein": "👀",
        "naina": "👀",
        "nazar": "👁️",
        "honth": "💋",
        "haath": "🤝",
        "bhaag": "🏃",
        "chal": "🚶",
        "saans": "🌬️",
        "saansein": "😮‍💨",
        "waqt": "⏰",
        "pal": "⏱️",
        "lamha": "🕒",
        "zindagi": "🌟",
        "raja": "👑",
        "sona": "🪙",
        "heera": "💎",
        "angoothi": "💍",
        "tohfa": "🎁",
        "paisa": "💸",
        "gaadi": "🚗",
        "naav": "⛵",
        "raasta": "🛣️",
        "safar": "🚗",
        "ghar": "🏠",
        "shehar": "🌆",
        "khat": "💌",
        "talwar": "⚔️",
        "chaabi": "🗝️",
        "aaina": "🪞",
        "diya": "🪔",
        "kitaab": "📖",
        "jeet": "🏆"
    ]

    static var map: [String: String] {
        curatedMap
    }

    // MARK: - Layer 3: Smart Stemming & Full-Library Helpers

    private static let suffixes: [String] = [
        // Longest multi-char suffixes first
        "iyan", "mein", "wali", "wala", "tho", "ein", "ing", "ful", "pai",
        "es", "ed", "ly", "lo", "la", "ni", "nu", "ki", "ku", "ga", "lu",
        "on", "se", "ko", "ka", "ke", "s"
    ]

    private static func directLookup(_ key: String) -> String? {
        curatedMap[key] ?? unicodeKeywordMap[key]
    }

    static func emoji(for word: String) -> String? {
        let cleaned = word
            .lowercased()
            .trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard !cleaned.isEmpty else { return nil }

        if let direct = directLookup(cleaned) {
            return direct
        }

        for suffix in suffixes where cleaned.hasSuffix(suffix) {
            let stem = String(cleaned.dropLast(suffix.count))
            guard stem.count >= 3 else { continue }
            if let stemmedMatch = directLookup(stem) {
                return stemmedMatch
            }
        }

        return nil
    }

    static func emojis(in text: String) -> [String] {
        var result: [String] = []
        var seen = Set<String>()
        for rawWord in text.split(whereSeparator: { $0.isWhitespace }) {
            if let emoji = emoji(for: String(rawWord)), !seen.contains(emoji) {
                seen.insert(emoji)
                result.append(emoji)
            }
        }
        return result
    }

    static func vibeEmoji(for text: String) -> String? {
        emojis(in: text).first
    }

    static func randomShowcasingEmojis(count: Int, seed: String) -> [String] {
        let pool = allAppleEmojis
        guard count > 0, !pool.isEmpty else { return [] }
        var hash: UInt64 = 14695981039346656037
        for byte in seed.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        var picked: [String] = []
        var used = Set<Int>()
        for i in 0..<count {
            var x = hash &+ UInt64(i &* 2654435761)
            x ^= x >> 33
            x &*= 0xff51afd7ed558ccd
            x ^= x >> 33
            var idx = Int(x % UInt64(pool.count))
            var attempts = 0
            while used.contains(idx) && attempts < 16 {
                idx = (idx + 7) % pool.count
                attempts += 1
            }
            used.insert(idx)
            picked.append(pool[idx])
        }
        return picked
    }
}
