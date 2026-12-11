import CoreGraphics
import Foundation

// Converts Lucide SVG icons (24×24, drawn with strokes) into custom SF Symbol templates, which
// only accept filled shapes. Run it through generate-lucide-symbols.sh.

let iconNames = [
    "arrow-up-right", "ban", "calendar", "chevron-left", "chevron-right", "circle",
    "circle-ellipsis", "circle-user", "eye-off", "flag", "gift", "info", "key-round",
    "lock", "map-pin", "message-square-text", "pencil", "plus", "send", "share", "shuffle",
    "tag", "trash-2", "triangle-alert", "user", "user-round-plus", "users", "x"
]

/// Icons with the circle filled and the rest of the drawing cut out of it, named `<icon>Fill`.
let filledIconNames = ["circle-check"]

/// Icons that Lucide draws small inside the 24×24 box, enlarged to the size of the matching SF
/// Symbol. The stroke keeps its thickness.
let enlargements: [String: CGFloat] = [
    "arrow-up-right": 1.3, "chevron-left": 1.35, "chevron-right": 1.35, "plus": 1.15, "x": 1.25
]

// MARK: - Reading the SVG

struct Drawing {
    var strokes: [CGPath] = []
    var fills: [CGPath] = []
}

/// Reads the elements used by the icons above: path, circle and rect. Anything else stops the script.
final class SVGReader: NSObject, XMLParserDelegate {
    private(set) var drawing = Drawing()

    func parser(
        _ parser: XMLParser,
        didStartElement name: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String] = [:]
    ) {
        func number(_ key: String) -> CGFloat { CGFloat(Double(attributes[key] ?? "0") ?? 0) }
        let path: CGPath
        switch name {
        case "svg":
            return
        case "path":
            var parser = PathParser(attributes["d"] ?? "")
            path = parser.parse()
        case "circle":
            let radius = number("r")
            let origin = CGPoint(x: number("cx") - radius, y: number("cy") - radius)
            path = CGPath(ellipseIn: CGRect(origin: origin, size: CGSize(width: radius * 2, height: radius * 2)), transform: nil)
        case "rect":
            let rect = CGRect(x: number("x"), y: number("y"), width: number("width"), height: number("height"))
            path = CGPath(roundedRect: rect, cornerWidth: number("rx"), cornerHeight: number("rx"), transform: nil)
        default:
            fatalError("Unsupported SVG element: \(name)")
        }
        drawing.strokes.append(path)
        if attributes["fill"] == "currentColor" {
            drawing.fills.append(path)
        }
    }
}

/// Parses the `d` attribute of an SVG path.
struct PathParser {
    private let characters: [Character]
    private var index = 0
    private let path = CGMutablePath()
    private var current = CGPoint.zero
    private var start = CGPoint.zero
    /// Last control point, mirrored by the S and T commands.
    private var control: CGPoint?

    init(_ text: String) {
        characters = Array(text)
    }

    mutating func parse() -> CGPath {
        var command: Character = "M"
        while skipSeparators(), index < characters.count {
            if characters[index].isLetter {
                command = characters[index]
                index += 1
            }
            apply(command)
            // Extra coordinate pairs after a move are lines.
            if command == "M" { command = "L" }
            if command == "m" { command = "l" }
        }
        return path
    }

    private mutating func apply(_ command: Character) {
        let isRelative = command.isLowercase
        let base = isRelative ? current : .zero
        var newControl: CGPoint?
        switch command.uppercased() {
        case "M":
            current = point(base)
            start = current
            path.move(to: current)
        case "L":
            current = point(base)
            path.addLine(to: current)
        case "H":
            current.x = base.x + number()
            path.addLine(to: current)
        case "V":
            current.y = base.y + number()
            path.addLine(to: current)
        case "C", "S":
            let first = command.uppercased() == "C" ? point(base) : mirroredControl
            let second = point(base)
            current = point(base)
            path.addCurve(to: current, control1: first, control2: second)
            newControl = second
        case "Q", "T":
            let middle = command.uppercased() == "Q" ? point(base) : mirroredControl
            current = point(base)
            path.addQuadCurve(to: current, control: middle)
            newControl = middle
        case "A":
            let radii = CGSize(width: number(), height: number())
            let rotation = number() * .pi / 180
            let isLarge = flag()
            let isClockwise = flag()
            let end = point(base)
            addArc(to: end, radii: radii, rotation: rotation, isLarge: isLarge, isClockwise: isClockwise)
            current = end
        case "Z":
            path.closeSubpath()
            current = start
        default:
            fatalError("Unsupported path command: \(command)")
        }
        control = newControl
    }

    private var mirroredControl: CGPoint {
        guard let control else { return current }
        return CGPoint(x: 2 * current.x - control.x, y: 2 * current.y - control.y)
    }

