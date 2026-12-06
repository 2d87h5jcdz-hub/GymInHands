import Foundation

/// Junta OCR + regras + IA local e devolve um plano para o usuário revisar.
///
/// As regras definem a estrutura (uma linha da ficha = um bloco; nada é inventado).
/// A IA local só ajuda a desempatar trechos ambíguos, escolhendo entre poucas opções.
struct PlanBuilder {
    let catalog: ExerciseCatalog

    func build(from rawLines: [String]) async -> WorkoutPlan {
        let lines = rawLines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let text = lines.joined(separator: "\n")
        let matcher = FuzzyMatcher(catalog: catalog)

        let parsed = WorkoutSheetParser(matcher: matcher).parse(lines: lines)
        var blocks = parsed.blocks
        var usedLLM = false

        if OnDeviceLLM.isAvailable {
            for b in blocks.indices {
                for e in blocks[b].exercises.indices where blocks[b].exercises[e].needsReview {
                    let item = blocks[b].exercises[e]
                    let options = matcher.candidates(item.rawText, limit: 5).filter { $0.score >= 0.3 }
                    guard options.count > 1 else { continue }
                    let names = options.map { catalog.exercise(id: $0.id)?.name ?? $0.id }
                    if let choice = await OnDeviceLLM.choose(line: blocks[b].rawLine, fragment: item.rawText, options: names) {
                        blocks[b].exercises[e].exerciseId = options[choice].id
                        // Continua marcado para revisão, mas já sugere o exercício escolhido pela IA.
                        blocks[b].exercises[e].confidence = max(item.confidence, 0.5)
                        usedLLM = true
                    }
                }
            }
        }

        return WorkoutPlan(title: Self.title(parsed.title), blocks: blocks, sourceText: text,
                           engine: usedLLM ? .onDeviceLLM : .rules)
    }

    private static func title(_ name: String?) -> String {
        if let name, !name.isEmpty { return "Ficha – \(name)" }
        return "Treino de \(Date().formatted(date: .abbreviated, time: .omitted))"
    }
}
