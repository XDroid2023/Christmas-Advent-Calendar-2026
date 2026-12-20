import SwiftUI
import AppKit
import AVFoundation

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct AdventCalendarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            CalendarView()
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 840, height: 800)
    }
}

// MARK: - Sound effects

enum SoundFX {
    private static let ripWav = buildRipWav()
    private static var player: NSSound?

    /// Tearing-paper sound for opening a door.
    static func rip() {
        guard let s = NSSound(data: ripWav) else { return }
        player = s
        s.volume = 0.7
        s.play()
    }

    /// A ~0.3s WAV: three quick noise "tears" with a decaying envelope,
    /// lightly smoothed so it sounds like ripping paper, not static.
    private static func buildRipWav() -> Data {
        let rate: UInt32 = 44100
        let n = Int(Double(rate) * 0.30)
        var samples = [Int16](repeating: 0, count: n)
        var rng = SeededRNG(seed: 7)
        var prev = 0.0
        for i in 0..<n {
            let t = Double(i) / Double(n)
            let seg = (t * 3.0).truncatingRemainder(dividingBy: 1.0)
            let env = pow(1.0 - t, 0.7) * pow(1.0 - seg, 1.2)
            let noise = rng.next() * 2 - 1
            let shaped = 0.65 * noise + 0.35 * prev
            prev = shaped
            samples[i] = Int16(max(-1, min(1, shaped * env)) * 24000)
        }

        var data = Data()
        func str(_ s: String) { data.append(contentsOf: s.utf8) }
        func u32(_ v: UInt32) { var v = v.littleEndian; data.append(Data(bytes: &v, count: 4)) }
        func u16(_ v: UInt16) { var v = v.littleEndian; data.append(Data(bytes: &v, count: 2)) }
        let dataSize = UInt32(n * 2)
        str("RIFF"); u32(36 + dataSize); str("WAVE")
        str("fmt "); u32(16); u16(1); u16(1); u32(rate); u32(rate * 2); u16(2); u16(16)
        str("data"); u32(dataSize)
        samples.withUnsafeBytes { data.append(contentsOf: $0) }
        return data
    }
}

// MARK: - Door state

final class DoorState: ObservableObject {
    private var openedRaw: String {
        get { UserDefaults.standard.string(forKey: "openedDays") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "openedDays") }
    }
    @Published var opened: Set<Int> = []
    @Published var unlockAll = UserDefaults.standard.bool(forKey: "unlockAll") {
        didSet { UserDefaults.standard.set(unlockAll, forKey: "unlockAll") }
    }

    private let calendar = Calendar.current
    private var now: Date { Date() }

    var isDecember: Bool { calendar.component(.month, from: now) == 12 }
    var today: Int { calendar.component(.day, from: now) }

    func isUnlocked(_ day: Int) -> Bool {
        unlockAll || !isDecember || day <= today
    }

    func open(_ day: Int) {
        opened.insert(day)
        openedRaw = opened.sorted().map(String.init).joined(separator: ",")
    }

    func reset() {
        opened = []
        openedRaw = ""
    }

    func restore() {
        opened = Set(openedRaw.split(separator: ",").compactMap { Int($0) })
    }
}

// MARK: - Speech

final class SpeechManager: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var isSpeaking = false
    @Published var isPaused = false
    private let synth = AVSpeechSynthesizer()

    override init() {
        super.init()
        synth.delegate = self
    }

    func speak(_ title: String, _ text: String) {
        if synth.isSpeaking { synth.stopSpeaking(at: .immediate) }
        let utterance = AVSpeechUtterance(string: "\(title). \(text)")
        utterance.rate = 0.48
        utterance.pitchMultiplier = 1.0
        utterance.voice = Self.bestVoice()
        synth.speak(utterance)
    }

    func togglePause() {
        if isPaused {
            synth.continueSpeaking()
        } else if synth.isSpeaking {
            synth.pauseSpeaking(at: .word)
        }
    }

    func stop() {
        if synth.isSpeaking || synth.isPaused {
            synth.stopSpeaking(at: .immediate)
        }
    }

    private static func bestVoice() -> AVSpeechSynthesisVoice? {
        let english = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language.hasPrefix("en")
        }
        // Prefer premium/enhanced voices, fall back to any English voice.
        return english.first(where: { $0.quality == .premium })
            ?? english.first(where: { $0.quality == .enhanced })
            ?? english.first
            ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    func speechSynthesizer(_ s: AVSpeechSynthesizer, didStart _: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = true; self.isPaused = false }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish _: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false; self.isPaused = false }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didCancel _: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false; self.isPaused = false }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didPause _: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isPaused = true }
    }
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didContinue _: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isPaused = false }
    }
}