    /// Endpoint to center conversion from the SVG specification (appendix B.2.4).
    private func addArc(to end: CGPoint, radii: CGSize, rotation: CGFloat, isLarge: Bool, isClockwise: Bool) {
        guard end != current, radii.width > 0, radii.height > 0 else {
            path.addLine(to: end)
            return
        }
        let dx = (current.x - end.x) / 2
        let dy = (current.y - end.y) / 2
        let x = cos(rotation) * dx + sin(rotation) * dy
        let y = -sin(rotation) * dx + cos(rotation) * dy
        let scale = max(1, sqrt(x * x / (radii.width * radii.width) + y * y / (radii.height * radii.height)))
        let rx = radii.width * scale
        let ry = radii.height * scale
        let divisor = rx * rx * y * y + ry * ry * x * x
        let factor = sqrt(max(0, (rx * rx * ry * ry - divisor) / divisor)) * (isLarge == isClockwise ? -1 : 1)
        let cx = factor * rx * y / ry
        let cy = -factor * ry * x / rx
        let startAngle = atan2((y - cy) / ry, (x - cx) / rx)
        var sweep = atan2((-y - cy) / ry, (-x - cx) / rx) - startAngle
        if isClockwise, sweep < 0 { sweep += 2 * .pi }
        if !isClockwise, sweep > 0 { sweep -= 2 * .pi }
        let center = CGPoint(
            x: cos(rotation) * cx - sin(rotation) * cy + (current.x + end.x) / 2,
            y: sin(rotation) * cx + cos(rotation) * cy + (current.y + end.y) / 2
        )
        let transform = CGAffineTransform(translationX: center.x, y: center.y)
            .rotated(by: rotation)
            .scaledBy(x: rx, y: ry)
        path.addRelativeArc(center: .zero, radius: 1, startAngle: startAngle, delta: sweep, transform: transform)
    }

    @discardableResult
    private mutating func skipSeparators() -> Bool {
        while index < characters.count, characters[index].isWhitespace || characters[index] == "," { index += 1 }
        return true
    }

    private mutating func flag() -> Bool {
        skipSeparators()
        defer { index += 1 }
        return characters[index] == "1"
    }

    private mutating func point(_ base: CGPoint) -> CGPoint {
        let x = number()
        let y = number()
        return CGPoint(x: base.x + x, y: base.y + y)
    }

    private mutating func number() -> CGFloat {
        skipSeparators()
        var text = ""
        while index < characters.count {
            let character = characters[index]
            let isSign = (character == "-" || character == "+") && text.isEmpty
            let isDot = character == "." && !text.contains(".")
            guard character.isNumber || isSign || isDot else { break }
            text.append(character)
            index += 1
        }
        guard let value = Double(text) else { fatalError("Bad number in a path at offset \(index)") }
        return CGFloat(value)
    }
}

// MARK: - Outlining

func outline(_ path: CGPath, lineWidth: CGFloat) -> CGPath {
    path.copy(strokingWithWidth: lineWidth, lineCap: .round, lineJoin: .round, miterLimit: 10)
}

func shape(of drawing: Drawing, lineWidth: CGFloat) -> CGPath {
    let outlines = drawing.strokes.map { outline($0, lineWidth: lineWidth) } + drawing.fills
    return outlines.reduce(CGMutablePath() as CGPath) { $0.union($1) }
}

/// The first stroke (the circle) filled, with the others cut out of it.
func filledShape(of drawing: Drawing, lineWidth: CGFloat) -> CGPath {
    guard let circle = drawing.strokes.first else { fatalError("A filled icon needs a circle") }
    let disc = circle.union(outline(circle, lineWidth: lineWidth))
    return drawing.strokes.dropFirst().reduce(disc) { $0.subtracting(outline($1, lineWidth: lineWidth)) }
}

func svgData(of path: CGPath) -> String {
    func text(_ point: CGPoint) -> String { String(format: "%.3f %.3f", point.x, point.y) }
    var parts: [String] = []
    var current = CGPoint.zero
    path.applyWithBlock { pointer in
        let element = pointer.pointee
        let points = element.points
        switch element.type {
        case .moveToPoint:
            parts.append("M\(text(points[0]))")
            current = points[0]
        case .addLineToPoint:
            parts.append("L\(text(points[0]))")
            current = points[0]
        case .addQuadCurveToPoint:
            let first = CGPoint(x: current.x + (points[0].x - current.x) * 2 / 3, y: current.y + (points[0].y - current.y) * 2 / 3)
            let second = CGPoint(x: points[1].x + (points[0].x - points[1].x) * 2 / 3, y: points[1].y + (points[0].y - points[1].y) * 2 / 3)
            parts.append("C\(text(first)) \(text(second)) \(text(points[1]))")
            current = points[1]
        case .addCurveToPoint:
            parts.append("C\(text(points[0])) \(text(points[1])) \(text(points[2]))")
            current = points[2]
        case .closeSubpath:
            parts.append("Z")
        @unknown default:
            fatalError("Unknown path element")
        }
    }
    return parts.joined(separator: " ")
}

// MARK: - Symbol template

