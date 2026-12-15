import AVFoundation
import AppKit
import CrochetRayCore
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Design System Mate Mineral Neutro (DIN A6 · 340×480 · C1–C4)

enum CRTheme {
    private static func adaptive(
        light: (CGFloat, CGFloat, CGFloat, CGFloat),
        dark: (CGFloat, CGFloat, CGFloat, CGFloat)
    ) -> Color { Color(nsColor: adaptiveNS(light: light, dark: dark)) }

    private static func adaptiveNS(
        light: (CGFloat, CGFloat, CGFloat, CGFloat),
        dark: (CGFloat, CGFloat, CGFloat, CGFloat)
    ) -> NSColor {
        NSColor(name: nil) { appearance in
            let c = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: c.3)
        }
    }

    static var chassis: Color { adaptive(light: (0.910, 0.910, 0.898, 1), dark: (0.133, 0.133, 0.129, 1)) }
    static var chassisTop: Color { adaptive(light: (0.925, 0.925, 0.914, 1), dark: (0.149, 0.149, 0.145, 1)) }
    static var nsChassis: NSColor { adaptiveNS(light: (0.910, 0.910, 0.898, 1), dark: (0.133, 0.133, 0.129, 1)) }

    static var chamber: Color { adaptive(light: (0.937, 0.937, 0.929, 1), dark: (0.153, 0.153, 0.149, 1)) }
    static var chamberBottom: Color { adaptive(light: (0.922, 0.922, 0.910, 1), dark: (0.137, 0.137, 0.133, 1)) }
    static var card: Color { adaptive(light: (0.965, 0.965, 0.957, 1), dark: (0.184, 0.184, 0.176, 1)) }
    static var recess: Color { adaptive(light: (0.878, 0.878, 0.867, 1), dark: (0.114, 0.114, 0.110, 1)) }
    static var keycap: Color { adaptive(light: (0.925, 0.925, 0.914, 1), dark: (0.200, 0.200, 0.192, 1)) }
    static var keycapHover: Color { adaptive(light: (0.890, 0.890, 0.875, 1), dark: (0.235, 0.235, 0.224, 1)) }

    static var ink: Color { adaptive(light: (0.122, 0.125, 0.118, 1), dark: (0.925, 0.925, 0.910, 1)) }
    static var inkSoft: Color { adaptive(light: (0.282, 0.286, 0.271, 1), dark: (0.792, 0.792, 0.769, 1)) }
    static var inkMuted: Color { adaptive(light: (0.431, 0.435, 0.420, 1), dark: (0.588, 0.588, 0.565, 1)) }
    static var hairline: Color { adaptive(light: (0.122, 0.125, 0.118, 0.10), dark: (0.925, 0.925, 0.910, 0.09)) }
    static var hairlineStrong: Color { adaptive(light: (0.122, 0.125, 0.118, 0.19), dark: (0.925, 0.925, 0.910, 0.17)) }

    static var rayVermilion: Color { adaptive(light: (0.839, 0.267, 0.235, 1), dark: (0.894, 0.345, 0.314, 1)) }
    static var rayVermilionPressed: Color { adaptive(light: (0.720, 0.200, 0.175, 1), dark: (0.765, 0.255, 0.225, 1)) }
    static var rayAmber: Color { adaptive(light: (0.824, 0.620, 0.220, 1), dark: (0.886, 0.690, 0.290, 1)) }
    static var plasmaMint: Color { adaptive(light: (0.310, 0.635, 0.455, 1), dark: (0.447, 0.784, 0.600, 1)) }

    static var chassisGradient: LinearGradient { LinearGradient(colors: [chassisTop, chassis], startPoint: .top, endPoint: .bottom) }
    static var chamberGradient: LinearGradient { LinearGradient(colors: [chamber, chamberBottom], startPoint: .top, endPoint: .bottom) }

    static let gridUnit: CGFloat = 20
    static let colWidth: CGFloat = 60
    static let gutter: CGFloat = 20
    static let margin: CGFloat = 20
    static let columnCount: Int = 4
    static let twoColWidth: CGFloat = 140
    static let windowWidth: CGFloat = 340
    static let windowHeight: CGFloat = 480
}

@Observable
@MainActor
final class CRGridDebug {
    static let shared = CRGridDebug()
    var isVisible: Bool = false
}

struct CRDebugGridOverlay: View {
    private var debug = CRGridDebug.shared
    var body: some View {
        if debug.isVisible {
            GeometryReader { geo in
                let col = CRTheme.colWidth, gap = CRTheme.gutter, step = col + gap, pad = CRTheme.margin
                let rows = Int(geo.size.height / CRTheme.gridUnit)
                ZStack(alignment: .topLeading) {
                    ForEach(1..<rows, id: \.self) { r in
                        Rectangle().fill(Color.red.opacity(r % 2 == 0 ? 0.14 : 0.07))
                            .frame(width: geo.size.width, height: 0.5).offset(y: CGFloat(r) * CRTheme.gridUnit)
                    }
                    ForEach(0..<CRTheme.columnCount, id: \.self) { i in
                        let x = pad + CGFloat(i) * step
                        Rectangle().fill(Color.blue.opacity(0.065)).frame(width: col, height: geo.size.height).offset(x: x)
                        Rectangle().fill(Color.red.opacity(0.28)).frame(width: 0.5, height: geo.size.height).offset(x: x)
                        Rectangle().fill(Color.red.opacity(0.16)).frame(width: 0.5, height: geo.size.height).offset(x: x + col)
                        Text("C\(i + 1)·\(Int(x + col))").font(.system(size: 8, weight: .semibold, design: .monospaced))
                            .foregroundColor(Color.red.opacity(0.65)).offset(x: x + 2, y: 2)
                    }
                    Text("DIN A6 · 340×480 · 4 cols (60/20)")
                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                        .foregroundColor(Color.red.opacity(0.75))
                        .padding(.horizontal, 4).padding(.vertical, 2)
                        .background(Color.white.opacity(0.65))
                        .offset(x: pad, y: geo.size.height - 16)
                }
            }
            .allowsHitTesting(false)
        }
    }
}

