import SwiftUI

/// Tela de revisão: o usuário confere o que foi lido antes de salvar.
struct ReviewView: View {
    @State private var plan: WorkoutPlan
    let isNew: Bool
    let onSave: (WorkoutPlan) -> Void
    @Environment(\.dismiss) private var dismiss

    init(plan: WorkoutPlan, isNew: Bool, onSave: @escaping (WorkoutPlan) -> Void) {
        _plan = State(initialValue: plan)
        self.isNew = isNew
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Título", text: $plan.title)
                    Label(engineText, systemImage: plan.engine == .onDeviceLLM ? "sparkles" : "list.bullet.rectangle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } footer: {
                    if plan.blocks.contains(where: \.needsReview) {
                        Text("Itens com ⚠️ podem ter sido lidos errado. Toque neles para escolher o exercício certo.")
                    }
                }

                ForEach($plan.blocks) { $block in
                    Section {
                        BlockEditor(block: $block)
                        Button("Remover bloco", role: .destructive) {
                            let id = block.id
                            plan.blocks.removeAll { $0.id == id }
                        }
                    } header: {
                        Text(block.title)
                    } footer: {
                        if !block.rawLine.isEmpty { Text("Lido: \(block.rawLine)") }
                    }
                }

                Section {
                    Button("Adicionar exercício", systemImage: "plus") {
                        plan.blocks.append(WorkoutBlock(kind: .single,
                                                        exercises: [PlannedExercise(rawText: "", exerciseId: nil, confidence: 0)],
                                                        reps: [12]))
                    }
                    Button("Adicionar aeróbico", systemImage: "figure.run") {
                        plan.blocks.append(WorkoutBlock(kind: .cardio, durationMinutes: 5))
                    }
                }

                if !plan.sourceText.isEmpty {
                    Section("Texto lido da foto") {
                        Text(plan.sourceText)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle(isNew ? "Revisar ficha" : "Editar treino")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        onSave(plan)
                        dismiss()
                    }
                }
            }
        }
    }

    private var engineText: String {
        switch plan.engine {
        case .onDeviceLLM: return "Interpretado pela IA do iPhone (offline)"
        case .rules: return "Interpretado por regras (IA local indisponível)"
        }
    }
}

struct BlockEditor: View {
    @Binding var block: WorkoutBlock
    @State private var repsText = ""

    var body: some View {
        if block.kind == .cardio {
            Stepper("Aeróbico: \(block.durationMinutes ?? 5) min", value: minutesBinding, in: 1...120)
        } else {
            ForEach($block.exercises) { $item in
                ExerciseRow(item: $item)
            }
            .onDelete { offsets in
                block.exercises.remove(atOffsets: offsets)
                updateKind()
            }

            Button("Adicionar ao bloco (bi-set)", systemImage: "plus.circle") {
                block.exercises.append(PlannedExercise(rawText: "", exerciseId: nil, confidence: 0))
                updateKind()
            }

            Stepper("Séries: \(block.sets)", value: $block.sets, in: 1...10)

            HStack {
                Text("Repetições")
                Spacer()
                TextField("12", text: $repsText)
                    .multilineTextAlignment(.trailing)
                    .keyboardType(.numbersAndPunctuation)
                    .frame(width: 110)
            }
            .onAppear { repsText = block.repsText }
            .onChange(of: repsText) { _, newValue in
                block.reps = newValue.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
            }
        }
    }

    private var minutesBinding: Binding<Int> {
        Binding(get: { block.durationMinutes ?? 5 }, set: { block.durationMinutes = $0 })
    }

    private func updateKind() {
        block.kind = block.exercises.count > 1 ? .superset : .single
    }
}

struct ExerciseRow: View {
    @Binding var item: PlannedExercise

    var body: some View {
        let exercise = ExerciseCatalog.shared.exercise(id: item.exerciseId)
        NavigationLink {
            CatalogPickerView { picked in
                item.exerciseId = picked.id
                item.confidence = 1
            }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if item.needsReview { Text("⚠️") }
                    Text(exercise?.name ?? "Não identificado")
                        .foregroundStyle(exercise == nil ? Color.orange : Color.primary)
                }
                if !item.rawText.isEmpty {
                    Text("Lido: \(item.rawText)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct CatalogPickerView: View {
    var onPick: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        List(filtered) { exercise in
            Button {
                onPick(exercise)
                dismiss()
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name).foregroundStyle(.primary)
                    Text(exercise.muscleGroup).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .searchable(text: $query, prompt: "Buscar exercício")
        .navigationTitle("Escolher exercício")
    }

    private var filtered: [Exercise] {
        let all = ExerciseCatalog.shared.exercises
        let q = TextNormalizer.fold(query).trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return all }
        return all.filter {
            TextNormalizer.fold(([$0.name, $0.muscleGroup] + $0.aliases).joined(separator: " ")).contains(q)
        }
    }
}
