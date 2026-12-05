import Foundation
import FoundationModels

/// 用裝置上的 Apple Foundation Models，不需要 API key，資料不離開手機
@MainActor
enum AIHelper {
    static var isAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    private static func context(for person: Person) -> String {
        let recent = person.sortedInteractions.prefix(5).map {
            "- \($0.date.formatted(date: .abbreviated, time: .omitted)) \($0.kindRaw): \($0.note)"
        }.joined(separator: "\n")
        return """
        對象：\(person.name)（關係：\(person.relationRaw)）
        距離上次聯絡：\(person.daysSince) 天
        筆記：\(person.notes.isEmpty ? "無" : person.notes)
        最近互動：
        \(recent.isEmpty ? "無" : recent)
        """
    }

    /// 依筆記和最近互動，寫三則自然的開場訊息
    static func openers(for person: Person) async throws -> String {
        let session = LanguageModelSession(instructions: """
        你是幫使用者維繫人際關係的助理。用使用者裝置的語言回覆。
        寫 3 則可以直接傳出去的簡短訊息，每則一行、口語、自然、不浮誇，
        要引用筆記或最近互動裡的具體細節。不要編造沒提到的事。
        """)
        let response = try await session.respond(to: context(for: person))
        return response.content
    }

    /// 把零散筆記和互動整理成 3 點重點與 1 個下次可以聊的話題
    static func summary(for person: Person) async throws -> String {
        let session = LanguageModelSession(instructions: """
        用使用者裝置的語言回覆。根據資料整理出最多 3 點重點，
        再給 1 個下次可以聊的話題。用條列，簡短，不要編造。
        """)
        let response = try await session.respond(to: context(for: person))
        return response.content
    }
}
