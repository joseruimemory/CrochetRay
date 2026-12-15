import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// MARK: - Modos, Malhas e Paletas de Novelo

public enum CrochetOutputMode: String, CaseIterable, Identifiable, Sendable {
    case chart
    case woolPreview

    public var id: String { rawValue }

    public var code: String {
        switch self {
        case .chart: return "01"
        case .woolPreview: return "02"
        }
    }

    public var title: String {
        switch self {
        case .chart: return "Grelha"
        case .woolPreview: return "Malha"
        }
    }

    public var shortSpec: String {
        switch self {
        case .chart: return "Gráfico numerado + símbolos + receita (.txt)"
        case .woolPreview: return "Simulação realista em ponto baixo de lã (JPG)"
        }
    }

    public var fileExtension: String {
        switch self {
        case .chart: return "png"
        case .woolPreview: return "jpg"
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

    public var subtitle: String {
        switch self {
        case .small: return "Pequeno ~22cm"
        case .medium: return "Médio ~35cm"
        case .large: return "Grande ~53cm"
        }
    }

    public var targetColumns: Int {
        switch self {
        case .small: return 40
        case .medium: return 64
        case .large: return 96
        }
    }

    public var sonicPitchMultiplier: Double {
        switch self {
        case .small: return 1.16
        case .medium: return 1.00
        case .large: return 0.85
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

    public var next: CrochetPaletteSize {
        switch self {
        case .filet: return .tapestry5
        case .tapestry5: return .tapestry8
        case .tapestry8: return .filet
        }
    }
}

// MARK: - Modelos de Novelo e Padrão

public struct YarnColor: Sendable, Equatable {
    public let index: Int
    public let r: UInt8
    public let g: UInt8
    public let b: UInt8
    public let name: String
    public let symbol: String
    public let stitchCount: Int

    public var hex: String {
        String(format: "#%02X%02X%02X", r, g, b)
    }

    /// Luminância relativa (0...1) para contraste automático dos símbolos.
    public var luminance: Double {
        (0.2126 * Double(r) + 0.7152 * Double(g) + 0.0722 * Double(b)) / 255.0
    }

    /// Estimativa de fio necessário em metros (~2,8 cm por ponto baixo em fio DK / agulha 4 mm, +10% margem).
    public var estimatedMeters: Int {
        max(1, Int((Double(stitchCount) * 0.028 * 1.10).rounded(.up)))
    }
}

public struct CrochetPattern: Sendable {
    public let columns: Int
    public let rows: Int
    /// Índices de cor por linha de cima para baixo (`y = 0` topo, `y = rows - 1` Carreira 1 em baixo).
    public let grid: [Int]
    public let yarns: [YarnColor]
    public let isFilet: Bool

    public var totalStitches: Int { columns * rows }

    /// Largura aproximada em centímetros (fio DK / agulha 4,0 mm ≈ 0,55 cm por ponto).
    public var approxWidthCm: Int { max(5, Int((Double(columns) * 0.55).rounded())) }
    public var approxHeightCm: Int { max(5, Int((Double(rows) * 0.55).rounded())) }
}

public struct CrochetResult: Sendable {
    public let outputURL: URL
    public let recipeURL: URL?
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
            return "Falha ao gravar o padrão de crochet"
        }
    }
}

// MARK: - Motor de Crochet (Quantização, Despeckle, Gráfico, Receita e Lã)

public enum CrochetEngine {

    private static let symbols: [String] = ["○", "▲", "■", "×", "●", "+", "◆", "–"]

    /// Nomes reais de lã em português (correspondência perceptual por distância RGB ponderada).
    private static let namedYarns: [(name: String, r: Int, g: Int, b: Int)] = [
        ("Branco Neve", 246, 245, 242),
        ("Cru", 238, 230, 212),
        ("Marfim", 242, 236, 222),
        ("Bege Areia", 214, 194, 162),
        ("Camelo", 184, 146, 98),
        ("Castanho Mel", 150, 102, 58),
        ("Castanho Chocolate", 84, 52, 36),
        ("Café", 52, 36, 28),
        ("Preto", 24, 24, 26),
        ("Carvão", 58, 60, 64),
        ("Cinza Ardósia", 104, 108, 114),
        ("Cinza Pedra", 154, 156, 154),
        ("Cinza Pérola", 204, 204, 200),
        ("Vermelho Cereja", 190, 38, 44),
        ("Bordeaux", 118, 28, 44),
        ("Terracota", 194, 92, 62),
        ("Ferrugem", 156, 66, 38),
        ("Laranja Abóbora", 224, 122, 48),
        ("Coral", 232, 124, 104),
        ("Salmão", 236, 162, 142),
        ("Rosa Velho", 194, 124, 134),
        ("Rosa Pó", 234, 194, 198),
        ("Magenta", 174, 48, 108),
        ("Ameixa", 104, 44, 86),
        ("Lavanda", 168, 152, 202),
        ("Amarelo Sol", 236, 198, 62),
        ("Mostarda", 202, 154, 48),
        ("Ocre", 178, 128, 52),
        ("Verde Menta", 148, 202, 174),
        ("Verde Sálvia", 136, 158, 132),
        ("Verde Azeitona", 114, 122, 62),
        ("Verde Musgo", 74, 102, 62),
        ("Verde Garrafa", 32, 74, 54),
        ("Azul Celeste", 146, 190, 224),
        ("Azul Gelo", 196, 216, 232),
        ("Azul Ganga", 78, 114, 156),
        ("Azul Petróleo", 38, 104, 118),
        ("Azul Cobalto", 44, 84, 168),
        ("Azul Marinho", 30, 48, 86),
        ("Azul Noite", 24, 32, 54)
    ]

    private static func nearestYarnName(r: UInt8, g: UInt8, b: UInt8, used: inout Set<String>) -> String {
        let ir = Int(r), ig = Int(g), ib = Int(b)
        var bestName = "Fio"
        var bestDist = Int.max
        for item in namedYarns {
            let dr = ir - item.r
            let dg = ig - item.g
            let db = ib - item.b
            // Distância perceptual ponderada (redmean)
            let rMean = (ir + item.r) / 2
            let d = (((512 + rMean) * dr * dr) >> 8) + 4 * dg * dg + (((767 - rMean) * db * db) >> 8)
            if d < bestDist {
                bestDist = d
                bestName = item.name
            }
        }
        if !used.contains(bestName) {
            used.insert(bestName)
            return bestName
        }
        var n = 2
        while used.contains("\(bestName) \(n)") { n += 1 }
        let numbered = "\(bestName) \(n)"
        used.insert(numbered)
        return numbered
    }

    @inline(__always)
    private static func colorDistSq(_ r1: Double, _ g1: Double, _ b1: Double, _ r2: Double, _ g2: Double, _ b2: Double) -> Double {
        let rMean = (r1 + r2) * 0.5
        let dr = r1 - r2
        let dg = g1 - g2
        let db = b1 - b2
        return (2.0 + rMean / 256.0) * dr * dr + 4.0 * dg * dg + (2.0 + (255.0 - rMean) / 256.0) * db * db
    }

    // MARK: - Passo 1: Gerar Padrão de Crochet a partir de uma Imagem

    public static func analyze(
        url: URL,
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
        // Ponto baixo tem relação de aspecto próxima de 1:1 (ligeiramente mais largo que alto ~0.95)
        let rows = max(12, min(140, Int((Double(cols) * aspect * 0.96).rounded())))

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

        return buildPattern(rgba: pixels, columns: cols, rows: rows, paletteSize: paletteSize)
    }

    /// Constrói o padrão quantizado + limpo directamente de um buffer RGBA `(columns × rows)`.
    public static func buildPattern(
        rgba: [UInt8],
        columns: Int,
        rows: Int,
        paletteSize: CrochetPaletteSize
    ) -> CrochetPattern {
        let total = columns * rows
        if paletteSize == .filet {
            return buildFiletPattern(rgba: rgba, columns: columns, rows: rows)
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

        // Inicialização determinística tipo K-Means++ (primeiro centróide = píxel mais claro, restantes = mais distantes)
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

        // Limpeza de pontos isolados (despeckle crochet-friendly: 0 vizinhos ortogonais da mesma cor → absorve vizinho dominante)
        labels = despeckle(grid: labels, columns: columns, rows: rows)

        // Ordenar cores utilizadas da mais clara para a mais escura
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
            let name = nearestYarnName(r: r, g: g, b: b, used: &usedNames)
            let sym = symbols[newIdx % symbols.count]
            yarns.append(YarnColor(index: newIdx, r: r, g: g, b: b, name: name, symbol: sym, stitchCount: finalCounts[newIdx]))
        }

        return CrochetPattern(columns: columns, rows: rows, grid: finalGrid, yarns: yarns, isFilet: false)
    }

    private static func buildFiletPattern(rgba: [UInt8], columns: Int, rows: Int) -> CrochetPattern {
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
        // Limiar automático de Otsu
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
        let yarns: [YarnColor] = [
            YarnColor(index: 0, r: 244, g: 239, b: 228, name: "Cru (Malha Aberta)", symbol: "○", stitchCount: c0),
            YarnColor(index: 1, r: 34, g: 41, b: 56, name: "Azul Noite (Cheio)", symbol: "■", stitchCount: c1)
        ]
        return CrochetPattern(columns: columns, rows: rows, grid: labels, yarns: yarns, isFilet: true)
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
                    // Substitui ponto solitário pela cor vizinha mais frequente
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

    // MARK: - Passo 2: Receita Escrita Carreira-a-Carreira (.txt)

    public static func renderWrittenRecipe(pattern: CrochetPattern, sourceName: String) -> String {
        var lines: [String] = []
        lines.append("CROCHET RAY · RECEITA DE TRABALHO")
        lines.append(String(repeating: "=", count: 56))
        lines.append("Imagem:     \(sourceName)")
        lines.append("Técnica:    \(pattern.isFilet ? "Filet Crochet (quadrados abertos e cheios)" : "Tapestry Crochet / Ponto Baixo (ou C2C)")")
        lines.append("Malha:      \(pattern.columns) pontos × \(pattern.rows) carreiras (\(pattern.totalStitches) pontos no total)")
        lines.append("Dimensão:   ~\(pattern.approxWidthCm) × \(pattern.approxHeightCm) cm (referência: fio DK, agulha 4,0 mm)")
        lines.append("")
        lines.append("NOVELOS NECESSÁRIOS (estimativa +10% margem)")
        lines.append(String(repeating: "-", count: 56))
        for y in pattern.yarns {
            let pct = Double(y.stitchCount) * 100.0 / max(1.0, Double(pattern.totalStitches))
            let pctStr = String(format: "%.1f%%", pct)
            lines.append("  [\(y.symbol)] \(y.name) (\(y.hex)) — \(y.stitchCount) pts (\(pctStr)) · ~\(y.estimatedMeters) m")
        }
        lines.append("")
        lines.append("INSTRUÇÕES CARREIRA A CARREIRA")
        lines.append("Lê de baixo para cima: Carreira 1 é a base.")
        lines.append("Carreiras ímpares (direito):  ← da direita para a esquerda.")
        lines.append("Carreiras pares   (avesso):   → da esquerda para a direita.")
        lines.append(String(repeating: "-", count: 56))

        for rowNum in 1...pattern.rows {
            let gridY = pattern.rows - rowNum
            let rightToLeft = (rowNum % 2 == 1)
            let arrow = rightToLeft ? "←" : "→"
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

            let summary = runs.map { run -> String in
                let name = pattern.yarns[run.colorIdx].name
                return "\(run.count)× \(name)"
            }.joined(separator: ", ")

            let rowLabel = String(format: "Carreira %3d (%@):", rowNum, arrow)
            lines.append("\(rowLabel) \(summary)")
        }

        lines.append("")
        lines.append("Gerado com Crochet Ray (Arsenal Ray Guns · Mk.IX)")
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - Passo 3: Renderizar Gráfico Imprimível (01 GRELHA)

    public static func renderChartImage(pattern: CrochetPattern, title: String) throws -> CGImage {
        let cols = pattern.columns
        let rows = pattern.rows
        // Célula confortável para impressão nítida (~18–26 px por ponto)
        let cell: CGFloat = cols <= 44 ? 26 : (cols <= 70 ? 22 : 17)
        let padLeft: CGFloat = 56
        let padRight: CGFloat = 56
        let padTop: CGFloat = 88
        let legendCols = 2
        let legendRows = max(1, Int(ceil(Double(pattern.yarns.count) / Double(legendCols))))
        let legendRowH: CGFloat = 34
        let padBottom: CGFloat = 68 + CGFloat(legendRows) * legendRowH + 28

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

        // Coordenadas com origem no topo-esquerda para desenho tipográfico limpo
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)

        // Papel creme mineral
        ctx.setFillColor(CGColor(srgbRed: 0.980, green: 0.973, blue: 0.953, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

        let inkColor = NSColor(srgbRed: 0.14, green: 0.14, blue: 0.13, alpha: 1.0)
        let mutedColor = NSColor(srgbRed: 0.42, green: 0.41, blue: 0.39, alpha: 1.0)

        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: true)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsCtx

        // Cabeçalho
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 16, weight: .bold),
            .foregroundColor: inkColor
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 11, weight: .medium),
            .foregroundColor: mutedColor
        ]
        let headTitle = "CROCHET RAY · \(title.uppercased())" as NSString
        headTitle.draw(at: NSPoint(x: padLeft, y: 22), withAttributes: titleAttrs)

        let modeTag = pattern.isFilet ? "FILET CROCHET" : "TAPESTRY / PONTO BAIXO"
        let headSub = "\(cols) × \(rows) PTS · \(pattern.yarns.count) NOVELOS · \(modeTag) · ~\(pattern.approxWidthCm)×\(pattern.approxHeightCm) CM · CARREIRA 1 EM BAIXO" as NSString
        headSub.draw(at: NSPoint(x: padLeft, y: 46), withAttributes: subAttrs)

        // Preencher células + símbolos vectoriais nítidos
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

                // Símbolo geométrico de alto contraste dentro de cada ponto
                let darkInk = yarn.luminance > 0.46
                let symColor = darkInk
                    ? CGColor(srgbRed: 0.12, green: 0.12, blue: 0.12, alpha: 0.62)
                    : CGColor(srgbRed: 0.98, green: 0.97, blue: 0.95, alpha: 0.72)
                drawSymbol(index: yarn.index, isFilet: pattern.isFilet, in: rect, color: symColor, ctx: ctx)
            }
        }

