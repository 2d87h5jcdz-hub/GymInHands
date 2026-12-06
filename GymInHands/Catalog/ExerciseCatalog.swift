import Foundation

final class ExerciseCatalog {
    static let shared = ExerciseCatalog()

    let exercises: [Exercise]
    private let byId: [String: Exercise]

    init(bundle: Bundle = .main) {
        if let url = bundle.url(forResource: "exercises", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let list = try? JSONDecoder().decode([Exercise].self, from: data) {
            exercises = list
        } else {
            exercises = []
        }
        byId = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func exercise(id: String?) -> Exercise? {
        guard let id else { return nil }
        return byId[id]
    }

    /// Palavras do catálogo passadas ao OCR para melhorar o reconhecimento.
    var vocabulary: [String] {
        let words = exercises
            .flatMap { [$0.name] + $0.aliases }
            .flatMap { $0.split(separator: " ").map(String.init) }
            .filter { $0.count > 3 }
        return Array(Set(words)).sorted()
    }
}
