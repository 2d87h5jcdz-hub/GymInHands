import Foundation

/// Um exercício do catálogo (conteúdo revisado, nunca gerado pela IA).
struct Exercise: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let aliases: [String]
    let muscleGroup: String
    let equipment: String
    let symbol: String
    let setup: [String]
    let steps: [String]
    let commonErrors: [String]
}

enum BlockKind: String, Codable, Hashable {
    case cardio
    case single
    case superset
}

/// Um exercício lido da ficha, ligado (ou não) a um item do catálogo.
struct PlannedExercise: Codable, Identifiable, Hashable {
    var id = UUID()
    var rawText: String
    var exerciseId: String?
    var confidence: Double

    static let reviewThreshold = 0.7
    var needsReview: Bool { exerciseId == nil || confidence < Self.reviewThreshold }
}

/// Uma linha da ficha: aeróbico, exercício isolado ou bi-set/tri-set.
struct WorkoutBlock: Codable, Identifiable, Hashable {
    var id = UUID()
    var kind: BlockKind
    var exercises: [PlannedExercise] = []
    var sets: Int = 3
    var reps: [Int] = []
    var durationMinutes: Int? = nil
    var rawLine: String = ""

    var repsText: String { reps.map(String.init).joined(separator: "/") }

    var title: String {
        switch kind {
        case .cardio:
            return "Aeróbico · \(durationMinutes ?? 5) min"
        case .single:
            return "Exercício · \(prescription)"
        case .superset:
            let name: String
            switch exercises.count {
            case 2: name = "Bi-set"
            case 3: name = "Tri-set"
            default: name = "Circuito"
            }
            return "\(name) · \(prescription)"
        }
    }

    var prescription: String {
        reps.isEmpty ? "\(sets) séries" : "\(sets)x\(repsText)"
    }

    var needsReview: Bool { exercises.contains(where: \.needsReview) }
}

enum ParseEngine: String, Codable, Hashable {
    case onDeviceLLM
    case rules
}

struct WorkoutPlan: Codable, Identifiable, Hashable {
    var id = UUID()
    var title: String
    var createdAt = Date()
    var blocks: [WorkoutBlock]
    var sourceText: String
    var engine: ParseEngine
}
