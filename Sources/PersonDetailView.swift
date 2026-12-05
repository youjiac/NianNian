import SwiftUI
import SwiftData
import TipKit
import ConfettiSwiftUI   // SPM: https://github.com/simibac/ConfettiSwiftUI

struct PersonDetailView: View {
    @Bindable var person: Person
    @Environment(\.modelContext) private var context

    @State private var showEdit = false
    @State private var logKind: InteractionKind?
    @State private var aiText = ""
    @State private var aiLoading = false
    @State private var aiError = false
    @State private var confetti = 0

    private let logTip = LogTip()
    private let aiTip = AITip()

    var body: some View {
        List {
            header
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

            Section {
                TipView(logTip)
                HStack(spacing: 12) {
                    ForEach(InteractionKind.allCases) { kind in
                        Button {
                            logTip.invalidate(reason: .actionPerformed)
                            logKind = kind
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: kind.icon).font(.title2)
                                Text(kind.title).font(.caption)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(.indigo.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Section {
                if AIHelper.isAvailable {
                    TipView(aiTip)
                    HStack {
                        Button("開場白", systemImage: "sparkles") { runAI(openers: true) }
                        Spacer()
                        Button("整理重點", systemImage: "list.bullet.rectangle") { runAI(openers: false) }
                    }
                    .buttonStyle(.borderless)
                    .disabled(aiLoading)

                    if aiLoading {
                        ProgressView().frame(maxWidth: .infinity)
                    } else if !aiText.isEmpty {
                        Text(aiText)
                            .textSelection(.enabled)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    if aiError {
                        Label("AI 暫時無法回應", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Label("這台裝置沒有開啟 Apple Intelligence", systemImage: "sparkles")
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("AI")
            }

            if !person.notes.isEmpty {
                Section("筆記") { Text(person.notes) }
            }

            Section("紀錄") {
                if person.interactions.isEmpty {
                    Text("還沒有紀錄").foregroundStyle(.secondary)
                }
                ForEach(person.sortedInteractions) { item in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: item.kind.icon)
                            .foregroundStyle(.indigo)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.date, style: .date).font(.subheadline.bold())
                            if !item.note.isEmpty { Text(item.note) }
                        }
                    }
                    .swipeActions {
                        Button("刪除", role: .destructive) { context.delete(item) }
                    }
                }
            }
        }
        .animation(.snappy, value: aiText)
        .navigationTitle(person.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("編輯") { showEdit = true }
        }
        .sheet(isPresented: $showEdit) { PersonEditor(owner: person.owner, person: person) }
        .sheet(item: $logKind) { kind in
            LogSheet(kind: kind) { date, note in
                let wasDue = person.isDue
                let item = Interaction(date: date, kind: kind, note: note)
                person.interactions.append(item)
                if wasDue && !person.isDue { confetti += 1 }
            }
        }
        .confettiCannon(trigger: $confetti, num: 40, radius: 360)
    }

    private var header: some View {
        VStack(spacing: 10) {
            Avatar(person: person, size: 88)
            Text(person.name).font(.title.bold())
            HStack(spacing: 6) {
                Text(person.relation.title)
                Text("·")
                Text("每 \(person.cadenceDays) 天")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            Text(person.isDue ? "\(person.daysSince) 天沒聯絡" : "還有 \(person.cadenceDays - person.daysSince) 天")
                .font(.headline)
                .foregroundStyle(person.isDue ? .red : .indigo)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    private func runAI(openers: Bool) {
        aiTip.invalidate(reason: .actionPerformed)
        aiLoading = true
        aiError = false
        Task {
            do {
                aiText = openers ? try await AIHelper.openers(for: person)
                                 : try await AIHelper.summary(for: person)
            } catch {
                aiError = true
            }
            aiLoading = false
        }
    }
}

struct LogSheet: View {
    let kind: InteractionKind
    let onSave: (Date, String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("日期", selection: $date, in: ...Date(), displayedComponents: .date)
                TextField("聊了什麼", text: $note, axis: .vertical)
                    .lineLimit(3...6)
            }
            .navigationTitle(Text(kind.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("記下") { onSave(date, note); dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
