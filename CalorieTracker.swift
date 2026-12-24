//
//  FoodEntry.swift
//  MyApp
//
//  Created by ananya singh  on 24/12/26.
//


// xcode: set sdk=iOS

import SwiftUI
import Combine

// MARK: - Model

struct FoodEntry: Identifiable, Codable {
    var id = UUID()
    var name: String
    var calories: Int
    var meal: String
    var date: Date = Date()
}

@MainActor
final class CalorieStore: ObservableObject {

    @Published var entries: [FoodEntry] = [] {
    @Published var entries: [FoodEntry] = [] {
        didSet { save() }
    }
    @Published var dailyGoal: Int = 2000 {
        didSet { UserDefaults.standard.set(dailyGoal, forKey: "dailyGoal") }
    }

    private let storageKey = "calorieEntries"

    init() {
        dailyGoal = UserDefaults.standard.object(forKey: "dailyGoal") as? Int ?? 2000
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([FoodEntry].self, from: data) {
            entries = saved
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    var todayEntries: [FoodEntry] {
        entries.filter { Calendar.current.isDateInToday($0.date) }
            .sorted { $0.date > $1.date }
    }

    var consumed: Int { todayEntries.reduce(0) { $0 + $1.calories } }
    var remaining: Int { max(dailyGoal - consumed, 0) }
    var progress: Double {
        guard dailyGoal > 0 else { return 0 }
        return min(Double(consumed) / Double(dailyGoal), 1)
    }

    func add(name: String, calories: Int, meal: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty, calories > 0 else { return }
        entries.append(FoodEntry(name: cleanName, calories: calories, meal: meal))
    }

    func delete(_ entry: FoodEntry) {
        entries.removeAll { $0.id == entry.id }
    }
}

// MARK: - App

@main
struct CalorieCompanionApp: App {
    @StateObject private var store = CalorieStore()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(store)
                .tint(Color(red: 0.20, green: 0.48, blue: 0.38))
        }
    }
}

// MARK: - Theme

enum AppColor {
    static let green = Color(red: 0.20, green: 0.48, blue: 0.38)
    static let paleGreen = Color(red: 0.88, green: 0.94, blue: 0.89)
    static let background = Color(red: 0.97, green: 0.97, blue: 0.94)
    static let ink = Color(red: 0.13, green: 0.18, blue: 0.16)
    static let muted = Color(red: 0.48, green: 0.53, blue: 0.50)
    static let orange = Color(red: 0.91, green: 0.55, blue: 0.30)
}

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Today", systemImage: "house.fill") }
            DiaryView()
                .tabItem { Label("Diary", systemImage: "book.closed") }
            InsightsView()
                .tabItem { Label("Insights", systemImage: "chart.bar.fill") }
        }
        .background(AppColor.background)
    }
}

// MARK: - Dashboard

