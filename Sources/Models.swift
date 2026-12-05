import Foundation
import SwiftData
import CryptoKit
import SwiftUI

@Model
final class Account {
    @Attribute(.unique) var username: String
    var passwordHash: String
    var createdAt: Date

    init(username: String, password: String) {
        self.username = username
        self.passwordHash = Account.hash(password, salt: username)
        self.createdAt = .now
    }

    func verify(_ password: String) -> Bool {
        passwordHash == Account.hash(password, salt: username)
    }

    static func hash(_ password: String, salt: String) -> String {
        let digest = SHA256.hash(data: Data((salt + ":" + password).utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

enum Relation: String, Codable, CaseIterable, Identifiable {
    case family, friend, work, mentor, other
    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .family: "家人"
        case .friend: "朋友"
        case .work: "同事"
        case .mentor: "師長"
        case .other: "其他"
        }
    }

    var color: Color {
        switch self {
        case .family: .pink
        case .friend: .orange
        case .work: .blue
        case .mentor: .purple
        case .other: .gray
        }
    }
}

enum InteractionKind: String, Codable, CaseIterable, Identifiable {
    case meet, call, message
    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .meet: "見面"
        case .call: "電話"
        case .message: "訊息"
        }
    }

    var icon: String {
        switch self {
        case .meet: "cup.and.saucer.fill"
        case .call: "phone.fill"
        case .message: "bubble.left.fill"
        }
    }
}

@Model
final class Person {
    var owner: String
    var name: String
    var relationRaw: String
    var cadenceDays: Int
    var birthday: Date?
    var notes: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \Interaction.person)
    var interactions: [Interaction] = []

    init(owner: String, name: String, relation: Relation, cadenceDays: Int, birthday: Date? = nil, notes: String = "") {
        self.owner = owner
        self.name = name
        self.relationRaw = relation.rawValue
        self.cadenceDays = cadenceDays
        self.birthday = birthday
        self.notes = notes
        self.createdAt = .now
    }

    var relation: Relation {
        get { Relation(rawValue: relationRaw) ?? .other }
        set { relationRaw = newValue.rawValue }
    }

    var lastContact: Date? {
        interactions.map(\.date).max()
    }

    /// 距離上次聯絡幾天；沒有紀錄時從建立日算
    var daysSince: Int {
        let from = lastContact ?? createdAt
        return Calendar.current.dateComponents([.day], from: from, to: .now).day ?? 0
    }

    /// 1 以上代表該聯絡了
    var urgency: Double {
        Double(daysSince) / Double(max(cadenceDays, 1))
    }

    var isDue: Bool { urgency >= 1 }

    var initials: String {
        String(name.prefix(1))
    }

    var sortedInteractions: [Interaction] {
        interactions.sorted { $0.date > $1.date }
    }
}

@Model
final class Interaction {
    var date: Date
    var kindRaw: String
    var note: String
    var person: Person?

    init(date: Date = .now, kind: InteractionKind, note: String = "") {
        self.date = date
        self.kindRaw = kind.rawValue
        self.note = note
    }

    var kind: InteractionKind {
        InteractionKind(rawValue: kindRaw) ?? .message
    }
}
