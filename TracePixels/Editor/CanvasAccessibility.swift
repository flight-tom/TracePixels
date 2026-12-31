import AppKit
import TracePixelsCore

/// 畫布的 VoiceOver 支援：把每個標註公開成一個可導覽的項目，按下（VO-Space）即選取它。
final class AnnotationAccessibilityElement: NSAccessibilityElement {
    var onSelect: (() -> Void)?

    override func accessibilityPerformPress() -> Bool {
        onSelect?()
        return true
    }
}

extension Annotation {
    /// 給 VoiceOver 唸的描述：類型、內容與位置（影像像素座標）。
    var accessibilityDescription: String {
        let center = bounds.center
        let position = String(localized: "位置 \(Int(center.x)), \(Int(center.y))")
        let name: String
        switch kind {
        case .arrow: name = String(localized: "箭頭")
        case .line: name = String(localized: "線條")
        case .rectangle: name = String(localized: "矩形")
        case .ellipse: name = String(localized: "橢圓")
        case .pen: name = String(localized: "手繪線")
        case .highlighter: name = String(localized: "螢光標示")
        case let .text(_, string): name = String(localized: "文字：\(string)")
        case let .step(_, number): name = String(localized: "步驟標記 \(number)")
        case .blur: name = String(localized: "模糊遮蔽")
        case .pixelate: name = String(localized: "馬賽克遮蔽")
        }
        return "\(name)，\(position)"
    }
}

extension CanvasView {
    func configureAccessibility() {
        setAccessibilityRole(.group)
        setAccessibilityLabel(String(localized: "影像畫布"))
    }

    /// 標註清單，由上到下（最上層的先唸）。同一個標註沿用同一個項目，並更新它的內容；
    /// 每次都建立新的項目會在交出去之後立刻被釋放，VoiceOver 只讀得到空的項目。
    func makeAccessibilityElements() -> [NSAccessibilityElement] {
        let annotations = viewModel.capture.annotations.sorted { $0.zIndex > $1.zIndex }
        let existing = Set(annotations.map(\.id))
        accessibilityElements = accessibilityElements.filter { existing.contains($0.key) }
        return annotations.map { annotation in
            let id = annotation.id
            let element = accessibilityElements[id] ?? makeAccessibilityElement(for: id)
            accessibilityElements[id] = element
            element.setAccessibilityLabel(annotation.accessibilityDescription)
            element.setAccessibilitySelected(viewModel.selection.contains(id))
            element.setAccessibilityFrameInParentSpace(viewRect(annotation.bounds))
            return element
        }
    }

    private func makeAccessibilityElement(for id: Annotation.ID) -> AnnotationAccessibilityElement {
        let element = AnnotationAccessibilityElement()
        element.setAccessibilityParent(self)
        element.setAccessibilityRole(.button)
        element.onSelect = { [weak self] in
            MainActor.assumeIsolated {
                self?.viewModel.setTool(.select)
                self?.viewModel.selection = [id]
            }
        }
        return element
    }
}
