import Foundation

/// 「關於」視窗的文字（功能 004）。應使用者要求一律英文，不隨介面語言改變，
/// 所以寫在這裡、以 `Text(verbatim:)` 顯示，不放進 `Localizable.xcstrings`（FR-057）。
enum AboutContent {
    static let tagline = "A screenshot and annotation tool for macOS"

    static var version: String { "Version \(info("CFBundleShortVersionString")) (\(info("CFBundleVersion")))" }

    /// 著作權人只寫在專案設定的 `INFOPLIST_KEY_NSHumanReadableCopyright`（與 README 相同）。
    static var copyright: String { info("NSHumanReadableCopyright") }

    static let license = """
        TracePixels is free software under the GNU General Public License, version 3 (GPL-3.0). \
        You may use, modify and redistribute it. If you distribute it, you must provide the source code \
        under the same license. The DOWAY name and logo are not covered by this license.
        """

    static let warranty = """
        It comes with no warranty, to the extent permitted by law. It uses only Apple’s frameworks \
        and contains no third-party code.
        """

    static let sourceCode = URL(string: "https://github.com/flight-tom/TracePixels")!
    /// 公開在 DOWAY 的 YouTube 頻道。已發布的 App 都會連到這裡，所以影片不要刪除重傳（FR-062）。
    static let tutorial = URL(string: "https://youtu.be/gh-9ra7YQvY")!
    static let website = URL(string: "https://www.doway.com.tw")!

    /// 公司介紹與產品說明取自官網英文版，公司介紹更新時要一起改（FR-060）。
    static let doway = try! AttributedString(markdown: """
        [DOWAY Technology Co., Ltd.](https://www.doway.com.tw) studies open data, fintech and AI to turn them into \
        products anyone can open and use: professional-grade tools for more people, at everyday prices.
        """)

    struct Product {
        let name: String
        let url: URL
        let summary: String
    }

    /// 有英文版的連到英文版；StockWar 只有繁體中文網站。TracePixels 自己不列。
    static let products = [
        Product(name: "StockWar", url: URL(string: "https://www.stockwar.com.tw")!,
                summary: "Screen Taiwan stocks and run simulated backtests."),
        Product(name: "PageSnap", url: URL(string: "https://www.pagesnap.biz/en/")!,
                summary: "Fill in one form and get a landing page, written by AI."),
        Product(name: "PageHello", url: URL(string: "https://www.pagehello.biz/en")!,
                summary: "Add live chat to your website with one line of code."),
        Product(name: "EzAccounting", url: URL(string: "https://github.com/doway/EzAccounting")!,
                summary: "Accounting for one-person companies in Taiwan."),
    ]

    /// 隨 App 附上的 `LICENSE`（專案檔直接引用 repo 根目錄的檔案，沒有第二份）。
    static var licenseText: String {
        Bundle.main.url(forResource: "LICENSE", withExtension: nil).flatMap { try? String(contentsOf: $0, encoding: .utf8) }
            ?? "The license file is missing. Read it at https://www.gnu.org/licenses/gpl-3.0.html"
    }

    private static func info(_ key: String) -> String { Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "" }
}