// MARK: - Calendar view

struct CalendarView: View {
    @StateObject private var doors = DoorState()
    @StateObject private var speech = SpeechManager()
    @State private var selected: AdventStory?
    @State private var rippingDay: Int?
    @State private var showGame = false
    @State private var showPresentGame = false
    @State private var joke: String?
    @State private var showJoke = false
    @State private var jokeDeck: [Int] = []

    private func nextJoke() -> String {
        if jokeDeck.isEmpty {
            jokeDeck = christmasJokes.indices.shuffled()
        }
        return christmasJokes[jokeDeck.removeLast()]
    }

    private let christmasJokes = [
        "Why does Santa go down the chimney? Because it soots him.",
        "What do you call an elf who sings? A wrapper.",
        "Why did the Christmas tree go to the barber? It needed a trim.",
        "What do snowmen eat for breakfast? Frosted flakes.",
        "What does Santa use to clean his sleigh? Comet.",
        "Why are elves such good listeners? They're all ears.",
        "What do you call a broke Santa? Saint Nickel-less.",
        "Why did Rudolph get a bad report card? He went down in history.",
        "What's a snowman's favorite toothpaste? Icicle.",
        "How do the elves clean Santa's sleigh? They use Santa-tizer.",
        "What do you get when you cross a snowman and a vampire? Frostbite.",
        "Why did the Christmas cookie see the doctor? It felt crumbly.",
        "What do you call Santa when he stops moving? Santa Pause.",
        "What falls in December but never gets hurt? Snow.",
        "Why was the snowman looking through the carrots? He was picking his nose.",
    ]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 5)

    /// Sheets cover the window — pause the animated background while they're up.
    private var busy: Bool { selected != nil || showGame || showPresentGame }

    private let palette: [Color] = [
        Color(red: 0.62, green: 0.14, blue: 0.18), // crimson
        Color(red: 0.14, green: 0.40, blue: 0.25), // evergreen
        Color(red: 0.80, green: 0.56, blue: 0.20), // gold
        Color(red: 0.18, green: 0.27, blue: 0.52), // midnight blue
        Color(red: 0.48, green: 0.16, blue: 0.38), // wine
    ]

    var body: some View {
        ZStack {
            // Night sky
            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.05, blue: 0.15),
                    Color(red: 0.08, green: 0.10, blue: 0.28),
                    Color(red: 0.14, green: 0.12, blue: 0.32),
                ],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            // Moon
            VStack {
                HStack {
                    Spacer()
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.95, green: 0.92, blue: 0.80).opacity(0.12))
                            .frame(width: 140, height: 140)
                            .blur(radius: 30)
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(red: 0.98, green: 0.96, blue: 0.88),
                                        Color(red: 0.85, green: 0.82, blue: 0.70),
                                    ],
                                    center: .center,
                                    startRadius: 5, endRadius: 40
                                )
                            )
                            .frame(width: 64, height: 64)
                            .shadow(color: .white.opacity(0.6), radius: 24)
                    }
                    .padding(.top, 24)
                    .padding(.trailing, 48)
                }
                Spacer()
            }
            .allowsHitTesting(false)

            // Snow — far layer (dim, soft) and near layer (bright, crisp)
            // Larger, fainter dots fake the blur without a per-frame GPU pass.
            SnowfallView(count: 110, sizeRange: 2.4...4.6, speedRange: 10...26,
                         opacityRange: 0.08...0.22, paused: busy)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                header
                    .padding(.top, 20)
                    .padding(.bottom, 16)

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(adventStories) { story in
                        DoorView(
                            day: story.day,
                            color: palette[(story.day - 1) % palette.count],
                            opened: doors.opened.contains(story.day),
                            unlocked: doors.isUnlocked(story.day),
                            ripping: rippingDay == story.day
                        ) {
                            if !doors.isUnlocked(story.day) { return }
                            showJoke = false
                            if doors.opened.contains(story.day) {
                                selected = story
                            } else {
                                // Rip the door open, then reveal the story
                                SoundFX.rip()
                                withAnimation { rippingDay = story.day }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                                    guard rippingDay == story.day else { return }
                                    doors.open(story.day)
                                    rippingDay = nil
                                    selected = story
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 30)

                Spacer(minLength: 10)

                footer
                    .padding(.bottom, 16)
            }

            // Foreground snow on top of everything for depth
            SnowfallView(count: 60, sizeRange: 2.0...3.6, speedRange: 22...42,
                         opacityRange: 0.4...0.9, paused: busy)
                .ignoresSafeArea()
                .allowsHitTesting(false)

            // Snow bank along the bottom edge
            VStack {
                Spacer()
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.16), .white.opacity(0.03)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )
                    .frame(height: 46)
                    .scaleEffect(x: 1.6)
                    .offset(y: 22)
            }
            .allowsHitTesting(false)

            // Tinsel garland framing the window
            TinselBorderView(paused: busy)
                .ignoresSafeArea()

            // Santa's joke card
            if showJoke, let joke {
                VStack {
                    jokeCard(joke)
                        .padding(.top, 84)
                        .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.9)))
                    Spacer()
                }
                .animation(.spring(response: 0.35, dampingFraction: 0.75), value: showJoke)
            }
        }
        .sheet(item: $selected) { story in
            StoryView(story: story, speech: speech,
                      narrate: !CommandLine.arguments.contains("--no-narrate"))
        }
        .onAppear {
            doors.restore()
            if CommandLine.arguments.contains("--preview25") {
                selected = adventStories.last
            }
            if CommandLine.arguments.contains("--preview-game") {
                showGame = true
            }
            if CommandLine.arguments.contains("--preview-presents") {
                showPresentGame = true
            }
            if CommandLine.arguments.contains("--joke") {
                joke = christmasJokes[0]
                showJoke = true
            }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            HStack(spacing: 14) {
                Button {
                    joke = nextJoke()
                    showJoke = true
                    if let joke { speech.speak(joke, "") }
                } label: {
                    Text("🎅")
                        .font(.system(size: 26))
                        .frame(width: 40, height: 40)
                        .background(
                            Circle()
                                .fill(.white.opacity(0.08))
                                .overlay(
                                    Circle().stroke(
                                        Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.35),
                                        lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)
                .help("Tell me a Christmas joke!")

                Image(systemName: "snowflake")
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.6))
                Text("Christmas Advent Calendar 2026")
                    .font(.system(size: 36, weight: .bold, design: .serif))
                    .foregroundStyle(
                        LinearGradient(colors: [
                            Color(red: 0.98, green: 0.85, blue: 0.52),
                            Color(red: 0.82, green: 0.56, blue: 0.22),
                        ], startPoint: .top, endPoint: .bottom)
                    )
                    .shadow(color: .black.opacity(0.5), radius: 8, y: 2)
                Image(systemName: "snowflake")
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.6))
            }
            Text("Twenty-five little stories for December")
                .font(.system(size: 14, design: .serif))
                .italic()
                .foregroundStyle(.white.opacity(0.65))

            CountdownView()
                .padding(.top, 8)
        }
    }

    private func jokeCard(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text("🎅")
                .font(.system(size: 34))
            VStack(alignment: .leading, spacing: 8) {
                Text("Santa says…")
                    .font(.system(size: 11, weight: .semibold, design: .serif))
                    .foregroundStyle(Color(red: 0.95, green: 0.80, blue: 0.50))
                    .tracking(1.5)
                    .textCase(.uppercase)
                Text(text)
                    .font(.system(size: 15, design: .serif))
                    .foregroundStyle(.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 14) {
                    Button {
                        joke = nextJoke()
                        if let joke { speech.speak(joke, "") }
                    } label: {
                        Label("Another!", systemImage: "arrow.clockwise")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color(red: 0.95, green: 0.80, blue: 0.50))
                    }
                    .buttonStyle(.plain)
                }
            }
            Button {
                showJoke = false
                speech.stop()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .frame(maxWidth: 420)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color(red: 0.09, green: 0.11, blue: 0.26).opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.45), lineWidth: 1.5)
                )
                .shadow(color: .black.opacity(0.5), radius: 20, y: 6)
        )
    }

    private var footer: some View {
        HStack {
            if doors.isDecember {
                Label("December \(doors.today) — day \(doors.today)'s door is ready",
                      systemImage: "sparkles")
                    .foregroundStyle(.white.opacity(0.65))
            } else {
                Label("All doors open — it isn't December", systemImage: "sparkles")
                    .foregroundStyle(.white.opacity(0.65))
            }
            Spacer()
            Text("© Created by XDroid2026")
                .italic()
                .foregroundStyle(.white.opacity(0.35))
            Spacer()
            Button {
                showGame = true
            } label: {
                Label("Snowball Fight", systemImage: "target")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(red: 0.95, green: 0.80, blue: 0.50))
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $showGame) {
                SnowballGameView()
            }
            Button {
                showPresentGame = true
            } label: {
                Label("Find the Sleigh", systemImage: "gift")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(red: 0.95, green: 0.80, blue: 0.50))
            }
            .buttonStyle(.plain)
            .sheet(isPresented: $showPresentGame) {
                PresentGameView()
            }
            Button {
                withAnimation { doors.reset(); rippingDay = nil }
            } label: {
                Label("Reset", systemImage: "arrow.uturn.backward")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
            .disabled(doors.opened.isEmpty)
            .opacity(doors.opened.isEmpty ? 0.5 : 1)
            .help("Close all the doors again")

            Toggle("Unlock all", isOn: $doors.unlockAll)
                .toggleStyle(.checkbox)
                .foregroundStyle(.white.opacity(0.75))
        }
        .font(.system(size: 12))
        .padding(.horizontal, 32)
    }
}

