import Combine
import Foundation

struct PracticeRecord: Codable, Identifiable {
    let id: UUID
    let itemID: String
    let kind: PracticeKind
    let date: Date
}

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var profile: UserProfile? = nil
    @Published private(set) var isOnboarded = false
    @Published private(set) var hasSeenLearningTip = false
    @Published private(set) var voiceRange = "—"
    @Published private(set) var practisedWordIDs: Set<String> = []
    @Published private(set) var practiceRecords: [PracticeRecord] = []

    private let defaults = UserDefaults.standard
    private let profileKey = "saylume.profile.v2"
    private let onboardedKey = "saylume.onboarded.v2"
    private let tipKey = "saylume.tip.seen.v2"
    private let rangeKey = "saylume.range.v2"
    private let practisedKey = "saylume.practised.words.v2"
    private let historyKey = "saylume.history.v2"

    init() {
        if let data = defaults.data(forKey: profileKey) {
            profile = try? JSONDecoder().decode(UserProfile.self, from: data)
        } else {
            profile = nil
        }
        isOnboarded = profile != nil && defaults.bool(forKey: onboardedKey)
        if profile == nil && defaults.bool(forKey: onboardedKey) {
            defaults.removeObject(forKey: onboardedKey)
        }
        hasSeenLearningTip = defaults.bool(forKey: tipKey)
        voiceRange = defaults.string(forKey: rangeKey) ?? voiceRange
        if let stored = defaults.array(forKey: practisedKey) as? [String], !stored.isEmpty {
            practisedWordIDs = Set(stored)
        }
        if let data = defaults.data(forKey: historyKey),
           let decoded = try? JSONDecoder().decode([PracticeRecord].self, from: data) {
            practiceRecords = decoded
        }
    }

    var learnerName: String {
        profile?.name ?? "your learner"
    }

    var age: Int {
        profile?.age ?? 6
    }

    var profileSummary: String {
        "\(learnerName), age \(age)"
    }

    var practiceDaysThisMonth: Int {
        let calendar = Calendar.current
        let days = practiceRecords
            .filter {
                calendar.isDate($0.date, equalTo: Date.now, toGranularity: .month)
            }
            .map { calendar.startOfDay(for: $0.date) }
        return Set(days).count
    }

    func saveProfile(name: String, age: Int) {
        let cleanName = String(
            name.trimmingCharacters(in: .whitespacesAndNewlines)
                .prefix(32)
        )
        let cleanAge = min(110, max(3, age))
        guard !cleanName.isEmpty else { return }
        let cleanProfile = UserProfile(name: cleanName, age: cleanAge)
        guard let data = try? JSONEncoder().encode(cleanProfile) else { return }
        defaults.set(data, forKey: profileKey)
        profile = cleanProfile
    }

    func finishOnboarding() {
        guard profile != nil else { return }
        defaults.set(true, forKey: onboardedKey)
        isOnboarded = true
    }

    func markTipSeen() {
        defaults.set(true, forKey: tipKey)
        hasSeenLearningTip = true
    }

    func updateVoiceRange(_ range: String) {
        voiceRange = range
        defaults.set(range, forKey: rangeKey)
    }

    func markPractised(_ item: PracticeItem) {
        guard item.kind == .word else { return }
        practisedWordIDs.insert(item.id)
        defaults.set(Array(practisedWordIDs), forKey: practisedKey)
    }

    func recordCompletion(_ item: PracticeItem) {
        practiceRecords.append(
            PracticeRecord(id: UUID(), itemID: item.id, kind: item.kind, date: .now)
        )
        if practiceRecords.count > 250 {
            practiceRecords.removeFirst(practiceRecords.count - 250)
        }
        if let data = try? JSONEncoder().encode(practiceRecords) {
            defaults.set(data, forKey: historyKey)
        }
        markPractised(item)
    }

    func weeklyCount(for kind: PracticeKind) -> Int {
        guard let week = Calendar.current.dateInterval(of: .weekOfYear, for: Date.now) else {
            return 0
        }
        return practiceRecords.filter {
            $0.kind == kind && week.contains($0.date)
        }.count
    }

    var weeklyTotal: Int {
        weeklyCount(for: .sound) + weeklyCount(for: .word) + weeklyCount(for: .sentence)
    }

    /// Distinct practised items, most recently recorded first.
    var recentPractisedItems: [(item: PracticeItem, takes: Int, lastDate: Date)] {
        let grouped = Dictionary(grouping: practiceRecords, by: \.itemID)
        return grouped.compactMap { itemID, records in
            guard let item = ContentLibrary.item(id: itemID),
                  let lastDate = records.map(\.date).max() else { return nil }
            return (item, records.count, lastDate)
        }
        .sorted { $0.lastDate > $1.lastDate }
    }

    func isPractised(_ item: PracticeItem) -> Bool {
        practisedWordIDs.contains(item.id)
    }

    func resetSetup() {
        defaults.removeObject(forKey: profileKey)
        defaults.removeObject(forKey: onboardedKey)
        defaults.removeObject(forKey: tipKey)
        defaults.removeObject(forKey: rangeKey)
        defaults.removeObject(forKey: practisedKey)
        defaults.removeObject(forKey: historyKey)
        profile = nil
        isOnboarded = false
        hasSeenLearningTip = false
        voiceRange = "—"
        practisedWordIDs = []
        practiceRecords = []
    }
}