struct DashboardView: View {
    @EnvironmentObject private var store: CalorieStore
    @State private var showingAddFood = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    calorieCard
                    macroCards
                    mealSection
                    tipCard
                }
                .padding(20)
            }
            .background(AppColor.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingAddFood) {
                AddFoodView()
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                    .font(.subheadline)
                    .foregroundStyle(AppColor.muted)
                Text("Your daily balance")
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .foregroundStyle(AppColor.ink)
            }
            Spacer()
            Image(systemName: "leaf.circle.fill")
                .font(.system(size: 42))
                .foregroundStyle(AppColor.green)
        }
        .padding(.top, 12)
    }

    private var calorieCard: some View {
        VStack(spacing: 18) {
            HStack {
                Text("CALORIES")
                    .font(.caption.weight(.bold))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                Image(systemName: "flame.fill")
                    .foregroundStyle(Color.white.opacity(0.9))
            }
            HStack(spacing: 22) {
                ZStack {
                    Circle().stroke(.white.opacity(0.20), lineWidth: 13)
                    Circle()
                        .trim(from: 0, to: store.progress)
                        .stroke(.white, style: StrokeStyle(lineWidth: 13, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 2) {
                        Text("\(store.consumed)")
                            .font(.system(size: 25, weight: .bold, design: .rounded))
                        Text("eaten")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .foregroundStyle(.white)
                }
                .frame(width: 112, height: 112)

                VStack(alignment: .leading, spacing: 12) {
                    metric(title: "Remaining", value: "\(store.remaining) kcal")
                    Rectangle().fill(.white.opacity(0.25)).frame(height: 1)
                    metric(title: "Daily goal", value: "\(store.dailyGoal) kcal")
                }
            }
            HStack {
                Text("\(Int(store.progress * 100))% of your daily goal")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text(store.consumed > store.dailyGoal ? "Goal reached" : "Keep it balanced")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
            }
        }
        .padding(20)
        .background(
            LinearGradient(colors: [AppColor.green, Color(red: 0.13, green: 0.36, blue: 0.29)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 26))
    }

    private func metric(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption).foregroundStyle(.white.opacity(0.75))
            Text(value).font(.system(size: 19, weight: .bold, design: .rounded)).foregroundStyle(.white)
        }
    }

    private var macroCards: some View {
        HStack(spacing: 12) {
            macro(title: "Meals logged", value: "\(store.todayEntries.count)", icon: "fork.knife")
            macro(title: "Calories today", value: "\(store.consumed)", icon: "chart.pie.fill")
        }
    }

    private func macro(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).foregroundStyle(AppColor.green).font(.title3)
            Text(value).font(.title2.bold()).foregroundStyle(AppColor.ink)
            Text(title).font(.caption).foregroundStyle(AppColor.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var mealSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Text("Today's food").font(.title3.bold()).foregroundStyle(AppColor.ink)
                Spacer()
                Button("See diary") { /* Diary tab is available below */ }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppColor.green)
            }
            if store.todayEntries.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "takeoutbag.and.cup.and.straw")
                        .font(.system(size: 30))
                        .foregroundStyle(AppColor.green.opacity(0.8))
                    Text("Nothing logged yet")
                        .font(.headline)
                        .foregroundStyle(AppColor.ink)
                    Text("Add your first meal to start tracking.")
                        .font(.caption)
                        .foregroundStyle(AppColor.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 25)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            } else {
                ForEach(store.todayEntries.prefix(3)) { entry in
                    FoodRow(entry: entry)
                }
            }
            Button { showingAddFood = true } label: {
                Label("Add food", systemImage: "plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(AppColor.green)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
    }

    private var tipCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lightbulb.fill").foregroundStyle(AppColor.orange)
            VStack(alignment: .leading, spacing: 4) {
                Text("A gentle reminder").font(.subheadline.bold()).foregroundStyle(AppColor.ink)
                Text("A calorie estimate is a guide, not a measure of your health. Focus on balanced meals and how you feel.")
                    .font(.caption)
                    .foregroundStyle(AppColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(15)
        .background(AppColor.paleGreen.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Diary

struct DiaryView: View {
    @EnvironmentObject private var store: CalorieStore
    @State private var showingAddFood = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Food diary").font(.largeTitle.bold()).foregroundStyle(AppColor.ink)
                        Text("Everything you've logged today").foregroundStyle(AppColor.muted)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TOTAL CONSUMED").font(.caption.weight(.bold)).tracking(1).foregroundStyle(AppColor.muted)
                            Text("\(store.consumed) kcal").font(.title.bold()).foregroundStyle(AppColor.green)
                        }
                        Spacer()
                        Text("\(store.todayEntries.count) entries")
                            .font(.caption.weight(.semibold))
                            .padding(9)
                            .background(AppColor.paleGreen)
                            .clipShape(Capsule())
                    }
                    if store.todayEntries.isEmpty {
                        ContentUnavailableView("No meals yet", systemImage: "book.closed",
                                               description: Text("Tap Add food to record your first meal."))
                    } else {
                        ForEach(store.todayEntries) { entry in
                            FoodRow(entry: entry)
                                .swipeActions {
                                    Button(role: .destructive) { store.delete(entry) } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    Button { showingAddFood = true } label: {
                        Label("Add food", systemImage: "plus")
                            .font(.headline).frame(maxWidth: .infinity).padding()
                            .background(AppColor.green).foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 15))
                    }
                }
                .padding(20)
            }
            .background(AppColor.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingAddFood) { AddFoodView().presentationDetents([.medium, .large]) }
        }
    }
}

