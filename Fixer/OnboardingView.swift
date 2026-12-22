// 歡迎頁：歡迎 → 權限 → 選用法 → 完成
import SwiftUI

/// 兩種用法的說明，歡迎頁和設定共用
struct UsageModeCard: View {
    let mode: UsageMode
    let selected: Bool
    /// 歡迎頁放示範影片，設定裡空間小，只放簡圖
    var showsClip = false
    let action: () -> Void

    private var title: String { mode == .ime ? "智慧輸入法" : "一鍵修正" }
    private var summary: String {
        mode == .ime
            ? "直接打字就好，注音會變中文，英文會留著，不用切換。會安裝智慧注音輸入法。"
            : "用原本的輸入法打成亂碼時，按 \(HotKey.load().display) 變回中文。需要多開一個權限。"
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
            if showsClip {
                ModeClip(mode: mode).aspectRatio(2.5, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 8)).allowsHitTesting(false)
            }
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: selected ? "checkmark.square.fill" : "square")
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
                    if !showsClip { example.padding(.top, 2) }
                }
                Spacer(minLength: 0)
            }
            if showsClip { Spacer(minLength: 0) }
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
    @State private var choice: Set<UsageMode> = [.ime]
    @State private var sample = ""

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            content
            Spacer(minLength: 0)
            HStack { buttons }
        }
        .padding(32)
        .frame(width: 760, height: 640)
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

    private func tip(_ question: String, _ answer: String) -> some View {
        HStack(spacing: 6) {
            Text(question).bold()
            Text(answer).foregroundStyle(.secondary)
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
            if model.trusted {
                VStack(spacing: 20) {
                    Image(systemName: "checkmark.shield.fill").font(.system(size: 64)).foregroundStyle(.green)
                    heading("權限已經打開", "一鍵修正可以用了。想關掉的話，隨時可以到系統設定移除。")
                }
            } else {
                VStack(spacing: 16) {
                    heading("「一鍵修正」需要一個權限",
                            "只想用智慧輸入法的話不需要，直接略過就好。")
                    VStack(alignment: .leading, spacing: 16) {
                        Text("一鍵修正要幫你把亂碼換成中文，得能讀取和貼回別的 App 裡的文字，所以 macOS 要你先同意「\(PermissionGuide.name)」。")
                            .fixedSize(horizontal: false, vertical: true)
                        PermissionFacts()
                        PermissionWarningNote()
                        PermissionSteps()
                    }
                    Button("打開系統設定") { model.openAccessibility() }.controlSize(.large)
                }
            }
        case .mode:
            VStack(spacing: 14) {
                heading("你想怎麼用？", "可以只選一種，也可以兩種都選。").padding(.bottom, 6)
                HStack(spacing: 14) {
                    ForEach(UsageMode.allCases, id: \.self) { m in
                        UsageModeCard(mode: m, selected: choice.contains(m), showsClip: true) {
                            choice.formSymmetricDifference([m])
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 6) {
                    tip("不知道選哪個？", "選「智慧輸入法」就好，平常打字用這個就夠了。")
                    tip("不想換掉現在的輸入法？", "只選「一鍵修正」。")
                    tip("偶爾還是會用到別的輸入法？", "兩種都選，打錯時還能補救。")
                }
                .padding(.top, 6)
                Text("之後隨時可以在設定裡更換。").font(.callout).foregroundStyle(.secondary)
            }
        case .done:
            VStack(spacing: 18) {
                icon
                if model.modes.contains(.ime) {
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
                if model.modes.contains(.fix) && !model.trusted {
                    HStack {
                        Text("一鍵修正還沒有權限，按快捷鍵不會有反應。").foregroundStyle(.orange)
                        Button("去打開") { step = .permission }
                    }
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
                Button("略過，我只用智慧輸入法") { step = .mode }
            }
        case .mode:
            Button("返回") { step = .permission }
            Spacer()
            Button(choice.contains(.ime) ? "安裝並繼續" : "繼續") {
                if model.setModes(choice) { step = .done }
            }
            .keyboardShortcut(.defaultAction).disabled(choice.isEmpty)
        case .done:
            Button("返回") { step = .mode }
            Spacer()
            Button("完成", action: finish)
        }
    }
}