enum CRGrainCache {
    static let tile256: NSImage = {
        let size = 256
        var pixels = [UInt8](repeating: 128, count: size * size)
        var seed: UInt32 = 19400909
        @inline(__always) func nextRand() -> UInt32 {
            seed = seed &* 1664525 &+ 1013904223
            return seed >> 16
        }
        for i in 0..<pixels.count {
            let sum = Int(nextRand() & 0xFF) + Int(nextRand() & 0xFF) + Int(nextRand() & 0xFF)
            pixels[i] = UInt8(sum / 3)
        }
        let colorSpace = CGColorSpaceCreateDeviceGray()
        return pixels.withUnsafeMutableBytes { buf -> NSImage in
            guard let base = buf.baseAddress,
                  let ctx = CGContext(data: base, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size, space: colorSpace, bitmapInfo: CGImageAlphaInfo.none.rawValue),
                  let cg = ctx.makeImage() else { return NSImage(size: NSSize(width: size, height: size)) }
            return NSImage(cgImage: cg, size: NSSize(width: size, height: size))
        }
    }()
}

struct CRMatteGrainOverlay: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let opacity: Double = scheme == .dark ? 0.032 : 0.028
        Canvas(opaque: false, rendersAsynchronously: true) { context, size in
            let tile = context.resolve(Image(nsImage: CRGrainCache.tile256))
            let step: CGFloat = 128
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = 0
                while x < size.width {
                    context.draw(tile, in: CGRect(x: x, y: y, width: step, height: step))
                    x += step
                }
                y += step
            }
        }
        .blendMode(.overlay)
        .opacity(opacity)
        .allowsHitTesting(false)
    }
}

struct CRKeycapButtonStyle: ButtonStyle {
    var isActive: Bool = false
    var isCompact: Bool = false
    func makeBody(configuration: Configuration) -> some View { BodyView(configuration: configuration, isActive: isActive, isCompact: isCompact) }
    private struct BodyView: View {
        let configuration: Configuration; let isActive: Bool; let isCompact: Bool
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false
        var body: some View {
            let bg: Color = isActive ? CRTheme.ink : (configuration.isPressed ? CRTheme.recess : (isHovered && isEnabled ? CRTheme.keycapHover : CRTheme.keycap))
            let fg: Color = isActive ? CRTheme.card : (isHovered && isEnabled ? CRTheme.ink : CRTheme.inkSoft)
            configuration.label
                .font(.system(size: isCompact ? 10 : 11, weight: .medium))
                .foregroundColor(fg)
                .padding(.horizontal, isCompact ? 6.5 : 10)
                .frame(height: isCompact ? 24 : 28)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(bg))
                .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(isActive ? CRTheme.ink : CRTheme.hairlineStrong, lineWidth: 1))
                .opacity(isEnabled ? 1.0 : 0.42)
                .offset(y: configuration.isPressed ? 0.5 : 0)
                .onHover { isHovered = $0 }
        }
    }
}

