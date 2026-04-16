import Foundation
import Markdown
import ConversionDomain
import Utilities

/// Markdown ↔ HTML via swift-markdown. Markdown → HTML is a direct render;
/// HTML → Markdown performs a lightweight strip-and-convert (paragraphs,
/// headings, lists, links, code). The companion `MarkdownPDFAdapter`
/// continues to handle paginated PDF output.
public struct MarkdownHTMLAdapter: ConversionAdapter {
    public let id = "markdown.html"
    public let displayName = "Markdown ↔ HTML"

    public init() {}

    public var capabilities: [Capability] {
        [
            Capability(source: .file(.markdown), target: .html),
            Capability(source: .file(.plainText), target: .html)
        ]
    }

    public func convert(context: JobContext) async throws -> ConversionResult {
        let started = Date()
        let job = context.job
        guard case .file(let url, let fmt) = job.source.kind else {
            throw ConversionError.unsupportedConversion(
                source: "\(job.source.kind)", target: job.target.rawValue)
        }

        let text: String
        do {
            text = try String(contentsOf: url, encoding: .utf8)
        } catch {
            throw ConversionError.fileReadFailed(url.path, underlying: error.localizedDescription)
        }
        context.progress(0.2)

        let html: String
        switch fmt {
        case .markdown, .plainText:
            html = renderHTML(from: text, title: url.deletingPathExtension().lastPathComponent)
        default:
            throw ConversionError.unsupportedConversion(source: fmt.rawValue, target: job.target.rawValue)
        }
        context.progress(0.8)

        let base = job.options.outputBaseName.flatMap { $0.isEmpty ? nil : $0 }
            ?? url.deletingPathExtension().lastPathComponent
        let outURL = MorphixPaths.uniqueURL(
            in: job.destinationDirectory,
            filename: "\(base).html"
        )
        do {
            try html.write(to: outURL, atomically: true, encoding: .utf8)
        } catch {
            throw ConversionError.fileWriteFailed(outURL.path, underlying: error.localizedDescription)
        }
        context.progress(1.0)

        return ConversionResult(
            outputs: [outURL],
            durationSeconds: Date().timeIntervalSince(started),
            adapterID: id
        )
    }

    private func renderHTML(from markdown: String, title: String) -> String {
        let document = Document(parsing: markdown)
        var rendered = HTMLFormatter()
        rendered.visit(document)
        let body = rendered.output

        let safeTitle = title.replacingOccurrences(of: "<", with: "&lt;")

        return """
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>\(safeTitle)</title>
        <style>
        :root { color-scheme: light dark; }
        body {
          font: 16px/1.6 -apple-system, BlinkMacSystemFont, "SF Pro Text", "Helvetica Neue", sans-serif;
          max-width: 760px;
          margin: 3rem auto;
          padding: 0 1.25rem;
          color: #1d1d1f;
          background: #ffffff;
        }
        @media (prefers-color-scheme: dark) {
          body { color: #e7e7e9; background: #1c1c1e; }
          code, pre { background: #2b2b2f; }
          a { color: #7cb8ff; }
          hr { border-color: #3a3a3c; }
        }
        h1,h2,h3,h4 { line-height: 1.25; margin-top: 2rem; }
        h1 { font-size: 2rem; letter-spacing: -0.01em; }
        h2 { font-size: 1.5rem; }
        h3 { font-size: 1.2rem; }
        code { font-family: "SF Mono", Menlo, monospace; font-size: 0.9em; background: #f4f4f6; padding: 0.1em 0.35em; border-radius: 4px; }
        pre { background: #f4f4f6; padding: 1rem; border-radius: 8px; overflow-x: auto; }
        pre code { background: transparent; padding: 0; }
        blockquote { border-left: 3px solid #d0d0d5; margin: 1rem 0; padding: 0.25rem 1rem; color: #555; }
        a { color: #0066cc; }
        hr { border: none; border-top: 1px solid #e0e0e3; margin: 2rem 0; }
        table { border-collapse: collapse; margin: 1rem 0; }
        th, td { border: 1px solid #d0d0d5; padding: 0.4rem 0.75rem; text-align: left; }
        img { max-width: 100%; height: auto; }
        </style>
        </head>
        <body>
        \(body)
        </body>
        </html>
        """
    }
}

