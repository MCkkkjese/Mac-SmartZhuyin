// 權限說明：為什麼需要、會做什麼、系統警告怎麼看、要按哪裡。歡迎頁和設定共用
import SwiftUI

enum PermissionGuide {
    /// macOS 27.3 起改名，步驟也不同，而且會先列出一整頁警告
    static var hasOverrideWarning: Bool {
        if #available(macOS 27.3, *) { return true }
        return false
    }

    static var name: String { hasOverrideWarning ? "覆蓋系統與 App 防護" : "輔助使用" }

    static var steps: [String] {
        hasOverrideWarning
            ? ["按「打開系統設定」，在清單下方按「＋」，選「智慧注音」。",
               "按左邊的「覆蓋系統防護」。",
               "每一項按「好」，再按「允許覆蓋系統與 App 防護」，並依系統指示確認身分。"]
            : ["按「打開系統設定」。",
               "在清單裡找到「智慧注音」，把開關打開。"]
    }
}

struct PermissionFacts: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            fact("checkmark.circle.fill", .green, "只在你按快捷鍵時，讀取目前輸入框的文字，改好再貼回去。")
            fact("checkmark.circle.fill", .green, "文字只在這台 Mac 上處理，不會上傳，也不會存下來。")
            fact("xmark.circle.fill", .secondary, "不會去看你的照片、訊息、郵件或瀏覽記錄。")
        }
    }

    private func fact(_ symbol: String, _ color: Color, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct PermissionWarningNote: View {
    var body: some View {
        if PermissionGuide.hasOverrideWarning {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.octagon.fill").foregroundStyle(.red).font(.title3)
                VStack(alignment: .leading, spacing: 3) {
                    Text("接下來會看到紅色警告").bold()
                    Text("macOS 對每個要這個權限的 App 都會這樣提醒，列的是權限最多能做到的事，包括照片和訊息。智慧注音只用來讀取和貼回文字。你不放心的話可以不開，之後也能隨時關掉。")
                        .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
        }
    }
}

struct PermissionSteps: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(PermissionGuide.steps.enumerated()), id: \.offset) { i, s in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(i + 1).").monospacedDigit().foregroundStyle(.secondary)
                    Text(s).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