struct CRZapTriggerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { BodyView(configuration: configuration) }
    private struct BodyView: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false
        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(isEnabled ? Color(red: 0.965, green: 0.965, blue: 0.957) : CRTheme.inkMuted)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(!isEnabled ? CRTheme.recess : (configuration.isPressed ? CRTheme.rayVermilionPressed : CRTheme.rayVermilion)))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(isEnabled ? Color.black.opacity(0.24) : CRTheme.hairlineStrong, lineWidth: 1))
                .scaleEffect(configuration.isPressed ? 0.97 : (isHovered && isEnabled ? 1.015 : 1.0))
                .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
                .animation(.easeOut(duration: 0.12), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

@MainActor
enum CRDockIcon {
    private static var appearanceWatch: NSKeyValueObservation?
    static func showOpen() {
        apply()
        appearanceWatch = NSApp.observe(\.effectiveAppearance, options: [.new]) { _, _ in Task { @MainActor in apply() } }
    }
    private static func apply() {
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let name = dark ? "AppIconOpen_Dark" : "AppIconOpen_Light"
        guard let url = Bundle.main.url(forResource: name, withExtension: "png"), let image = NSImage(contentsOf: url) else { return }
        NSApp.applicationIconImage = image
    }
}

// MARK: - Motor Sonoro Unificado (05 Seco — Mola Dispersiva de 40 Estágios)

@MainActor
final class CRSoundEngine {
    static let shared = CRSoundEngine()
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIndex = 0
    private let format: AVAudioFormat
    private var isSetup = false
    private var bufferCache: [String: AVAudioPCMBuffer] = [:]
    var isMuted: Bool = false

    private init() { self.format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)! }

    private func ensureStarted() {
        if !isSetup {
            for _ in 0..<4 {
                let p = AVAudioPlayerNode()
                engine.attach(p); engine.connect(p, to: engine.mainMixerNode, format: format)
                players.append(p)
            }
            engine.mainMixerNode.outputVolume = 0.88
            isSetup = true
        }
        if !engine.isRunning { try? engine.start() }
        for p in players where !p.isPlaying { p.play() }
    }

    private func playCached(_ key: String, build: () -> AVAudioPCMBuffer) {
        guard !isMuted else { return }
        ensureStarted()
        let buffer = bufferCache[key] ?? { let b = build(); bufferCache[key] = b; return b }()
        let player = players[nextPlayerIndex]
        nextPlayerIndex = (nextPlayerIndex + 1) % players.count
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
    }

    func playArm() { playCached("arm") { Self.makeArmBuffer(format: self.format) } }
    func playHolster() { playCached("holster") { Self.makeHolsterBuffer(format: self.format) } }
    func playClick(pitch: Double = 1.0) { playCached(String(format: "click-%.2f", pitch)) { Self.makeClickBuffer(pitch: pitch, format: self.format) } }
    func playZap(pitch: Double = 1.0) { playCached(String(format: "zap-%.2f", pitch)) { Self.makeZapBuffer(pitch: pitch, format: self.format) } }
    func playMiss() { playCached("miss") { Self.makeMissBuffer(format: self.format) } }

    nonisolated static func makeArmBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate, duration = 0.28, count = AVAudioFrameCount(sr * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!; buffer.frameLength = count
        guard let ch = buffer.floatChannelData?[0] else { return buffer }
        var phase = 0.0, seed: UInt32 = 0x1357_9BDF
        for i in 0..<Int(count) {
            let t = Double(i) / sr, p = t / duration
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let click = (Double(seed >> 8) / Double(1 << 23) - 1.0) * exp(-t * 360.0) * 0.45
            let freq = (320.0 + 1_380.0 * pow(p, 1.25)) * (1.0 + 0.07 * sin(2 * .pi * 32.0 * t))
            phase += 2 * .pi * freq / sr
            let tone = tanh(2.2 * sin(phase)) / tanh(2.2)
            let env = min(1.0, t / 0.01) * pow(max(0.0, 1.0 - p), 0.55)
            ch[i] = Float(max(-0.98, min(0.98, tone * env * 0.48 + click)))
        }
        return buffer
    }

    nonisolated static func makeHolsterBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate, duration = 0.20, count = AVAudioFrameCount(sr * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!; buffer.frameLength = count
        guard let ch = buffer.floatChannelData?[0] else { return buffer }
        var phase = 0.0, seed: UInt32 = 0x2468_ACE1
        for i in 0..<Int(count) {
            let t = Double(i) / sr, p = t / duration
            phase += 2 * .pi * (1_240.0 * pow(210.0 / 1_240.0, pow(p, 0.85))) / sr
            let env = min(1.0, t / 0.004) * exp(-t * 15.0)
            let clickT = abs(t - 0.13)
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let latch = clickT < 0.009 ? (Double(seed >> 8) / Double(1 << 23) - 1.0) * exp(-clickT * 340.0) * 0.34 : 0.0
            ch[i] = Float(max(-0.98, min(0.98, sin(phase) * env * 0.40 + latch)))
        }
        return buffer
    }

    nonisolated static func makeClickBuffer(pitch: Double, format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate, duration = 0.06, count = AVAudioFrameCount(sr * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!; buffer.frameLength = count
        guard let ch = buffer.floatChannelData?[0] else { return buffer }
        let freq = 700.0 * pitch
        var seed: UInt32 = 0x9E37_79B9
        for i in 0..<Int(count) {
            let t = Double(i) / sr
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let detent = (Double(seed >> 8) / Double(1 << 23) - 1.0) * exp(-t * 480.0) * 0.42
            let ping = (sin(2 * .pi * freq * t) + 0.35 * sin(2 * .pi * freq * 2.0 * t)) * exp(-t * 78.0) * 0.36
            ch[i] = Float(max(-0.98, min(0.98, detent + ping)))
        }
        return buffer
    }

    nonisolated static func makeZapBuffer(pitch: Double, format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate, duration = 0.44, count = Int(sr * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!; buffer.frameLength = AVAudioFrameCount(count)
        guard let ch = buffer.floatChannelData?[0] else { return buffer }
        var exc = [Double](repeating: 0.0, count: count)
        let excLen = min(count, Int(0.085 * sr))
        var ph = 0.0, seed: UInt32 = 0x51A3_7C11
        for k in 0..<excLen {
            let t = Double(k) / sr
            ph += 2.0 * .pi * (380.0 + 1_950.0 * exp(-t * 48.0)) * pitch / sr
            seed = seed &* 1_664_525 &+ 1_013_904_223
            exc[k] = (Double(seed >> 8) / Double(1 << 23) - 1.0) * exp(-t * 320.0) * 0.90 + sin(ph) * exp(-t * 28.0) * 0.85
        }
        var dispersed = exc
        let coeff = 0.79
        for _ in 0..<40 {
            var x1 = 0.0, y1 = 0.0
            for i in 0..<count {
                let x = dispersed[i]
                let y = coeff * x + x1 - coeff * y1
                x1 = x; y1 = y; dispersed[i] = y
            }
        }
        let d1 = Int(0.112 * sr)
        var out = [Double](repeating: 0.0, count: count)
        var lp = 0.0
        for i in 0..<count {
            let t = Double(i) / sr
            var v = dispersed[i] * 0.94 + exc[i] * 0.24
            if i >= d1 { v += out[i - d1] * 0.18 }
            lp = lp + 0.42 * (v - lp)
            let raw = tanh(lp * 1.38)
            let tailDecay = t > 0.18 ? exp(-(t - 0.18) * 11.5) : 1.0
            let endFade = min(1.0, (duration - t) / 0.045)
            out[i] = raw * tailDecay * endFade
            ch[i] = Float(max(-0.96, min(0.96, out[i] * 0.92)))
        }
        return buffer
    }

    nonisolated static func makeMissBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate, duration = 0.22, count = AVAudioFrameCount(sr * duration)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!; buffer.frameLength = count
        guard let ch = buffer.floatChannelData?[0] else { return buffer }
        var phase = 0.0, seed: UInt32 = 0x51A3_7C11
        for i in 0..<Int(count) {
            let t = Double(i) / sr
            phase += 2 * .pi * (270.0 * exp(-4.8 * t) + 92.0) / sr
            let pulseA = exp(-t * 36.0) * min(1.0, t / 0.003)
            let t2 = max(0.0, t - 0.085)
            let pulseB = t >= 0.085 ? exp(-t2 * 32.0) * min(1.0, t2 / 0.003) * 0.78 : 0.0
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let grit = (Double(seed >> 8) / Double(1 << 23) - 1.0) * 0.24
            let body = tanh(2.8 * sin(phase)) / tanh(2.8)
            ch[i] = Float(max(-0.98, min(0.98, (body * 0.78 + grit) * (pulseA + pulseB) * 0.56)))
        }
        return buffer
    }
}

// MARK: - ViewModel (Crochet · Tear · Bordar + ⌘S 1-Clique Grava Gráfico + Receita)

@Observable
@MainActor
final class CrochetRayViewModel {
    var selectedTechnique: TextileTechnique = .crochet {
        didSet {
            CRSoundEngine.shared.playClick(pitch: selectedTechnique.sonicPitchMultiplier)
            DesktopCrochetGun.shared.refreshHUD()
        }
    }
    var selectedMode: CrochetOutputMode = .chart {
        didSet {
            CRSoundEngine.shared.playClick(pitch: selectedMode == .chart ? 1.08 : 0.94)
            DesktopCrochetGun.shared.refreshHUD()
        }
    }
    var selectedGauge: CrochetGauge = .medium {
        didSet {
            CRSoundEngine.shared.playClick(pitch: selectedGauge == .small ? 1.14 : (selectedGauge == .medium ? 1.0 : 0.88))
            DesktopCrochetGun.shared.refreshHUD()
        }
    }
    var selectedPalette: CrochetPaletteSize = .tapestry5 {
        didSet {
            CRSoundEngine.shared.playClick(pitch: selectedPalette == .filet ? 1.12 : (selectedPalette == .tapestry5 ? 1.0 : 0.90))
            DesktopCrochetGun.shared.refreshHUD()
        }
    }
    var isMuted: Bool = false {
        didSet { CRSoundEngine.shared.isMuted = isMuted }
    }

    var sourceURL: URL?
    var originalPreview: NSImage?
    var outputPreview: NSImage?
    var currentPattern: CrochetPattern?
    var currentOutputURL: URL?
    var currentRecipeURL: URL?
    var savedURLs: [URL] = []

    var isZapping: Bool = false
    var showChamberFlash: Bool = false
    var flashID = UUID()
    var statusBanner: String?
    var lifetimePatterns: Int = UserDefaults.standard.integer(forKey: "crochetray.lifetime")

    private let sessionFolder: URL = {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("CrochetRay-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    var canZap: Bool { sourceURL != nil && !isZapping }
    var isSaved: Bool { !savedURLs.isEmpty }

    func selectTechnique(_ t: TextileTechnique) {
        selectedTechnique = t
        savedURLs = []
        if sourceURL != nil { zapCurrent() }
    }

    func selectMode(_ m: CrochetOutputMode) {
        selectedMode = m
        savedURLs = []
        if sourceURL != nil { zapCurrent() }
    }

    func selectGauge(_ g: CrochetGauge) {
        selectedGauge = g
        savedURLs = []
        if sourceURL != nil { zapCurrent() }
    }

    func cycleGauge() { selectGauge(selectedGauge.next) }

    func selectPalette(_ p: CrochetPaletteSize) {
        selectedPalette = p
        savedURLs = []
        if sourceURL != nil { zapCurrent() }
    }

    func cyclePalette() { selectPalette(selectedPalette.next) }

    func loadSourceURL(_ url: URL, autoFire: Bool = true) {
        guard let ut = UTType(filenameExtension: url.pathExtension), ut.conforms(to: .image) else {
            statusBanner = "Ficheiro não é imagem"
            return
        }
        sourceURL = url
        originalPreview = NSImage(contentsOf: url)
        outputPreview = nil
        currentPattern = nil
        currentOutputURL = nil
        currentRecipeURL = nil
        savedURLs = []
        statusBanner = nil
        if autoFire { zapCurrent() }
    }

    func zapCurrent() {
        guard let url = sourceURL, !isZapping else { return }
        isZapping = true
        let technique = selectedTechnique
        let mode = selectedMode
        let gauge = selectedGauge
        let palette = selectedPalette
        let outDir = sessionFolder

        CRSoundEngine.shared.playZap(pitch: technique.sonicPitchMultiplier)
        flashID = UUID()
        showChamberFlash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in self?.showChamberFlash = false }

        Task.detached(priority: .userInitiated) {
            do {
                let res = try CrochetEngine.zap(
                    url: url, technique: technique, mode: mode,
                    gauge: gauge, paletteSize: palette, outputDirectory: outDir
                )
                let preview = NSImage(contentsOf: res.outputURL)
                await MainActor.run {
                    self.currentOutputURL = res.outputURL
                    self.currentRecipeURL = res.recipeURL
                    self.currentPattern = res.pattern
                    self.outputPreview = preview
                    self.savedURLs = []
                    self.lifetimePatterns += 1
                    UserDefaults.standard.set(self.lifetimePatterns, forKey: "crochetray.lifetime")
                    let p = res.pattern
                    let unit = technique == .embroidery ? "DMC" : "fios"
                    self.statusBanner = "\(p.columns)×\(p.rows) · \(p.yarns.count) \(unit)"
                    self.isZapping = false
                }
            } catch {
                await MainActor.run {
                    self.statusBanner = error.localizedDescription
                    self.isZapping = false
                }
            }
        }
    }

    func zapDesktopURL(_ url: URL, completion: @escaping @MainActor (Result<CrochetResult, Error>) -> Void) {
        let technique = selectedTechnique
        let mode = selectedMode
        let gauge = selectedGauge
        let palette = selectedPalette
        Task.detached(priority: .userInitiated) {
            do {
                let res = try CrochetEngine.zap(
                    url: url, technique: technique, mode: mode,
                    gauge: gauge, paletteSize: palette
                )
                let orig = NSImage(contentsOf: url)
                let preview = NSImage(contentsOf: res.outputURL)
                await MainActor.run {
                    self.sourceURL = url
                    self.originalPreview = orig
                    self.outputPreview = preview
                    self.currentPattern = res.pattern
                    self.currentOutputURL = res.outputURL
                    self.currentRecipeURL = res.recipeURL
                    self.savedURLs = [res.outputURL] + (res.recipeURL.map { [$0] } ?? [])
                    self.lifetimePatterns += 1
                    UserDefaults.standard.set(self.lifetimePatterns, forKey: "crochetray.lifetime")
                    let unit = technique == .embroidery ? "DMC" : "fios"
                    self.statusBanner = "\(res.pattern.columns)×\(res.pattern.rows) · \(res.pattern.yarns.count) \(unit)"
                    completion(.success(res))
                }
            } catch {
                await MainActor.run { completion(.failure(error)) }
            }
        }
    }

    func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.message = "Escolhe uma imagem para transformar em padrão de crochet, tear ou bordado"
        if panel.runModal() == .OK, let url = panel.url {
            loadSourceURL(url, autoFire: true)
        }
    }

    func pasteFromClipboard() {
        let pb = NSPasteboard.general
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL], let first = urls.first {
            loadSourceURL(first, autoFire: true); return
        }
        if let img = NSImage(pasteboard: pb), let tiff = img.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) {
            let tmp = sessionFolder.appendingPathComponent("crochetray-clip-\(Int(Date().timeIntervalSince1970)).png")
            if (try? png.write(to: tmp)) != nil { loadSourceURL(tmp, autoFire: true) }
        }
    }

    func copyCurrentToClipboard() {
        guard let url = currentOutputURL else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        if let img = NSImage(contentsOf: url) {
            pb.writeObjects([img, url as NSURL])
        } else {
            pb.writeObjects([url as NSURL])
        }
        statusBanner = "Copiado para o Clipboard"
    }

    func saveCurrent() {
        if !savedURLs.isEmpty {
            NSWorkspace.shared.activateFileViewerSelecting(savedURLs)
            return
        }
        guard let url = currentOutputURL else { return }
        if NSEvent.modifierFlags.contains(.option) {
            saveCurrentAs()
            return
        }
        let tmpPath = FileManager.default.temporaryDirectory.standardizedFileURL.path
        guard let src = sourceURL, !src.standardizedFileURL.path.hasPrefix(tmpPath) else {
            saveCurrentAs()
            return
        }
        let folder = src.deletingLastPathComponent()
        let destImg = copyUnique(url, into: folder)
        var saved: [URL] = []
        if let destImg { saved.append(destImg) }
        if let recipe = currentRecipeURL, let destTxt = copyUnique(recipe, into: folder) {
            saved.append(destTxt)
        }
        if !saved.isEmpty {
            savedURLs = saved
            CRSoundEngine.shared.playClick(pitch: 1.12)
            statusBanner = saved.count > 1 ? "Guardado (+ receita .txt)" : "Guardado: \(saved[0].lastPathComponent)"
        }
    }

    func saveCurrentAs() {
        guard let url = currentOutputURL else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = selectedMode == .chart ? [.png] : [.jpeg]
        panel.nameFieldStringValue = url.lastPathComponent
        if panel.runModal() == .OK, let dst = panel.url {
            try? FileManager.default.removeItem(at: dst)
            if (try? FileManager.default.copyItem(at: url, to: dst)) != nil {
                var saved = [dst]
                if let recipe = currentRecipeURL {
                    let txtDst = dst.deletingPathExtension().appendingPathExtension("txt")
                    try? FileManager.default.removeItem(at: txtDst)
                    if (try? FileManager.default.copyItem(at: recipe, to: txtDst)) != nil {
                        saved.append(txtDst)
                    }
                }
                savedURLs = saved
                CRSoundEngine.shared.playClick(pitch: 1.12)
                statusBanner = saved.count > 1 ? "Guardado (+ receita .txt)" : "Guardado: \(dst.lastPathComponent)"
            }
        }
    }

    private func copyUnique(_ src: URL, into folder: URL) -> URL? {
        let base = src.deletingPathExtension().lastPathComponent
        let ext = src.pathExtension
        var dest = folder.appendingPathComponent("\(base).\(ext)")
        var n = 2
        while FileManager.default.fileExists(atPath: dest.path) {
            dest = folder.appendingPathComponent("\(base)-\(n).\(ext)")
            n += 1
        }
        return (try? FileManager.default.copyItem(at: src, to: dest)) != nil ? dest : nil
    }

    func clearChamber() {
        sourceURL = nil
        originalPreview = nil
        outputPreview = nil
        currentPattern = nil
        currentOutputURL = nil
        currentRecipeURL = nil
        savedURLs = []
        statusBanner = nil
    }
}

