import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Saída da IA, sem depender de tipos do iOS 26.
struct LLMSheet {
    var title: String
    var blocks: [LLMBlock]
}

struct LLMBlock {
    var isCardio: Bool
    var exercises: [String]
    var sets: Int
    var reps: [Int]
    var minutes: Int
}

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable
struct GeneratedSheet {
    @Guide(description: "Nome escrito no topo da ficha (aluno ou professor). Vazio se não houver.")
    var title: String

    @Guide(description: "Blocos do treino, na mesma ordem da ficha. Cada linha da ficha é um bloco.")
    var blocks: [GeneratedBlock]
}

@available(iOS 26.0, *)
@Generable
struct GeneratedBlock {
    @Guide(description: "'cardio' para aeróbico, esteira ou bike; 'forca' para os demais.")
    var kind: String

    @Guide(description: "Exercícios do bloco. Mais de um quando ligados por '+'. Use os nomes da lista do catálogo.")
    var exercises: [String]

    @Guide(description: "Número de séries. 0 se não houver.")
    var sets: Int

    @Guide(description: "Repetições, na ordem em que aparecem (ex.: 3x15+12 -> [15, 12]). Vazio se não houver.")
    var reps: [Int]

    @Guide(description: "Minutos de aeróbico. 0 se não for aeróbico.")
    var minutes: Int
}
#endif

/// LLM local do iPhone (Apple Intelligence / Foundation Models). Nada sai do aparelho.
enum OnDeviceLLM {
    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    static func structure(ocrText: String, catalogNames: [String]) async throws -> LLMSheet? {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard case .available = SystemLanguageModel.default.availability else { return nil }
            let instructions = """
            Você interpreta fichas de treino de academia escritas à mão e lidas por OCR. O texto pode ter erros de leitura.
            Abreviações comuns: HBC = halteres; Cad. = cadeira; ABT = aberta; Alt. = alternada; Unil. = unilateral; 45 = inclinado; Stp = step.
            "+" liga exercícios feitos em sequência sem descanso (bi-set). "3x15" = 3 séries de 15 repetições. "5'" = 5 minutos.
            Mapeie cada exercício para o nome mais parecido desta lista: \(catalogNames.joined(separator: "; ")).
            Nunca invente exercícios que não estejam no texto.
            """
            let session = LanguageModelSession(instructions: instructions)
            let response = try await session.respond(to: "Texto da ficha:\n\(ocrText)", generating: GeneratedSheet.self)
            let sheet = response.content
            return LLMSheet(
                title: sheet.title,
                blocks: sheet.blocks.map {
                    LLMBlock(isCardio: $0.kind.lowercased().contains("cardio"),
                             exercises: $0.exercises, sets: $0.sets, reps: $0.reps, minutes: $0.minutes)
                }
            )
        }
        #endif
        return nil
    }
}