// MARK: - Door

struct DoorView: View {
    let day: Int
    let color: Color
    let opened: Bool
    let unlocked: Bool
    let ripping: Bool
    let action: () -> Void

    @State private var hovered = false

    private var symbolName: String {
        ["star.fill", "snowflake", "staroflife.fill", "bell.fill", "gift.fill"][(day - 1) % 5]
    }

    var body: some View {
        Button(action: action) {
            ZStack {
                interior
                if !opened {
                    // Two torn halves of the door face, swinging open on a rip
                    doorFace
                        .clipShape(RipHalf(left: true))
                        .opacity(ripping ? 0 : 1)
                        .rotation3DEffect(.degrees(ripping ? -95 : 0),
                                        axis: (x: 0, y: 1, z: 0),
                                        anchor: .leading, perspective: 0.5)
                    doorFace
                        .clipShape(RipHalf(left: false))
                        .opacity(ripping ? 0 : 1)
                        .rotation3DEffect(.degrees(ripping ? 95 : 0),
                                        axis: (x: 0, y: 1, z: 0),
                                        anchor: .trailing, perspective: 0.5)
                }
            }
            .frame(height: 100)
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .scaleEffect(hovered && unlocked ? 1.06 : 1.0)
            .shadow(
                color: hovered && unlocked
                    ? Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.45)
                    : .black.opacity(0.35),
                radius: hovered && unlocked ? 14 : 6, y: 3
            )
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: hovered)
            .animation(.easeIn(duration: 0.5), value: ripping)
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .opacity(unlocked ? 1 : 0.85)
        .onHover { hovered = $0 }
    }

    /// The lit interior behind the open door
    private var interior: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 1.0, green: 0.85, blue: 0.55),
                            Color(red: 0.55, green: 0.35, blue: 0.15),
                        ],
                        center: .center, startRadius: 4, endRadius: 70
                    )
                )
            if opened {
                Image(systemName: symbolName)
                    .font(.system(size: 26))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 4)
            }
        }
        .shadow(color: opened ? Color.orange.opacity(0.5) : .clear, radius: 12)
    }

    /// The full closed-door face — rendered twice, clipped into torn halves
    private var doorFace: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(
                    LinearGradient(
                        colors: [
                            color.opacity(unlocked ? 1.0 : 0.30),
                            color.opacity(unlocked ? 0.72 : 0.16),
                        ],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.95, green: 0.80, blue: 0.50).opacity(unlocked ? 0.8 : 0.15),
                                    Color(red: 0.95, green: 0.80, blue: 0.50).opacity(unlocked ? 0.25 : 0.06),
                                ],
                                startPoint: .topLeading, endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
            // Panel inset line for a carved look
            RoundedRectangle(cornerRadius: 9)
                .stroke(.white.opacity(unlocked ? 0.12 : 0.05), lineWidth: 1)
                .padding(5)
            // Snow cap
            VStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(.white.opacity(unlocked ? 0.22 : 0.08))
                    .frame(height: 7)
                    .padding(.horizontal, 6)
                    .padding(.top, 4)
                Spacer()
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(spacing: 4) {
                Text("\(day)")
                    .font(.system(size: 30, weight: .bold, design: .serif))
                    .foregroundStyle(
                        unlocked
                            ? Color.white
                            : Color.white.opacity(0.4)
                    )
                    .shadow(color: .black.opacity(unlocked ? 0.5 : 0), radius: 3, y: 1)
                if !unlocked {
                    Image(systemName: "snowflake")
                        .font(.system(size: 9))
                        .foregroundStyle(.white.opacity(0.35))
                }
            }
        }
    }
}

