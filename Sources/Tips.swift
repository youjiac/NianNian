import SwiftUI
import TipKit

struct AddPersonTip: Tip {
    var title: Text { Text("加入第一個人") }
    var message: Text? { Text("設定多久聯絡一次，到期會出現在「今天」") }
    var image: Image? { Image(systemName: "person.badge.plus") }
}

struct LogTip: Tip {
    var title: Text { Text("聯絡完記一筆") }
    var message: Text? { Text("見面、電話或訊息都算，倒數會重新開始") }
    var image: Image? { Image(systemName: "checkmark.circle") }
}

struct AITip: Tip {
    var title: Text { Text("不知道說什麼？") }
    var message: Text? { Text("AI 會依你的筆記寫開場白") }
    var image: Image? { Image(systemName: "sparkles") }
}
