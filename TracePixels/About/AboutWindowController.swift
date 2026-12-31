import AppKit
import Carbon.HIToolbox
import SwiftUI

/// 「關於 TracePixels」視窗：版本、授權與 DOWAY 介紹（功能 004）。
final class AboutWindowController: NSWindowController {
    init() {
        let window = AboutWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: true)
        let hosting = NSHostingController(rootView: AboutView { [weak window] in window?.close() })
        window.contentViewController = hosting
        // 顯示之前就要有正確的大小，否則會以高度 0 置中，視窗出現後偏下。
        window.setContentSize(hosting.view.fittingSize)
        window.title = "About TracePixels"
        window.isReleasedWhenClosed = false
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) 未實作") }

    /// 與偏好設定相同，不觸發 Dock 圖示（FR-029、FR-056）。
    func show() {
        if window?.isVisible != true { window?.center() }
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

/// Return 由預設按鈕處理。一個 SwiftUI 按鈕只能有一組快速鍵，而 `NSWindow` 收到 Esc 時也不會呼叫
/// `cancelOperation:`，所以 Esc 在這裡處理。
private final class AboutWindow: NSWindow {
    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) { close() } else { super.keyDown(with: event) }
    }
}

private struct AboutView: View {
    let close: () -> Void
    @Environment(\.openURL) private var openURL
    @State private var showsLicense = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 88, height: 88)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: "TracePixels").font(.largeTitle.weight(.semibold))
                    Text(verbatim: AboutContent.version).foregroundStyle(.secondary)
                    Text(verbatim: AboutContent.tagline)
                    Link(destination: AboutContent.tutorial) { Text(verbatim: "Watch the tutorial on YouTube") }
                }
            }

            card("Copyright & License") {
                Text(verbatim: AboutContent.copyright)
                Text(verbatim: AboutContent.license)
                Text(verbatim: AboutContent.warranty)
                HStack {
                    Button { showsLicense = true } label: { Text(verbatim: "License") }
                    Button { openURL(AboutContent.sourceCode) } label: { Text(verbatim: "Source Code") }
                }
            }

            card("About DOWAY") {
                HStack {
                    Link(destination: AboutContent.website) {
                        Image("DOWAYLogo").resizable().interpolation(.high).scaledToFit().frame(height: 30)
                    }
                    .accessibilityLabel(Text(verbatim: "DOWAY"))
                    Spacer()
                    Link(destination: AboutContent.website) { Text(verbatim: "www.doway.com.tw") }
                }
                Text(AboutContent.doway)
                Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 4) {
                    ForEach(AboutContent.products, id: \.name) { product in
                        GridRow {
                            Link(destination: product.url) { Text(verbatim: product.name) }
                            Text(verbatim: product.summary)
                        }
                    }
                }
            }

            Button(action: close) { Text(verbatim: "Close").frame(minWidth: 56) }
                .keyboardShortcut(.defaultAction)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .textSelection(.enabled)
        .padding(24)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .sheet(isPresented: $showsLicense) { LicenseView() }
    }

    private func card(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: title).font(.headline).accessibilityAddTraits(.isHeader)
                content().fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
        }
    }
}

/// 授權全文，唯讀。不用外部程式開啟：改到套件內的檔案會讓簽章失效（FR-059）。
struct LicenseView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .trailing, spacing: 12) {
            ScrollView {
                Text(verbatim: AboutContent.licenseText)
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .background(Color(nsColor: .textBackgroundColor))
            Button { dismiss() } label: { Text(verbatim: "Done").frame(minWidth: 56) }
                .keyboardShortcut(.cancelAction)
        }
        .padding(16)
        .frame(width: 600, height: 520)
    }
}
