import Foundation

struct MatchResult {
    let exerciseId: String?
    let confidence: Double
}

/// Liga um texto lido (com erros de OCR e abreviações) ao exercício mais próximo do catálogo.
struct FuzzyMatcher {
    private let index: [(id: String, tokens: [String])]

    init(catalog: ExerciseCatalog) {
        var entries: [(id: String, tokens: [String])] = []
        for exercise in catalog.exercises {
            let phrases: [String] = [exercise.name] + exercise.aliases
            for phrase in phrases {
                entries.append((id: exercise.id, tokens: Abbreviations.expand(TextNormalizer.tokens(phrase))))
            }
        }
        index = entries
    }

    func match(_ text: String) -> MatchResult {
        let input = Abbreviations.expand(TextNormalizer.tokens(text))
            .filter { !$0.allSatisfy(\.isNumber) }
        guard !input.isEmpty else { return MatchResult(exerciseId: nil, confidence: 0) }

        var bestId: String?
        var bestScore = 0.0
        for entry in index {
            let s = Self.score(input: input, alias: entry.tokens)
            if s > bestScore {
                bestScore = s
                bestId = entry.id
            }
        }
        guard bestScore >= 0.4 else { return MatchResult(exerciseId: nil, confidence: bestScore) }
        return MatchResult(exerciseId: bestId, confidence: bestScore)
    }

    /// 70% do peso: quanto do nome do catálogo aparece no texto; 30%: quanto do texto é explicado pelo nome.
    static func score(input: [String], alias: [String]) -> Double {
        guard !alias.isEmpty, !input.isEmpty else { return 0 }
        func best(_ token: String, in list: [String]) -> Double {
            let s = list.map { similarity(token, $0) }.max() ?? 0
            return s >= 0.6 ? s : 0
        }
        let recall = alias.map { best($0, in: input) }.reduce(0, +) / Double(alias.count)
        let precision = input.map { best($0, in: alias) }.reduce(0, +) / Double(input.count)
        return 0.7 * recall + 0.3 * precision
    }

    static func similarity(_ lhs: String, _ rhs: String) -> Double {
        if lhs == rhs { return 1 }
        let a = Array(lhs), b = Array(rhs)
        let (short, long) = a.count <= b.count ? (a, b) : (b, a)
        if short.count >= 3, long.starts(with: short) { return 0.85 }
        let maxLen = max(a.count, b.count)
        guard maxLen > 0 else { return 1 }
        return 1 - Double(levenshtein(a, b)) / Double(maxLen)
    }

    static func levenshtein(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var prev = Array(0...b.count)
        var cur = [Int](repeating: 0, count: b.count + 1)
        for i in 1...a.count {
            cur[0] = i
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
            }
            swap(&prev, &cur)
        }
        return prev[b.count]
    }
}
