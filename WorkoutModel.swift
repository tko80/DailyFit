import Foundation

struct WorkoutItem: Identifiable, Codable {
    var id = UUID()
    var title: String
    var category: String
    var durationMinutes: Int
    var isCompleted: Bool = false
    var date: Date
}

class WorkoutStore: ObservableObject {
    @Published var workouts: [WorkoutItem] = [] {
        didSet { save() }
    }
    
    @Published var reminderEnabled: Bool = false {
        didSet { UserDefaults.standard.set(reminderEnabled, forKey: "reminderEnabled") }
    }
    
    @Published var reminderTime: Date = Calendar.current.date(bySettingHour: 7, minute: 30, second: 0, of: Date()) ?? Date() {
        didSet { UserDefaults.standard.set(reminderTime, forKey: "reminderTime") }
    }
    
    private let saveKey = "SavedWorkouts_v1"
    
    init() {
        self.reminderEnabled = UserDefaults.standard.bool(forKey: "reminderEnabled")
        if let savedTime = UserDefaults.standard.object(forKey: "reminderTime") as? Date {
            self.reminderTime = savedTime
        }
        load()
    }
    
    func addWorkout(title: String, category: String, duration: Int, date: Date) {
        let newItem = WorkoutItem(title: title, category: category, durationMinutes: duration, date: date)
        workouts.append(newItem)
    }
    
    func toggleCompletion(for item: WorkoutItem) {
        if let index = workouts.firstIndex(where: { $0.id == item.id }) {
            workouts[index].isCompleted.toggle()
        }
    }
    
    func deleteWorkout(at offsets: IndexSet, in filteredList: [WorkoutItem]) {
        for index in offsets {
            let itemToDelete = filteredList[index]
            workouts.removeAll { $0.id == itemToDelete.id }
        }
    }
    
    func workouts(for date: Date) -> [WorkoutItem] {
        let calendar = Calendar.current
        return workouts.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }
    
    private func save() {
        if let encoded = try? JSONEncoder().encode(workouts) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    private func load() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode([WorkoutItem].self, from: data) {
            self.workouts = decoded
        } else {
            // Default sample workouts for today
            self.workouts = [
                WorkoutItem(title: "Morning Stretch & Mobility", category: "Flexibility", durationMinutes: 15, date: Date()),
                WorkoutItem(title: "Full Body HIIT", category: "Cardio", durationMinutes: 30, date: Date())
            ]
        }
    }
}