// MARK: - View Principal (DIN A6 · 340×480 · 40+260+120+60)

struct CrochetRayView: View {
    @Bindable var vm: CrochetRayViewModel
    @State private var isDropTargeted = false
    @State private var peekingOriginal = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                topDeck.overlay(alignment: .bottom) { hairline }
                chamberView.overlay(alignment: .bottom) { hairline }
                controlDeck.overlay(alignment: .bottom) { hairline }
                triggerDeck
            }
            .background(CRTheme.chassisGradient)

            CRMatteGrainOverlay()
            CRDebugGridOverlay()
        }
        .frame(width: CRTheme.windowWidth, height: CRTheme.windowHeight)
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in handleDrop(providers) }
    }

    private var hairline: some View { Rectangle().fill(CRTheme.hairline).frame(height: 1) }

    // MARK: - Top Strip (40 pt)

    private var topDeck: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle().fill(CRTheme.recess).frame(width: 10, height: 10)
                    .overlay(Circle().strokeBorder(CRTheme.hairlineStrong, lineWidth: 0.75))
                Circle()
                    .fill(vm.isZapping ? CRTheme.rayVermilion : (vm.currentOutputURL != nil ? CRTheme.plasmaMint : (vm.sourceURL != nil ? CRTheme.rayAmber : CRTheme.inkMuted.opacity(0.45))))
                    .frame(width: 5.5, height: 5.5)
            }

            Text("CROCHET RAY")
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(0.9)
                .foregroundColor(CRTheme.ink)
                .lineLimit(1)

            Spacer(minLength: 4)

            Button { DesktopCrochetGun.shared.toggle() } label: {
                HStack(spacing: 3) {
                    Image(systemName: "scope").font(.system(size: 9.5, weight: .semibold))
                    Text("PISTOLA").font(.system(size: 9, weight: .semibold, design: .monospaced))
                }
                .frame(width: 58)
            }
            .buttonStyle(CRKeycapButtonStyle(isActive: DesktopCrochetGun.shared.aiming, isCompact: true))
            .help("Disparar directamente sobre imagens no Desktop e Finder (⌥⌘R)")

            Button {
                vm.isMuted.toggle()
                if !vm.isMuted { CRSoundEngine.shared.playClick(pitch: 1.0) }
            } label: {
                Image(systemName: vm.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 10))
                    .frame(width: 14)
            }
            .buttonStyle(CRKeycapButtonStyle(isCompact: true))
            .help(vm.isMuted ? "Ligar som do raio" : "Silenciar som do raio")
        }
        .padding(.horizontal, CRTheme.margin)
        .frame(height: 40)
    }

    // MARK: - Chamber (260 pt)

    private var chamberView: some View {
        ZStack {
            CRTheme.chamberGradient

            if vm.sourceURL == nil {
                emptyChamber.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                artworkStage
            }

            if isDropTargeted {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(CRTheme.rayAmber, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    .padding(10)
                    .allowsHitTesting(false)
            }

            if vm.showChamberFlash {
                CRChamberFlash().id(vm.flashID).allowsHitTesting(false)
            }
        }
        .frame(height: 260)
    }

    private var emptyChamber: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isDropTargeted ? CRTheme.rayAmber : CRTheme.hairlineStrong, lineWidth: 1)
                    .frame(width: 78, height: 78)

                techniqueEmblem
            }
            .frame(width: 84, height: 84)
            .scaleEffect(isDropTargeted ? 1.06 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: isDropTargeted)

            Text(vm.selectedMode.shortSpec(for: vm.selectedTechnique))
                .font(.system(size: 9.8, design: .monospaced))
                .foregroundColor(CRTheme.inkMuted)
                .lineLimit(1)
                .frame(height: 14)

            HStack(spacing: 8) {
                Button { DesktopCrochetGun.shared.toggle() } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "scope").font(.system(size: 9.5, weight: .semibold))
                        Text("Pistola (⌥⌘R)")
                    }
                }
                .buttonStyle(CRKeycapButtonStyle(isActive: DesktopCrochetGun.shared.aiming, isCompact: true))

                Button("Escolher…") { vm.openFilePicker() }
                    .buttonStyle(CRKeycapButtonStyle(isCompact: true))

                Button("Colar (⌘V)") { vm.pasteFromClipboard() }
                    .buttonStyle(CRKeycapButtonStyle(isCompact: true))
            }
        }
        .padding(.horizontal, CRTheme.margin)
    }

    @ViewBuilder
    private var techniqueEmblem: some View {
        let activeColor = isDropTargeted ? CRTheme.rayVermilion : CRTheme.inkSoft.opacity(0.66)
        let strokeColor = isDropTargeted ? CRTheme.rayAmber : CRTheme.hairlineStrong
        switch vm.selectedTechnique {
        case .crochet:
            VStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { col in
                            let filled = (row + col) % 2 == 0
                            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                .fill(filled ? activeColor : Color.clear)
                                .overlay(RoundedRectangle(cornerRadius: 2.5, style: .continuous).strokeBorder(strokeColor, lineWidth: 1.1))
                                .frame(width: 12, height: 12)
                        }
                    }
                }
            }
        case .loom:
            // Fios de urdidura verticais + barras de trama horizontais (tafetá)
            ZStack {
                HStack(spacing: 11) {
                    ForEach(0..<4, id: \.self) { _ in
                        Capsule().fill(strokeColor).frame(width: 2, height: 50)
                    }
                }
                VStack(spacing: 9) {
                    ForEach(0..<4, id: \.self) { i in
                        Capsule().fill(i % 2 == 0 ? activeColor : strokeColor).frame(width: 50, height: 4)
                    }
                }
            }
        case .embroidery:
            // Cruzes «×» de ponto cruz
            VStack(spacing: 7) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 7) {
                        ForEach(0..<3, id: \.self) { col in
                            let center = (row == 1 && col == 1)
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: center ? .heavy : .semibold))
                                .foregroundColor(center ? CRTheme.rayVermilion : activeColor)
                                .frame(width: 12, height: 12)
                        }
                    }
                }
            }
        }
    }

    private var artworkStage: some View {
        VStack(spacing: 0) {
            ZStack {
                if let img = (peekingOriginal ? vm.originalPreview : (vm.outputPreview ?? vm.originalPreview)) {
                    let imgView = Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(CRTheme.hairlineStrong, lineWidth: 0.75))
                        .shadow(color: .black.opacity(0.14), radius: 10, y: 4)
                        .padding(14)

                    if let outURL = vm.currentOutputURL, !peekingOriginal {
                        imgView.draggable(outURL)
                    } else {
                        imgView
                    }
                }

                if let pat = vm.currentPattern, !peekingOriginal {
                    VStack {
                        HStack {
                            HStack(spacing: 5) {
                                HStack(spacing: 2.5) {
                                    ForEach(pat.yarns.prefix(8), id: \.index) { y in
                                        Circle()
                                            .fill(Color(red: Double(y.r) / 255.0, green: Double(y.g) / 255.0, blue: Double(y.b) / 255.0))
                                            .frame(width: 7, height: 7)
                                            .overlay(Circle().strokeBorder(Color.white.opacity(0.45), lineWidth: 0.5))
                                    }
                                }
                                Text("\(pat.technique.title) · \(pat.columns)×\(pat.rows)")
                                    .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Capsule().fill(Color.black.opacity(0.72)))
                            Spacer()
                        }
                        Spacer()
                    }
                    .padding(20)
                    .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // Barra inferior da câmara: [64P] [5C] + Ficheiro + ORIG + Copiar + Guardar + Limpar
            HStack(spacing: 4) {
                Button { vm.cycleGauge() } label: {
                    Text(vm.selectedGauge.compactTag)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                }
                .buttonStyle(CRKeycapButtonStyle(isCompact: true))
                .help("Largura da malha: 40 / 64 / 96 pontos")

                Button { vm.cyclePalette() } label: {
                    Text(vm.selectedPalette.compactTag)
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                }
                .buttonStyle(CRKeycapButtonStyle(isActive: vm.selectedPalette == .filet, isCompact: true))
                .help("Cores de fio: 2 (Filet/Bicolor) / 5 / 8 cores")

                Text(vm.sourceURL?.lastPathComponent ?? "")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(CRTheme.inkSoft)
                    .lineLimit(1).truncationMode(.middle)

                Spacer(minLength: 2)

                Button { peekingOriginal.toggle() } label: {
                    Text(peekingOriginal ? "VER" : "ORIG").font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                }
                .buttonStyle(CRKeycapButtonStyle(isActive: peekingOriginal, isCompact: true))

                Button { vm.copyCurrentToClipboard() } label: { Image(systemName: "doc.on.doc") }
                    .buttonStyle(CRKeycapButtonStyle(isCompact: true))
                    .disabled(vm.currentOutputURL == nil).help("Copiar resultado (⌘C)")

                Button { vm.saveCurrent() } label: {
                    Image(systemName: vm.isSaved ? "checkmark.circle.fill" : "square.and.arrow.down")
                        .foregroundColor(vm.isSaved ? CRTheme.plasmaMint : nil)
                }
                .buttonStyle(CRKeycapButtonStyle(isCompact: true))
                .disabled(vm.currentOutputURL == nil)
                .help(vm.isSaved ? "Guardado · clica para mostrar no Finder" : "Guardar ao lado da original (⌘S — inclui receita .txt na Grelha) · ⌥-clique Guardar como…")

                Button { vm.clearChamber() } label: { Image(systemName: "xmark") }
                    .buttonStyle(CRKeycapButtonStyle(isCompact: true))
                    .help("Limpar câmara")
            }
            .padding(.horizontal, CRTheme.margin)
            .frame(height: 40)
            .background(CRTheme.chassis.opacity(0.65))
            .overlay(alignment: .top) { hairline }
        }
    }

    // MARK: - Control Bay (120 pt · alinhamento ao píxel do Arsenal)

    private var controlDeck: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 14)

            // Row 1 (y = 314...346, 32 pt): 01 GRELHA | 02 MALHA
            HStack(spacing: CRTheme.gutter) {
                ForEach(CrochetOutputMode.allCases) { mode in
                    let isSelected = vm.selectedMode == mode
                    Button { vm.selectMode(mode) } label: {
                        HStack(spacing: 5) {
                            Text(mode.code)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(isSelected ? .white : CRTheme.inkMuted)
                                .padding(.horizontal, 4).padding(.vertical, 2)
                                .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(isSelected ? CRTheme.rayVermilion : CRTheme.recess))
                            Text(mode.title.uppercased())
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .tracking(0.5)
                                .foregroundColor(isSelected ? CRTheme.ink : CRTheme.inkSoft)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 8)
                        .frame(width: CRTheme.twoColWidth, height: 32)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(isSelected ? CRTheme.card : CRTheme.recess.opacity(0.7)))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(isSelected ? CRTheme.ink : CRTheme.hairlineStrong, lineWidth: isSelected ? 1.15 : 0.75))
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer().frame(height: 16)

            // Row 2 (y = 362...406, 44 pt): CROCHET | TEAR | BORDAR
            HStack(spacing: 12) {
                ForEach(TextileTechnique.allCases) { technique in
                    let isSelected = vm.selectedTechnique == technique
                    Button { vm.selectTechnique(technique) } label: {
                        VStack(spacing: 2) {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(isSelected ? CRTheme.rayVermilion : CRTheme.hairlineStrong)
                                    .frame(width: 5, height: 5)
                                Text(technique.title)
                                    .font(.system(size: 9.8, weight: .bold, design: .monospaced))
                                    .tracking(0.4)
                                    .foregroundColor(isSelected ? CRTheme.ink : CRTheme.inkSoft)
                                    .lineLimit(1)
                            }
                            Text(technique.subtitle)
                                .font(.system(size: 8.2, design: .monospaced))
                                .foregroundColor(CRTheme.inkMuted)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(isSelected ? CRTheme.card : CRTheme.recess.opacity(0.85)))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(isSelected ? CRTheme.ink : CRTheme.hairlineStrong, lineWidth: isSelected ? 1.25 : 0.75))
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer().frame(height: 14)
        }
        .padding(.horizontal, CRTheme.margin)
        .frame(height: 120)
    }

    // MARK: - Trigger Deck (60 pt)

    private var triggerDeck: some View {
        HStack(spacing: CRTheme.gutter) {
            VStack(alignment: .leading, spacing: 2) {
                Text(vm.selectedTechnique.title)
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundColor(CRTheme.inkMuted)
                Text(vm.statusBanner ?? "\(vm.selectedGauge.compactTag) · \(vm.selectedPalette.shortLabel)")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundColor(CRTheme.ink)
                    .lineLimit(1).truncationMode(.tail)
            }
            .frame(width: CRTheme.twoColWidth, alignment: .leading)

            Button {
                peekingOriginal = false
                vm.zapCurrent()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: vm.isZapping ? "sparkles" : "bolt.fill")
                        .font(.system(size: 11, weight: .bold))
                    Text(vm.isZapping ? "A TECER…" : "ZAP!")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(CRZapTriggerButtonStyle())
            .frame(width: CRTheme.twoColWidth)
            .disabled(!vm.canZap)
            .keyboardShortcut(.return, modifiers: .command)
            .help("Transformar imagem em padrão de \(vm.selectedTechnique.title.lowercased()) (⌘↩)")
        }
        .padding(.horizontal, CRTheme.margin)
        .frame(height: 60)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            var url: URL?
            if let data = item as? Data { url = URL(dataRepresentation: data, relativeTo: nil) }
            else if let u = item as? URL { url = u }
            if let url {
                DispatchQueue.main.async { vm.loadSourceURL(url, autoFire: true) }
            }
        }
        return true
    }
}

