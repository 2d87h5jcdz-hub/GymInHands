import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable
struct GeneratedChoice {
    @Guide(description: "Número da opção que corresponde ao trecho. 0 se nenhuma corresponder.")
    var option: Int
}
#endif

/// LLM local do iPhone (Apple Intelligence / Foundation Models). Nada sai do aparelho.
///
/// A IA NÃO monta o treino: a estrutura (linhas, blocos, séries) vem do parser por regras.
/// Ela só desempata um trecho ambíguo escolhendo entre poucas opções do catálogo,
/// e a resposta é descartada se não for uma dessas opções.
enum OnDeviceLLM {
    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    /// Devolve o índice (base 0) da opção escolhida, ou nil.
    static func choose(line: String, fragment: String, options: [String]) async -> Int? {
        guard !options.isEmpty else { return nil }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            guard case .available = SystemLanguageModel.default.availability else { return nil }
            let instructions = """
            Você ajuda a ler fichas de treino de academia escritas à mão e lidas por OCR, que podem ter erros.
            Abreviações: HBC = halteres; Cad. = cadeira; ABT = aberta; Alt. = alternada; Unil. = unilateral; 45 = inclinado; Stp = step.
            "+" separa exercícios diferentes da mesma linha.
            Responda apenas com o número de uma das opções dadas.
            """
            let numbered = options.enumerated().map { "\($0.offset + 1)) \($0.element)" }.joined(separator: "\n")
            let prompt = """
            Linha da ficha: "\(line)"
            Trecho a identificar: "\(fragment)"
            Opções:
            \(numbered)
            Qual opção corresponde ao trecho?
            """
            do {
                let session = LanguageModelSession(instructions: instructions)
                let response = try await session.respond(to: prompt, generating: GeneratedChoice.self)
                let option = response.content.option
                return (1...options.count).contains(option) ? option - 1 : nil
            } catch {
                return nil
            }
        }
        #endif
        return nil
    }
}
