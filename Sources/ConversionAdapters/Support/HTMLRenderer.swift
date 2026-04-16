import Foundation
import Markdown

struct MarkdownHTMLRenderer: MarkupVisitor {
    typealias Result = String

    mutating func defaultVisit(_ markup: any Markup) -> String {
        visitChildren(markup)
    }

    private mutating func visitChildren(_ markup: any Markup) -> String {
        var out = ""
        for child in markup.children { out += visit(child) }
        return out
    }

    mutating func visitDocument(_ document: Document) -> String {
        visitChildren(document)
    }

    mutating func visitParagraph(_ paragraph: Paragraph) -> String {
        "<p>\(visitChildren(paragraph))</p>\n"
    }

    mutating func visitHeading(_ heading: Heading) -> String {
        let level = min(max(heading.level, 1), 6)
        return "<h\(level)>\(visitChildren(heading))</h\(level)>\n"
    }

    mutating func visitText(_ text: Text) -> String {
        escape(text.string)
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) -> String {
        "<em>\(visitChildren(emphasis))</em>"
    }

    mutating func visitStrong(_ strong: Strong) -> String {
        "<strong>\(visitChildren(strong))</strong>"
    }

    mutating func visitStrikethrough(_ strikethrough: Strikethrough) -> String {
        "<s>\(visitChildren(strikethrough))</s>"
    }

    mutating func visitLink(_ link: Link) -> String {
        let href = link.destination ?? "#"
        return "<a href=\"\(escapeAttr(href))\">\(visitChildren(link))</a>"
    }

    mutating func visitImage(_ image: Image) -> String {
        let src = image.source ?? ""
        let alt = image.plainText
        return "<img src=\"\(escapeAttr(src))\" alt=\"\(escapeAttr(alt))\">"
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) -> String {
        let cls = codeBlock.language.map { " class=\"language-\(escapeAttr($0))\"" } ?? ""
        return "<pre><code\(cls)>\(escape(codeBlock.code))</code></pre>\n"
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) -> String {
        "<code>\(escape(inlineCode.code))</code>"
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) -> String {
        "<blockquote>\(visitChildren(blockQuote))</blockquote>\n"
    }

    mutating func visitUnorderedList(_ list: UnorderedList) -> String {
        "<ul>\n\(visitChildren(list))</ul>\n"
    }

    mutating func visitOrderedList(_ list: OrderedList) -> String {
        "<ol>\n\(visitChildren(list))</ol>\n"
    }

    mutating func visitListItem(_ item: ListItem) -> String {
        "<li>\(visitChildren(item))</li>\n"
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) -> String {
        "<hr>\n"
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) -> String {
        "<br>\n"
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) -> String {
        " "
    }

    mutating func visitHTMLBlock(_ html: HTMLBlock) -> String {
        html.rawHTML
    }

    mutating func visitInlineHTML(_ html: InlineHTML) -> String {
        html.rawHTML
    }

    private func escape(_ s: String) -> String {
        s.replacingOccurrences(of: "&", with: "&amp;")
         .replacingOccurrences(of: "<", with: "&lt;")
         .replacingOccurrences(of: ">", with: "&gt;")
    }

    private func escapeAttr(_ s: String) -> String {
        escape(s).replacingOccurrences(of: "\"", with: "&quot;")
    }
}

public enum MarkdownHTML {
    /// Converts a markdown string to a standalone HTML document with print-friendly styling.
    public static func render(markdown: String, title: String = "Document") -> String {
        let document = Document(parsing: markdown)
        var renderer = MarkdownHTMLRenderer()
        let body = renderer.visit(document)
        return wrap(body: body, title: title)
    }

    static func wrap(body: String, title: String) -> String {
        """
        <!doctype html>
        <html>
        <head>
        <meta charset="utf-8">
        <title>\(title)</title>
        <style>
        @page { margin: 0.75in; }
        html, body {
          font-family: -apple-system, "SF Pro Text", "Helvetica Neue", Helvetica, Arial, sans-serif;
          font-size: 11.5pt;
          line-height: 1.55;
          color: #1d1d1f;
          background: #ffffff;
          margin: 0;
          padding: 0;
        }
        body {
          padding: 0.25in 0.25in;
          max-width: 7in;
        }
        h1, h2, h3, h4, h5, h6 {
          font-family: -apple-system, "SF Pro Display", "Helvetica Neue", Helvetica, Arial, sans-serif;
          font-weight: 700;
          line-height: 1.2;
          margin-top: 1.6em;
          margin-bottom: 0.5em;
          letter-spacing: -0.01em;
        }
        h1 { font-size: 2.0em; border-bottom: 1px solid #e6e6e6; padding-bottom: 0.25em; }
        h2 { font-size: 1.5em; }
        h3 { font-size: 1.25em; }
        h4 { font-size: 1.1em; }
        p  { margin: 0.6em 0; }
        a  { color: #0071e3; text-decoration: none; }
        a:hover { text-decoration: underline; }
        strong { font-weight: 600; }
        em     { font-style: italic; }
        blockquote {
          border-left: 3px solid #d2d2d7;
          color: #515154;
          margin: 1em 0;
          padding: 0.25em 0.9em;
        }
        code {
          font-family: "SF Mono", Menlo, "Courier New", monospace;
          font-size: 0.92em;
          background: #f5f5f7;
          padding: 0.12em 0.3em;
          border-radius: 4px;
        }
        pre {
          background: #f5f5f7;
          border-radius: 8px;
          padding: 0.85em 1em;
          overflow-x: auto;
          line-height: 1.45;
          font-size: 0.92em;
        }
        pre code {
          background: transparent;
          padding: 0;
          border-radius: 0;
        }
        ul, ol {
          padding-left: 1.4em;
          margin: 0.6em 0;
        }
        li { margin: 0.25em 0; }
        hr {
          border: none;
          border-top: 1px solid #e6e6e6;
          margin: 2em 0;
        }
        img {
          max-width: 100%;
          height: auto;
          border-radius: 4px;
        }
        table {
          border-collapse: collapse;
          width: 100%;
          margin: 1em 0;
          font-size: 0.95em;
        }
        th, td {
          border: 1px solid #e6e6e6;
          padding: 0.45em 0.7em;
          text-align: left;
        }
        th { background: #f5f5f7; font-weight: 600; }
        </style>
        </head>
        <body>
        \(body)
        </body>
        </html>
        """
    }
}
