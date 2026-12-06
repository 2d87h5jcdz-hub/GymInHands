import UIKit
import Vision

/// OCR no próprio aparelho (Vision), devolvendo o texto agrupado por linha da folha.
enum TextRecognizer {
    static func recognizeLines(in image: UIImage, customWords: [String]) async throws -> [String] {
        guard let cgImage = image.cgImage else { return [] }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)

        return try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["pt-BR"]
            request.usesLanguageCorrection = true
            request.customWords = customWords

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
            try handler.perform([request])
            return TextRecognizer.groupIntoLines(request.results ?? [])
        }.value
    }

    /// O Vision pode quebrar uma linha em pedaços (ex.: exercício à esquerda, "3x15" à direita).
    static func groupIntoLines(_ observations: [VNRecognizedTextObservation]) -> [String] {
        struct Piece { let text: String; let midY: CGFloat; let minX: CGFloat; let height: CGFloat }

        let pieces: [Piece] = observations.compactMap { obs in
            guard let text = obs.topCandidates(1).first?.string else { return nil }
            let box = obs.boundingBox
            return Piece(text: text, midY: box.midY, minX: box.minX, height: box.height)
        }
        .sorted { $0.midY > $1.midY } // Vision: origem embaixo, então Y maior = mais acima

        var lines: [[Piece]] = []
        for piece in pieces {
            if let last = lines.last, let ref = last.first,
               abs(ref.midY - piece.midY) < min(ref.height, piece.height) * 0.5 {
                lines[lines.count - 1].append(piece)
            } else {
                lines.append([piece])
            }
        }
        return lines.map { $0.sorted { $0.minX < $1.minX }.map(\.text).joined(separator: " ") }
    }
}

extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
