# Security

Do not post private PDFs or passwords in issues. Use synthetic examples. For sensitive vulnerabilities, use GitHub private vulnerability reporting if it is enabled; otherwise contact the maintainer privately before publishing details.

PDF Desk executes the locally installed qpdf binary and parses PDFs with Apple's PDFKit. Keep both macOS and qpdf updated. The application is not a sandbox for hostile PDFs. Outputs may contain the original document's confidential information.

Passwords are transmitted through process pipes and not intentionally persisted. This does not protect against malware, debuggers, process-memory inspection, system crash dumps, or disclosure through document content. Metadata cleanup is not redaction, and PDF permission flags are not a reliable access-control boundary after the document is opened.