/// Jagged clip path for one torn half of a door
struct RipHalf: Shape {
    let left: Bool
    func path(in r: CGRect) -> Path {
        // Zigzag tear line down the middle
        let jagX: [CGFloat] = [0.05, -0.04, 0.06, -0.05, 0.04, -0.06, 0.05]
        var center: [CGPoint] = [CGPoint(x: r.midX, y: r.minY - 2)]
        for i in 0..<7 {
            center.append(CGPoint(
                x: r.midX + jagX[i] * r.width * 1.6,
                y: r.minY + r.height * CGFloat(i + 1) / 8))
        }
        center.append(CGPoint(x: r.midX, y: r.maxY + 2))

        var p = Path()
        p.move(to: CGPoint(x: left ? r.minX - 2 : r.maxX + 2, y: r.minY - 2))
        p.addLine(to: center[0])
        for pt in center.dropFirst() { p.addLine(to: pt) }
        p.addLine(to: CGPoint(x: left ? r.minX - 2 : r.maxX + 2, y: r.maxY + 2))
        p.closeSubpath()
        return p
    }
}

// MARK: - Story view

struct StoryView: View {
    let story: AdventStory
    @ObservedObject var speech: SpeechManager
    var narrate: Bool = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.09, blue: 0.20),
                    Color(red: 0.04, green: 0.05, blue: 0.14),
                ],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                if story.day == 25 {
                    SleighFlyoverView()
                        .padding(.top, 10)
                }

                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("December \(story.day)")
                            .font(.system(size: 13, weight: .semibold, design: .serif))
                            .foregroundStyle(Color(red: 0.85, green: 0.65, blue: 0.35))
                            .tracking(2)
                            .textCase(.uppercase)
                        Text(story.title)
                            .font(.system(size: 30, weight: .bold, design: .serif))
                            .foregroundStyle(.white)
                    }
                    Spacer()

                    // Narration controls
                    HStack(spacing: 14) {
                        Button {
                            speech.togglePause()
                        } label: {
                            Image(systemName: speech.isPaused ? "play.circle.fill" : "pause.circle.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(speech.isSpeaking
                                    ? Color(red: 0.95, green: 0.80, blue: 0.50)
                                    : .white.opacity(0.35))
                        }
                        .buttonStyle(.plain)
                        .help(speech.isPaused ? "Resume reading" : "Pause reading")
                        .disabled(!speech.isSpeaking)

                        Button {
                            speech.stop()
                            speech.speak(story.title, story.text)
                        } label: {
                            Image(systemName: "arrow.counterclockwise.circle.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                        .buttonStyle(.plain)
                        .help("Read from the beginning")

                        Button { dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.top, 28)
                .padding(.bottom, 14)

                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.clear, Color(red: 0.85, green: 0.65, blue: 0.35).opacity(0.6), .clear],
                            startPoint: .leading, endPoint: .trailing
                        )
                    )
                    .frame(height: 1)
                    .padding(.horizontal, 32)

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if speech.isSpeaking {
                            HStack(spacing: 6) {
                                Image(systemName: "speaker.wave.2.fill")
                                    .font(.system(size: 11))
                                Text(speech.isPaused ? "Paused" : "Reading aloud…")
                                    .font(.system(size: 12, design: .serif))
                                    .italic()
                            }
                            .foregroundStyle(Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.8))
                        }
                        Text(story.text)
                            .font(.system(size: 16, design: .serif))
                            .lineSpacing(7)
                            .foregroundStyle(.white.opacity(0.92))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 32)
                    .padding(.vertical, 20)
                }
            }
        }
        .frame(minWidth: 560, minHeight: 520)
        .onAppear { if narrate { speech.speak(story.title, story.text) } }
        .onDisappear { speech.stop() }
    }
}

