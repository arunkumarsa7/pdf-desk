# PDF Desk

A free, open-source macOS interface for [qpdf](https://github.com/qpdf/qpdf). Merge a folder of PDFs, save password-free copies, and use advanced PDF transformations without a terminal.

PDF Desk processes files locally. It has no accounts, telemetry, networking code, launch agents, login items, or background service. It quits when its last window closes. While a job is running, the app asks you to let it finish before closing.

## Status

**Early release: 0.1.0.** The processing engine has automated integration tests. The app builds and launches on the development Mac; the full graphical workflow and layout still need manual verification on supported Macs. It is not notarized or signed with an Apple Developer identity. Do not treat this as a mature replacement for every qpdf workflow.

## Features

| Section | Controls |
| --- | --- |
| Merge | Choose individual files or a folder, Finder drops, drag ordering, move/remove inputs, choose output folder |
| Pages | Extract or reorder ranges, reverse pages, rotate, split into individual pages or groups |
| Unlock | Enter the known password and save an unencrypted copy |
| Protect | AES-256 opening/owner passwords, printing and editing permissions |
| Optimize | Stream compression, recompression, object streams, linearization, optional image optimization |
| Clean up | XMP/document information, page labels, annotation flattening, form appearances, rotation |
| Overlay | Overlay or underlay a second PDF with source, destination, and repeated page ranges |
| Inspect | Integrity, page count, encryption, pages/images, attachments, cross-references, linearization, JSON |
| Advanced | More than 35 additional switches and value controls for qpdf transformations |

The window includes a collapsible local PDF preview, animated processing indicator, four-second success notices, operation reports, and Open/Show in Finder buttons. The merge list expands when the preview is hidden. This is a document-processing tool, not a PDF text editor or OCR app. Not every qpdf feature is exposed; attachment editing, JSON round-trip editing, and low-level object export are currently out of scope.

## Install and run

Requirements:

- macOS 13 or newer (minimum deployment target; older versions have not been manually tested).
- [Homebrew](https://brew.sh/) and qpdf 12.4.x. Runtime discovery checks `/opt/homebrew/bin/qpdf` and `/usr/local/bin/qpdf`.
- Xcode Command Line Tools for building from source (`xcode-select --install`).

```sh
brew install qpdf
git clone https://github.com/arunkumarsa7/pdf-desk.git
cd pdf-desk
./build.sh
open "PDF Desk.app"
```

You can move `PDF Desk.app` to your Applications folder. Keep qpdf installed through Homebrew. The app does not download or update anything itself. Installation requires internet access; normal PDF processing does not.

A downloadable app, when provided on Releases, is architecture-specific and locally/ad-hoc signed. The source build is the reproducible installation route; do not disable macOS security protections to run a download you do not trust.

## Quick start

**Merge:** choose Merge → Choose folder or Add PDFs, arrange the list by dragging or using the arrows, then Merge PDFs. Drop files from Finder to add them. Use Save to… to change the output folder. Output is `Merged.pdf`, or `Merged (2).pdf` if the name already exists. Folder import includes only that folder's immediate PDFs. Names starting with `Merged` are excluded, including independently named files with that prefix. Use Add PDFs to deliberately include such an input. Individual-file selection defaults output to the first file's folder.

**Unlock:** choose Unlock → Choose PDF, enter the existing password, then Create new PDF. The original is kept; a ` - Unlocked.pdf` copy is created beside it. Use unlocked copies when merging protected documents.

**Other tools:** select a source, choose settings, then Create new PDF. Split creates a new directory. Inspect only displays a report.

See the [user guide](docs/USER_GUIDE.md), [architecture](docs/ARCHITECTURE.md), and [testing notes](docs/TESTING.md).

## Preservation and limitations

- Source PDFs are never overwritten or deleted. Outputs use collision-safe names and owner-only file permissions.
- qpdf checks output syntax before publication. This does **not** establish visual fidelity, signature validity, or preservation of every form, bookmark, accessibility tag, and annotation.
- Rewriting a signed document invalidates its digital signatures. Keep the original signed PDF.
- Merge starts a new document: document-level bookmarks, forms, metadata, and tagging may not carry across as expected.
- Flattening makes affected annotations permanent. Removing metadata is not redaction.
- Image optimization is opt-in and may be lossy. Compression can produce a larger file.
- Passwords travel through an anonymous pipe, not command-line arguments or saved preference files. They exist transiently in process memory; secure memory wiping is not promised. qpdf reports can contain document information; use care when sharing them.
- Normal failures clean up temporary output. A force-kill, crash, or power loss can leave a hidden `.pdfdesk-*` directory beside the source. Review and delete it manually if needed.

## Development

```sh
./test.sh
./build.sh
```

The project uses Swift, AppKit, and PDFKit directly; no Xcode project or third-party UI framework is needed. CI builds and runs engine tests on macOS. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT © 2026 Arun Kumar S A. See [LICENSE](LICENSE). qpdf is a separate dependency distributed under Apache-2.0; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
