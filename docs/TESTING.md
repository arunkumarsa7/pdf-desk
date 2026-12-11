# Testing

Run `./test.sh` after installing qpdf. It creates temporary synthetic PDFs with known page text and removes the test folder when finished. Assertions are active (the test build is not optimized).

Coverage:

- Natural filename sorting and exclusion of previous merge outputs.
- Merge page count, text order, source byte preservation.
- Existing output names and numbered alternatives.
- Incorrect passwords, decrypting, and verifying encryption removal.
- AES-256 encryption through the JSON password pipe.
- Extraction, rotation, per-page splitting, and output structure checks.
- Lossless optimization, linearization, metadata cleanup, and overlays.
- Inspection page counts and all advanced boolean options.
- Malformed PDFs and normal temporary-file cleanup.

These tests exercise the actual engine with qpdf, not a mock implementation. They do not constitute a visual layout or accessibility audit.

## Manual release checklist

- Launch on supported Apple Silicon and Intel Macs; inspect light and dark mode.
- Resize the window; check sidebar, scrolling forms, preview, buttons, and report text.
- Use keyboard navigation, copy/paste and VoiceOver.
- Merge using folder and individual-file pickers, Finder drops, single/multi-row dragging, arrow ordering and multi-row removal.
- Verify output folder selection, collapsible preview, operation spinner, and four-second success notices.
- Unlock with a correct and incorrect password; inspect the output in Preview.
- Exercise every sidebar section through the UI.
- Close the last window and confirm no PDF Desk process remains.
- Verify closing during a job leaves the window open with a clear message.
- Check read-only folders, low disk space, non-ASCII names, large documents, corrupt files, forms, annotations and signed PDFs.

Current status: engine tests and local compilation/launch passed on the development Mac. Automated Computer Use was not permitted to inspect the new app, so the manual UI checklist is still pending. CI covers the build/engine, not GUI testing or notarization.