// MARK: - Snowfall

struct SnowfallView: View {
    let count: Int
    let sizeRange: ClosedRange<Double>
    let speedRange: ClosedRange<Double>
    let opacityRange: ClosedRange<Double>

    struct Flake {
        let xBase, yBase, size, speed, opacity, driftAmp, driftFreq, phase: Double
    }

    private let flakes: [Flake]

    init(count: Int, sizeRange: ClosedRange<Double>, speedRange: ClosedRange<Double>,
         opacityRange: ClosedRange<Double>, paused: Bool = false) {
        self.count = count
        self.sizeRange = sizeRange
        self.speedRange = speedRange
        self.opacityRange = opacityRange
        self.paused = paused
        flakes = (0..<count).map { i in
            var rng = SeededRNG(seed: UInt64(i &+ 1) &* 2654435761 &+ 1013904223)
            return Flake(
                xBase: rng.next(),
                yBase: rng.next(),
                size: sizeRange.lowerBound + rng.next() * (sizeRange.upperBound - sizeRange.lowerBound),
                speed: speedRange.lowerBound + rng.next() * (speedRange.upperBound - speedRange.lowerBound),
                opacity: opacityRange.lowerBound + rng.next() * (opacityRange.upperBound - opacityRange.lowerBound),
                driftAmp: 8 + rng.next() * 26,
                driftFreq: 0.15 + rng.next() * 0.5,
                phase: rng.next() * .pi * 2
            )
        }
    }

