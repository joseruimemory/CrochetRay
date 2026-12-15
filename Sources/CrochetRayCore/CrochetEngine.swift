import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Técnica Têxtil, Modos, Malhas e Paletas

public enum TextileTechnique: String, CaseIterable, Identifiable, Sendable {
    case crochet
    case loom
    case embroidery

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .crochet: return "CROCHET"
        case .loom: return "TEAR"
        case .embroidery: return "BORDAR"
        }
    }

    public var subtitle: String {
        switch self {
        case .crochet: return "Ponto Baixo"
        case .loom: return "Tafetá"
        case .embroidery: return "Ponto Cruz"
        }
    }

    public var slug: String {
        switch self {
        case .crochet: return "crochet"
        case .loom: return "tear"
        case .embroidery: return "bordado"
        }
    }

    public var sonicPitchMultiplier: Double {
        switch self {
        case .crochet: return 1.14
        case .loom: return 1.00
        case .embroidery: return 0.88
        }
    }

    /// Relação de aspecto vertical do ponto (altura/largura).
    public var stitchAspect: Double {
        switch self {
        case .crochet: return 0.96
        case .loom: return 1.04
        case .embroidery: return 1.00
        }
    }

    /// Centímetros aproximados por ponto / fio de urdidura.
    public var cmPerStitch: Double {
        switch self {
        case .crochet: return 0.55     // Fio DK · agulha 4,0 mm
        case .loom: return 0.40        // Tear manual ~2,5 fios/cm
        case .embroidery: return 0.181 // Tela Aida 14 ct (~5,5 pts/cm)
        }
    }
}

public enum CrochetOutputMode: String, CaseIterable, Identifiable, Sendable {
    case chart
    case textilePreview

    public var id: String { rawValue }

    public var code: String {
        switch self {
        case .chart: return "01"
        case .textilePreview: return "02"
        }
    }

    public var title: String {
        switch self {
        case .chart: return "Grelha"
        case .textilePreview: return "Malha"
        }
    }

    public func shortSpec(for technique: TextileTechnique) -> String {
        switch (self, technique) {
        case (.chart, .crochet): return "Gráfico de crochet numerado + receita (.txt)"
        case (.chart, .loom): return "Cartão de tear (urdidura + trama) + receita (.txt)"
        case (.chart, .embroidery): return "Gráfico ponto cruz (centro + DMC) + guia (.txt)"
        case (.textilePreview, .crochet): return "Simulação realista em ponto baixo de lã (JPG)"
        case (.textilePreview, .loom): return "Simulação realista em tafetá de tear (JPG)"
        case (.textilePreview, .embroidery): return "Simulação ponto cruz Mouliné sobre Aida (JPG)"
        }
    }

    public var fileExtension: String {
        switch self {
        case .chart: return "png"
        case .textilePreview: return "jpg"
        }
    }
}

public enum CrochetGauge: String, CaseIterable, Identifiable, Sendable {
    case small
    case medium
    case large

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .small: return "40 PTS"
        case .medium: return "64 PTS"
        case .large: return "96 PTS"
        }
    }

    public var compactTag: String {
        switch self {
        case .small: return "40P"
        case .medium: return "64P"
        case .large: return "96P"
        }
    }

    public var targetColumns: Int {
        switch self {
        case .small: return 40
        case .medium: return 64
        case .large: return 96
        }
    }

    public var next: CrochetGauge {
        switch self {
        case .small: return .medium
        case .medium: return .large
        case .large: return .small
        }
    }
}

public enum CrochetPaletteSize: Int, CaseIterable, Identifiable, Sendable {
    case filet = 2
    case tapestry5 = 5
    case tapestry8 = 8

    public var id: Int { rawValue }

    public var shortLabel: String {
        switch self {
        case .filet: return "2 FILET"
        case .tapestry5: return "5 CORES"
        case .tapestry8: return "8 CORES"
        }
    }

    public var compactTag: String {
        switch self {
        case .filet: return "2C"
        case .tapestry5: return "5C"
        case .tapestry8: return "8C"
        }
    }

    public var next: CrochetPaletteSize {
        switch self {
        case .filet: return .tapestry5
        case .tapestry5: return .tapestry8
        case .tapestry8: return .filet
        }
    }
}

// MARK: - Modelos de Fio e Padrão

public struct YarnColor: Sendable, Equatable {
    public let index: Int
    public let r: UInt8
    public let g: UInt8
    public let b: UInt8
    public let name: String
    public let dmcCode: String
    public let symbol: String
    public let stitchCount: Int

    public var hex: String {
        String(format: "#%02X%02X%02X", r, g, b)
    }

    public var luminance: Double {
        (0.2126 * Double(r) + 0.7152 * Double(g) + 0.0722 * Double(b)) / 255.0
    }

    /// Estimativa de fio necessário para Crochet (metros de fio DK, ~2,8 cm/ponto + 10%).
    public var estimatedCrochetMeters: Int {
        max(1, Int((Double(stitchCount) * 0.028 * 1.10).rounded(.up)))
    }

    /// Estimativa de fio de trama para Tear (metros, ~1,4 cm/ponto + 15% para remates).
    public var estimatedWeftMeters: Int {
        max(1, Int((Double(stitchCount) * 0.014 * 1.15).rounded(.up)))
    }

    /// Estimativa de meadas DMC de 8 m (usando 2 fios dos 6 da meada → ~1800 cruzes por meada).
    public var estimatedDMCSkeins: Int {
        max(1, Int((Double(stitchCount) / 1600.0).rounded(.up)))
    }

    /// Metros equivalentes para bordado (2 fios de 6, ~1,3 cm por cruz).
    public var estimatedFlossMeters: Double {
        max(0.5, (Double(stitchCount) * 0.013 * 1.15 * 10.0).rounded() / 10.0)
    }
}

public struct CrochetPattern: Sendable {
    public let technique: TextileTechnique
    public let columns: Int
    public let rows: Int
    /// Índices de cor por linha de cima para baixo (`y = 0` topo, `y = rows - 1` base).
    public let grid: [Int]
    public let yarns: [YarnColor]
    public let isTwoColor: Bool

    public var totalStitches: Int { columns * rows }

    public var approxWidthCm: Int {
        max(4, Int((Double(columns) * technique.cmPerStitch).rounded()))
    }

    public var approxHeightCm: Int {
        max(4, Int((Double(rows) * technique.cmPerStitch).rounded()))
    }

    /// Estimativa de fio de urdidura em metros para Tear (cada fio = altura + 30 cm de sobra para atar).
    public var estimatedWarpMeters: Int {
        let perEndMeters = (Double(approxHeightCm) + 30.0) / 100.0
        return max(2, Int((Double(columns) * perEndMeters * 1.10).rounded(.up)))
    }
}

public struct CrochetResult: Sendable {
    public let outputURL: URL
    public let recipeURL: URL?
    public let technique: TextileTechnique
    public let mode: CrochetOutputMode
    public let gauge: CrochetGauge
    public let paletteSize: CrochetPaletteSize
    public let pattern: CrochetPattern
}

public enum CrochetError: LocalizedError {
    case unreadableImage(URL)
    case encodingFailed

    public var errorDescription: String? {
        switch self {
        case .unreadableImage(let url):
            return "Não foi possível ler \(url.lastPathComponent)"
        case .encodingFailed:
            return "Falha ao gravar o padrão têxtil"
        }
    }
}

// MARK: - Motor Têxtil Unificado (Crochet · Tear · Bordar)

public enum CrochetEngine {

    private static let symbols: [String] = ["○", "▲", "■", "×", "●", "+", "◆", "–"]