struct FoodRow: View {
    let entry: FoodEntry
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconForMeal(entry.meal))
                .font(.title3)
                .foregroundStyle(AppColor.green)
                .frame(width: 43, height: 43)
                .background(AppColor.paleGreen)
                .clipShape(RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.name).font(.subheadline.weight(.semibold)).foregroundStyle(AppColor.ink)
                Text("\(entry.meal) • \(entry.date.formatted(date: .omitted, time: .shortened))")
                    .font(.caption).foregroundStyle(AppColor.muted)
            }
            Spacer()
            Text("\(entry.calories) kcal").font(.subheadline.bold()).foregroundStyle(AppColor.ink)
        }
        .padding(13)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func iconForMeal(_ meal: String) -> String {
        switch meal {
        case "Breakfast": return "sunrise.fill"
        case "Lunch": return "sun.max.fill"
        case "Dinner": return "moon.stars.fill"
        default: return "carrot.fill"
        }
    }
}

// MARK: - Add food

struct AddFoodView: View {
    @EnvironmentObject private var store: CalorieStore
    @Environment(\.dismiss) private var dismiss
    @State private var foodName = ""
    @State private var calories = ""
    @State private var meal = "Breakfast"
    @FocusState private var focusedField: Field?

    private enum Field { case name, calories }
    private let meals = ["Breakfast", "Lunch", "Dinner", "Snack"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Food details") {
                    TextField("e.g. Idli, apple, sandwich", text: $foodName)
                        .focused($focusedField, equals: .name)
                    TextField("Calories (kcal)", text: $calories)
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .calories)
                    Picker("Meal", selection: $meal) {
                        ForEach(meals, id: \.self) { Text($0) }
                    }
                }
                Section {
                    Text("Enter an approximate calorie value from a food label or trusted nutrition source.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let value = Int(calories), value > 0 else { return }
                        store.add(name: foodName, calories: value, meal: meal)
                        dismiss()
                    }
                    .disabled(foodName.trimmingCharacters(in: .whitespaces).isEmpty ||
                              (Int(calories) ?? 0) <= 0)
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

// MARK: - Insights and goal setting

struct InsightsView: View {
    @EnvironmentObject private var store: CalorieStore
    @State private var goalText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Today's summary") {
                    summaryRow("Calories consumed", "\(store.consumed) kcal")
                    summaryRow("Daily goal", "\(store.dailyGoal) kcal")
                    summaryRow("Remaining", "\(store.remaining) kcal")
                    ProgressView(value: store.progress)
                        .tint(AppColor.green)
                    Text("\(Int(store.progress * 100))% of your goal")
                        .font(.caption).foregroundStyle(AppColor.muted)
                }
                Section("Daily calorie goal") {
                    HStack {
                        TextField("Enter goal", text: $goalText)
                            .keyboardType(.numberPad)
                        Text("kcal").foregroundStyle(.secondary)
                    }
                    Button("Update goal") {
                        if let goal = Int(goalText), (500...10000).contains(goal) {
                            store.dailyGoal = goal
                            goalText = ""
                        }
                    }
                    .disabled(!(500...10000).contains(Int(goalText) ?? 0))
                }
                Section {
                    Text("This app is a simple food log, not medical or dietary advice. Calorie needs vary from person to person. Speak with a qualified professional for personal nutrition guidance.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Insights")
            .onAppear { goalText = "\(store.dailyGoal)" }
        }
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).fontWeight(.semibold).foregroundStyle(AppColor.green)
        }
    }
}
