import SwiftUI

struct ContentView: View {
    @EnvironmentObject var store: WorkoutStore
    @State private var selectedDate: Date = Date()
    @State private var showingAddSheet = false
    @State private var showingReminderSheet = false
    
    private var dayWorkouts: [WorkoutItem] {
        store.workouts(for: selectedDate)
    }
    
    private var completedCount: Int {
        dayWorkouts.filter { $0.isCompleted }.count
    }
    
    private var totalMinutes: Int {
        dayWorkouts.reduce(0) { $0 + $1.durationMinutes }
    }
    
    private var formattedReminderTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a" // 12-hour without leading zero
        return formatter.string(from: store.reminderTime)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Header & Reminder Badge
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(selectedDate, format: .dateTime.weekday(.wide).month(.abbreviated).day())
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text("Daily Workout")
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                            }
                            Spacer()
                            
                            Button {
                                showingReminderSheet = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: store.reminderEnabled ? "bell.fill" : "bell.slash")
                                        .font(.caption.bold())
                                    Text(store.reminderEnabled ? formattedReminderTime : "Off")
                                        .font(.caption.bold())
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(store.reminderEnabled ? Color.blue.opacity(0.15) : Color.secondary.opacity(0.15))
                                .foregroundStyle(store.reminderEnabled ? .blue : .secondary)
                                .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal)
                        
                        // Horizontal Calendar Strip
                        WeekStripView(selectedDate: $selectedDate)
                        
                        // Progress Summary Card (Borderless)
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Today's Progress")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.85))
                                
                                Text("\(completedCount) / \(dayWorkouts.count) Done")
                                    .font(.title2.bold())
                                    .foregroundStyle(.white)
                                
                                Text("\(totalMinutes) mins scheduled")
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            Spacer()
                            
                            ZStack {
                                Circle()
                                    .stroke(.white.opacity(0.25), lineWidth: 8)
                                    .frame(width: 64, height: 64)
                                
                                let progress = dayWorkouts.isEmpty ? 0.0 : Double(completedCount) / Double(dayWorkouts.count)
                                Circle()
                                    .trim(from: 0, to: progress)
                                    .stroke(.white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                    .frame(width: 64, height: 64)
                                    .rotationEffect(.degrees(-90))
                                    .animation(.spring(), value: progress)
                                
                                Text("\(Int(progress * 100))%")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                            }
                        }
                        .padding(20)
                        .background(
                            LinearGradient(colors: [Color.blue, Color.indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .shadow(color: .blue.opacity(0.25), radius: 12, x: 0, y: 6)
                        .padding(.horizontal)
                        
                        // Workout List
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Exercises")
                                    .font(.title3.bold())
                                Spacer()
                                Button {
                                    showingAddSheet = true
                                } label: {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title2)
                                        .foregroundStyle(.blue)
                                }
                            }
                            .padding(.horizontal)
                            
                            if dayWorkouts.isEmpty {
                                VStack(spacing: 12) {
                                    Image(systemName: "figure.run")
                                        .font(.system(size: 40))
                                        .foregroundStyle(.secondary.opacity(0.5))
                                    Text("No workouts scheduled for this date.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 40)
                                .background(Color(uiColor: .secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .padding(.horizontal)
                            } else {
                                LazyVStack(spacing: 12) {
                                    ForEach(dayWorkouts) { item in
                                        WorkoutRowCard(item: item) {
                                            withAnimation(.spring(response: 0.3)) {
                                                store.toggleCompletion(for: item)
                                            }
                                        }
                                        .contextMenu {
                                            Button(role: .destructive) {
                                                store.workouts.removeAll { $0.id == item.id }
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                    .padding(.vertical)
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddWorkoutSheet(selectedDate: selectedDate)
            }
            .sheet(isPresented: $showingReminderSheet) {
                ReminderSettingsSheet()
            }
        }
    }
}

struct WeekStripView: View {
    @Binding var selectedDate: Date
    private let calendar = Calendar.current
    
    private var weekDates: [Date] {
        let today = calendar.startOfDay(for: Date())
        return (-3...3).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(weekDates, id: \.self) { date in
                    let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                    VStack(spacing: 6) {
                        Text(date, format: .dateTime.weekday(.narrow))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isSelected ? .white.opacity(0.9) : .secondary)
                        
                        Text(date, format: .dateTime.day())
                            .font(.headline.bold())
                            .foregroundStyle(isSelected ? .white : .primary)
                    }
                    .frame(width: 48, height: 68)
                    .background(isSelected ? Color.blue : Color(uiColor: .secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .onTapGesture {
                        withAnimation(.snappy) {
                            selectedDate = date
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

struct WorkoutRowCard: View {
    let item: WorkoutItem
    let onToggle: () -> Void
    
    var body: some View {
        HStack(spacing: 14) {
            Button(action: onToggle) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(item.isCompleted ? .green : .secondary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.headline)
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)
                
                HStack(spacing: 8) {
                    Text(item.category)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.blue.opacity(0.1))
                        .foregroundStyle(.blue)
                        .clipShape(Capsule())
                    
                    Text("\(item.durationMinutes) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(16)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct AddWorkoutSheet: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: WorkoutStore
    
    let selectedDate: Date
    @State private var title = ""
    @State private var category = "Cardio"
    @State private var duration = 20
    
    let categories = ["Cardio", "Strength", "Flexibility", "Core", "Recovery"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Workout Details") {
                    TextField("Exercise Name (e.g., Push-ups)", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(categories, id: \.self) { Text($0) }
                    }
                    Stepper("Duration: \(duration) min", value: $duration, in: 5...180, step: 5)
                }
            }
            .navigationTitle("Add Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.addWorkout(title: title.isEmpty ? "Daily Exercise" : title, category: category, duration: duration, date: selectedDate)
                        dismiss()
                    }
                    .bold()
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct ReminderSettingsSheet: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var store: WorkoutStore
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Daily Reminder", isOn: $store.reminderEnabled)
                        .onChange(of: store.reminderEnabled) { enabled in
                            if enabled {
                                NotificationManager.shared.requestPermission { granted in
                                    if granted {
                                        NotificationManager.shared.scheduleDailyReminder(at: store.reminderTime)
                                    } else {
                                        store.reminderEnabled = false
                                    }
                                }
                            } else {
                                NotificationManager.shared.cancelReminder()
                            }
                        }
                    
                    if store.reminderEnabled {
                        DatePicker("Time", selection: $store.reminderTime, displayedComponents: .hourAndMinute)
                            .onChange(of: store.reminderTime) { newTime in
                                NotificationManager.shared.scheduleDailyReminder(at: newTime)
                            }
                    }
                } footer: {
                    Text("Receive a single daily notification on your lock screen to stay on track with your workouts.")
                }
            }
            .navigationTitle("Workout Reminder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .bold()
                }
            }
        }
        .presentationDetents([.height(260)])
    }
}
