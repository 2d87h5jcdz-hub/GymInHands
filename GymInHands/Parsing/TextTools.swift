import Foundation

enum TextNormalizer {
    static let stopwords: Set<String> = ["com", "de", "da", "do", "no", "na", "pela", "pelo", "a", "o", "e", "em", "para", "os", "as"]

    /// Minúsculas e sem acentos: "Elevação" -> "elevacao".
    static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pt_BR"))
            .lowercased()
    }

    /// Palavras sem pontuação e sem stopwords.
    static func tokens(_ text: String) -> [String] {
        var cleaned = ""
        for scalar in fold(text).unicodeScalars {
            cleaned.append(CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : " ")
        }
        var result: [String] = []
        for word in cleaned.split(separator: " ") {
            let token = String(word)
            if !stopwords.contains(token) { result.append(token) }
        }
        return result
    }
}

/// Abreviações comuns em fichas de academia.
enum Abbreviations {
    static let map: [String: String] = [
        "hbc": "halteres", "hlt": "halteres", "halt": "halteres", "halter": "halteres", "hbt": "halteres",
        "cad": "cadeira", "abt": "aberta", "alt": "alternada", "alter": "alternada",
        "unil": "unilateral", "uni": "unilateral", "inc": "inclinado", "incl": "inclinado",
        "dec": "declinado", "tri": "triceps", "bi": "biceps", "bic": "biceps", "abd": "abdominal",
        "elev": "elevacao", "desenv": "desenvolvimento", "dev": "desenvolvimento",
        "pux": "puxada", "rem": "remada", "ext": "extensora", "flex": "flexora",
        "agach": "agachamento", "pant": "panturrilha", "stp": "step", "45": "inclinado",
        "pp": "pegada pronada", "cross": "cross", "crucif": "crucifixo"
    ]

    /// Chaves de 3+ letras, em ordem fixa, para a busca aproximada.
    private static let fuzzyKeys: [String] = map.keys.filter { $0.count >= 3 && $0.allSatisfy(\.isLetter) }.sorted()

    static func expand(_ tokens: [String]) -> [String] {
        var result: [String] = []
        for token in tokens {
            let full = map[token] ?? fuzzyExpansion(token) ?? token
            for word in full.split(separator: " ") {
                result.append(String(word))
            }
        }
        return result
    }

    /// Abreviação lida com uma letra errada pelo OCR: "car" -> "cad", "ung" -> "uni", "abc" -> "hbc".
    private static func fuzzyExpansion(_ token: String) -> String? {
        guard (3...4).contains(token.count), token.allSatisfy(\.isLetter) else { return nil }
        let chars = Array(token)
        var found: [String] = []
        for key in fuzzyKeys where key.count == token.count {
            if FuzzyMatcher.levenshtein(chars, Array(key)) == 1, let value = map[key], !found.contains(value) {
                found.append(value)
            }
        }
        // Só expande quando não há ambiguidade ("abc" poderia ser "abd" ou "hbc").
        return found.count == 1 ? found[0] : nil
    }
}

struct RegexMatch {
    let range: NSRange
    let groups: [String?]
}

enum Rx {
    static func first(_ pattern: String, in text: String) -> RegexMatch? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let ns = text as NSString
        guard let m = re.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        let groups: [String?] = (0..<m.numberOfRanges).map { i in
            let r = m.range(at: i)
            return r.location == NSNotFound ? nil : ns.substring(with: r)
        }
        return RegexMatch(range: m.range, groups: groups)
    }

    static func replace(_ pattern: String, in text: String, with template: String) -> String {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return text }
        let range = NSRange(location: 0, length: (text as NSString).length)
        return re.stringByReplacingMatches(in: text, range: range, withTemplate: template)
    }
}
