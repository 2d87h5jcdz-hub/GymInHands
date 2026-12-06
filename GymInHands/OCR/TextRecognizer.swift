import UIKit
import Vision

/// OCR no próprio aparelho (Vision), devolvendo o texto agrupado por linha da folha.
enum TextRecognizer {
    static func recognizeLines(in image: UIImage, catalog: ExerciseCatalog) async throws -> [String] {
        guard let cgImage = image.cgImage else { return [] }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        let customWords = catalog.vocabulary
        let vocabulary = OCRVocabulary(catalog: catalog)

        return try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["pt-BR"]
            request.usesLanguageCorrection = true
            request.customWords = customWords

            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)
            try handler.perform([request])
            return TextRecognizer.groupIntoLines(request.results ?? [], vocabulary: vocabulary)
        }.value
    }

    /// Agrupa os pedaços em linhas. Letra de mão costuma ser inclinada, então um pedaço entra na
    /// linha atual se sobrepuser verticalmente qualquer pedaço dela (não só o primeiro).
    static func groupIntoLines(_ observations: [VNRecognizedTextObservation], vocabulary: OCRVocabulary) -> [String] {
        struct Piece { let text: String; let minY: CGFloat; let maxY: CGFloat; let minX: CGFloat }

        var pieces: [Piece] = []
        for obs in observations {
            let candidates = obs.topCandidates(3).map(\.string)
            guard let text = vocabulary.bestCandidate(candidates) else { continue }
            let box = obs.boundingBox
            pieces.append(Piece(text: text, minY: box.minY, maxY: box.maxY, minX: box.minX))
        }
        // Vision: origem embaixo, então Y maior = mais acima na folha.
        pieces.sort { ($0.minY + $0.maxY) > ($1.minY + $1.maxY) }

        func overlaps(_ a: Piece, _ b: Piece) -> Bool {
            let overlap = min(a.maxY, b.maxY) - max(a.minY, b.minY)
            let smaller = min(a.maxY - a.minY, b.maxY - b.minY)
            return smaller > 0 && overlap / smaller >= 0.4
        }

        var lines: [[Piece]] = []
        for piece in pieces {
            if let last = lines.last, last.contains(where: { overlaps($0, piece) }) {
                lines[lines.count - 1].append(piece)
            } else {
                lines.append([piece])
            }
        }
        return lines.map { line in
            line.sorted { $0.minX < $1.minX }.map(\.text).joined(separator: " ")
        }
    }
}

/// Escolhe, entre as leituras alternativas do Vision, a que mais parece uma linha de ficha de treino.
struct OCRVocabulary: @unchecked Sendable {
    private let words: [[Character]]

    init(catalog: ExerciseCatalog) {
        var set = Set<String>()
        for exercise in catalog.exercises {
            let phrases: [String] = [exercise.name] + exercise.aliases
            for phrase in phrases {
                for token in TextNormalizer.tokens(phrase) where token.count >= 3 {
                    set.insert(token)
                }
            }
        }
        for key in Abbreviations.map.keys where key.count >= 3 {
            set.insert(key)
        }
        set.formUnion(WorkoutSheetParser.cardioWords)
        words = set.sorted().map { Array($0) }
    }

    func bestCandidate(_ candidates: [String]) -> String? {
        var bestText: String?
        var bestScore = -1.0
        for text in candidates {
            let s = score(text)
            if s > bestScore {
                bestScore = s
                bestText = text
            }
        }
        return bestText
    }

    func score(_ text: String) -> Double {
        let folded = TextNormalizer.fold(text)
        var total = 0.0
        for token in TextNormalizer.tokens(folded) where token.count >= 3 && token.contains(where: \.isLetter) {
            let chars = Array(token)
            var bestSim = 0.0
            for word in words {
                let maxLen = max(chars.count, word.count)
                guard abs(chars.count - word.count) <= maxLen / 2 else { continue }
                let sim = 1 - Double(FuzzyMatcher.levenshtein(chars, word)) / Double(maxLen)
                if sim > bestSim { bestSim = sim }
            }
            if bestSim >= 0.75 { total += bestSim }
        }
        if Rx.first(WorkoutSheetParser.seriesPattern, in: folded) != nil { total += 2 }
        if Rx.first(WorkoutSheetParser.minutesPattern, in: folded) != nil { total += 1 }
        return total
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
