# Project Name

**Morphix**
**The most powerful local-first file conversion app for macOS**

---

## Mission

Build a **serious macOS desktop application** in **Swift + SwiftUI**, **without Xcode**, that becomes the most versatile and best-designed **file converter** on Mac.

This app must allow users to convert an extremely wide variety of file types locally on their machine, with a premium native macOS experience. It must feel like a modern flagship product, not a basic wrapper.

The app must support:

* document conversion
* image conversion
* audio conversion
* video conversion
* archive conversion / extraction workflows
* subtitle conversion
* ebook conversion
* structured data conversion
* code/text format conversion
* batch conversion
* drag and drop conversion
* folder-based conversion
* preset-based export workflows
* URL-based media download and conversion
* "video URL to MP4"
* "video URL to audio"
* "webpage / markdown / html to PDF"
* "Markdown to PDF / DOCX / HTML"
* "Office-like and document workflows where technically feasible"

The app must be **local-first**, fast, robust, sandbox-conscious where needed, and architected for extensibility.

---

## Core Product Vision

The app should feel like:

* **the Raycast / Linear / CleanShot / Pixelmator of file conversion**
* native
* ultra polished
* sharp
* smooth
* modern
* premium
* obvious to use
* powerful for advanced users
* accessible for normal users

This is **not** a terminal GUI glued together.
This is **not** a toy converter.
This is **not** just one screen with a file picker and format dropdown.

This must be a **real product** with:

* elegant app architecture
* modular conversion engine
* queue system
* conversion history
* previewing
* presets
* local processing
* smart format detection
* rich export options
* strong failure handling
* clear progress reporting

---

## Technical Constraints

### Mandatory stack

* **Swift**
* **SwiftUI**
* **macOS app**
* **no Xcode as the primary development environment**
* must be buildable through CLI-driven workflows
* must use clean Swift Package Manager structure where possible

### Important engineering direction

Claude must design this as a **modular app platform**, not a monolithic app.

The app must separate:

* UI layer
* app state
* job orchestration
* conversion engine abstraction
* file type detection
* tool adapters
* metadata extraction
* preview generation
* preset management
* history storage
* permissions / sandbox logic
* logging / diagnostics

---

## High-Level Product Requirements

### 1. Universal conversion coverage

The app must aim for very broad format support.

#### Documents

* `.md` → `.pdf`
* `.md` → `.html`
* `.md` → `.docx`
* `.txt` → `.pdf`
* `.txt` → `.docx`
* `.html` → `.pdf`
* `.html` → `.md`
* `.docx` → `.pdf`
* `.docx` → `.txt`
* `.rtf` ↔ `.docx`
* `.rtf` ↔ `.pdf`
* `.odt` ↔ `.docx`
* `.csv` → `.xlsx`
* `.xlsx` → `.csv`
* `.json` ↔ `.yaml`
* `.xml` ↔ `.json`
* `.epub` ↔ `.pdf` where possible
* `.epub` ↔ `.txt`
* `.pdf` → images
* `.pdf` → text extraction
* `.pdf` merge / split / compress
* webpage URL → PDF
* markdown note bundle → PDF export

#### Images

* `.png` ↔ `.jpg`
* `.png` ↔ `.webp`
* `.heic` ↔ `.jpg`
* `.tiff` ↔ `.png`
* `.gif` → frames / mp4
* image resize
* image compression
* image quality presets
* image format normalization
* optional metadata stripping
* optional transparent background preservation when supported
* icon export bundles (`.png`, `.icns`, app icon sets)

#### Audio

* `.mp3`
* `.wav`
* `.m4a`
* `.aac`
* `.flac`
* `.ogg`
* `.aiff`
* extract audio from video
* bitrate presets
* mono/stereo options
* sample rate options
* trim support later if modular design allows

#### Video

* `.mp4`
* `.mov`
* `.mkv`
* `.avi`
* `.webm`
* `.m4v`
* `.gif` → `.mp4`
* video compression presets
* resolution presets
* codec presets
* extract frames
* transcode for web
* transcode for Apple devices
* subtitle burn-in support later
* "audio only" extraction
* "mute video" export

#### Subtitles

* `.srt`
* `.vtt`
* `.ass`
* `.ssa`
* convert between common subtitle formats
* shift timestamps
* clean malformed subtitle files if possible

#### Archives

* unzip
* zip creation
* tar
* gz
* tar.gz
* 7z where possible via tooling
* extract archives
* repackage directories
* quick compression presets

#### Structured / developer / data formats

* `.json` ↔ `.yaml`
* `.toml` ↔ `.json`
* `.xml` ↔ `.json`
* `.csv` ↔ `.json`
* `.md` ↔ `.html`
* pretty-print / minify modes
* encoding conversion
* line ending normalization
* text encoding detection where possible

---

## URL-Based Conversion Features

A major differentiator of the app must be the ability to process content from URLs.

### Supported URL workflows

