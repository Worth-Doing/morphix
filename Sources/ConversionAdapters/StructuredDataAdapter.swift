import Foundation
import ConversionDomain
import Utilities

/// Structured-data conversions using only Foundation (no 3rd-party YAML/TOML
/// dependency for this phase):
///
///   • `.json` → `.json` — pretty-print or minify (per `jsonPretty`)
///   • `.json` → `.xml`  — render the decoded tree as XML
///   • `.xml`  → `.json` — SAX-parse into a nested dictionary
///   • `.json` → `.csv`  — flat array-of-objects → CSV
///   • `.csv`  → `.json` — rows → array of objects keyed by header
public struct StructuredDataAdapter: ConversionAdapter {
    public let id = "data.structured"
    public let displayName = "Structured Data"

    public init() {}

    public var capabilities: [Capability] {
        [
            Capability(source: .file(.json), target: .json),
            Capability(source: .file(.json), target: .xml),
            Capability(source: .file(.xml),  target: .json),
            Capability(source: .file(.json), target: .csv),
            Capability(source: .file(.csv),  target: .json)
        ]
    }

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job
        guard case .file(let url, let sourceFormat) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue)
        }

        context.progress(0.1)

        let data: Data
        do { data = try Data(contentsOf: url) }
        catch { throw ConversionError.fileReadFailed(url.path, underlying: error.localizedDescription) }

        context.progress(0.3)

        let output: Data
        switch (sourceFormat, job.target) {
        case (.json, .json):
            output = try formatJSON(data, pretty: job.options.jsonPretty)
        case (.json, .xml):
            let value = try parseJSON(data)
            output = Data(renderXML(from: value).utf8)
        case (.xml, .json):
            let value = try parseXML(data)
            output = try encodeJSON(value, pretty: job.options.jsonPretty)
        case (.json, .csv):
            let value = try parseJSON(data)
            output = Data(renderCSV(from: value).utf8)
        case (.csv, .json):
            let text = String(decoding: data, as: UTF8.self)
            let value = parseCSV(text)
            output = try encodeJSON(value, pretty: job.options.jsonPretty)
        default:
            throw ConversionError.unsupportedConversion(
                source: sourceFormat.rawValue, target: job.target.rawValue)
        }

        context.progress(0.85)

        let base = job.options.outputBaseName.flatMap { $0.isEmpty ? nil : $0 }
            ?? url.deletingPathExtension().lastPathComponent
        let outURL = MorphixPaths.uniqueURL(
            in: job.destinationDirectory,
            filename: "\(base).\(job.target.fileExtension)"
        )
        do { try output.write(to: outURL, options: .atomic) }
        catch { throw ConversionError.fileWriteFailed(outURL.path, underlying: error.localizedDescription) }

        context.progress(1.0)
        return ConversionResult(
            outputs: [outURL],
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
    }

    // MARK: - JSON

    private func parseJSON(_ data: Data) throws -> Any {
        do {
            return try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        } catch {
            throw ConversionError.invalidOptions("Invalid JSON: \(error.localizedDescription)")
        }
    }

    private func encodeJSON(_ value: Any, pretty: Bool) throws -> Data {
        var options: JSONSerialization.WritingOptions = [.fragmentsAllowed, .sortedKeys]
        if pretty { options.insert(.prettyPrinted) }
        do {
            return try JSONSerialization.data(withJSONObject: value, options: options)
        } catch {
            throw ConversionError.adapterFailed(adapterID: id, message: "JSON encode failed: \(error.localizedDescription)")
        }
    }

    private func formatJSON(_ data: Data, pretty: Bool) throws -> Data {
        let value = try parseJSON(data)
        return try encodeJSON(value, pretty: pretty)
    }

    // MARK: - XML render (JSON → XML)

    private func renderXML(from value: Any, rootName: String = "root") -> String {
        var out = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
        out += renderXMLNode(name: rootName, value: value, depth: 0)
        return out
    }

    private func renderXMLNode(name: String, value: Any, depth: Int) -> String {
        let indent = String(repeating: "  ", count: depth)
        let tag = sanitizeTag(name)

        if let dict = value as? [String: Any] {
            var out = "\(indent)<\(tag)>\n"
            for (k, v) in dict.sorted(by: { $0.key < $1.key }) {
                out += renderXMLNode(name: k, value: v, depth: depth + 1)
            }
            out += "\(indent)</\(tag)>\n"
            return out
        }
        if let array = value as? [Any] {
            var out = ""
            for item in array {
                out += renderXMLNode(name: singularize(tag), value: item, depth: depth)
            }
            return "\(indent)<\(tag)>\n\(out)\(indent)</\(tag)>\n"
        }
        if value is NSNull {
            return "\(indent)<\(tag)/>\n"
        }
        return "\(indent)<\(tag)>\(escapeXML(String(describing: value)))</\(tag)>\n"
    }

    private func sanitizeTag(_ raw: String) -> String {
        // XML tag names must start with a letter/underscore and contain no spaces.
        var s = raw
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: ":", with: "_")
        if let first = s.first, !(first.isLetter || first == "_") {
            s = "_" + s
        }
        return s.isEmpty ? "item" : s
    }

    private func singularize(_ s: String) -> String {
        if s.hasSuffix("ies") { return String(s.dropLast(3)) + "y" }
        if s.hasSuffix("s"), s.count > 1 { return String(s.dropLast()) }
        return s + "_item"
    }

    private func escapeXML(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
         .replacingOccurrences(of: "<", with: "&lt;")
         .replacingOccurrences(of: ">", with: "&gt;")
         .replacingOccurrences(of: "\"", with: "&quot;")
    }

    // MARK: - XML parse (XML → JSON)

    private func parseXML(_ data: Data) throws -> Any {
        let parser = XMLParser(data: data)
        let delegate = XMLTreeBuilder()
        parser.delegate = delegate
        guard parser.parse() else {
            let err = parser.parserError?.localizedDescription ?? "XML parse failed."
            throw ConversionError.invalidOptions("Invalid XML: \(err)")
        }
        return delegate.rootValue ?? NSNull()
    }

    // MARK: - CSV

    private func renderCSV(from value: Any) -> String {
        guard let array = value as? [Any] else {
            // single row fallback: object → one row
            if let obj = value as? [String: Any] {
                return renderCSV(from: [obj])
            }
            return ""
        }

        var headerOrder: [String] = []
        var seen: Set<String> = []
        for element in array {
            guard let dict = element as? [String: Any] else { continue }
            for key in dict.keys where !seen.contains(key) {
                seen.insert(key)
                headerOrder.append(key)
            }
        }

        var lines: [String] = []
        lines.append(headerOrder.map(csvEscape).joined(separator: ","))
        for element in array {
            let dict = (element as? [String: Any]) ?? [:]
            let row = headerOrder.map { key -> String in
                guard let v = dict[key], !(v is NSNull) else { return "" }
                return csvEscape(String(describing: v))
            }
            lines.append(row.joined(separator: ","))
        }
        return lines.joined(separator: "\r\n")
    }

    private func csvEscape(_ s: String) -> String {
        if s.contains(",") || s.contains("\"") || s.contains("\n") || s.contains("\r") {
            return "\"\(s.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return s
    }

    private func parseCSV(_ text: String) -> [[String: String]] {
        var rows = parseCSVRows(text)
        guard !rows.isEmpty else { return [] }
        let headers = rows.removeFirst()
        return rows.map { row in
            var obj: [String: String] = [:]
            for (i, key) in headers.enumerated() where i < row.count {
                obj[key] = row[i]
            }
            return obj
        }
    }

    private func parseCSVRows(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var cur: [String] = []
        var field = ""
        var inQuotes = false
        var i = text.startIndex
        while i < text.endIndex {
            let c = text[i]
            if inQuotes {
                if c == "\"" {
                    let next = text.index(after: i)
                    if next < text.endIndex, text[next] == "\"" {
                        field.append("\"")
                        i = next
                    } else {
                        inQuotes = false
                    }
                } else {
                    field.append(c)
                }
            } else {
                switch c {
                case "\"":
                    inQuotes = true
                case ",":
                    cur.append(field); field = ""
                case "\r":
                    break
                case "\n":
                    cur.append(field); field = ""
                    rows.append(cur); cur = []
                default:
                    field.append(c)
                }
            }
            i = text.index(after: i)
        }
        if !field.isEmpty || !cur.isEmpty {
            cur.append(field)
            rows.append(cur)
        }
        return rows
    }
}

// MARK: - XMLTreeBuilder

private final class XMLTreeBuilder: NSObject, XMLParserDelegate {
    private var stack: [XMLFrame] = []
    var rootValue: Any?

    private final class XMLFrame {
        var name: String
        var children: [(String, Any)] = []
        var text: String = ""
        init(name: String) { self.name = name }
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String : String] = [:]) {
        stack.append(XMLFrame(name: elementName))
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        stack.last?.text += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        guard let frame = stack.popLast() else { return }
        let value: Any
        if !frame.children.isEmpty {
            // Repeated child names → array
            var dict: [String: Any] = [:]
            var counts: [String: Int] = [:]
            for (name, _) in frame.children {
                counts[name, default: 0] += 1
            }
            for (name, child) in frame.children {
                if (counts[name] ?? 0) > 1 {
                    var array = (dict[name] as? [Any]) ?? []
                    array.append(child)
                    dict[name] = array
                } else {
                    dict[name] = child
                }
            }
            value = dict
        } else {
            value = frame.text.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let parent = stack.last {
            parent.children.append((frame.name, value))
        } else {
            // Root
            rootValue = [frame.name: value]
        }
    }
}