    /// Paleta curada de 40 tons reais de lã/linha com nome em português e código DMC aproximado.
    private static let namedYarns: [(name: String, dmc: String, r: Int, g: Int, b: Int)] = [
        ("Branco Neve", "B5200", 246, 245, 242),
        ("Cru", "Ecru", 238, 230, 212),
        ("Marfim", "712", 242, 236, 222),
        ("Bege Areia", "842", 214, 194, 162),
        ("Camelo", "436", 184, 146, 98),
        ("Castanho Mel", "434", 150, 102, 58),
        ("Castanho Chocolate", "801", 84, 52, 36),
        ("Café", "3371", 52, 36, 28),
        ("Preto", "310", 24, 24, 26),
        ("Carvão", "3799", 58, 60, 64),
        ("Cinza Ardósia", "413", 104, 108, 114),
        ("Cinza Pedra", "414", 154, 156, 154),
        ("Cinza Pérola", "762", 204, 204, 200),
        ("Vermelho Cereja", "666", 190, 38, 44),
        ("Bordeaux", "814", 118, 28, 44),
        ("Terracota", "921", 194, 92, 62),
        ("Ferrugem", "919", 156, 66, 38),
        ("Laranja Abóbora", "720", 224, 122, 48),
        ("Coral", "351", 232, 124, 104),
        ("Salmão", "352", 236, 162, 142),
        ("Rosa Velho", "3726", 194, 124, 134),
        ("Rosa Pó", "963", 234, 194, 198),
        ("Magenta", "3804", 174, 48, 108),
        ("Ameixa", "3802", 104, 44, 86),
        ("Lavanda", "210", 168, 152, 202),
        ("Amarelo Sol", "726", 236, 198, 62),
        ("Mostarda", "783", 202, 154, 48),
        ("Ocre", "782", 178, 128, 52),
        ("Verde Menta", "966", 148, 202, 174),
        ("Verde Sálvia", "3052", 136, 158, 132),
        ("Verde Azeitona", "732", 114, 122, 62),
        ("Verde Musgo", "936", 74, 102, 62),
        ("Verde Garrafa", "890", 32, 74, 54),
        ("Azul Celeste", "3755", 146, 190, 224),
        ("Azul Gelo", "3753", 196, 216, 232),
        ("Azul Ganga", "931", 78, 114, 156),
        ("Azul Petróleo", "3809", 38, 104, 118),
        ("Azul Cobalto", "797", 44, 84, 168),
        ("Azul Marinho", "336", 30, 48, 86),
        ("Azul Noite", "823", 24, 32, 54)
    ]

    private static func nearestYarn(r: UInt8, g: UInt8, b: UInt8, used: inout Set<String>) -> (name: String, dmc: String) {
        let ir = Int(r), ig = Int(g), ib = Int(b)
        var best = namedYarns[0]
        var bestDist = Int.max
        for item in namedYarns {
            let dr = ir - item.r
            let dg = ig - item.g
            let db = ib - item.b
            let rMean = (ir + item.r) / 2
            let d = (((512 + rMean) * dr * dr) >> 8) + 4 * dg * dg + (((767 - rMean) * db * db) >> 8)
            if d < bestDist {
                bestDist = d
                best = item
            }
        }
        if !used.contains(best.name) {
            used.insert(best.name)
            return (best.name, best.dmc)
        }
        var n = 2
        while used.contains("\(best.name) \(n)") { n += 1 }
        let numbered = "\(best.name) \(n)"
        used.insert(numbered)
        return (numbered, best.dmc)
    }

    @inline(__always)
    private static func colorDistSq(_ r1: Double, _ g1: Double, _ b1: Double, _ r2: Double, _ g2: Double, _ b2: Double) -> Double {
        let rMean = (r1 + r2) * 0.5
        let dr = r1 - r2
        let dg = g1 - g2
        let db = b1 - b2
        return (2.0 + rMean / 256.0) * dr * dr + 4.0 * dg * dg + (2.0 + (255.0 - rMean) / 256.0) * db * db
    }

    // MARK: - Passo 1: Analisar Imagem e Quantizar

