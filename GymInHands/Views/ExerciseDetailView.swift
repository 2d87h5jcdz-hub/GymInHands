import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise
    let prescription: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(spacing: 10) {
                    if let animation = AnimationLibrary.shared.animation(for: exercise.id) {
                        ExerciseAnimationView(animation: animation)
                            .frame(maxWidth: 320)
                        Text("Ritmo: \(tempo(animation.up)) de ida · \(tempo(animation.down)) de volta · toque para pausar")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if !animation.cues.isEmpty {
                            FlowCues(cues: animation.cues)
                        }
                    } else {
                        Image(systemName: exercise.symbol)
                            .font(.system(size: 72))
                            .foregroundStyle(.tint)
                            .padding(.vertical, 32)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(16)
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

private func tempo(_ seconds: Double) -> String {
    seconds == seconds.rounded() ? "\(Int(seconds)) s" : String(format: "%.1f s", seconds)
}

/// Pontos de postura em destaque, abaixo da animação.
private struct FlowCues: View {
    let cues: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(cues, id: \.self) { cue in
                Label(cue, systemImage: "checkmark.seal.fill")
                    .font(.subheadline)
                    .foregroundStyle(.green)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
