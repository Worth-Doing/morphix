<div align="center">

<img src="assets/morphix-logo.svg" alt="Morphix" width="140" height="140" />

# Morphix

**The most powerful local-first file conversion studio for macOS.**
Swift + SwiftUI. Built without Xcode.

<br>

[![Download DMG](https://img.shields.io/badge/Download-Morphix%200.1.0.dmg-6366F1?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/Worth-Doing/morphix/releases/latest/download/Morphix-0.1.0.dmg)
[![Notarized by Apple](https://img.shields.io/badge/Notarized-Apple-black?style=for-the-badge&logo=apple&logoColor=white)](https://developer.apple.com/documentation/security/notarizing_macos_software_before_distribution)
[![Signed with Developer ID](https://img.shields.io/badge/Signed-Developer%20ID-0EA5E9?style=for-the-badge&logo=apple&logoColor=white)](#)

<br>

![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-black?logo=apple&logoColor=white)
![Architecture](https://img.shields.io/badge/arch-Apple%20Silicon-black?logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-5.10%2B-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-2396F3?logo=swift&logoColor=white)
![SwiftPM](https://img.shields.io/badge/build-SwiftPM-F05138?logo=swift&logoColor=white)
![No Xcode](https://img.shields.io/badge/No%20Xcode-required-22C55E)

![GitHub release (latest by date)](https://img.shields.io/github/v/release/Worth-Doing/morphix?display_name=tag&logo=github)
![GitHub Release Date](https://img.shields.io/github/release-date/Worth-Doing/morphix?logo=github)
![GitHub all releases](https://img.shields.io/github/downloads/Worth-Doing/morphix/total?logo=github&label=total%20downloads)
![GitHub release downloads](https://img.shields.io/github/downloads/Worth-Doing/morphix/latest/total?logo=github&label=latest%20downloads)

![GitHub last commit](https://img.shields.io/github/last-commit/Worth-Doing/morphix?logo=github)
![GitHub commit activity](https://img.shields.io/github/commit-activity/m/Worth-Doing/morphix?logo=github)
![GitHub repo size](https://img.shields.io/github/repo-size/Worth-Doing/morphix?logo=github)
![GitHub code size](https://img.shields.io/github/languages/code-size/Worth-Doing/morphix?logo=github)
![Lines of code](https://img.shields.io/tokei/lines/github/Worth-Doing/morphix)
![GitHub top language](https://img.shields.io/github/languages/top/Worth-Doing/morphix?logo=swift&logoColor=white)
![GitHub language count](https://img.shields.io/github/languages/count/Worth-Doing/morphix?logo=github)

![GitHub stars](https://img.shields.io/github/stars/Worth-Doing/morphix?style=social)
![GitHub forks](https://img.shields.io/github/forks/Worth-Doing/morphix?style=social)
![GitHub watchers](https://img.shields.io/github/watchers/Worth-Doing/morphix?style=social)

![GitHub issues](https://img.shields.io/github/issues/Worth-Doing/morphix?logo=github)
![GitHub closed issues](https://img.shields.io/github/issues-closed/Worth-Doing/morphix?logo=github)
![GitHub pull requests](https://img.shields.io/github/issues-pr/Worth-Doing/morphix?logo=github)
![GitHub closed pull requests](https://img.shields.io/github/issues-pr-closed/Worth-Doing/morphix?logo=github)
![GitHub contributors](https://img.shields.io/github/contributors/Worth-Doing/morphix?logo=github)

![License](https://img.shields.io/github/license/Worth-Doing/morphix?logo=opensourceinitiative&logoColor=white)
![Maintenance](https://img.shields.io/maintenance/yes/2026)
![PRs Welcome](https://img.shields.io/badge/PRs-welcome-ec4899?logo=git&logoColor=white)
![Made with Love](https://img.shields.io/badge/made%20with-%E2%9D%A4-EC4899)

<br>

<sub>Local-first · capability-driven adapters · drop anything, get the right format out</sub>

</div>

---

## Download

The latest release is **signed with a Developer ID certificate**, **notarized by Apple**, and **stapled** — so it opens cleanly on any Mac without Gatekeeper warnings.

<p align="center">
  <a href="https://github.com/Worth-Doing/morphix/releases/latest/download/Morphix-0.1.0.dmg">
    <img src="https://img.shields.io/badge/⬇%20Download%20Morphix%20for%20macOS-6366F1?style=for-the-badge" alt="Download Morphix for macOS" height="48"/>
  </a>
</p>

Requires macOS 14 (Sonoma) or newer on Apple Silicon.

After downloading, open the DMG and drag **Morphix.app** into your **Applications** folder.

---

## What works today

Phase-1 vertical slice: full modular architecture in place, three end-to-end conversions shipped.

| Input                                              | Output                                                              | Engine                      |
| -------------------------------------------------- | ------------------------------------------------------------------- | --------------------------- |
| `.md` · `.txt` · `.html`                           | `.pdf`                                                              | swift-markdown + WKWebView  |
| Webpage URL (http/https)                           | `.pdf`                                                              | WKWebView.createPDF         |
| `.heic` · `.jpg` · `.png` · `.webp` · `.tiff` · `.gif` · `.bmp` | `.png` · `.jpg` · `.heic` · `.webp` · `.tiff` · `.bmp`  | ImageIO                     |
| Remote media URL                                   | Any of the above (download then convert)                            | URLSession + adapters       |

Also wired end-to-end: drag-and-drop, URL paste with HEAD-based content-type classification, actor-based job queue with concurrency/cancel/retry, persistent history + presets + settings, Reveal-in-Finder, capability-driven target pickers.

---

## Build from source

```bash
# Dev run
swift run Morphix

# Produce an unsigned .app bundle
./scripts/bundle.sh --open

# Full signed + notarized + stapled DMG (requires Developer ID cert
# in keychain and a notarytool keychain profile set up once):
./scripts/release.sh
```

The build does not require Xcode — Command Line Tools are enough. The entire `.icns` app icon is rendered programmatically from `assets/morphix-logo.svg` by `scripts/make-icons.swift` so the pipeline has no external SVG dependency.

---

## Architecture

11 SwiftPM modules, clean dependency graph, capability-driven adapter registration.

```
Sources/
├── Utilities/              OSLog, paths, safe shell runner, IDs
├── ConversionDomain/       FileFormat, SourceAsset, Job, Preset, Adapter protocol
├── FileInspectionEngine/   UTType + extension detection, image metadata
├── URLImportEngine/        URL validation, HEAD classification, download
├── ConversionAdapters/     MarkdownPDF · WebpagePDF · Image   + shared WebPDFRenderer
├── ConversionEngine/       Adapter registry + dispatch
├── JobQueueEngine/         Actor-backed queue + event stream
├── PersistenceStores/      History · Preset · Settings
├── DesignSystem/           Tokens, PanelCard, DropZone, FileChip, ProgressPill
├── AppCore/                @MainActor AppState ObservableObject, navigation
└── Morphix/                @main App + SwiftUI views
```

Adapters are the only layer that touches specific conversion engines (ImageIO, WebKit, swift-markdown); everything else talks in domain types. To add a new conversion, drop a struct into `ConversionAdapters/`, declare its `capabilities: [Capability]`, and register it in `ConversionEngine.defaultEngine()` — the UI picks it up automatically.

See **`CLAUDE.md`** for the full product spec and roadmap.

---

## Roadmap (from the full spec)

Not yet shipped, but the module layout is ready:

- Audio / video adapters (ffmpeg via `ShellExec`)
- Archive · subtitle · structured-data · DOCX · EPUB · ODT adapters
- PDF merge / split / compress (PDFKit wrapper)
- Watch folders, Finder Quick Actions, Share extension
- Batch rename patterns, OCR

---

## Data locations

```
~/Library/Application Support/Morphix/
  presets.json      starter + user-added conversion recipes
  history.json      previous job outcomes
  settings.json     app preferences
~/Library/Caches/Morphix/jobs/<job-id>/
  per-job scratch workspace
```

Delete the `Morphix` directory under `Application Support` to reset the app state.

---

## License

MIT — see [LICENSE](LICENSE).

<br>

<div align="center">
  <sub>Crafted on macOS. No Xcode harmed in the making.</sub>
</div>
