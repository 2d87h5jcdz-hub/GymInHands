import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise
    let prescription: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Espaço reservado para a animação de execução (próxima etapa).
                VStack(spacing: 8) {
                    Image(systemName: exercise.symbol)
                        .font(.system(size: 72))
                        .foregroundStyle(.tint)
                    Text("Animação em breve")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))

                HStack {
                    Tag(text: exercise.muscleGroup, symbol: "figure.arms.open")
                    Tag(text: prescription, symbol: "repeat")
                }
                Tag(text: exercise.equipment, symbol: "dumbbell")

                StepsSection(title: "Preparação", items: exercise.setup, numbered: false)
                StepsSection(title: "Execução", items: exercise.steps, numbered: true)
                StepsSection(title: "Erros comuns", items: exercise.commonErrors, numbered: false, warning: true)
            }
            .padding()
        }
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct Tag: View {
    let text: String
    let symbol: String

    var body: some View {
        Label(text, systemImage: symbol)
            .font(.subheadline)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.quaternary, in: Capsule())
    }
}

private struct StepsSection: View {
    let title: String
    let items: [String]
    let numbered: Bool
    var warning = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title3.bold())
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    if warning {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                    } else if numbered {
                        Text("\(index + 1).").bold().foregroundStyle(.tint)
                    } else {
                        Image(systemName: "checkmark.circle").foregroundStyle(.tint)
                    }
                    Text(item)
                }
            }
        }
    }
}
