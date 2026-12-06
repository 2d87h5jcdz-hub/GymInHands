import Foundation
import Observation

@MainActor
@Observable
final class PlanStore {
    private(set) var plans: [WorkoutPlan] = []
    private let url = URL.documentsDirectory.appending(path: "plans.json")

    init() {
        load()
    }

    func plan(id: UUID) -> WorkoutPlan? {
        plans.first { $0.id == id }
    }

    func save(_ plan: WorkoutPlan) {
        if let index = plans.firstIndex(where: { $0.id == plan.id }) {
            plans[index] = plan
        } else {
            plans.insert(plan, at: 0)
        }
        persist()
    }

    func delete(at offsets: IndexSet) {
        plans.remove(atOffsets: offsets)
        persist()
    }

    private func load() {
        guard let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([WorkoutPlan].self, from: data) else { return }
        plans = decoded
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(plans) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
