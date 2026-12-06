import Foundation

/// Interpretação por regras: funciona em qualquer iPhone, sem IA.
struct WorkoutSheetParser {
    let matcher: FuzzyMatcher

    struct Result {
        var title: String?
        var blocks: [WorkoutBlock]
    }

    /// "3x15", "3 x 12", "3x15+12", "3XL5" (OCR leu o 1 como L).
    static let seriesPattern = #"(\d{1,2})\s*[x×\*]\s*([0-9lizos]{1,2})(?:\s*[+/]\s*([0-9lizos]{1,2}))?"#

    static let cardioWords: Set<String> = [
        "aerobico", "esteira", "bike", "bicicleta", "eliptico", "transport", "escada",
        "corrida", "caminhada", "aquecimento", "cardio"
    ]

    func parse(lines: [String]) -> Result {
        var result = Result(title: nil, blocks: [])

        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            let folded = TextNormalizer.fold(line)

            if Self.isCardio(folded) {
                result.blocks.append(WorkoutBlock(kind: .cardio, durationMinutes: Self.minutes(in: folded), rawLine: line))
                continue
            }

            var body = folded
            var sets: Int?
            var reps: [Int] = []
            if let m = Rx.first(Self.seriesPattern, in: folded) {
                sets = Int(m.groups[1] ?? "")
                reps = [m.groups[2], m.groups[3]].compactMap { $0 }.compactMap { Int(Self.fixDigits($0)) }
                body = (folded as NSString).replacingCharacters(in: m.range, with: " ")
            }

            let items = Self.splitExercises(body).map { part -> PlannedExercise in
                let r = matcher.match(part)
                return PlannedExercise(rawText: part, exerciseId: r.exerciseId, confidence: r.confidence)
            }
            let strongMatch = items.contains { $0.confidence >= 0.5 }

            // Primeira linha curta, sem números e sem exercício: nome do aluno/professor.
            if result.title == nil, result.blocks.isEmpty, sets == nil, !strongMatch, Self.looksLikeName(folded) {
                result.title = line.capitalized
                continue
            }

            guard !items.isEmpty, sets != nil || items.contains(where: { $0.exerciseId != nil }) else { continue }

            var block = WorkoutBlock(kind: items.count > 1 ? .superset : .single)
            block.exercises = items
            block.sets = sets ?? 3
            block.reps = reps
            block.rawLine = line
            result.blocks.append(block)
        }
        return result
    }

    static func isCardio(_ folded: String) -> Bool {
        TextNormalizer.tokens(folded).contains { token in
            cardioWords.contains(token) || (token.count >= 5 && FuzzyMatcher.similarity(token, "aerobico") >= 0.6)
        }
    }

    static func minutes(in folded: String) -> Int? {
        guard let m = Rx.first(#"(\d{1,3})"#, in: folded), let value = m.groups[1] else { return nil }
        return Int(value)
    }

    /// Separa exercícios ligados por "+". O OCR às vezes lê o "+" como "t" ou "f" soltos.
    static func splitExercises(_ text: String) -> [String] {
        let normalized = Rx.replace(#"\s[tf#]\s"#, in: " \(text) ", with: " + ")
        return normalized
            .split(whereSeparator: { $0 == "+" || $0 == "&" })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters)) }
            .filter { $0.filter(\.isLetter).count >= 3 }
    }

    static func fixDigits(_ text: String) -> String {
        String(text.map { c -> Character in
            switch c {
            case "l", "i": return "1"
            case "o": return "0"
            case "z": return "2"
            case "s": return "5"
            default: return c
            }
        })
    }

    static func looksLikeName(_ folded: String) -> Bool {
        let tokens = TextNormalizer.tokens(folded)
        return (1...3).contains(tokens.count) && !folded.contains(where: \.isNumber)
    }
}
