// 歡迎頁：歡迎 → 權限 → 選用法 → 完成
import SwiftUI

/// 兩種用法的說明，歡迎頁和設定共用
struct UsageModeCard: View {
    let mode: UsageMode
    let selected: Bool
    let action: () -> Void

    private var title: String { mode == .ime ? "智慧輸入法" : "一鍵修正" }
    private var summary: String {
        mode == .ime
            ? "安裝智慧注音輸入法。直接打字就好，注音會變中文，英文會留著，不用切換。"
            : "不換輸入法，繼續用原本的。忘了切換、打成亂碼時，按快捷鍵變回中文。"
    }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(selected ? Color.accentColor : .secondary)
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(title).font(.headline)
                        if mode == .ime {
                            Text("推薦").font(.caption).padding(.horizontal, 6).padding(.vertical, 1)
                                .background(Color.accentColor.opacity(0.2), in: Capsule())
                        } else {
                            Text("輔助功能").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Text(summary).font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    example.padding(.top, 2)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .contentShape(Rectangle())
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.12), lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title)。\(summary)")
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }

    private var example: some View {
        HStack(spacing: 8) {
            if mode == .ime {
                VStack(alignment: .leading, spacing: 4) {
                    Text("su").font(.system(.body, design: .monospaced)).underline()
                    Text("ㄋㄧ").padding(.horizontal, 8).padding(.vertical, 2)
                        .background(Color.primary.opacity(0.1), in: RoundedRectangle(cornerRadius: 5))
                }
                arrow
                Text("你").font(.title3)
            } else {
                Text("su3cl3").font(.system(.body, design: .monospaced))
                arrow
                Text(HotKey.load().display).padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Color.primary.opacity(0.1), in: RoundedRectangle(cornerRadius: 5))
                arrow
                Text("你好").font(.title3)
            }
        }
    }

    private var arrow: some View { Image(systemName: "arrow.right").foregroundStyle(.secondary) }
}

struct OnboardingView: View {
    enum Step { case welcome, permission, mode, done }

    @ObservedObject var model: AppModel
    let finish: () -> Void
    @State private var step = Step.welcome
    @State private var choice: UsageMode?
    @State private var sample = ""

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            content
            Spacer(minLength: 0)
            HStack { buttons }
        }
        .padding(32)
        .frame(width: 540, height: 600)
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in model.refresh() }
    }

    private var icon: some View {
        Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 112, height: 112).accessibilityHidden(true)
    }

    private func heading(_ title: String, _ text: String) -> some View {
        VStack(spacing: 8) {
            Text(title).font(.largeTitle.bold())
            Text(text).font(.title3).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var content: some View {
        switch step {
        case .welcome:
            VStack(spacing: 20) {
                icon
                heading("歡迎使用智慧注音", "直接打字就好。\n注音會變中文，英文會留著，不用切換輸入法。")
            }
        case .permission:
            VStack(spacing: 20) {
                Image(systemName: model.trusted ? "checkmark.shield.fill" : "lock.shield")
                    .font(.system(size: 64)).foregroundStyle(model.trusted ? .green : .accentColor)
                heading("先打開一個權限",
                        "智慧注音要有「輔助使用」權限，才能用快捷鍵把打成亂碼的文字修正成中文。")
                if model.trusted {
                    Label("權限已經打開", systemImage: "checkmark").foregroundStyle(.green)
                } else {
                    Button("打開系統設定") { model.openAccessibility() }.controlSize(.large)
                    Text("在清單裡找到「智慧注音」，把開關打開，再回到這裡。")
                        .font(.callout).foregroundStyle(.secondary)
                }
            }
        case .mode:
            VStack(spacing: 14) {
                heading("你想怎麼用？", "之後隨時可以在設定裡更換。").padding(.bottom, 6)
                ForEach([UsageMode.ime, .fix], id: \.self) { m in
                    UsageModeCard(mode: m, selected: choice == m) { choice = m }
                }
            }
        case .done:
            VStack(spacing: 18) {
                icon
                if model.mode == .ime {
                    if model.imeEnabled {
                        heading("可以開始打字了", "在下面試試看，打 su3cl3 或任何英文。")
                    } else {
                        heading("還差一步", "系統詢問要不要啟用「智慧注音」時，請按「允許」。")
                        Button("沒看到詢問？再試一次") { model.askToEnableIME() }.controlSize(.large)
                        Text("也可以到「系統設定 → 鍵盤 → 輸入方式 → 編輯」，按「＋」加入「智慧注音」。")
                            .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                } else {
                    heading("可以開始用了", "在下面用英文模式打 su3cl3，再按 \(model.hotKey.display)。")
                }
                TextField("在這裡試打", text: $sample).textFieldStyle(.roundedBorder).font(.title2).frame(width: 340)
                Text("智慧注音會待在螢幕上方的選單列。").font(.callout).foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        switch step {
        case .welcome:
            Spacer()
            Button("開始設定") { step = .permission }.keyboardShortcut(.defaultAction)
        case .permission:
            Button("返回") { step = .welcome }
            Spacer()
            if model.trusted {
                Button("繼續") { step = .mode }.keyboardShortcut(.defaultAction)
            } else {
                Button("稍後再說") { step = .mode }
            }
        case .mode:
            Button("返回") { step = .permission }
            Spacer()
            Button(choice == .ime ? "安裝並繼續" : "繼續") {
                if let choice, model.setMode(choice) { step = .done }
            }
            .keyboardShortcut(.defaultAction).disabled(choice == nil)
        case .done:
            Button("返回") { step = .mode }
            Spacer()
            Button("完成", action: finish)
        }
    }
}
