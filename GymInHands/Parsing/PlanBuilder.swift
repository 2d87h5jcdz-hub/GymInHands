import Foundation

/// Junta OCR + IA local + regras e devolve um plano para o usuário revisar.
struct PlanBuilder {
    let catalog: ExerciseCatalog

    func build(from rawLines: [String]) async -> WorkoutPlan {
        let lines = rawLines
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let text = lines.joined(separator: "\n")
        let matcher = FuzzyMatcher(catalog: catalog)

        // Regras sempre rodam (rápido) e servem de referência para validar a IA.
        let rules = WorkoutSheetParser(matcher: matcher).parse(lines: lines)
        let rulesMatched = Self.matchedCount(rules.blocks)

        if OnDeviceLLM.isAvailable,
           let sheet = try? await OnDeviceLLM.structure(ocrText: text, catalogNames: catalog.exercises.map(\.name)) {
            let blocks = sheet.blocks.map { convert($0, matcher: matcher) }
            // Se a IA reconheceu menos exercícios que as regras, fica com as regras.
            if !blocks.isEmpty, Self.matchedCount(blocks) >= rulesMatched {
                let title = sheet.title.trimmingCharacters(in: .whitespaces)
                return WorkoutPlan(title: Self.title(title.isEmpty ? rules.title : title),
                                   blocks: blocks, sourceText: text, engine: .onDeviceLLM)
            }
        }

        return WorkoutPlan(title: Self.title(rules.title), blocks: rules.blocks, sourceText: text, engine: .rules)
    }

    private func convert(_ block: LLMBlock, matcher: FuzzyMatcher) -> WorkoutBlock {
        if block.isCardio {
            return WorkoutBlock(kind: .cardio, durationMinutes: block.minutes > 0 ? block.minutes : nil)
        }
        let items = block.exercises.map { name -> PlannedExercise in
            let m = matcher.match(name)
            return PlannedExercise(rawText: name, exerciseId: m.exerciseId, confidence: m.confidence)
        }
        var result = WorkoutBlock(kind: items.count > 1 ? .superset : .single)
        result.exercises = items
        result.sets = block.sets > 0 ? block.sets : 3
        result.reps = block.reps.filter { $0 > 0 }
        return result
    }

    private static func matchedCount(_ blocks: [WorkoutBlock]) -> Int {
        blocks.flatMap(\.exercises).filter { $0.exerciseId != nil }.count
    }

    private static func title(_ name: String?) -> String {
        if let name, !name.isEmpty { return "Ficha – \(name)" }
        return "Treino de \(Date().formatted(date: .abbreviated, time: .omitted))"
    }
}
