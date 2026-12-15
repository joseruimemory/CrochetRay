import AppKit
import CrochetRayCore
import XCTest

final class CrochetEngineTests: XCTestCase {

    private func makeColorBlocksImage(width: Int, height: Int) throws -> URL {
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        for y in 0..<height {
            for x in 0..<width {
                let i = (y * width + x) * 4
                let qx = x < width / 2
                let qy = y < height / 2
                if qx && qy {
                    pixels[i] = 240; pixels[i + 1] = 232; pixels[i + 2] = 214 // Cru
                } else if !qx && qy {
                    pixels[i] = 194; pixels[i + 1] = 88; pixels[i + 2] = 58   // Terracota
                } else if qx && !qy {
                    pixels[i] = 34; pixels[i + 1] = 58; pixels[i + 2] = 104   // Azul Marinho
                } else {
                    pixels[i] = 74; pixels[i + 1] = 108; pixels[i + 2] = 66   // Verde Musgo
                }
                pixels[i + 3] = 255
            }
        }
        let cs = CGColorSpaceCreateDeviceRGB()
        let data = Data(pixels) as CFData
        let provider = try XCTUnwrap(CGDataProvider(data: data))
        let cg = try XCTUnwrap(CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: width * 4, space: cs,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        ))
        let rep = NSBitmapImageRep(cgImage: cg)
        let png = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("crochet-test-\(UUID().uuidString.prefix(8)).png")
        try png.write(to: url)
        return url
    }

    func testCrochetChartAndWrittenRecipe() throws {
        let src = try makeColorBlocksImage(width: 240, height: 180)
        let outDir = FileManager.default.temporaryDirectory.appendingPathComponent("crochet-out-\(UUID().uuidString.prefix(8))")
        try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: src); try? FileManager.default.removeItem(at: outDir) }

        let res = try CrochetEngine.zap(url: src, technique: .crochet, mode: .chart, gauge: .small, paletteSize: .tapestry5, outputDirectory: outDir)
        XCTAssertEqual(res.technique, .crochet)
        XCTAssertEqual(res.pattern.columns, 40)
        XCTAssertEqual(res.pattern.yarns.reduce(0) { $0 + $1.stitchCount }, res.pattern.totalStitches)
        let recipe = try String(contentsOf: try XCTUnwrap(res.recipeURL), encoding: .utf8)
        XCTAssertTrue(recipe.contains("RECEITA DE CROCHET"))
        XCTAssertTrue(recipe.contains("Carreira   1 (←):"))
        XCTAssertTrue(recipe.contains("Carreira   2 (→):"))
    }

    func testLoomWeavingChartRecipeAndTaffetaPreview() throws {
        let src = try makeColorBlocksImage(width: 220, height: 180)
        let outDir = FileManager.default.temporaryDirectory.appendingPathComponent("loom-out-\(UUID().uuidString.prefix(8))")
        try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: src); try? FileManager.default.removeItem(at: outDir) }

        let chartRes = try CrochetEngine.zap(url: src, technique: .loom, mode: .chart, gauge: .small, paletteSize: .tapestry5, outputDirectory: outDir)
        let recipe = try String(contentsOf: try XCTUnwrap(chartRes.recipeURL), encoding: .utf8)
        XCTAssertTrue(recipe.contains("PLANO DE TEAR"))
        XCTAssertTrue(recipe.contains("[URDIDURA]"))
        XCTAssertTrue(recipe.contains("Passada   1 (→):"))
        XCTAssertTrue(recipe.contains("Passada   2 (←):"))

        let previewRes = try CrochetEngine.zap(url: src, technique: .loom, mode: .textilePreview, gauge: .small, paletteSize: .tapestry5, outputDirectory: outDir)
        XCTAssertEqual(previewRes.outputURL.pathExtension, "jpg")
        XCTAssertTrue(FileManager.default.fileExists(atPath: previewRes.outputURL.path))
    }

    func testEmbroideryCrossStitchDMCCodesAndAidaPreview() throws {
        let src = try makeColorBlocksImage(width: 200, height: 200)
        let outDir = FileManager.default.temporaryDirectory.appendingPathComponent("emb-out-\(UUID().uuidString.prefix(8))")
        try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: src); try? FileManager.default.removeItem(at: outDir) }

        let chartRes = try CrochetEngine.zap(url: src, technique: .embroidery, mode: .chart, gauge: .small, paletteSize: .tapestry5, outputDirectory: outDir)
        let recipe = try String(contentsOf: try XCTUnwrap(chartRes.recipeURL), encoding: .utf8)
        XCTAssertTrue(recipe.contains("GUIA DE BORDADO (PONTO CRUZ)"))
        XCTAssertTrue(recipe.contains("DMC "))
        XCTAssertTrue(recipe.contains("Aida 14 ct"))
        XCTAssertTrue(recipe.contains("Centro:"))
        XCTAssertTrue(chartRes.pattern.yarns.allSatisfy { !$0.dmcCode.isEmpty })

        let previewRes = try CrochetEngine.zap(url: src, technique: .embroidery, mode: .textilePreview, gauge: .small, paletteSize: .filet, outputDirectory: outDir)
        XCTAssertEqual(previewRes.pattern.yarns.count, 2)
        XCTAssertTrue(FileManager.default.fileExists(atPath: previewRes.outputURL.path))
    }

    func testDespeckleRemovesSingleIsolatedStitch() {
        var rgba = [UInt8](repeating: 255, count: 25 * 4)
        for i in 0..<25 {
            rgba[i * 4] = 200; rgba[i * 4 + 1] = 40; rgba[i * 4 + 2] = 40
        }
        let mid = 12 * 4
        rgba[mid] = 20; rgba[mid + 1] = 40; rgba[mid + 2] = 220

        let pat = CrochetEngine.buildPattern(rgba: rgba, columns: 5, rows: 5, technique: .crochet, paletteSize: .tapestry5)
        XCTAssertEqual(pat.yarns.count, 1)
    }
}