    public static func analyze(
        url: URL,
        technique: TextileTechnique = .crochet,
        gauge: CrochetGauge,
        paletteSize: CrochetPaletteSize
    ) throws -> CrochetPattern {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw CrochetError.unreadableImage(url)
        }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1024,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary)
                ?? CGImageSourceCreateImageAtIndex(src, 0, nil) else {
            throw CrochetError.unreadableImage(url)
        }

        let cols = gauge.targetColumns
        let aspect = Double(cg.height) / max(1.0, Double(cg.width))
        let rows = max(12, min(140, Int((Double(cols) * aspect * technique.stitchAspect).rounded())))

        var pixels = [UInt8](repeating: 255, count: cols * rows * 4)
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: cols,
            height: rows,
            bitsPerComponent: 8,
            bytesPerRow: cols * 4,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw CrochetError.encodingFailed
        }
        ctx.interpolationQuality = .high
        ctx.setFillColor(CGColor(srgbRed: 0.96, green: 0.95, blue: 0.92, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: cols, height: rows))
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: cols, height: rows))

        return buildPattern(rgba: pixels, columns: cols, rows: rows, technique: technique, paletteSize: paletteSize)
    }

    public static func buildPattern(
        rgba: [UInt8],
        columns: Int,
        rows: Int,
        technique: TextileTechnique = .crochet,
        paletteSize: CrochetPaletteSize
    ) -> CrochetPattern {
        let total = columns * rows
        if paletteSize == .filet {
            return buildTwoColorPattern(rgba: rgba, columns: columns, rows: rows, technique: technique)
        }

        let k = min(paletteSize.rawValue, max(2, total))
        var samplesR = [Double](repeating: 0, count: total)
        var samplesG = [Double](repeating: 0, count: total)
        var samplesB = [Double](repeating: 0, count: total)
        for i in 0..<total {
            samplesR[i] = Double(rgba[i * 4])
            samplesG[i] = Double(rgba[i * 4 + 1])
            samplesB[i] = Double(rgba[i * 4 + 2])
        }

        var centR = [Double]()
        var centG = [Double]()
        var centB = [Double]()

        var firstIdx = 0
        var maxLum = -1.0
        for i in 0..<total {
            let lum = 0.2126 * samplesR[i] + 0.7152 * samplesG[i] + 0.0722 * samplesB[i]
            if lum > maxLum { maxLum = lum; firstIdx = i }
        }
        centR.append(samplesR[firstIdx])
        centG.append(samplesG[firstIdx])
        centB.append(samplesB[firstIdx])

        var minDist = [Double](repeating: .greatestFiniteMagnitude, count: total)
        while centR.count < k {
            let lr = centR.last!, lg = centG.last!, lb = centB.last!
            var farIdx = 0
            var farDist = -1.0
            for i in 0..<total {
                let d = colorDistSq(samplesR[i], samplesG[i], samplesB[i], lr, lg, lb)
                if d < minDist[i] { minDist[i] = d }
                if minDist[i] > farDist { farDist = minDist[i]; farIdx = i }
            }
            if farDist <= 1.0 { break }
            centR.append(samplesR[farIdx])
            centG.append(samplesG[farIdx])
            centB.append(samplesB[farIdx])
        }

        let activeK = centR.count
        var labels = [Int](repeating: 0, count: total)

        for _ in 0..<14 {
            var changed = false
            for i in 0..<total {
                let r = samplesR[i], g = samplesG[i], b = samplesB[i]
                var best = 0
                var bestD = Double.greatestFiniteMagnitude
                for c in 0..<activeK {
                    let d = colorDistSq(r, g, b, centR[c], centG[c], centB[c])
                    if d < bestD { bestD = d; best = c }
                }
                if labels[i] != best { labels[i] = best; changed = true }
            }
            if !changed { break }

            var sumR = [Double](repeating: 0, count: activeK)
            var sumG = [Double](repeating: 0, count: activeK)
            var sumB = [Double](repeating: 0, count: activeK)
            var cnt = [Int](repeating: 0, count: activeK)
            for i in 0..<total {
                let c = labels[i]
                sumR[c] += samplesR[i]
                sumG[c] += samplesG[i]
                sumB[c] += samplesB[i]
                cnt[c] += 1
            }
            for c in 0..<activeK where cnt[c] > 0 {
                centR[c] = sumR[c] / Double(cnt[c])
                centG[c] = sumG[c] / Double(cnt[c])
                centB[c] = sumB[c] / Double(cnt[c])
            }
        }

        // Despeckle (remove pontos isolados de 1 quadrado)
        labels = despeckle(grid: labels, columns: columns, rows: rows)

        var counts = [Int](repeating: 0, count: activeK)
        for c in labels { counts[c] += 1 }
        let usedClusters = (0..<activeK)
            .filter { counts[$0] > 0 }
            .sorted { a, b in
                let la = 0.2126 * centR[a] + 0.7152 * centG[a] + 0.0722 * centB[a]
                let lb = 0.2126 * centR[b] + 0.7152 * centG[b] + 0.0722 * centB[b]
                return la > lb
            }

        var remap = [Int: Int]()
        for (newIdx, oldIdx) in usedClusters.enumerated() { remap[oldIdx] = newIdx }
        let finalGrid = labels.map { remap[$0] ?? 0 }

        var finalCounts = [Int](repeating: 0, count: usedClusters.count)
        for idx in finalGrid { finalCounts[idx] += 1 }

        var usedNames = Set<String>()
        var yarns: [YarnColor] = []
        for (newIdx, oldIdx) in usedClusters.enumerated() {
            let r = UInt8(max(0, min(255, Int(centR[oldIdx].rounded()))))
            let g = UInt8(max(0, min(255, Int(centG[oldIdx].rounded()))))
            let b = UInt8(max(0, min(255, Int(centB[oldIdx].rounded()))))
            let matched = nearestYarn(r: r, g: g, b: b, used: &usedNames)
            let sym = symbols[newIdx % symbols.count]
            yarns.append(YarnColor(
                index: newIdx, r: r, g: g, b: b,
                name: matched.name, dmcCode: matched.dmc,
                symbol: sym, stitchCount: finalCounts[newIdx]
            ))
        }

        return CrochetPattern(technique: technique, columns: columns, rows: rows, grid: finalGrid, yarns: yarns, isTwoColor: false)
    }

    private static func buildTwoColorPattern(
        rgba: [UInt8],
        columns: Int,
        rows: Int,
        technique: TextileTechnique
    ) -> CrochetPattern {
        let total = columns * rows
        var hist = [Int](repeating: 0, count: 256)
        var lums = [Int](repeating: 0, count: total)
        for i in 0..<total {
            let r = Double(rgba[i * 4])
            let g = Double(rgba[i * 4 + 1])
            let b = Double(rgba[i * 4 + 2])
            let lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
            let cl = max(0, min(255, Int(lum.rounded())))
            lums[i] = cl
            hist[cl] += 1
        }
        var sumTotal = 0.0
        for i in 0..<256 { sumTotal += Double(i * hist[i]) }
        var sumB = 0.0
        var wB = 0
        var maxVar = -1.0
        var threshold = 128
        for t in 0..<256 {
            wB += hist[t]
            if wB == 0 { continue }
            let wF = total - wB
            if wF == 0 { break }
            sumB += Double(t * hist[t])
            let mB = sumB / Double(wB)
            let mF = (sumTotal - sumB) / Double(wF)
            let between = Double(wB) * Double(wF) * (mB - mF) * (mB - mF)
            if between > maxVar { maxVar = between; threshold = t }
        }

        var labels = lums.map { $0 >= threshold ? 0 : 1 }
        labels = despeckle(grid: labels, columns: columns, rows: rows)

        var c0 = 0, c1 = 0
        for v in labels { if v == 0 { c0 += 1 } else { c1 += 1 } }

        let name0: String
        let name1: String
        switch technique {
        case .crochet:
            name0 = "Cru (Malha Aberta)"
            name1 = "Azul Noite (Cheio)"
        case .loom:
            name0 = "Cru (Trama Clara)"
            name1 = "Azul Noite (Trama Escura)"
        case .embroidery:
            name0 = "Cru (Fundo Aida)"
            name1 = "Azul Noite (Ponto Cruz)"
        }

        let yarns: [YarnColor] = [
            YarnColor(index: 0, r: 244, g: 239, b: 228, name: name0, dmcCode: "Ecru", symbol: "○", stitchCount: c0),
            YarnColor(index: 1, r: 34, g: 41, b: 56, name: name1, dmcCode: "823", symbol: "■", stitchCount: c1)
        ]
        return CrochetPattern(technique: technique, columns: columns, rows: rows, grid: labels, yarns: yarns, isTwoColor: true)
    }

    private static func despeckle(grid: [Int], columns: Int, rows: Int) -> [Int] {
        var out = grid
        for y in 0..<rows {
            for x in 0..<columns {
                let idx = y * columns + x
                let cur = grid[idx]
                var neighbors: [Int] = []
                if x > 0 { neighbors.append(grid[idx - 1]) }
                if x + 1 < columns { neighbors.append(grid[idx + 1]) }
                if y > 0 { neighbors.append(grid[idx - columns]) }
                if y + 1 < rows { neighbors.append(grid[idx + columns]) }
                if !neighbors.contains(cur), !neighbors.isEmpty {
                    var freq: [Int: Int] = [:]
                    for n in neighbors { freq[n, default: 0] += 1 }
                    if let best = freq.max(by: { $0.value < $1.value })?.key {
                        out[idx] = best
                    }
                }
            }
        }
        return out
    }

    // MARK: - Passo 2: Receita Escrita Específica para Cada Técnica (.txt)

    public static func renderWrittenRecipe(pattern: CrochetPattern, sourceName: String) -> String {
        var lines: [String] = []
        let sep = String(repeating: "=", count: 60)
        let sub = String(repeating: "-", count: 60)

        switch pattern.technique {
        case .crochet:
            lines.append("CROCHET RAY · RECEITA DE CROCHET")
            lines.append(sep)
            lines.append("Imagem:     \(sourceName)")
            lines.append("Técnica:    \(pattern.isTwoColor ? "Filet Crochet (quadrados abertos e cheios)" : "Tapestry Crochet / Ponto Baixo (ou C2C)")")
            lines.append("Malha:      \(pattern.columns) pontos × \(pattern.rows) carreiras (\(pattern.totalStitches) pontos)")
            lines.append("Dimensão:   ~\(pattern.approxWidthCm) × \(pattern.approxHeightCm) cm (fio DK, agulha 4,0 mm)")
            lines.append("")
            lines.append("NOVELOS NECESSÁRIOS (estimativa +10% margem)")
            lines.append(sub)
            for y in pattern.yarns {
                let pct = String(format: "%.1f%%", Double(y.stitchCount) * 100.0 / max(1.0, Double(pattern.totalStitches)))
                lines.append("  [\(y.symbol)] \(y.name) (\(y.hex)) — \(y.stitchCount) pts (\(pct)) · ~\(y.estimatedCrochetMeters) m")
            }
            lines.append("")
            lines.append("INSTRUÇÕES CARREIRA A CARREIRA")
            lines.append("Lê de baixo para cima: Carreira 1 é a base.")
            lines.append("Carreiras ímpares (direito):  ← da direita para a esquerda.")
            lines.append("Carreiras pares   (avesso):   → da esquerda para a direita.")
            lines.append(sub)

            for rowNum in 1...pattern.rows {
                let gridY = pattern.rows - rowNum
                let rightToLeft = (rowNum % 2 == 1)
                let arrow = rightToLeft ? "←" : "→"
                let summary = runLengthSummary(pattern: pattern, gridY: gridY, rightToLeft: rightToLeft)
                lines.append(String(format: "Carreira %3d (%@): %@", rowNum, arrow, summary))
            }

        case .loom:
            lines.append("CROCHET RAY · PLANO DE TEAR (TAPEÇARIA / TAFETÁ)")
            lines.append(sep)
            lines.append("Imagem:     \(sourceName)")
            lines.append("Técnica:    Tecelagem em Tear Manual · Ponto Tafetá (1 por cima / 1 por baixo)")
            lines.append("Urdidura:   \(pattern.columns) fios verticais (~2,5 fios/cm)")
            lines.append("Trama:      \(pattern.rows) passadas horizontais (\(pattern.totalStitches) cruzamentos)")
            lines.append("Dimensão:   ~\(pattern.approxWidthCm) × \(pattern.approxHeightCm) cm (acrescenta 30 cm de sobra na urdidura)")
            lines.append("")
            lines.append("FIOS NECESSÁRIOS")
            lines.append(sub)
            lines.append("  [URDIDURA] Fio de algodão cru resistente — ~\(pattern.estimatedWarpMeters) m (\(pattern.columns) fios)")
            for y in pattern.yarns {
                let pct = String(format: "%.1f%%", Double(y.stitchCount) * 100.0 / max(1.0, Double(pattern.totalStitches)))
                lines.append("  [\(y.symbol)] TRAMA \(y.name) (\(y.hex)) — \(y.stitchCount) cruz. (\(pct)) · ~\(y.estimatedWeftMeters) m")
            }
            lines.append("")
            lines.append("PASSADAS DE TRAMA (DE BAIXO PARA CIMA)")
            lines.append("Passada 1 começa na base do tear; nas mudanças de cor usa encaixe (interlock/dovetail).")
            lines.append("Passadas ímpares: → da esquerda para a direita.")
            lines.append("Passadas pares:   ← da direita para a esquerda.")
            lines.append(sub)

            for passNum in 1...pattern.rows {
                let gridY = pattern.rows - passNum
                let rightToLeft = (passNum % 2 == 0)
                let arrow = rightToLeft ? "←" : "→"
                let summary = runLengthSummary(pattern: pattern, gridY: gridY, rightToLeft: rightToLeft)
                lines.append(String(format: "Passada %3d (%@): %@", passNum, arrow, summary))
            }

        case .embroidery:
            let midCol = (pattern.columns + 1) / 2
            let midRow = (pattern.rows + 1) / 2
            lines.append("CROCHET RAY · GUIA DE BORDADO (PONTO CRUZ)")
            lines.append(sep)
            lines.append("Imagem:     \(sourceName)")
            lines.append("Técnica:    Ponto Cruz completo (×) com 2 fios de linha Mouliné (6 fios)")
            lines.append("Tela:       Aida 14 ct (5,5 pontos/cm) — corta tecido de ~\(pattern.approxWidthCm + 10) × \(pattern.approxHeightCm + 10) cm")
            lines.append("Desenho:    \(pattern.columns) × \(pattern.rows) cruzes (~\(pattern.approxWidthCm) × \(pattern.approxHeightCm) cm bordados)")
            lines.append("Centro:     Coluna \(midCol), Linha \(midRow) (dobra a tela Aida em 4 e começa pelo centro!)")
            lines.append("")
            lines.append("LISTA DE LINHAS MOULINÉ (CÓDIGOS DMC APROXIMADOS)")
            lines.append(sub)
            for y in pattern.yarns {
                let pct = String(format: "%.1f%%", Double(y.stitchCount) * 100.0 / max(1.0, Double(pattern.totalStitches)))
                let meadaWord = y.estimatedDMCSkeins == 1 ? "meada" : "meadas"
                lines.append("  [\(y.symbol)] DMC \(y.dmcCode) · \(y.name) (\(y.hex)) — \(y.stitchCount) cruzes (\(pct)) · \(y.estimatedDMCSkeins) \(meadaWord) (~\(y.estimatedFlossMeters) m)")
            }
            lines.append("")
            lines.append("REFERÊNCIA LINHA A LINHA (DE CIMA PARA BAIXO · ESQ → DIR)")
            lines.append("Dica: faz todas as meias cruzes (/) numa passagem e fecha (\\) no regresso.")
            lines.append(sub)

            for rowIdx in 0..<pattern.rows {
                let summary = runLengthSummary(pattern: pattern, gridY: rowIdx, rightToLeft: false, includeDMC: true)
                lines.append(String(format: "Linha %3d (→): %@", rowIdx + 1, summary))
            }
        }

        lines.append("")
        lines.append("Gerado com Crochet Ray v0.2.0 (Arsenal Ray Guns · Mk.IX)")
        return lines.joined(separator: "\n") + "\n"
    }

    private static func runLengthSummary(
        pattern: CrochetPattern,
        gridY: Int,
        rightToLeft: Bool,
        includeDMC: Bool = false
    ) -> String {
        let xs: [Int] = rightToLeft ? Array((0..<pattern.columns).reversed()) : Array(0..<pattern.columns)
        var runs: [(colorIdx: Int, count: Int)] = []
        for x in xs {
            let c = pattern.grid[gridY * pattern.columns + x]
            if let last = runs.last, last.colorIdx == c {
                runs[runs.count - 1].count += 1
            } else {
                runs.append((c, 1))
            }
        }
        return runs.map { run in
            let y = pattern.yarns[run.colorIdx]
            if includeDMC {
                return "\(run.count)× \(y.name) (DMC \(y.dmcCode))"
            }
            return "\(run.count)× \(y.name)"
        }.joined(separator: ", ")
    }

    // MARK: - Passo 3: Gráfico Imprimível (01 GRELHA)

    public static func renderChartImage(pattern: CrochetPattern, title: String) throws -> CGImage {
        let cols = pattern.columns
        let rows = pattern.rows
        let cell: CGFloat = cols <= 44 ? 26 : (cols <= 70 ? 22 : 17)
        let padLeft: CGFloat = 58
        let padRight: CGFloat = 58
        let padTop: CGFloat = 92
        let legendCols = 2
        let legendRows = max(1, Int(ceil(Double(pattern.yarns.count) / Double(legendCols))))
        let legendRowH: CGFloat = 36
        let extraWarpRow: CGFloat = pattern.technique == .loom ? 22 : 0
        let padBottom: CGFloat = 68 + extraWarpRow + CGFloat(legendRows) * legendRowH + 28

        let gridW = CGFloat(cols) * cell
        let gridH = CGFloat(rows) * cell
        let width = Int((padLeft + gridW + padRight).rounded())
        let height = Int((padTop + gridH + padBottom).rounded())

        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw CrochetError.encodingFailed
        }

        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)

        ctx.setFillColor(CGColor(srgbRed: 0.980, green: 0.973, blue: 0.953, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

        let inkColor = NSColor(srgbRed: 0.14, green: 0.14, blue: 0.13, alpha: 1.0)
        let mutedColor = NSColor(srgbRed: 0.42, green: 0.41, blue: 0.39, alpha: 1.0)
        let vermilionCG = CGColor(srgbRed: 0.84, green: 0.25, blue: 0.20, alpha: 1.0)

        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: true)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 16, weight: .bold),
            .foregroundColor: inkColor
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 10.5, weight: .medium),
            .foregroundColor: mutedColor
        ]

        let craftBanner: String
        let subBanner: String
        switch pattern.technique {
        case .crochet:
            craftBanner = "CROCHET RAY · \(title.uppercased())"
            let tTag = pattern.isTwoColor ? "FILET CROCHET" : "TAPESTRY / PONTO BAIXO"
            subBanner = "\(cols) × \(rows) PTS · \(pattern.yarns.count) NOVELOS · \(tTag) · ~\(pattern.approxWidthCm)×\(pattern.approxHeightCm) CM · CARREIRA 1 EM BAIXO"
        case .loom:
            craftBanner = "TEAR · \(title.uppercased())"
            subBanner = "URDIDURA \(cols) FIOS · TRAMA \(rows) PASSADAS · TAFETÁ · ~\(pattern.approxWidthCm)×\(pattern.approxHeightCm) CM · PASSADA 1 EM BAIXO"
        case .embroidery:
            craftBanner = "PONTO CRUZ · \(title.uppercased())"
            subBanner = "\(cols) × \(rows) CRUZES · \(pattern.yarns.count) CORES DMC · AIDA 14 CT · ~\(pattern.approxWidthCm)×\(pattern.approxHeightCm) CM · COMEÇAR PELO CENTRO"
        }

        (craftBanner as NSString).draw(at: NSPoint(x: padLeft, y: 20), withAttributes: titleAttrs)
        (subBanner as NSString).draw(at: NSPoint(x: padLeft, y: 44), withAttributes: subAttrs)

        // Preencher células + símbolos vectoriais
        for y in 0..<rows {
            for x in 0..<cols {
                let yarn = pattern.yarns[pattern.grid[y * cols + x]]
                let rect = CGRect(x: padLeft + CGFloat(x) * cell, y: padTop + CGFloat(y) * cell, width: cell, height: cell)
                ctx.setFillColor(CGColor(
                    srgbRed: CGFloat(yarn.r) / 255.0,
                    green: CGFloat(yarn.g) / 255.0,
                    blue: CGFloat(yarn.b) / 255.0,
                    alpha: 1.0
                ))
                ctx.fill(rect)

                let darkInk = yarn.luminance > 0.46
                let symColor = darkInk
                    ? CGColor(srgbRed: 0.12, green: 0.12, blue: 0.12, alpha: 0.62)
                    : CGColor(srgbRed: 0.98, green: 0.97, blue: 0.95, alpha: 0.72)
                drawSymbol(index: yarn.index, isFilet: pattern.isTwoColor && pattern.technique == .crochet, in: rect, color: symColor, ctx: ctx)
            }
        }

        // Linhas da grelha (5 / 10 pontos)
        let topDown = (pattern.technique == .embroidery)
        for x in 0...cols {
            let px = padLeft + CGFloat(x) * cell
            let ref = topDown ? x : (cols - x)
            let isTen = (x == 0 || x == cols || ref % 10 == 0)
            let isFive = (!isTen && ref % 5 == 0)
            ctx.setStrokeColor(isTen
                ? CGColor(srgbRed: 0.12, green: 0.12, blue: 0.11, alpha: 0.85)
                : (isFive ? CGColor(srgbRed: 0.15, green: 0.15, blue: 0.14, alpha: 0.48)
                          : CGColor(srgbRed: 0.18, green: 0.18, blue: 0.17, alpha: 0.20)))
            ctx.setLineWidth(isTen ? 1.8 : (isFive ? 1.15 : 0.6))
            ctx.beginPath()
            ctx.move(to: CGPoint(x: px, y: padTop))
            ctx.addLine(to: CGPoint(x: px, y: padTop + gridH))
            ctx.strokePath()
        }

        for y in 0...rows {
            let py = padTop + CGFloat(y) * cell
            let ref = topDown ? y : (rows - y)
            let isTen = (y == 0 || y == rows || ref % 10 == 0)
            let isFive = (!isTen && ref % 5 == 0)
            ctx.setStrokeColor(isTen
                ? CGColor(srgbRed: 0.12, green: 0.12, blue: 0.11, alpha: 0.85)
                : (isFive ? CGColor(srgbRed: 0.15, green: 0.15, blue: 0.14, alpha: 0.48)
                          : CGColor(srgbRed: 0.18, green: 0.18, blue: 0.17, alpha: 0.20)))
            ctx.setLineWidth(isTen ? 1.8 : (isFive ? 1.15 : 0.6))
            ctx.beginPath()
            ctx.move(to: CGPoint(x: padLeft, y: py))
            ctx.addLine(to: CGPoint(x: padLeft + gridW, y: py))
            ctx.strokePath()
        }

        // No Ponto Cruz, desenha setas vermelhas de centro (topo, fundo, esquerda, direita) + linha de eixo subtil!
        if pattern.technique == .embroidery {
            let midX = padLeft + CGFloat(cols / 2) * cell
            let midY = padTop + CGFloat(rows / 2) * cell
            ctx.saveGState()
            ctx.setStrokeColor(vermilionCG.copy(alpha: 0.72)!)
            ctx.setLineWidth(1.6)
            ctx.setLineDash(phase: 0, lengths: [5, 3])
            ctx.beginPath()
            ctx.move(to: CGPoint(x: midX, y: padTop)); ctx.addLine(to: CGPoint(x: midX, y: padTop + gridH))
            ctx.move(to: CGPoint(x: padLeft, y: midY)); ctx.addLine(to: CGPoint(x: padLeft + gridW, y: midY))
            ctx.strokePath()
            ctx.restoreGState()

            ctx.setFillColor(vermilionCG)
            // Seta topo (aponta para baixo)
            drawTriangle(ctx: ctx, tip: CGPoint(x: midX, y: padTop - 2), baseA: CGPoint(x: midX - 6, y: padTop - 11), baseB: CGPoint(x: midX + 6, y: padTop - 11))
            // Seta fundo (aponta para cima)
            drawTriangle(ctx: ctx, tip: CGPoint(x: midX, y: padTop + gridH + 2), baseA: CGPoint(x: midX - 6, y: padTop + gridH + 11), baseB: CGPoint(x: midX + 6, y: padTop + gridH + 11))
            // Seta esquerda (aponta para a direita)
            drawTriangle(ctx: ctx, tip: CGPoint(x: padLeft - 2, y: midY), baseA: CGPoint(x: padLeft - 11, y: midY - 6), baseB: CGPoint(x: padLeft - 11, y: midY + 6))
            // Seta direita (aponta para a esquerda)
            drawTriangle(ctx: ctx, tip: CGPoint(x: padLeft + gridW + 2, y: midY), baseA: CGPoint(x: padLeft + gridW + 11, y: midY - 6), baseB: CGPoint(x: padLeft + gridW + 11, y: midY + 6))
        }

        // Numeração das linhas (baixo→cima para Crochet e Tear; cima→baixo para Ponto Cruz)
        let numAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: max(9, min(11, cell * 0.50)), weight: .semibold),
            .foregroundColor: mutedColor
        ]
        let numBoldAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: max(9, min(11, cell * 0.50)), weight: .bold),
            .foregroundColor: inkColor
        ]
        for rowNum in 1...rows where rowNum == 1 || rowNum == rows || rowNum % 5 == 0 {
            let gridY = topDown ? (rowNum - 1) : (rows - rowNum)
            let cy = padTop + CGFloat(gridY) * cell + cell * 0.5
            let label = "\(rowNum)" as NSString
            let attrs = (rowNum == 1 || rowNum % 10 == 0) ? numBoldAttrs : numAttrs
            let sz = label.size(withAttributes: attrs)
            label.draw(at: NSPoint(x: padLeft - sz.width - 14, y: cy - sz.height * 0.5), withAttributes: attrs)
            label.draw(at: NSPoint(x: padLeft + gridW + 14, y: cy - sz.height * 0.5), withAttributes: attrs)
        }

        // Numeração das colunas
        for colNum in 1...cols where colNum == 1 || colNum == cols || colNum % 5 == 0 {
            let cx = padLeft + CGFloat(colNum - 1) * cell + cell * 0.5
            let label = "\(colNum)" as NSString
            let attrs = (colNum == 1 || colNum % 10 == 0) ? numBoldAttrs : numAttrs
            let sz = label.size(withAttributes: attrs)
            label.draw(at: NSPoint(x: cx - sz.width * 0.5, y: padTop - sz.height - 10), withAttributes: attrs)
            label.draw(at: NSPoint(x: cx - sz.width * 0.5, y: padTop + gridH + 10), withAttributes: attrs)
        }

        // Legenda de Fios / Linhas
        var legendTop = padTop + gridH + 44
        let legHead: String
        switch pattern.technique {
        case .crochet: legHead = "LEGENDA DE NOVELOS · PONTOS E ESTIMATIVA DE FIO (DK / 4,0 MM)"
        case .loom: legHead = "LEGENDA DE TRAMA · CRUZAMENTOS E METROS DE FIO"
        case .embroidery: legHead = "LEGENDA MOULINÉ · CÓDIGO DMC APROXIMADO E MEADAS (2 FIOS · AIDA 14 CT)"
        }
        (legHead as NSString).draw(at: NSPoint(x: padLeft, y: legendTop), withAttributes: subAttrs)

        if pattern.technique == .loom {
            let warpLine = "URDIDURA: \(cols) fios de algodão cru · ~\(pattern.estimatedWarpMeters) m no total (inclui 30 cm de sobra para atar)" as NSString
            warpLine.draw(at: NSPoint(x: padLeft, y: legendTop + 18), withAttributes: [
                .font: NSFont.monospacedSystemFont(ofSize: 10.5, weight: .semibold),
                .foregroundColor: inkColor
            ])
            legendTop += 22
        }

        let colSpan = max(290, gridW / CGFloat(legendCols))
        let nameAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: inkColor
        ]
        let metaAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 10, weight: .regular),
            .foregroundColor: mutedColor
        ]

        for (i, yarn) in pattern.yarns.enumerated() {
            let lc = i % legendCols
            let lr = i / legendCols
            let lx = padLeft + CGFloat(lc) * colSpan
            let ly = legendTop + 24 + CGFloat(lr) * legendRowH
            let swatch = CGRect(x: lx, y: ly, width: 22, height: 22)

            ctx.setFillColor(CGColor(
                srgbRed: CGFloat(yarn.r) / 255.0,
                green: CGFloat(yarn.g) / 255.0,
                blue: CGFloat(yarn.b) / 255.0,
                alpha: 1.0
            ))
            ctx.fill(swatch)
            ctx.setStrokeColor(CGColor(srgbRed: 0.14, green: 0.14, blue: 0.13, alpha: 0.45))
            ctx.setLineWidth(1.0)
            ctx.stroke(swatch)

            let darkInk = yarn.luminance > 0.46
            let symColor = darkInk
                ? CGColor(srgbRed: 0.12, green: 0.12, blue: 0.12, alpha: 0.80)
                : CGColor(srgbRed: 0.98, green: 0.97, blue: 0.95, alpha: 0.90)
            drawSymbol(index: yarn.index, isFilet: pattern.isTwoColor && pattern.technique == .crochet, in: swatch, color: symColor, ctx: ctx)

            let primaryLabel: String
            let metaLabel: String
            switch pattern.technique {
            case .crochet:
                primaryLabel = yarn.name
                metaLabel = "\(yarn.hex) · \(yarn.stitchCount) pts · ~\(yarn.estimatedCrochetMeters) m"
            case .loom:
                primaryLabel = yarn.name
                metaLabel = "\(yarn.hex) · \(yarn.stitchCount) cruz. · ~\(yarn.estimatedWeftMeters) m"
            case .embroidery:
                let meadaWord = yarn.estimatedDMCSkeins == 1 ? "meada" : "meadas"
                primaryLabel = "DMC \(yarn.dmcCode) · \(yarn.name)"
                metaLabel = "\(yarn.stitchCount) cruzes · \(yarn.estimatedDMCSkeins) \(meadaWord) (~\(yarn.estimatedFlossMeters) m)"
            }

            (primaryLabel as NSString).draw(at: NSPoint(x: lx + 30, y: ly - 1), withAttributes: nameAttrs)
            (metaLabel as NSString).draw(at: NSPoint(x: lx + 30, y: ly + 14), withAttributes: metaAttrs)
        }

        NSGraphicsContext.restoreGraphicsState()

        guard let out = ctx.makeImage() else { throw CrochetError.encodingFailed }
        return out
    }

    private static func drawTriangle(ctx: CGContext, tip: CGPoint, baseA: CGPoint, baseB: CGPoint) {
        ctx.beginPath()
        ctx.move(to: tip)
        ctx.addLine(to: baseA)
        ctx.addLine(to: baseB)
        ctx.closePath()
        ctx.fillPath()
    }

    private static func drawSymbol(index: Int, isFilet: Bool, in rect: CGRect, color: CGColor, ctx: CGContext) {
        let cx = rect.midX
        let cy = rect.midY
        let r = min(rect.width, rect.height) * 0.26
        ctx.saveGState()
        ctx.setStrokeColor(color)
        ctx.setFillColor(color)
        ctx.setLineWidth(max(1.1, rect.width * 0.075))
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        if isFilet {
            if index == 0 {
                ctx.stroke(CGRect(x: cx - r * 0.85, y: cy - r * 0.85, width: r * 1.7, height: r * 1.7))
            } else {
                ctx.fill(CGRect(x: cx - r * 0.85, y: cy - r * 0.85, width: r * 1.7, height: r * 1.7))
            }
            ctx.restoreGState()
            return
        }

        switch index % 8 {
        case 0:
            ctx.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        case 1:
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx, y: cy - r))
            ctx.addLine(to: CGPoint(x: cx + r, y: cy + r * 0.85))
            ctx.addLine(to: CGPoint(x: cx - r, y: cy + r * 0.85))
            ctx.closePath()
            ctx.fillPath()
        case 2:
            ctx.fill(CGRect(x: cx - r * 0.85, y: cy - r * 0.85, width: r * 1.7, height: r * 1.7))
        case 3:
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx - r, y: cy - r)); ctx.addLine(to: CGPoint(x: cx + r, y: cy + r))
            ctx.move(to: CGPoint(x: cx + r, y: cy - r)); ctx.addLine(to: CGPoint(x: cx - r, y: cy + r))
            ctx.strokePath()
        case 4:
            ctx.fillEllipse(in: CGRect(x: cx - r * 0.9, y: cy - r * 0.9, width: r * 1.8, height: r * 1.8))
        case 5:
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx - r, y: cy)); ctx.addLine(to: CGPoint(x: cx + r, y: cy))
            ctx.move(to: CGPoint(x: cx, y: cy - r)); ctx.addLine(to: CGPoint(x: cx, y: cy + r))
            ctx.strokePath()
        case 6:
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx, y: cy - r * 1.05))
            ctx.addLine(to: CGPoint(x: cx + r * 1.05, y: cy))
            ctx.addLine(to: CGPoint(x: cx, y: cy + r * 1.05))
            ctx.addLine(to: CGPoint(x: cx - r * 1.05, y: cy))
            ctx.closePath()
            ctx.fillPath()
        default:
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx - r, y: cy)); ctx.addLine(to: CGPoint(x: cx + r, y: cy))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: - Passo 4: Simulação Têxtil Realista (02 MALHA — Crochet / Tear / Bordado)

    public static func renderTextilePreviewImage(pattern: CrochetPattern) throws -> CGImage {
        switch pattern.technique {
        case .crochet: return try renderCrochetWool(pattern: pattern)
        case .loom: return try renderLoomWeave(pattern: pattern)
        case .embroidery: return try renderCrossStitchAida(pattern: pattern)
        }
    }

    private static func makeCG(from rgba: [UInt8], width: Int, height: Int) throws -> CGImage {
        let cs = CGColorSpaceCreateDeviceRGB()
        let data = Data(rgba) as CFData
        guard let provider = CGDataProvider(data: data),
              let cg = CGImage(
                width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                bytesPerRow: width * 4, space: cs,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
              ) else {
            throw CrochetError.encodingFailed
        }
        return cg
    }

    /// Simulação 1: Ponto Baixo de Crochet em «V» com laçada superior.
    private static func renderCrochetWool(pattern: CrochetPattern) throws -> CGImage {
        let cols = pattern.columns, rows = pattern.rows
        let tile = cols <= 48 ? 22 : (cols <= 72 ? 18 : 14)
        let width = cols * tile, height = rows * tile
        var out = [UInt8](repeating: 255, count: width * height * 4)

        var shadeMap = [Double](repeating: 1.0, count: tile * tile)
        var plyHighlight = [Double](repeating: 0.0, count: tile * tile)
        for ty in 0..<tile {
            let v = (Double(ty) + 0.5) / Double(tile)
            for tx in 0..<tile {
                let u = (Double(tx) + 0.5) / Double(tile)
                let dLeft = abs((u - 0.30) - (v - 0.58) * 0.24)
                let dRight = abs((u - 0.70) + (v - 0.58) * 0.24)
                let legL = exp(-pow(dLeft / 0.16, 2.0)) * (v > 0.22 ? 1.0 : 0.35)
                let legR = exp(-pow(dRight / 0.16, 2.0)) * (v > 0.22 ? 1.0 : 0.35)
                let topLoop = exp(-pow((v - 0.19) / 0.12, 2.0)) * (1.0 - 0.35 * abs(u - 0.5))
                let threadHeight = min(1.0, max(topLoop * 0.92, max(legL, legR)))
                let twist = 0.07 * sin((u * 14.0 + v * 10.0) * .pi)
                let lightBias = (0.5 - v) * 0.14 + (0.5 - u) * 0.06
                let cavity = 0.56 + 0.48 * threadHeight
                shadeMap[ty * tile + tx] = max(0.32, min(1.18, cavity + lightBias + twist * threadHeight))
                plyHighlight[ty * tile + tx] = max(0.0, (threadHeight - 0.72) * 32.0) * (1.0 + twist * 2.0)
            }
        }

        var seed: UInt32 = 0xC0C4_E719
        @inline(__always) func nextJitter() -> Double {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return (Double(seed >> 16) / 65535.0 - 0.5) * 0.055
        }

        for row in 0..<rows {
            let rowShift = (row % 2 == 1) ? 1 : 0
            for col in 0..<cols {
                let yarn = pattern.yarns[pattern.grid[row * cols + col]]
                let baseR = Double(yarn.r), baseG = Double(yarn.g), baseB = Double(yarn.b)
                let stitchVar = 1.0 + nextJitter()
                let isOpenFilet = pattern.isTwoColor && yarn.index == 0

                for ty in 0..<tile {
                    let rowOff = (row * tile + ty) * width
                    for tx in 0..<tile {
                        let sx = (tx + rowShift) % tile
                        var sh = shadeMap[ty * tile + sx] * stitchVar
                        var sp = plyHighlight[ty * tile + sx]
                        if isOpenFilet {
                            let dx = abs((Double(tx) + 0.5) / Double(tile) - 0.5)
                            let dy = abs((Double(ty) + 0.5) / Double(tile) - 0.5)
                            if dx < 0.24 && dy < 0.24 { sh *= 0.74; sp = 0 }
                        }
                        let oi = (rowOff + col * tile + tx) * 4
                        out[oi]     = UInt8(max(0, min(255, Int((baseR * sh + sp).rounded()))))
                        out[oi + 1] = UInt8(max(0, min(255, Int((baseG * sh + sp).rounded()))))
                        out[oi + 2] = UInt8(max(0, min(255, Int((baseB * sh + sp).rounded()))))
                        out[oi + 3] = 255
                    }
                }
            }
        }
        return try makeCG(from: out, width: width, height: height)
    }

    /// Simulação 2: Tecelagem em Tear Manual — Ponto Tafetá (trama horizontal a passar por cima e por baixo da urdidura).
    private static func renderLoomWeave(pattern: CrochetPattern) throws -> CGImage {
        let cols = pattern.columns, rows = pattern.rows
        let tile = cols <= 48 ? 22 : (cols <= 72 ? 18 : 14)
        let width = cols * tile, height = rows * tile
        var out = [UInt8](repeating: 255, count: width * height * 4)

        var seed: UInt32 = 0x7E48_100F
        @inline(__always) func nextJitter() -> Double {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return (Double(seed >> 16) / 65535.0 - 0.5) * 0.05
        }

        // Cor da urdidura (algodão cru natural subtil nos entrecruzamentos)
        let warpR = 228.0, warpG = 219.0, warpB = 200.0

        for row in 0..<rows {
            for col in 0..<cols {
                let yarn = pattern.yarns[pattern.grid[row * cols + col]]
                let baseR = Double(yarn.r), baseG = Double(yarn.g), baseB = Double(yarn.b)
                let weftOver = ((row + col) % 2 == 0)
                let jitter = 1.0 + nextJitter()

                for ty in 0..<tile {
                    let v = (Double(ty) + 0.5) / Double(tile)
                    let rowOff = (row * tile + ty) * width
                    // Perfil cilíndrico horizontal do fio da trama (cheio no centro, sombra nos bordos superior/inferior)
                    let weftCross = sin(v * .pi)
                    let weftProfile = pow(max(0.0, weftCross), 0.55)

                    for tx in 0..<tile {
                        let u = (Double(tx) + 0.5) / Double(tile)
                        let warpCross = sin(u * .pi)
                        let warpProfile = pow(max(0.0, warpCross), 0.65)
                        let twist = 0.055 * sin((u * 16.0 - v * 6.0) * .pi)

                        let rVal: Double, gVal: Double, bVal: Double
                        if weftOver {
                            // Trama passa POR CIMA da urdidura → arco saliente horizontal brilhante
                            let arch = 0.72 + 0.34 * sin(u * .pi)
                            let sh = max(0.35, min(1.22, (0.48 + 0.54 * weftProfile) * arch * jitter + twist))
                            let sp = max(0.0, (weftProfile * sin(u * .pi) - 0.62) * 26.0)
                            rVal = baseR * sh + sp
                            gVal = baseG * sh + sp
                            bVal = baseB * sh + sp
                        } else {
                            // Trama passa POR BAIXO → vê-se o fio vertical da urdidura ligeiramente coberto pela trama (tapeçaria densa)
                            let isWarpCenter = abs(u - 0.5) < 0.24
                            let warpMix = isWarpCenter ? 0.34 * warpProfile : 0.0
                            let mR = baseR * (1.0 - warpMix) + warpR * warpMix
                            let mG = baseG * (1.0 - warpMix) + warpG * warpMix
                            let mB = baseB * (1.0 - warpMix) + warpB * warpMix
                            let dip = 0.78 - 0.16 * sin(u * .pi)
                            let sh = max(0.32, min(1.12, (0.50 + 0.44 * weftProfile) * dip * jitter + twist * 0.6))
                            rVal = mR * sh
                            gVal = mG * sh
                            bVal = mB * sh
                        }

                        let oi = (rowOff + col * tile + tx) * 4
                        out[oi]     = UInt8(max(0, min(255, Int(rVal.rounded()))))
                        out[oi + 1] = UInt8(max(0, min(255, Int(gVal.rounded()))))
                        out[oi + 2] = UInt8(max(0, min(255, Int(bVal.rounded()))))
                        out[oi + 3] = 255
                    }
                }
            }
        }
        return try makeCG(from: out, width: width, height: height)
    }

    /// Simulação 3: Bordado em Ponto Cruz (linhas Mouliné em «×» sobre tecido Aida 14 ct creme).
    private static func renderCrossStitchAida(pattern: CrochetPattern) throws -> CGImage {
        let cols = pattern.columns, rows = pattern.rows
        let tile = cols <= 48 ? 22 : (cols <= 72 ? 18 : 14)
        let width = cols * tile, height = rows * tile
        var out = [UInt8](repeating: 255, count: width * height * 4)

        // Pré-calcula textura do tecido Aida (creme linho com furos nos 4 cantos) e as duas diagonais do ×
        var aidaShade = [Double](repeating: 1.0, count: tile * tile)
        var diagBottom = [Double](repeating: 0.0, count: tile * tile) // perna '/' (por baixo)
        var diagTop = [Double](repeating: 0.0, count: tile * tile)    // perna '\' (por cima)
        var topSheen = [Double](repeating: 0.0, count: tile * tile)

        for ty in 0..<tile {
            let v = (Double(ty) + 0.5) / Double(tile)
            for tx in 0..<tile {
                let u = (Double(tx) + 0.5) / Double(tile)

                // Furos nos 4 cantos da tela Aida
                let cx = min(u, 1.0 - u)
                let cy = min(v, 1.0 - v)
                let cornerDist = hypot(cx, cy)
                let hole = cornerDist < 0.14 ? (0.58 + 0.42 * (cornerDist / 0.14)) : 1.0
                let weaveTex = 0.96 + 0.04 * sin(u * 4.0 * .pi) * sin(v * 4.0 * .pi)
                aidaShade[ty * tile + tx] = hole * weaveTex

                // Perna '/' (baixo-esquerda → topo-direita) e perna '\' (topo-esquerda → baixo-direita)
                let marginMask = (u > 0.06 && u < 0.94 && v > 0.06 && v < 0.94) ? 1.0 : 0.35
                let dSlash = abs((u + v) - 1.0) / 1.41421356
                let dBack = abs(u - v) / 1.41421356

                let radius = 0.19
                let covSlash = max(0.0, 1.0 - pow(dSlash / radius, 2.2)) * marginMask
                let covBack = max(0.0, 1.0 - pow(dBack / radius, 2.2)) * marginMask

                diagBottom[ty * tile + tx] = covSlash
                diagTop[ty * tile + tx] = covBack
                // Brilho sedoso do algodão Mouliné ao longo do centro da perna superior
                let centerArc = sin(u * .pi) * sin(v * .pi)
                topSheen[ty * tile + tx] = max(0.0, (covBack - 0.52) * 34.0) * (0.5 + 0.5 * centerArc)
            }
        }

        // Cor da tela Aida creme natural
        let aidaR = 238.0, aidaG = 232.0, aidaB = 216.0

        for row in 0..<rows {
            for col in 0..<cols {
                let yarn = pattern.yarns[pattern.grid[row * cols + col]]
                let baseR = Double(yarn.r), baseG = Double(yarn.g), baseB = Double(yarn.b)
                // Em 2 cores (branco/azul), o fundo fica na tela Aida crua sem bordar!
                let leaveUnstitched = pattern.isTwoColor && yarn.index == 0

                for ty in 0..<tile {
                    let rowOff = (row * tile + ty) * width
                    for tx in 0..<tile {
                        let ti = ty * tile + tx
                        let bgSh = aidaShade[ti]
                        var rVal = aidaR * bgSh
                        var gVal = aidaG * bgSh
                        var bVal = aidaB * bgSh

                        if !leaveUnstitched {
                            let cBot = diagBottom[ti]
                            let cTop = diagTop[ti]
                            let sheen = topSheen[ti]

                            if cBot > 0.02 {
                                // Perna inferior '/' ligeiramente mais sombreada onde a superior passa por cima
                                let botSh = 0.72 + 0.24 * cBot
                                let alpha = min(1.0, cBot * 1.45)
                                rVal = rVal * (1.0 - alpha) + (baseR * botSh) * alpha
                                gVal = gVal * (1.0 - alpha) + (baseG * botSh) * alpha
                                bVal = bVal * (1.0 - alpha) + (baseB * botSh) * alpha
                            }
                            if cTop > 0.02 {
                                // Perna superior '\' em relevo sedoso por cima
                                let topSh = 0.78 + 0.30 * cTop
                                let alpha = min(1.0, cTop * 1.55)
                                rVal = rVal * (1.0 - alpha) + (baseR * topSh + sheen) * alpha
                                gVal = gVal * (1.0 - alpha) + (baseG * topSh + sheen) * alpha
                                bVal = bVal * (1.0 - alpha) + (baseB * topSh + sheen) * alpha
                            }
                        }

                        let oi = (rowOff + col * tile + tx) * 4
                        out[oi]     = UInt8(max(0, min(255, Int(rVal.rounded()))))
                        out[oi + 1] = UInt8(max(0, min(255, Int(gVal.rounded()))))
                        out[oi + 2] = UInt8(max(0, min(255, Int(bVal.rounded()))))
                        out[oi + 3] = 255
                    }
                }
            }
        }
        return try makeCG(from: out, width: width, height: height)
    }

    // MARK: - Passo 5: Zap Completo

    public static func zap(
        url: URL,
        technique: TextileTechnique = .crochet,
        mode: CrochetOutputMode,
        gauge: CrochetGauge,
        paletteSize: CrochetPaletteSize,
        outputDirectory: URL? = nil
    ) throws -> CrochetResult {
        let pattern = try analyze(url: url, technique: technique, gauge: gauge, paletteSize: paletteSize)
        let folder = outputDirectory ?? url.deletingLastPathComponent()
        let stem = url.deletingPathExtension().lastPathComponent
        let modeSlug = mode == .chart ? "grelha" : "malha"
        let baseName = "\(stem)-\(technique.slug)-\(modeSlug)-\(gauge.targetColumns)pts-\(paletteSize.rawValue)c"
        let dest = uniqueURL(in: folder, base: baseName, ext: mode.fileExtension)

        switch mode {
        case .chart:
            let cg = try renderChartImage(pattern: pattern, title: stem)
            let rep = NSBitmapImageRep(cgImage: cg)
            guard let png = rep.representation(using: .png, properties: [:]) else {
                throw CrochetError.encodingFailed
            }
            try png.write(to: dest, options: .atomic)

            let recipeDest = uniqueURL(in: folder, base: "\(stem)-\(technique.slug)-receita-\(gauge.targetColumns)pts-\(paletteSize.rawValue)c", ext: "txt")
            let recipeText = renderWrittenRecipe(pattern: pattern, sourceName: url.lastPathComponent)
            try recipeText.write(to: recipeDest, atomically: true, encoding: .utf8)

            return CrochetResult(
                outputURL: dest,
                recipeURL: recipeDest,
                technique: technique,
                mode: mode,
                gauge: gauge,
                paletteSize: paletteSize,
                pattern: pattern
            )

        case .textilePreview:
            let cg = try renderTextilePreviewImage(pattern: pattern)
            let rep = NSBitmapImageRep(cgImage: cg)
            guard let jpg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92]) else {
                throw CrochetError.encodingFailed
            }
            try jpg.write(to: dest, options: .atomic)

            return CrochetResult(
                outputURL: dest,
                recipeURL: nil,
                technique: technique,
                mode: mode,
                gauge: gauge,
                paletteSize: paletteSize,
                pattern: pattern
            )
        }
    }

    private static func uniqueURL(in folder: URL, base: String, ext: String) -> URL {
        var candidate = folder.appendingPathComponent("\(base).\(ext)")
        var n = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = folder.appendingPathComponent("\(base)-\(n).\(ext)")
            n += 1
        }
        return candidate
    }
}