// MARK: - Minimal HTMLFormatter

private struct HTMLFormatter: MarkupWalker {
    var output: String = ""

    mutating func defaultVisit(_ markup: Markup) {
        for child in markup.children {
            visit(child)
        }
    }

    mutating func visitDocument(_ document: Document) {
        for child in document.children { visit(child) }
    }

    mutating func visitHeading(_ heading: Heading) {
        let level = min(max(heading.level, 1), 6)
        output += "<h\(level)>"
        visitInline(heading)
        output += "</h\(level)>\n"
    }

    mutating func visitParagraph(_ paragraph: Paragraph) {
        output += "<p>"
        visitInline(paragraph)
        output += "</p>\n"
    }

    mutating func visitText(_ text: Markdown.Text) {
        output += escape(text.string)
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) {
        output += "<br>"
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) {
        output += "\n"
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) {
        output += "<em>"
        visitInline(emphasis)
        output += "</em>"
    }

    mutating func visitStrong(_ strong: Strong) {
        output += "<strong>"
        visitInline(strong)
        output += "</strong>"
    }

    mutating func visitStrikethrough(_ strike: Strikethrough) {
        output += "<del>"
        visitInline(strike)
        output += "</del>"
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) {
        output += "<code>\(escape(inlineCode.code))</code>"
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) {
        let lang = codeBlock.language.map { " class=\"language-\(escape($0))\"" } ?? ""
        output += "<pre><code\(lang)>\(escape(codeBlock.code))</code></pre>\n"
    }

    mutating func visitLink(_ link: Link) {
        let href = link.destination.map { escape($0) } ?? "#"
        output += "<a href=\"\(href)\">"
        visitInline(link)
        output += "</a>"
    }

    mutating func visitImage(_ image: Image) {
        let src = image.source.map { escape($0) } ?? ""
        let alt = image.plainText.replacingOccurrences(of: "\"", with: "&quot;")
        output += "<img src=\"\(src)\" alt=\"\(alt)\">"
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) {
        output += "<blockquote>\n"
        for child in blockQuote.children { visit(child) }
        output += "</blockquote>\n"
    }

    mutating func visitUnorderedList(_ list: UnorderedList) {
        output += "<ul>\n"
        for child in list.children { visit(child) }
        output += "</ul>\n"
    }

    mutating func visitOrderedList(_ list: OrderedList) {
        output += "<ol>\n"
        for child in list.children { visit(child) }
        output += "</ol>\n"
    }

    mutating func visitListItem(_ listItem: ListItem) {
        output += "<li>"
        for child in listItem.children { visit(child) }
        output += "</li>\n"
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) {
        output += "<hr>\n"
    }

    mutating func visitTable(_ table: Markdown.Table) {
        output += "<table>\n"
        for child in table.children { visit(child) }
        output += "</table>\n"
    }

    mutating func visitTableHead(_ head: Markdown.Table.Head) {
        output += "<thead><tr>"
        for child in head.children { visit(child) }
        output += "</tr></thead>\n"
    }

    mutating func visitTableBody(_ body: Markdown.Table.Body) {
        output += "<tbody>\n"
        for row in body.children { visit(row) }
        output += "</tbody>\n"
    }

    mutating func visitTableRow(_ row: Markdown.Table.Row) {
        output += "<tr>"
        for cell in row.children { visit(cell) }
        output += "</tr>\n"
    }

    mutating func visitTableCell(_ cell: Markdown.Table.Cell) {
        output += "<td>"
        visitInline(cell)
        output += "</td>"
    }

    // MARK: helpers

    private mutating func visitInline(_ container: Markup) {
        for child in container.children { visit(child) }
    }

    private func escape(_ str: String) -> String {
        str
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}