// The template is drawn at 100 pt. The unit sizes make a Lucide icon as large as the SF Symbol of
// the same scale (a 22-unit circle matches the `circle` symbol), and the stroke close to the text.
let capHeight: CGFloat = 70.459
let scales: [(name: String, baseline: CGFloat, unit: CGFloat)] = [
    ("S", 696, 3.53), ("M", 1126, 4.5), ("L", 1556, 5.76)
]
/// Regular keeps Lucide's stroke. Semibold goes next to semibold titles, such as on `PrimaryButton`.
let weights: [(name: String, x: CGFloat, lineWidth: CGFloat)] = [
    ("Regular", 1450, 2), ("Semibold", 2043, 2.5)
]
/// Space on each side of the drawing, in Lucide units.
let sideMargin: CGFloat = 2

func template(enlargement: CGFloat = 1, shapeForLineWidth: (CGFloat) -> CGPath) -> String {
    var guides = ""
    var symbols = ""
    for scale in scales {
        let unit = scale.unit * enlargement
        guides += "  <line id=\"Baseline-\(scale.name)\" x1=\"263\" x2=\"3036\" y1=\"\(scale.baseline)\" y2=\"\(scale.baseline)\"/>\n"
        guides += "  <line id=\"Capline-\(scale.name)\" x1=\"263\" x2=\"3036\" y1=\"\(scale.baseline - capHeight)\" y2=\"\(scale.baseline - capHeight)\"/>\n"
        for weight in weights {
            let shape = shapeForLineWidth(weight.lineWidth / enlargement)
            let bounds = shape.boundingBoxOfPath
            let id = "\(weight.name)-\(scale.name)"
            let width = (bounds.width + sideMargin * 2) * unit
            for (side, x) in [("left", weight.x), ("right", weight.x + width)] {
                guides += String(
                    format: "  <line id=\"\(side)-margin-\(id)\" x1=\"%.3f\" x2=\"%.3f\" y1=\"%.3f\" y2=\"%.3f\"/>\n",
                    x, x, scale.baseline - 96, scale.baseline + 24
                )
            }
            // The middle of the 24×24 box sits on the middle of the capital letters.
            var transform = CGAffineTransform(translationX: 0, y: -capHeight / 2)
                .scaledBy(x: unit, y: unit)
                .translatedBy(x: sideMargin - bounds.minX, y: -12)
            guard let placed = shape.copy(using: &transform) else { fatalError("Could not place \(id)") }
            symbols += "  <g id=\"\(id)\" transform=\"matrix(1 0 0 1 \(weight.x) \(scale.baseline))\">\n"
            symbols += "   <path d=\"\(svgData(of: placed))\"/>\n  </g>\n"
        }
    }
    return """
    <?xml version="1.0" encoding="UTF-8"?>
    <svg version="1.1" xmlns="http://www.w3.org/2000/svg" width="3300" height="2200">
     <g id="Notes">
      <rect height="2200" id="artboard" style="fill:white;opacity:1" width="3300" x="0" y="0"/>
      <text id="template-version" style="stroke:none;fill:black;font-family:sans-serif;font-size:13;text-anchor:end;" transform="matrix(1 0 0 1 3036 1933)">Template v.3.0</text>
     </g>
     <g id="Guides" style="fill:none;stroke:#27AAE1;stroke-width:0.5">
    \(guides) </g>
     <g id="Symbols">
    \(symbols) </g>
    </svg>

    """
}

// MARK: - Writing the Asset Catalog

func write(_ text: String, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try text.write(to: url, atomically: true, encoding: .utf8)
}

func writeSymbol(named name: String, svg: String, in folder: URL) throws {
    let set = folder.appendingPathComponent("\(name).symbolset")
    try write(svg, to: set.appendingPathComponent("\(name).svg"))
    try write("""
    {
      "info" : {
        "author" : "xcode",
        "version" : 1
      },
      "symbols" : [
        {
          "filename" : "\(name).svg",
          "idiom" : "universal"
        }
      ]
    }

    """, to: set.appendingPathComponent("Contents.json"))
}

func assetName(_ iconName: String) -> String {
    "Lucide" + iconName.split(separator: "-").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined()
}

guard CommandLine.arguments.count == 3 else {
    fatalError("Usage: generate <lucide icons folder> <asset catalog folder>")
}
let iconsFolder = URL(fileURLWithPath: CommandLine.arguments[1])
let outputFolder = URL(fileURLWithPath: CommandLine.arguments[2])

try write("""
{
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}

""", to: outputFolder.appendingPathComponent("Contents.json"))

func readDrawing(_ iconName: String) throws -> Drawing {
    let reader = SVGReader()
    let parser = XMLParser(data: try Data(contentsOf: iconsFolder.appendingPathComponent("\(iconName).svg")))
    parser.delegate = reader
    guard parser.parse() else { fatalError("Could not read \(iconName).svg") }
    return reader.drawing
}

for iconName in iconNames {
    let drawing = try readDrawing(iconName)
    let svg = template(enlargement: enlargements[iconName] ?? 1) { shape(of: drawing, lineWidth: $0) }
    try writeSymbol(named: assetName(iconName), svg: svg, in: outputFolder)
}

for iconName in filledIconNames {
    let drawing = try readDrawing(iconName)
    let svg = template { filledShape(of: drawing, lineWidth: $0) }
    try writeSymbol(named: assetName(iconName) + "Fill", svg: svg, in: outputFolder)
}