    var paused = false

    var body: some View {
        if paused {
            Canvas { context, size in draw(context, size, t: 0) }
        } else {
            // 30fps is plenty for falling snow — halves the per-frame cost.
            TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                Canvas { context, size in
                    draw(context, size, t: timeline.date.timeIntervalSinceReferenceDate)
                }
            }
        }
    }

    private func draw(_ context: GraphicsContext, _ size: CGSize, t: TimeInterval) {
        for f in flakes {
            let drift = sin(t * f.driftFreq + f.phase) * f.driftAmp
            let w = size.width + 40
            let xRaw = f.xBase * w + drift
            let x = (xRaw - floor(xRaw / w) * w) - 20
            let y = (f.yBase * size.height + t * f.speed)
                .truncatingRemainder(dividingBy: size.height + 30) - 15
            let rect = CGRect(x: x, y: y, width: f.size * 2, height: f.size * 2)
            context.fill(
                Ellipse().path(in: rect),
                with: .color(.white.opacity(f.opacity))
            )
        }
    }
}

// MARK: - Santa's sleigh flyover (Christmas Day)

struct SleighFlyoverView: View {
    private let period: Double = 9.0

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let progress = t.truncatingRemainder(dividingBy: period) / period
                let flight: (Double) -> CGPoint = { p in
                    CGPoint(
                        x: -90 + p * (size.width + 180),
                        y: 40 + sin(p * .pi * 4) * 9
                    )
                }
                // Sparkle trail fading behind the sleigh
                for i in 0..<10 {
                    let tp = progress - Double(i + 1) * 0.012
                    guard tp > 0 else { continue }
                    let pos = flight(tp)
                    let r = 2.5 - Double(i) * 0.15
                    context.fill(
                        Ellipse().path(in: CGRect(x: pos.x - r, y: pos.y + 8 + Double(i % 3) * 3 - r,
                                                  width: r * 2, height: r * 2)),
                        with: .color(Color(red: 0.98, green: 0.85, blue: 0.52)
                            .opacity((1 - Double(i) / 10) * 0.55))
                    )
                }
                // Sleigh, bobbing with a gentle tilt — drawn relative to its position
                var ctx = context
                let pos = flight(progress)
                ctx.translateBy(x: pos.x, y: pos.y)
                ctx.rotate(by: .degrees(cos(progress * .pi * 4) * -7))
                for (emoji, size, x, y) in Self.parts {
                    let glyph = ctx.resolve(Text(emoji).font(.system(size: size)))
                    ctx.draw(glyph, at: CGPoint(x: x, y: y))
                }
            }
        }
        .frame(height: 86)
        .allowsHitTesting(false)
    }

    // (emoji, font size, x offset, y offset) relative to the sleigh's center
    private static let parts: [(String, Double, Double, Double)] = [
        ("🦌", 18, 62, -12),
        ("🦌", 24, 40, -4),
        ("🦌", 18, 20, 2),
        ("🛷", 36, -14, 8),
        ("🎅", 22, -20, -8),
    ]
}

