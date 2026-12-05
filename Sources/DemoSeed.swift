import Foundation
import SwiftData
import TipKit

/// 只在帶 launch argument 時才動作，一般使用者不會觸發。
///   -resetData        啟動時先清空帳號、人物、紀錄，並登出、重設 TipKit
///   -seedDemo         建立測試帳號 demo / demo1234 與示範人物、紀錄，並登入為 demo
///   -demoLoggedOut    搭配 -seedDemo：資料建好但不登入（讓測試走一遍登入畫面）
///   -hideDemoTips     測試時隱藏會擋住操作的 Tip（只留詳情頁的 LogTip 展示 TipKit）
enum DemoSeed {
    private static let args = ProcessInfo.processInfo.arguments
    static var wantsReset: Bool { args.contains("-resetData") }
    static var wantsSeed: Bool { args.contains("-seedDemo") }

    static let username = "demo"
    static let password = "demo1234"

    /// 必須在 Tips.configure 之前呼叫
    static func prepareTips() {
        if wantsReset { try? Tips.resetDatastore() }
        if args.contains("-hideDemoTips") {
            Tips.hideTipsForTesting([AddPersonTip.self, AITip.self])
        }
    }

    @MainActor
    static func run(in context: ModelContext) {
        guard wantsReset || wantsSeed else { return }
        let defaults = UserDefaults.standard

        if wantsReset {
            try? context.delete(model: Interaction.self)
            try? context.delete(model: Person.self)
            try? context.delete(model: Account.self)
            try? context.save()
            defaults.set("", forKey: "currentUser")
        }
        guard wantsSeed else { return }

        let existing = (try? context.fetch(FetchDescriptor<Account>())) ?? []
        if !existing.contains(where: { $0.username == username }) {
            context.insert(Account(username: username, password: password))
        }

        let owner = username
        let hasPeople = ((try? context.fetch(FetchDescriptor<Person>(predicate: #Predicate { $0.owner == owner }))) ?? []).isEmpty == false
        if !hasPeople { insertPeople(owner: owner, in: context) }
        try? context.save()

        defaults.set(args.contains("-demoLoggedOut") ? "" : username, forKey: "currentUser")
    }

    private struct Seed {
        let name: String
        let relation: Relation
        let cadence: Int
        let notes: String
        /// (幾天前, 方式, 備註)，越近越前面
        let log: [(Int, InteractionKind, String)]
    }

    @MainActor
    private static func insertPeople(owner: String, in context: ModelContext) {
        let english = Bundle.main.preferredLocalizations.first?.hasPrefix("en") == true
        let seeds = english ? englishSeeds : chineseSeeds
        let cal = Calendar.current
        for seed in seeds {
            let person = Person(owner: owner, name: seed.name, relation: seed.relation,
                                cadenceDays: seed.cadence, notes: seed.notes)
            person.createdAt = cal.date(byAdding: .day, value: -70, to: .now) ?? .now
            context.insert(person)
            for (daysAgo, kind, note) in seed.log {
                let date = cal.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
                let item = Interaction(date: date, kind: kind, note: note)
                person.interactions.append(item)
            }
        }
    }

    private static let chineseSeeds: [Seed] = [
        Seed(name: "阿哲", relation: .work, cadence: 14,
             notes: "同組的前端工程師，下班常去跑步。最近在準備轉職面試。",
             log: [(20, .message, "問他面試準備得怎麼樣"), (34, .meet, "午餐聊到他想換到產品團隊"),
                   (49, .message, "分享了一篇 SwiftUI 的文章")]),
        Seed(name: "小美", relation: .friend, cadence: 30,
             notes: "大學同學，現在在台中當設計師。養了一隻叫麻糬的貓。",
             log: [(41, .call, "聊她搬家的事，說之後會北上"), (58, .message, "傳了麻糬的照片給我")]),
        Seed(name: "媽媽", relation: .family, cadence: 7,
             notes: "週末通常會去市場。膝蓋不太好，提醒她少爬樓梯。",
             log: [(9, .call, "問她膝蓋有沒有好一點"), (16, .call, "聊週末要回家吃飯"),
                   (24, .meet, "回家吃飯，一起煮了火鍋"), (33, .call, ""), (44, .call, "她說鄰居送了橘子"),
                   (55, .meet, "陪她去回診")]),
        Seed(name: "林老師", relation: .mentor, cadence: 60,
             notes: "大學專題的指導老師。推薦過幾本書，下次見面可以聊聊讀後感。",
             log: [(35, .message, "寄信報告專題的最新進度"), (62, .meet, "在研究室討論研究所的方向")]),
        Seed(name: "子豪", relation: .friend, cadence: 30,
             notes: "大學同學，喜歡手沖咖啡。約好找時間一起去看展。",
             log: [(12, .meet, "一起喝咖啡，聊他新買的磨豆機"), (47, .message, "約了之後去看展")]),
        Seed(name: "怡君", relation: .work, cadence: 14,
             notes: "專案的設計夥伴，下週要一起交一份提案。",
             log: [(3, .message, "確認提案的時程"), (10, .meet, "開會討論畫面的修改"),
                   (21, .message, "傳了新版的設計稿給我"), (37, .call, "討論專案分工")])
    ]

    private static let englishSeeds: [Seed] = [
        Seed(name: "Jason", relation: .work, cadence: 14,
             notes: "Front-end engineer on my team. Runs after work. Preparing for job interviews lately.",
             log: [(20, .message, "Asked how his interview prep is going"), (34, .meet, "Lunch, talked about moving to the product team"),
                   (49, .message, "Shared an article about SwiftUI")]),
        Seed(name: "Emily", relation: .friend, cadence: 30,
             notes: "College friend, now a designer in Taichung. Has a cat named Mochi.",
             log: [(41, .call, "Talked about her moving, might come north soon"), (58, .message, "Sent photos of Mochi")]),
        Seed(name: "Mom", relation: .family, cadence: 7,
             notes: "Usually goes to the market on weekends. Her knee is not great, remind her to avoid stairs.",
             log: [(9, .call, "Asked if her knee is better"), (16, .call, "Planned dinner at home this weekend"),
                   (24, .meet, "Dinner at home, we made hot pot"), (33, .call, ""), (44, .call, "A neighbor gave her some oranges"),
                   (55, .meet, "Went with her to the clinic")]),
        Seed(name: "Prof. Lin", relation: .mentor, cadence: 60,
             notes: "Advisor for my capstone project. Recommended a few books, good to chat about them next time.",
             log: [(35, .message, "Emailed the latest project progress"), (62, .meet, "Talked about grad school in the lab")]),
        Seed(name: "Kevin", relation: .friend, cadence: 30,
             notes: "College friend who loves pour-over coffee. We plan to see an exhibition together.",
             log: [(12, .meet, "Coffee together, he got a new grinder"), (47, .message, "Planned to see an exhibition")]),
        Seed(name: "Amy", relation: .work, cadence: 14,
             notes: "Design partner on the project. We submit a proposal together next week.",
             log: [(3, .message, "Confirmed the proposal schedule"), (10, .meet, "Meeting about screen revisions"),
                   (21, .message, "Sent me the new design draft"), (37, .call, "Discussed how to split the work")])
    ]
}
