# User guide

## Choosing inputs and outputs

Use the sidebar to select an operation. Merge accepts a folder, multiple individually selected PDFs, or files dropped from Finder; the other sections accept a PDF. All output is written beside the input, and existing filenames are preserved by adding a numeric suffix. Subfolders are not scanned. Use Add PDFs repeatedly to include files from different folders. Output initially uses the first selected file's folder; Save to… chooses a different destination.

The preview is read-only. Toggle Preview to give the merge list more space; a successful PDF output automatically opens the preview. An animated spinner runs during processing. Success notices disappear after four seconds, while the result buttons remain available. Selecting a row in Merge updates it. A locked document may not preview until an unlocked copy is available. Output from Protect remains locked in the preview until opened in a PDF reader with its password.

## Merge

The natural ordering puts `2.pdf` before `10.pdf`. Drag selected rows to reorder, or select one row and use the up/down buttons. Multiple rows can be selected and dragged together. Remove only removes it from the current list; it does not delete the file. Folder imports intentionally skip files beginning with `Merged`; Add PDFs and Finder drops can include them explicitly. Encrypted inputs should be unlocked first.

## Page ranges

- `1-z`: all pages.
- `1-3,7,9-z`: selected ranges.
- `z-1`: reverse order.
- `2,1,3-z`: reorder the opening pages.

Page selections are applied first; rotation refers to the selected output pages. Choose one PDF, one output per page, or groups of a positive number of pages. Split output goes into a new directory, never an existing one. Invalid ranges produce an error and no published output.

## Passwords

Unlock removes encryption using the password you know. Protect asks for a new opening password, confirmation, and a nonempty owner password. It uses AES-256. The owner password governs permissions; PDF viewers differ in whether they enforce them. A protected source also needs its current password.

Passwords are cleared from the UI after submission. Closing or changing sections clears the associated controls. PDF Desk does not save credentials to disk or Keychain. Password removal is not password recovery.

## Optimization and cleanup

Start with the default lossless compression settings. Enable image optimization only when an image-quality change is acceptable. Fast web viewing reorganizes the file so readers can request early pages efficiently; this operation itself uses no network.

Annotation flattening may make form fields non-interactive. Form appearance generation can improve how some field values display but is not a substitute for reviewing the result. Metadata removal does not remove visible confidential text or securely redact hidden content. Always compare the output with the original.

## Layers

Select a layer PDF for Overlay or Underlay. Overlay draws above the original; Underlay draws below it. Source page `1` repeats by default. Set destination/source/repeat ranges to control coverage. Enter a separate password if the layer file is encrypted.

## Inspection and advanced options

Inspection reports are read-only and displayed in a selectable text window. Large reports are truncated for display. Encryption reports may contain sensitive document information.

Advanced exposes optional qpdf flags and value controls. Blank fields and `Default` leave the corresponding qpdf default intact. Unsupported combinations are rejected by qpdf. For complete semantics, consult qpdf's bundled help locally: `qpdf --help` or `qpdf --help=--option-name`.

## Lifetime and troubleshooting

PDF Desk has no background service. Close the window or press Command-Q to quit. During an operation it asks you to wait before quitting so the output can finish safely. There is currently no Cancel button.

If qpdf is missing, install it with `brew install qpdf`. If saving fails, check folder write permissions and free space. Use Details to inspect qpdf warnings. A warning means the file was produced but deserves review; an error prevents publication of the result.
