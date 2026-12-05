import SwiftUI
import SwiftData
import TipKit

// MARK: - 今天該聯絡的人

struct TodayView: View {
    let owner: String
    @Query private var people: [Person]

    init(owner: String) {
        self.owner = owner
        _people = Query(filter: #Predicate<Person> { $0.owner == owner })
    }

    private var due: [Person] {
        people.filter(\.isDue).sorted { $0.urgency > $1.urgency }
    }

    private var upcoming: [Person] {
        people.filter { !$0.isDue }.sorted { $0.urgency > $1.urgency }.prefix(5).map { $0 }
    }

    var body: some View {
        NavigationStack {
            Group {
                if people.isEmpty {
                    ContentUnavailableView("還沒有人", systemImage: "person.2",
                                           description: Text("到「名單」新增想保持聯絡的人"))
                } else {
                    List {
                        Section {
                            if due.isEmpty {
                                Label("都聯絡過了", systemImage: "checkmark.seal.fill")
                                    .foregroundStyle(.green)
                            }
                            ForEach(due) { person in
                                NavigationLink(value: person) { PersonRow(person: person) }
                            }
                        } header: {
                            Text("該聯絡了")
                        }

                        if !upcoming.isEmpty {
                            Section("快到了") {
                                ForEach(upcoming) { person in
                                    NavigationLink(value: person) { PersonRow(person: person) }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("今天")
            .navigationDestination(for: Person.self) { PersonDetailView(person: $0) }
        }
    }
}

// MARK: - 名單

struct PeopleView: View {
    let owner: String
    @Environment(\.modelContext) private var context
    @Query private var people: [Person]
    @State private var search = ""
    @State private var showAdd = false
    private let addTip = AddPersonTip()

    init(owner: String) {
        self.owner = owner
        _people = Query(filter: #Predicate<Person> { $0.owner == owner }, sort: \Person.name)
    }

    private var filtered: [Person] {
        search.isEmpty ? people : people.filter {
            $0.name.localizedCaseInsensitiveContains(search) || $0.notes.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(filtered) { person in
                    NavigationLink(value: person) { PersonRow(person: person) }
                }
                .onDelete { offsets in
                    offsets.map { filtered[$0] }.forEach(context.delete)
                }
            }
            .overlay {
                if people.isEmpty {
                    ContentUnavailableView("還沒有人", systemImage: "person.2")
                } else if filtered.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
            .searchable(text: $search)
            .navigationTitle("名單")
            .navigationDestination(for: Person.self) { PersonDetailView(person: $0) }
            .toolbar {
                Button("新增", systemImage: "plus") {
                    addTip.invalidate(reason: .actionPerformed)
                    showAdd = true
                }
                .popoverTip(addTip)
            }
            .sheet(isPresented: $showAdd) { PersonEditor(owner: owner) }
        }
    }
}

struct PersonRow: View {
    let person: Person

    var body: some View {
        HStack(spacing: 12) {
            Avatar(person: person, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(person.name).font(.headline)
                Text(person.relation.title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            DueBadge(person: person)
        }
        .padding(.vertical, 2)
    }
}

struct Avatar: View {
    let person: Person
    let size: CGFloat

    var body: some View {
        Text(person.initials)
            .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(person.relation.color.gradient, in: Circle())
    }
}

/// 剩餘天數的圓環
struct DueBadge: View {
    let person: Person

    var body: some View {
        let progress = min(person.urgency, 1)
        ZStack {
            Circle().stroke(.quaternary, lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(person.isDue ? Color.red : Color.indigo,
                        style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(person.isDue ? "!" : "\(person.cadenceDays - person.daysSince)")
                .font(.caption2.bold())
                .monospacedDigit()
        }
        .frame(width: 34, height: 34)
        .animation(.snappy, value: progress)
    }
}

// MARK: - 新增／編輯

struct PersonEditor: View {
    let owner: String
    var person: Person?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var relation = Relation.friend
    @State private var cadence = 30
    @State private var hasBirthday = false
    @State private var birthday = Date()
    @State private var notes = ""

    private let cadences = [7, 14, 30, 60, 90, 180]

    var body: some View {
        NavigationStack {
            Form {
                TextField("名字", text: $name)
                Picker("關係", selection: $relation) {
                    ForEach(Relation.allCases) { Text($0.title).tag($0) }
                }
                Picker("多久聯絡一次", selection: $cadence) {
                    ForEach(cadences, id: \.self) { Text("\($0) 天").tag($0) }
                }
                Toggle("生日", isOn: $hasBirthday.animation())
                if hasBirthday {
                    DatePicker("日期", selection: $birthday, displayedComponents: .date)
                }
                Section("筆記") {
                    TextEditor(text: $notes).frame(minHeight: 100)
                }
            }
            .navigationTitle(person == nil ? "新增" : "編輯")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let person else { return }
        name = person.name
        relation = person.relation
        cadence = person.cadenceDays
        notes = person.notes
        if let b = person.birthday { hasBirthday = true; birthday = b }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if let person {
            person.name = trimmed
            person.relation = relation
            person.cadenceDays = cadence
            person.birthday = hasBirthday ? birthday : nil
            person.notes = notes
        } else {
            context.insert(Person(owner: owner, name: trimmed, relation: relation, cadenceDays: cadence,
                                  birthday: hasBirthday ? birthday : nil, notes: notes))
        }
        dismiss()
    }
}