        // Linhas da grelha (1 pt fino, 5 pts médio, 10 pts forte)
        for x in 0...cols {
            let px = padLeft + CGFloat(x) * cell
            let fromRight = cols - x
            let isTen = (x == 0 || x == cols || fromRight % 10 == 0)
            let isFive = (!isTen && fromRight % 5 == 0)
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
            let fromBottom = rows - y
            let isTen = (y == 0 || y == rows || fromBottom % 10 == 0)
            let isFive = (!isTen && fromBottom % 5 == 0)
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

        // Numeração das carreiras (esquerda e direita · Carreira 1 em baixo!)
        let numAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: max(9, min(11, cell * 0.52)), weight: .semibold),
            .foregroundColor: mutedColor
        ]
        let numBoldAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: max(9, min(11, cell * 0.52)), weight: .bold),
            .foregroundColor: inkColor
        ]
        for rowNum in 1...rows where rowNum == 1 || rowNum == rows || rowNum % 5 == 0 {
            let gridY = rows - rowNum
            let cy = padTop + CGFloat(gridY) * cell + cell * 0.5
            let label = "\(rowNum)" as NSString
            let attrs = (rowNum == 1 || rowNum % 10 == 0) ? numBoldAttrs : numAttrs
            let sz = label.size(withAttributes: attrs)
            label.draw(at: NSPoint(x: padLeft - sz.width - 10, y: cy - sz.height * 0.5), withAttributes: attrs)
            label.draw(at: NSPoint(x: padLeft + gridW + 10, y: cy - sz.height * 0.5), withAttributes: attrs)
        }

        // Numeração das colunas (topo e base, 1 na direita ou esquerda — numeradas da esquerda 1...cols)
        for colNum in 1...cols where colNum == 1 || colNum == cols || colNum % 5 == 0 {
            let cx = padLeft + CGFloat(colNum - 1) * cell + cell * 0.5
            let label = "\(colNum)" as NSString
            let attrs = (colNum == 1 || colNum % 10 == 0) ? numBoldAttrs : numAttrs
            let sz = label.size(withAttributes: attrs)
            label.draw(at: NSPoint(x: cx - sz.width * 0.5, y: padTop - sz.height - 6), withAttributes: attrs)
            label.draw(at: NSPoint(x: cx - sz.width * 0.5, y: padTop + gridH + 7), withAttributes: attrs)
        }

        // Legenda de Novelos
        let legendTop = padTop + gridH + 42
        let legHead = "LEGENDA DE NOVELOS · PONTOS E ESTIMATIVA DE FIO (DK / 4,0 MM)" as NSString
        legHead.draw(at: NSPoint(x: padLeft, y: legendTop), withAttributes: subAttrs)

        let colSpan = max(280, gridW / CGFloat(legendCols))
        let nameAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: inkColor
        ]
        let metaAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 10.5, weight: .regular),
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
            drawSymbol(index: yarn.index, isFilet: pattern.isFilet, in: swatch, color: symColor, ctx: ctx)

            (yarn.name as NSString).draw(at: NSPoint(x: lx + 30, y: ly - 1), withAttributes: nameAttrs)
            let meta = "\(yarn.hex) · \(yarn.stitchCount) pts · ~\(yarn.estimatedMeters) m" as NSString
            meta.draw(at: NSPoint(x: lx + 30, y: ly + 13), withAttributes: metaAttrs)
        }

        NSGraphicsContext.restoreGraphicsState()

        guard let out = ctx.makeImage() else { throw CrochetError.encodingFailed }
        return out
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
                // Quadrado aberto (malha vazia)
                ctx.stroke(CGRect(x: cx - r * 0.85, y: cy - r * 0.85, width: r * 1.7, height: r * 1.7))
            } else {
                // Quadrado cheio (ponto alto cheio)
                ctx.fill(CGRect(x: cx - r * 0.85, y: cy - r * 0.85, width: r * 1.7, height: r * 1.7))
            }
            ctx.restoreGState()
            return
        }

        switch index % 8 {
        case 0: // Círculo aberto
            ctx.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        case 1: // Triângulo
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx, y: cy - r))
            ctx.addLine(to: CGPoint(x: cx + r, y: cy + r * 0.85))
            ctx.addLine(to: CGPoint(x: cx - r, y: cy + r * 0.85))
            ctx.closePath()
            ctx.fillPath()
        case 2: // Quadrado cheio
            ctx.fill(CGRect(x: cx - r * 0.85, y: cy - r * 0.85, width: r * 1.7, height: r * 1.7))
        case 3: // Cruz diagonal ×
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx - r, y: cy - r)); ctx.addLine(to: CGPoint(x: cx + r, y: cy + r))
            ctx.move(to: CGPoint(x: cx + r, y: cy - r)); ctx.addLine(to: CGPoint(x: cx - r, y: cy + r))
            ctx.strokePath()
        case 4: // Ponto cheio ●
            ctx.fillEllipse(in: CGRect(x: cx - r * 0.9, y: cy - r * 0.9, width: r * 1.8, height: r * 1.8))
        case 5: // Mais +
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx - r, y: cy)); ctx.addLine(to: CGPoint(x: cx + r, y: cy))
            ctx.move(to: CGPoint(x: cx, y: cy - r)); ctx.addLine(to: CGPoint(x: cx, y: cy + r))
            ctx.strokePath()
        case 6: // Losango ◆
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx, y: cy - r * 1.05))
            ctx.addLine(to: CGPoint(x: cx + r * 1.05, y: cy))
            ctx.addLine(to: CGPoint(x: cx, y: cy + r * 1.05))
            ctx.addLine(to: CGPoint(x: cx - r * 1.05, y: cy))
            ctx.closePath()
            ctx.fillPath()
        default: // Barra horizontal –
            ctx.beginPath()
            ctx.move(to: CGPoint(x: cx - r, y: cy)); ctx.addLine(to: CGPoint(x: cx + r, y: cy))
            ctx.strokePath()
        }
        ctx.restoreGState()
    }

    // MARK: - Passo 4: Simulação Realista em Malha de Lã (02 MALHA)

    public static func renderWoolPreviewImage(pattern: CrochetPattern) throws -> CGImage {
        let cols = pattern.columns
        let rows = pattern.rows
        let tile = cols <= 48 ? 22 : (cols <= 72 ? 18 : 14)
        let width = cols * tile
        let height = rows * tile

        var out = [UInt8](repeating: 255, count: width * height * 4)

        // Pré-calcula máscara de iluminação de 1 ponto baixo (laçada V + barra horizontal no topo + sulco de sombra)
        var shadeMap = [Double](repeating: 1.0, count: tile * tile)
        var plyHighlight = [Double](repeating: 0.0, count: tile * tile)
        for ty in 0..<tile {
            let v = (Double(ty) + 0.5) / Double(tile) // 0 topo ... 1 fundo
            for tx in 0..<tile {
                let u = (Double(tx) + 0.5) / Double(tile) // 0 esq ... 1 dir

                // Duas pernas inclinadas do ponto baixo em "V"
                let dLeft = abs((u - 0.30) - (v - 0.58) * 0.24)
                let dRight = abs((u - 0.70) + (v - 0.58) * 0.24)
                let legL = exp(-pow(dLeft / 0.16, 2.0)) * (v > 0.22 ? 1.0 : 0.35)
                let legR = exp(-pow(dRight / 0.16, 2.0)) * (v > 0.22 ? 1.0 : 0.35)
                // Barra superior (laçada da carreira)
                let topLoop = exp(-pow((v - 0.19) / 0.12, 2.0)) * (1.0 - 0.35 * abs(u - 0.5))

                let threadHeight = min(1.0, max(topLoop * 0.92, max(legL, legR)))

                // Torção subtil dos fios da lã ao longo da diagonal
                let twist = 0.07 * sin((u * 14.0 + v * 10.0) * .pi)
                // Iluminação direccional suave de cima-esquerda + cavidade escura nos intervalos
                let lightBias = (0.5 - v) * 0.14 + (0.5 - u) * 0.06
                let cavity = 0.56 + 0.48 * threadHeight
                shadeMap[ty * tile + tx] = max(0.32, min(1.18, cavity + lightBias + twist * threadHeight))
                plyHighlight[ty * tile + tx] = max(0.0, (threadHeight - 0.72) * 32.0) * (1.0 + twist * 2.0)
            }
        }

        // Renderiza cada ponto com ligeira variação orgânica de tensão de fio
        var seed: UInt32 = 0xC0C4_E719
        @inline(__always) func nextJitter() -> Double {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return (Double(seed >> 16) / 65535.0 - 0.5) * 0.055
        }

        for row in 0..<rows {
            // Ligeiro desfasamento alternado em carreiras pares (ida e volta do crochet!)
            let rowShift = (row % 2 == 1) ? 1 : 0
            for col in 0..<cols {
                let yarn = pattern.yarns[pattern.grid[row * cols + col]]
                let baseR = Double(yarn.r)
                let baseG = Double(yarn.g)
                let baseB = Double(yarn.b)
                let stitchVar = 1.0 + nextJitter()

                // Em Filet Crochet, malha aberta (index 0) tem centro mais vazado e fino
                let isOpenFilet = pattern.isFilet && yarn.index == 0

                for ty in 0..<tile {
                    let py = row * tile + ty
                    let rowOff = py * width
                    for tx in 0..<tile {
                        let px = col * tile + tx
                        let sx = (tx + rowShift) % tile
                        var sh = shadeMap[ty * tile + sx] * stitchVar
                        var sp = plyHighlight[ty * tile + sx]

                        if isOpenFilet {
                            let dx = abs((Double(tx) + 0.5) / Double(tile) - 0.5)
                            let dy = abs((Double(ty) + 0.5) / Double(tile) - 0.5)
                            if dx < 0.24 && dy < 0.24 {
                                // Fundo de sombra do «buraco» da renda filet
                                sh *= 0.76
                                sp = 0
                            }
                        }

                        let oi = (rowOff + px) * 4
                        out[oi]     = UInt8(max(0, min(255, Int((baseR * sh + sp).rounded()))))
                        out[oi + 1] = UInt8(max(0, min(255, Int((baseG * sh + sp).rounded()))))
                        out[oi + 2] = UInt8(max(0, min(255, Int((baseB * sh + sp).rounded()))))
                        out[oi + 3] = 255
                    }
                }
            }
        }

        let cs = CGColorSpaceCreateDeviceRGB()
        let data = Data(out) as CFData
        guard let provider = CGDataProvider(data: data),
              let cg = CGImage(
                width: width,
                height: height,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: width * 4,
                space: cs,
                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                provider: provider,
                decode: nil,
                shouldInterpolate: true,
                intent: .defaultIntent
              ) else {
            throw CrochetError.encodingFailed
        }
        return cg
    }

    // MARK: - Passo 5: Zap Completo (Exportação PNG/JPG + Receita TXT)

    public static func zap(
        url: URL,
        mode: CrochetOutputMode,
        gauge: CrochetGauge,
        paletteSize: CrochetPaletteSize,
        outputDirectory: URL? = nil
    ) throws -> CrochetResult {
        let pattern = try analyze(url: url, gauge: gauge, paletteSize: paletteSize)
        let folder = outputDirectory ?? url.deletingLastPathComponent()
        let stem = url.deletingPathExtension().lastPathComponent
        let modeSlug = mode == .chart ? "grelha" : "malha"
        let baseName = "\(stem)-crochet-\(modeSlug)-\(gauge.targetColumns)pts-\(paletteSize.rawValue)c"
        let dest = uniqueURL(in: folder, base: baseName, ext: mode.fileExtension)

        switch mode {
        case .chart:
            let cg = try renderChartImage(pattern: pattern, title: stem)
            let rep = NSBitmapImageRep(cgImage: cg)
            guard let png = rep.representation(using: .png, properties: [:]) else {
                throw CrochetError.encodingFailed
            }
            try png.write(to: dest, options: .atomic)

            // Receita escrita carreira-a-carreira lado a lado com o gráfico
            let recipeDest = uniqueURL(in: folder, base: "\(stem)-crochet-receita-\(gauge.targetColumns)pts-\(paletteSize.rawValue)c", ext: "txt")
            let recipeText = renderWrittenRecipe(pattern: pattern, sourceName: url.lastPathComponent)
            try recipeText.write(to: recipeDest, atomically: true, encoding: .utf8)

            return CrochetResult(
                outputURL: dest,
                recipeURL: recipeDest,
                mode: mode,
                gauge: gauge,
                paletteSize: paletteSize,
                pattern: pattern
            )

        case .woolPreview:
            let cg = try renderWoolPreviewImage(pattern: pattern)
            let rep = NSBitmapImageRep(cgImage: cg)
            guard let jpg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92]) else {
                throw CrochetError.encodingFailed
            }
            try jpg.write(to: dest, options: .atomic)

            return CrochetResult(
                outputURL: dest,
                recipeURL: nil,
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
