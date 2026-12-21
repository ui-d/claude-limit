import AppKit

/// The marks used in the design, drawn from the same SVG paths as the website (`docs/index.html`).
enum BrandMark {
    static let claude = image(claudeSVG, size: 22, isTemplate: false)
    static let chatGPT = image(chatGPTSVG, size: 22, isTemplate: true)
    static let menuBar = menuBarGauge(size: 16)

    private static func image(_ svg: String, size: CGFloat, isTemplate: Bool) -> NSImage {
        let image = NSImage(data: Data(svg.utf8)) ?? NSImage()
        image.size = NSSize(width: size, height: size)
        image.isTemplate = isTemplate
        return image
    }

    /// The gauge cut out of a rounded square: a template image, so macOS tints it like other menu bar icons.
    private static func menuBarGauge(size: CGFloat) -> NSImage {
        let gauge = image(gaugeSVG, size: size, isTemplate: false)
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: size * 0.3, yRadius: size * 0.3).fill()
            gauge.draw(in: rect, from: .zero, operation: .destinationOut, fraction: 1)
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Miarka"
        return image
    }

    private static let gaugeSVG = """
    <svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" viewBox="0 0 40 40">\
    <g stroke="#000" fill="none" stroke-width="3.2" stroke-linecap="round">\
    <path d="M8 26a12 12 0 1 1 24 0" stroke-dasharray="1 6.4"/><path d="M20 24l7-9"/></g>\
    <circle cx="20" cy="24" r="3.4" fill="#000"/></svg>
    """

    private static let claudeSVG = """
    <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">\
    <path fill="#d66b41" d="M11 1h2l-.2 8 4-7 1.8 1-4.2 7 7-4 1 2-7.3 3 8 .1v2l-8-.1 7 4-1.2 1.9-6.7-4.4 \
    4 7.3-2 1-3.5-7.4.2 8h-2l.1-8-4 7.1-1.9-1 4.6-7-7.5 4-1-2 7.4-3.6-8 .3v-2l8-.3-7.1-3.8 1-1.8 7.2 4.4\
    -4.3-7 2-1 3.6 7.2Z"/></svg>
    """

    private static let chatGPTSVG: String = {
        let arcs = stride(from: 0, to: 360, by: 60).map { angle in
            #"<g transform="rotate(\#(angle) 12 12)"><path d="M9 11.27V6.3a5.4 5.4 0 0 1 9.8 2.1"/></g>"#
        }
        return """
        <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">\
        <g fill="none" stroke="#000" stroke-width="1.7" stroke-linejoin="round">\(arcs.joined())</g></svg>
        """
    }()
}
