# Architecture

- `App.swift`: AppKit window, sidebar, PDFKit preview, form controls, state and reporting.
- `Core.swift`: qpdf process execution, JSON job transport, temporary output, validation, collision-safe publication.
- `Tests.swift`: synthetic-document integration tests; no personal documents or downloaded fixtures.
- `build.sh`: compiles and ad-hoc signs a local `.app` bundle.
- `test.sh`: compiles and runs the engine test program.

UI work is on the main thread. qpdf transformations run on a worker queue while navigation and input selection are disabled. Child processes are used only during an operation. The app neither creates nor registers launch agents or login items.

The normal merge/decrypt runner passes passwords via standard input. Rich transformations serialize QPDFJob JSON into an anonymous pipe opened as `/dev/stdin`; credentials are never included in the process argument list. App inputs become structured values, not interpolated shell commands.

Output is first written into a randomly named private directory beside the source, so it is on the same filesystem. After `qpdf --check`, single files are published using an exclusive hard link. Split directories use macOS `renamex_np` with `RENAME_EXCL`. Both prevent a concurrent operation from overwriting an existing destination. Files are set to mode 0600; split directories retain mode 0700. Normal completion and error paths remove temporary directories.

The qpdf executable and dynamic libraries are supplied by Homebrew, not bundled. Builds target the host architecture. This avoids silently repackaging dependencies but means the `.app` is not self-contained. Runtime compatibility with future qpdf versions is not guaranteed; tests currently target 12.4.x.

Known technical limits: no cancellation, no automatic crash-temp cleanup, no hard memory cap for qpdf reports, no process-level sandbox, no guaranteed memory zeroization of passwords, and no preservation guarantee for all document-level structures when merging. Existing files, symlinks, and names that race with output publication are not overwritten.
