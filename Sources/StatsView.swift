import SwiftUI
import SwiftData
import Charts
import TipKit

struct StatsView: View {
    let owner: String
    @Query private var people: [Person]

    init(owner: String) {
        self.owner = owner
        _people = Query(filter: #Predicate<Person> { $0.owner == owner })
    }

    private struct MonthCount: Identifiable {
        let month: Date
        let kind: InteractionKind
        let count: Int
        var id: String { "\(month.timeIntervalSince1970)-\(kind.rawValue)" }
    }

    private var interactions: [Interaction] {
        people.flatMap(\.interactions)
    }

    /// 最近 6 個月，每月每種聯絡方式的次數
    private var monthly: [MonthCount] {
        let cal = Calendar.current
        let start = cal.date(byAdding: .month, value: -5, to: cal.dateInterval(of: .month, for: .now)!.start)!
        var result: [MonthCount] = []
        for offset in 0..<6 {
            let month = cal.date(byAdding: .month, value: offset, to: start)!
            for kind in InteractionKind.allCases {
                let count = interactions.filter {
                    $0.kind == kind && cal.isDate($0.date, equalTo: month, toGranularity: .month)
                }.count
                result.append(MonthCount(month: month, kind: kind, count: count))
            }
        }
        return result
    }

    private var onTrackRatio: Double {
        guard !people.isEmpty else { return 0 }
        return Double(people.filter { !$0.isDue }.count) / Double(people.count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    HStack(spacing: 12) {
                        StatCard(value: "\(people.count)", label: "人")
                        StatCard(value: "\(interactions.count)", label: "次聯絡")
                        StatCard(value: "\(Int(onTrackRatio * 100))%", label: "準時")
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("每月聯絡").font(.headline)
                        Chart(monthly) { item in
                            BarMark(
                                x: .value("月份", item.month, unit: .month),
                                y: .value("次數", item.count)
                            )
                            .foregroundStyle(by: .value("方式", item.kind.rawValue))
                            .cornerRadius(4)
                        }
                        .chartForegroundStyleScale([
                            InteractionKind.meet.rawValue: Color.indigo,
                            InteractionKind.call.rawValue: Color.teal,
                            InteractionKind.message.rawValue: Color.orange
                        ])
                        .chartLegend(.hidden)
                        .chartXAxis {
                            AxisMarks(values: .stride(by: .month)) {
                                AxisValueLabel(format: .dateTime.month(.abbreviated))
                            }
                        }
                        .frame(height: 220)

                        HStack(spacing: 16) {
                            ForEach(InteractionKind.allCases) { kind in
                                Label(kind.title, systemImage: kind.icon)
                                    .font(.caption)
                                    .foregroundStyle(color(for: kind))
                            }
                        }
                    }
                    .padding()
                    .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 20))

                    VStack(alignment: .leading, spacing: 12) {
                        Text("關係分布").font(.headline)
                        Chart(Relation.allCases) { relation in
                            SectorMark(
                                angle: .value("人數", people.filter { $0.relation == relation }.count),
                                innerRadius: .ratio(0.6),
                                angularInset: 2
                            )
                            .foregroundStyle(relation.color)
                        }
                        .frame(height: 180)
                    }
                    .padding()
                    .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 20))
                }
                .padding()
            }
            .navigationTitle("回顧")
            .overlay {
                if people.isEmpty {
                    ContentUnavailableView("還沒有資料", systemImage: "chart.bar")
                }
            }
        }
    }

    private func color(for kind: InteractionKind) -> Color {
        switch kind {
        case .meet: .indigo
        case .call: .teal
        case .message: .orange
        }
    }
}

struct StatCard: View {
    let value: String
    let label: LocalizedStringKey

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title.bold())
                .contentTransition(.numericText())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct SettingsView: View {
    @AppStorage("currentUser") private var currentUser = ""
    @AppStorage("resetTipsOnLaunch") private var resetTipsOnLaunch = false
    @State private var confirmLogout = false
    @State private var tipsResetScheduled = false

    var body: some View {
        NavigationStack {
            Form {
                LabeledContent("帳號", value: currentUser)
                // TipKit 只允許在 Tips.configure 之前 resetDatastore，所以排到下次啟動執行
                Button("重新顯示教學") {
                    resetTipsOnLaunch = true
                    tipsResetScheduled = true
                }
                Button("語言") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("登出", role: .destructive) { confirmLogout = true }
            }
            .navigationTitle("設定")
            .alert("登出？", isPresented: $confirmLogout) {
                Button("登出", role: .destructive) { currentUser = "" }
                Button("取消", role: .cancel) {}
            }
            .alert("重新開啟 App 後就會看到教學", isPresented: $tipsResetScheduled) {
                Button("好") {}
            }
        }
    }
}