* webpage URL → PDF
* webpage URL → markdown
* webpage URL → html snapshot
* video page URL → downloadable media file
* video URL → MP4
* video URL → MP3 / M4A
* remote media URL → re-encode locally
* image URL → local converted image format

### Important rule

The app must only support URL-based downloading / conversion workflows in ways that are:

* technically legal in the user's jurisdiction
* not framed as bypassing protections
* not presented as DRM circumvention
* not presented as piracy tooling
* not marketed around defeating platform restrictions

The app can support:

* direct media file URLs
* public page capture
* public webpage rendering to PDF
* user-owned content workflows
* legally accessible content transformation

---

## User Experience Requirements

### Main UX principles

The app must be:

* insanely simple at first glance
* extremely powerful underneath
* visually calm
* premium
* modern macOS-native
* fluid
* clear
* not cluttered
* drag-and-drop first

### Core interaction modes

1. **Drop files to convert**
2. **Paste URL to capture or convert**
3. **Select folder for batch processing**
4. **Choose conversion preset**
5. **Queue jobs**
6. **Review outputs and open destination**

---

## Main Screens

### 1. Home / Drop Surface

Main landing view with:

* large elegant drop zone
* "Drop files here"
* "Paste a URL"
* recent presets
* quick actions
* recent conversions
* beautiful file chips with detected type
* instant recommended target formats based on source

### 2. Conversion Composer

When file(s) are added, user lands in a conversion composer showing:

* input file list
* detected file types
* thumbnails / previews
* target format selector
* quality options
* metadata options
* destination folder options
* preset save / load
* batch rename options
* per-file vs apply-to-all toggle

### 3. Queue / Jobs View

A powerful jobs system with:

* queued
* processing
* completed
* failed
* cancelled
* retry
* reveal in Finder
* duplicate job
* export logs
* progress bars
* elapsed time
* estimated remaining time when possible

### 4. History View

Persistent history with:

* original file
* output format
* output location
* timestamp
* preset used
* job duration
* success / failure
* rerun action

### 5. Presets Library

User can save presets like:

* "Markdown to print-ready PDF"
* "Compress video for web"
* "HEIC to JPG 85%"
* "Extract MP3 from video"
* "Webpage to PDF clean export"
* "CSV to JSON normalized"
* "App icon export set"

### 6. Settings

Settings must include:

* default output directory
* ask each time vs auto-save
* overwrite rules
* duplicate file naming rules
* preferred PDF engine
* preferred video engine
* metadata retention defaults
* hardware acceleration options if available
* notification preferences
* temporary files rules
* privacy statement
* diagnostics / logs

---

## Visual Design Direction

### Design language

* native macOS feel
* glassy but restrained
* elegant translucency where appropriate
* rounded panels
* soft shadows
* layered interface
* premium spacing
* precise typography hierarchy
* fluid hover states
* subtle motion
* strong focus states
* polished drag-and-drop interactions

### Aesthetic target

* macOS next-gen utility app
* Apple-grade layout discipline
* Arc / Linear / Raycast level cleanliness
* no visual chaos
* no ugly inspector panels
* no generic settings dump

### UI behavior expectations

* animated transitions between job states
* live progress visualization
* rich drag targets
* keyboard shortcuts everywhere
* command palette optional
* elegant empty states
* premium onboarding

---

## Architecture Requirements

Modular architecture with these modules:

* `AppCore`
* `DesignSystem`
* `ConversionDomain`
* `ConversionEngine`
* `ConversionAdapters`
* `URLImportEngine`
* `FileInspectionEngine`
* `JobQueueEngine`
* `HistoryStore`
* `PresetStore`
* `PreviewEngine`
* `SettingsStore`
* `Diagnostics`
* `Utilities`

### Clear responsibilities

#### ConversionDomain
Defines source asset model, target format model, conversion job model, preset model, result model, failure reasons, capability matrix.

#### ConversionEngine
High-level orchestration: receives jobs, validates compatibility, selects correct adapter, runs conversion, reports progress, writes outputs, handles retries, handles cancellations.

#### ConversionAdapters
Each format family has a separate adapter: DocumentAdapter, ImageAdapter, AudioAdapter, VideoAdapter, ArchiveAdapter, SubtitleAdapter, StructuredDataAdapter, URLCaptureAdapter.

#### FileInspectionEngine
MIME detection, extension normalization, metadata extraction, media duration, page count, image dimensions, codec information, determining available output targets.

#### JobQueueEngine
Serial / parallel strategy, job lifecycle, state persistence, retry logic, cancellation, progress aggregation, batch job grouping.

---

## Conversion Engine Strategy

Build a **capability-driven adapter system**.

For each source format, the app must determine:

* what it is
* what it can be converted into
* which adapter handles it
* which export options are valid
* whether preview is possible
* whether batch mode is supported

Use a capability matrix concept. This matrix must drive the UI dynamically.

---

## External Tools / Engines

Potential tooling layers:

