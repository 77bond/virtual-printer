import AppKit
import ImageIO
import PDFKit
import UniformTypeIdentifiers

enum PDFLongImageConverter {
    enum ConversionError: LocalizedError {
        case noPages
        case documentTooLong
        case canvasCreationFailed
        case encodingFailed
        case writeFailed

        var errorDescription: String? {
            switch self {
            case .noPages:
                return L10n.text("No readable pages were found in the PDF.")
            case .documentTooLong:
                return L10n.text("The PDF is too long to convert into one PNG.")
            case .canvasCreationFailed:
                return L10n.text("Could not create the PNG canvas.")
            case .encodingFailed:
                return L10n.text("Could not encode the PNG.")
            case .writeFailed:
                return L10n.text("Could not finish writing the PNG.")
            }
        }
    }

    private struct PageInfo {
        let page: PDFPage
        let bounds: CGRect
    }

    static func convert(pdfURL: URL, outputURL: URL) throws {
        guard let document = PDFDocument(url: pdfURL), document.pageCount > 0 else {
            throw ConversionError.noPages
        }

        let pages: [PageInfo] = (0..<document.pageCount).compactMap { index in
            guard let page = document.page(at: index) else { return nil }
            let bounds = page.bounds(for: .mediaBox)
            guard bounds.width > 0, bounds.height > 0 else { return nil }
            return PageInfo(page: page, bounds: bounds)
        }
        guard !pages.isEmpty else { throw ConversionError.noPages }

        let maxWidthPoints = pages.map(\.bounds.width).max() ?? 1
        let totalHeightPoints = pages.reduce(CGFloat.zero) { $0 + $1.bounds.height }
        let preferredScale: CGFloat = 2
        let widthScale = 4096 / maxWidthPoints
        let heightScale = 30_000 / totalHeightPoints
        let pixelScale = sqrt(80_000_000 / (maxWidthPoints * totalHeightPoints))
        let scale = min(preferredScale, widthScale, heightScale, pixelScale)
        guard scale >= 0.1 else { throw ConversionError.documentTooLong }

        let outputWidth = max(1, Int(ceil(maxWidthPoints * scale)))
        let pageHeights = pages.map { max(1, Int(ceil($0.bounds.height * scale))) }
        let outputHeight = pageHeights.reduce(0, +)

        guard outputWidth <= 4096,
              outputHeight <= 30_000,
              outputWidth * outputHeight <= 80_000_000,
              let context = CGContext(
                data: nil,
                width: outputWidth,
                height: outputHeight,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
            throw ConversionError.canvasCreationFailed
        }

        context.setFillColor(NSColor.white.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: outputWidth, height: outputHeight))
        context.interpolationQuality = .high

        var top = outputHeight
        for (pageInfo, pageHeight) in zip(pages, pageHeights) {
            top -= pageHeight
            let pageWidth = max(1, Int(ceil(pageInfo.bounds.width * scale)))
            let x = (outputWidth - pageWidth) / 2

            context.saveGState()
            context.translateBy(x: CGFloat(x), y: CGFloat(top))
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: -pageInfo.bounds.minX, y: -pageInfo.bounds.minY)
            pageInfo.page.draw(with: .mediaBox, to: context)
            context.restoreGState()
        }

        guard let image = context.makeImage() else {
            throw ConversionError.encodingFailed
        }
        guard let destination = CGImageDestinationCreateWithURL(
            outputURL as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw ConversionError.encodingFailed
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            try? FileManager.default.removeItem(at: outputURL)
            throw ConversionError.writeFailed
        }
    }
}
