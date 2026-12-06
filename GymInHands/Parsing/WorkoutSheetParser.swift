import Foundation

/// Interpretação por regras: funciona em qualquer iPhone, sem IA.
struct WorkoutSheetParser {
    let matcher: FuzzyMatcher

    struct Result {
        var title: String?
        var blocks: [WorkoutBlock]
    }

    /// "3x15", "3 x 12", "3x15+12" e leituras ruins do OCR em letra de mão: "3XL5", "3xls", "3x1z", "3k12".
    static let seriesPattern = #"(?<![a-z0-9])([0-9sz])\s*[x×\*k]\s*([0-9lizosdbg|]{1,2})(?![a-z])(?:\s*[+/]\s*([0-9lizosdbg|]{1,2}))?"#

    /// "5'", "5’", "5 min", "10min".
    static let minutesPattern = #"(\d{1,3})\s*(?:['’´`"]|min)"#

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

            if Self.isCardio(folded) || Self.looksLikeTimedCardio(folded) {
                result.blocks.append(WorkoutBlock(kind: .cardio, durationMinutes: Self.minutes(in: folded), rawLine: line))
                continue
            }

            var body = folded
            var sets: Int?
            var reps: [Int] = []
            if let m = Rx.first(Self.seriesPattern, in: folded) {
                sets = Int(Self.fixDigits(m.groups[1] ?? ""))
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

            // Linha com letras suficientes vira bloco mesmo sem reconhecimento: melhor o usuário
            // corrigir na revisão do que o app sumir com um exercício da ficha.
            guard !items.isEmpty else { continue }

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

    /// Linha curta com tempo ("Afromico 5'") e sem séries: é aeróbico mesmo que a palavra venha ilegível.
    static func looksLikeTimedCardio(_ folded: String) -> Bool {
        guard Rx.first(minutesPattern, in: folded) != nil, Rx.first(seriesPattern, in: folded) == nil else { return false }
        let words = TextNormalizer.tokens(folded).filter { $0.contains(where: \.isLetter) && $0 != "min" }
        return words.count <= 2
    }

    static func minutes(in folded: String) -> Int? {
        let match = Rx.first(minutesPattern, in: folded) ?? Rx.first(#"(\d{1,3})"#, in: folded)
        guard let value = match?.groups[1] else { return nil }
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
            case "l", "i", "|": return "1"
            case "o": return "0"
            case "z", "d": return "2"
            case "s": return "5"
            case "b": return "6"
            case "g": return "9"
            default: return c
            }
        })
    }

    static func looksLikeName(_ folded: String) -> Bool {
        let tokens = TextNormalizer.tokens(folded)
        return (1...3).contains(tokens.count) && !folded.contains(where: \.isNumber)
    }
}