* `ffmpeg` for audio/video
* `ImageIO` / native Apple frameworks for image handling
* `PDFKit`
* `QuickLook`
* `WKWebView` for webpage rendering to PDF
* `Markdown` parsing/rendering pipeline
* `Pandoc` where appropriate for document conversions
* compression/archive libraries or CLI integrations
* subtitle parsing libraries or native parser implementation
* structured data parsers for JSON/YAML/XML/TOML

All external tool invocations must go through a safe execution layer.

---

## URL Processing Engine

A dedicated URL ingestion pipeline that supports:

* validating URL
* determining content type (webpage, direct media file, downloadable asset, media page)
* deciding whether to render webpage, snapshot webpage, fetch remote file, or convert
* exposes clean states: validating, inspecting, fetching, rendering, converting, completed, failed

---

## PDF Workflows

PDF handling is first-class. Support: markdown to PDF, html to PDF, webpage to PDF, docx to PDF where possible, pdf split, pdf merge, pdf page extraction, pdf to images, pdf text extraction, pdf compression where feasible, print-ready export presets, margins / paper sizes / scale controls.

---

## Batch Processing

Support multiple files at once, mixed file types, folder ingestion, apply same target format to many compatible files, skip incompatible files with clear reason, batch rename patterns, preserve folder structure optionally, export to same folder or destination folder, "watch folder" architecture-friendly.

---

## Preview System

Image thumbnails, video poster frames, audio waveform placeholder or metadata card, markdown rendered preview, PDF first page preview, text preview, JSON pretty preview, webpage title / favicon / basic preview for URL input.

---

## History and Persistence

Store: conversion history, job results, errors, preset usage, recent destinations, recent URLs, recent source formats. Local storage only.

---

## Error Handling Requirements

Every failure state must be explicit and user-friendly. For each failure: show clear explanation, provide technical details in expandable area, offer retry where useful, offer "open logs", offer alternative compatible output formats when possible.

---

## Security / Privacy

* local-first by default
* no unnecessary cloud dependency
* no telemetry by default
* transparent logs
* clear handling of temporary files
* no silent uploading
* URL workflows must clearly indicate when remote fetch is happening

---

## Performance Requirements

* non-blocking UI
* background conversion execution
* job queue concurrency management
* efficient previews
* cancellation support
* incremental progress updates
* no UI freezing during long media transcodes

---

## Feature Tiers

### V1

drag and drop, manual file picker, broad common format conversions, markdown/doc/html/pdf basics, image basics, audio/video basics, URL to webpage PDF, direct media URL fetch and convert, batch conversion, queue, history, presets, settings, clean premium UI.

### V2

PDF merge/split, subtitle conversion, structured data conversions, archive workflows, smarter previews, richer metadata tools, better preset system, advanced export controls, watch folders.

### V3

OCR-assisted PDF workflows where allowed, local automation, Finder Quick Actions, Services menu integrations, Share extensions, menu bar quick convert, batch workflow builder, visual pipelines, smart recommendations, plugin SDK for new converters.

---

## Keyboard UX

* `⌘O` open files
* `⌘⇧O` open folder
* `⌘V` paste URL in focused input
* `⌘R` rerun selected conversion
* `⌘E` export with preset
* `delete` remove queued item
* space for preview
* quick search in history
* quick preset launcher

---

## File Naming / Output Rules

Configurable: overwrite existing files, append suffix, append timestamp, preserve original name, use target extension only, custom naming pattern.

---

## Logging / Diagnostics

Per-job logs, adapter logs, external tool exit codes, raw command traces where safe, performance timings, input/output summary, export diagnostic bundle.

---

## Build Order

### Phase 1 — Product foundation
architecture, module boundaries, source/target capability model, app navigation, job lifecycle, data persistence strategy.

### Phase 2 — Design system
typography, spacing, panels, cards, drop zone, file chips, progress bars, queue rows, settings components, preview panels, empty states.

### Phase 3 — Domain + queue engine
file models, target models, preset models, job models, queue execution state machine, persistence.

### Phase 4 — File inspection + capability matrix
file detection, type families, metadata extraction, dynamic compatible targets, preview availability.

### Phase 5 — First conversion adapters
markdown/html/pdf/text, images, audio/video basics, webpage to PDF, direct URL fetch pipeline.

### Phase 6 — UX refinement
composer, queue UX, error states, history, presets, output management.

### Phase 7 — Advanced adapters
archives, subtitles, structured data, PDF utilities.

### Phase 8 — Polish and shipping
performance, reliability, diagnostics, keyboard support, app icon, onboarding, settings polish.

---

## Non-Negotiable Quality Rules

1. Do not build everything in one file.
2. Do not mix UI and conversion logic.
3. Do not make the app depend on messy shell glue everywhere.
4. Do not create an ugly utility UI.
5. Do not treat format support as a hardcoded if-else mess.
6. Do not skip failure handling.
7. Do not skip history and preset architecture.
8. Do not skip queueing architecture.
9. Do not rush to implementation before architecture is clear.
10. Do not make fake placeholders for critical flows without planning the real implementation path.

---

## Product Positioning

> "A beautifully native macOS conversion studio for documents, media, data, and web content."
