import SwiftUI

struct PlanView: View {
    let planId: UUID
    @Environment(PlanStore.self) private var store
    @State private var doneSets: [UUID: Int] = [:]
    @State private var editing = false

    var body: some View {
        if let plan = store.plan(id: planId) {
            List {
                ForEach(plan.blocks) { block in
                    Section {
                        if block.kind == .cardio {
                            Label("Aeróbico · \(block.durationMinutes ?? 5) min", systemImage: "figure.run")
                        } else {
                            ForEach(block.exercises) { item in
                                exerciseLink(item, block: block)
                            }
                            SetTracker(total: block.sets, done: binding(for: block.id))
                        }
                    } header: {
                        Text(block.kind == .cardio ? "Aeróbico" : block.title)
                    }
                }
            }
            .navigationTitle(plan.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Editar") { editing = true }
            }
            .sheet(isPresented: $editing) {
                ReviewView(plan: plan, isNew: false) { store.save($0) }
            }
        } else {
            ContentUnavailableView("Treino não encontrado", systemImage: "questionmark.folder")
        }
    }

    @ViewBuilder
    private func exerciseLink(_ item: PlannedExercise, block: WorkoutBlock) -> some View {
        if let exercise = ExerciseCatalog.shared.exercise(id: item.exerciseId) {
            NavigationLink {
                ExerciseDetailView(exercise: exercise, prescription: block.prescription)
            } label: {
                Label(exercise.name, systemImage: exercise.symbol)
            }
        } else {
            Label(item.rawText.isEmpty ? "Exercício não identificado" : item.rawText,
                  systemImage: "questionmark.circle")
                .foregroundStyle(.orange)
        }
    }

    private func binding(for id: UUID) -> Binding<Int> {
        Binding(get: { doneSets[id] ?? 0 }, set: { doneSets[id] = $0 })
    }
}

/// Bolinhas para marcar as séries feitas do bloco.
struct SetTracker: View {
    let total: Int
    @Binding var done: Int

    var body: some View {
        HStack {
            Text("Séries")
                .foregroundStyle(.secondary)
            Spacer()
            ForEach(0..<total, id: \.self) { index in
                Image(systemName: index < done ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(index < done ? Color.green : Color.secondary)
                    .onTapGesture {
                        done = index < done ? index : index + 1
                    }
            }
        }
    }
}
