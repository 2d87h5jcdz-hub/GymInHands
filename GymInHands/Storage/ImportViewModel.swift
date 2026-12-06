import UIKit
import Observation

@MainActor
@Observable
final class ImportViewModel {
    enum State: Equatable {
        case idle
        case working(String)
        case failed(String)
    }

    var state: State = .idle
    var draft: WorkoutPlan?

    private let catalog = ExerciseCatalog.shared

    func process(image: UIImage) async {
        state = .working("Lendo a ficha…")
        do {
            let lines = try await TextRecognizer.recognizeLines(in: image, customWords: catalog.vocabulary)
            guard !lines.isEmpty else {
                state = .failed("Não encontrei texto na foto. Tente com mais luz e a folha bem reta.")
                return
            }
            await build(from: lines)
        } catch {
            state = .failed("Não consegui ler a foto: \(error.localizedDescription)")
        }
    }

    func process(text: String) async {
        await build(from: text.components(separatedBy: .newlines))
    }

    private func build(from lines: [String]) async {
        state = .working(OnDeviceLLM.isAvailable ? "Interpretando com IA local…" : "Montando o treino…")
        draft = await PlanBuilder(catalog: catalog).build(from: lines)
        state = .idle
    }
}

enum SampleSheet {
    /// Ficha de exemplo, como o OCR costuma ler (com erros).
    static let text = """
    ADRIANO
    AEROMICO 5'
    SUPINO 45 HBC + CAD. ABDUTORA 3XL5
    ELEVACAO LATERAL + TRICEPS CROSS 3X15
    PUXADA PELA FRENTE ABT + ELEVACAO FRONTAL 3X15+12
    AFROMICO 5'
    ROSCA BICEPS ALT. HBC + SUBIDA STP. 3X12
    ABDOMINAL SUPRA + ELEVACAO 3X12
    ROSCA BICEPS BARRA + REMADA UNIL. HBC 3X12
    AEROBICO 5'
    """
}