// MARK: - Tinsel border

struct TinselBorderView: View {
    private let colors: [Color] = [
        Color(red: 0.95, green: 0.78, blue: 0.35), // gold
        Color(red: 0.85, green: 0.22, blue: 0.26), // red
        Color(red: 0.32, green: 0.66, blue: 0.42), // green
        Color(red: 0.72, green: 0.80, blue: 0.95), // silver
    ]

    var paused = false

    var body: some View {
        Group {
            if paused {
                Canvas { context, size in draw(context, size, t: 0) }
            } else {
                TimelineView(.animation(minimumInterval: 0.1)) { timeline in
                    Canvas { context, size in
                        draw(context, size, t: timeline.date.timeIntervalSinceReferenceDate)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func draw(_ context: GraphicsContext, _ size: CGSize, t: TimeInterval) {
        // Slow chase: the whole colour pattern creeps around the border,
        // one step every ~1.4 seconds, wrapping back to the start.
        let chase = Int(t * 0.7)
        var i = 0
        func dot(_ x: Double, _ y: Double, _ r: Double) {
            let idx = ((i + chase) % colors.count + colors.count) % colors.count
            let glint = 0.5 + 0.5 * sin(t * 1.6 + Double(i % 41) * 0.63)
            let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
            context.fill(
                Ellipse().path(in: rect),
                with: .color(colors[idx].opacity(0.75 + 0.25 * glint))
            )
            let hr = r * 0.35
            context.fill(
                Ellipse().path(in: CGRect(x: x - r * 0.4 - hr, y: y - r * 0.4 - hr,
                                          width: hr * 2, height: hr * 2)),
                with: .color(.white.opacity(0.5 + 0.3 * glint))
            )
            i += 1
        }

        // Top edge: draped garland between pin points
        let pinStep: Double = 110
        var pinX: Double = -14
        while pinX < size.width + pinStep {
            let next = pinX + pinStep
            // Short dangling drop at each pin
            for k in 1...3 {
                dot(pinX + 8, 6 + Double(k) * 7, 3.4 - Double(k) * 0.6)
            }
            // Sagging strand of dots along a quadratic curve
            let n = 11
            for d in 0..<n {
                let u = Double(d) / Double(n - 1)
                let x = (1 - u) * (1 - u) * (pinX + 6) + 2 * (1 - u) * u * (pinX + 6 + pinStep / 2) + u * u * (next + 6)
                let y = (1 - u) * (1 - u) * 8 + 2 * (1 - u) * u * 30 + u * u * 8
                dot(x, y, 3.4)
            }
            pinX = next
        }

        // Side strands, gently swaying inward
        var sideY: Double = 40
        while sideY < size.height - 30 {
            let wobble = sin(sideY * 0.045 + 1.2) * 3
            dot(8 + wobble, sideY, 3.2)
            dot(size.width - 8 - wobble, sideY, 3.2)
            sideY += 17
        }

        // Bottom strand, slight drape wobble
        var botX: Double = 10
        while botX < size.width - 10 {
            dot(botX, size.height - 8 + sin(botX * 0.05) * 2.5, 3.2)
            botX += 17
        }
    }
}

// MARK: - Countdown to Christmas

struct CountdownView: View {
    private static func christmas(from now: Date = Date()) -> Date {
        let cal = Calendar.current
        var year = cal.component(.year, from: now)
        var target = cal.date(from: DateComponents(year: year, month: 12, day: 25))!
        if now >= cal.date(byAdding: .day, value: 1, to: target)! {
            // Past Christmas Day — count down to next year's.
            year += 1
            target = cal.date(from: DateComponents(year: year, month: 12, day: 25))!
        }
        return target
    }

    private var target: Date { Self.christmas() }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            let remaining = target.timeIntervalSince(timeline.date)
            if remaining <= 0 && Calendar.current.component(.day, from: timeline.date) == 25
                && Calendar.current.component(.month, from: timeline.date) == 12 {
                Text("It's Christmas!")
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(Color(red: 0.98, green: 0.85, blue: 0.52))
            } else {
                HStack(spacing: 14) {
                    Text("Until Christmas")
                        .font(.system(size: 12, weight: .semibold, design: .serif))
                        .foregroundStyle(.white.opacity(0.55))
                        .tracking(2)
                        .textCase(.uppercase)
                    segment(value: days(remaining), label: "days")
                    colon
                    segment(value: hours(remaining), label: "hrs")
                    colon
                    segment(value: minutes(remaining), label: "min")
                    colon
                    segment(value: seconds(remaining), label: "sec")
                    Text(".")
                        .font(.system(size: 18, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.4))
                    segment(value: milliseconds(remaining), label: "ms", mono: true)
                }
                .padding(.horizontal, 22)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(.white.opacity(0.07))
                        .overlay(
                            Capsule()
                                .stroke(Color(red: 0.95, green: 0.80, blue: 0.50).opacity(0.25), lineWidth: 1)
                        )
                )
            }
        }
    }

    private var colon: some View {
        Text(":")
            .font(.system(size: 18, weight: .bold, design: .monospaced))
            .foregroundStyle(.white.opacity(0.4))
    }

    private func segment(value: Int, label: String, mono: Bool = false) -> some View {
        VStack(spacing: 0) {
            Text(mono ? String(format: "%03d", value) : String(format: "%02d", value))
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundStyle(Color(red: 0.98, green: 0.87, blue: 0.60))
            Text(label)
                .font(.system(size: 8, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
                .tracking(1)
                .textCase(.uppercase)
        }
        .frame(minWidth: 30)
    }

    private func days(_ t: TimeInterval) -> Int { Int(max(t, 0)) / 86400 }
    private func hours(_ t: TimeInterval) -> Int { Int(max(t, 0)) / 3600 % 24 }
    private func minutes(_ t: TimeInterval) -> Int { Int(max(t, 0)) / 60 % 60 }
    private func seconds(_ t: TimeInterval) -> Int { Int(max(t, 0)) % 60 }
    private func milliseconds(_ t: TimeInterval) -> Int { Int(max(t, 0) * 1000) % 1000 }
}

// Deterministic RNG so flakes don't reshuffle every frame.
struct SeededRNG {
    var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 0x9E3779B97F4A7C15 : seed }
    mutating func next() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state % 100000) / 100000.0
    }
}