private struct CRChamberFlash: View {
    @State private var opacity: Double = 0.36
    var body: some View {
        Rectangle().fill(Color.white.opacity(0.45)).opacity(opacity)
            .onAppear { withAnimation(.easeOut(duration: 0.22)) { opacity = 0 } }
    }
}

// MARK: - App Entrypoint

@main
struct CrochetRayApp: App {
    @NSApplicationDelegateAdaptor(CrochetRayDelegate.self) private var delegate
    @State private var vm = CrochetRayViewModel()

    var body: some Scene {
        Window("Crochet Ray", id: "main") {
            CrochetRayView(vm: vm)
                .onAppear {
                    DesktopCrochetGun.shared.viewModel = vm
                    DesktopCrochetGun.shared.registerHotKey()
                    CRDockIcon.showOpen()
                    if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
                        window.titlebarAppearsTransparent = true
                        window.titleVisibility = .hidden
                        window.styleMask.insert(.fullSizeContentView)
                        window.backgroundColor = CRTheme.nsChassis
                        window.isMovableByWindowBackground = true
                    }
                }
        }
        .windowResizability(.contentSize)
        .defaultSize(width: CRTheme.windowWidth, height: CRTheme.windowHeight)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Escolher Imagem…") { vm.openFilePicker() }
                    .keyboardShortcut("o", modifiers: .command)
                Divider()
                Button(vm.isSaved ? "Mostrar no Finder" : "Guardar ao Lado da Original") { vm.saveCurrent() }
                    .keyboardShortcut("s", modifiers: .command)
                    .disabled(vm.currentOutputURL == nil)
                Button("Guardar Como…") { vm.saveCurrentAs() }
                    .keyboardShortcut("s", modifiers: [.command, .shift])
                    .disabled(vm.currentOutputURL == nil)
            }
            CommandGroup(replacing: .pasteboard) {
                Button("Colar Imagem") { vm.pasteFromClipboard() }
                    .keyboardShortcut("v", modifiers: .command)
                Button("Copiar Padrão") { vm.copyCurrentToClipboard() }
                    .keyboardShortcut("c", modifiers: .command)
                    .disabled(vm.currentOutputURL == nil)
            }
            CommandMenu("Pistola") {
                Button(DesktopCrochetGun.shared.aiming ? "Pousar Pistola" : "Pegar na Pistola") {
                    DesktopCrochetGun.shared.toggle()
                }
                .keyboardShortcut("r", modifiers: [.option, .command])
                Divider()
                ForEach(TextileTechnique.allCases) { tech in
                    Button("\(tech.title) · \(tech.subtitle)") { vm.selectTechnique(tech) }
                }
                Divider()
                ForEach(CrochetGauge.allCases) { gauge in
                    Button("Largura: \(gauge.title)") { vm.selectGauge(gauge) }
                }
                Divider()
                ForEach(CrochetPaletteSize.allCases) { pal in
                    Button("Cores: \(pal.shortLabel)") { vm.selectPalette(pal) }
                }
            }
            CommandMenu("Dev") {
                Button(CRGridDebug.shared.isVisible ? "Esconder Grelha" : "Mostrar Grelha") {
                    CRGridDebug.shared.isVisible.toggle()
                }
                .keyboardShortcut("g", modifiers: [.option, .command])
            }
        }
    }
}

final class CrochetRayDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) { NSApp.setActivationPolicy(.regular) }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
