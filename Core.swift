import Foundation

struct PDFError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}
struct PDFEngine {
    static var executable: URL {
        ["/opt/homebrew/bin/qpdf", "/usr/local/bin/qpdf"].map { URL(fileURLWithPath: $0) }.first { FileManager.default.isExecutableFile(atPath: $0.path) } ?? URL(fileURLWithPath: "/opt/homebrew/bin/qpdf")
    }
    static func run(_ args: [String], password: String? = nil) throws -> (Int32, String) {
        let process = Process(), input = Pipe(), output = Pipe()
        process.executableURL = executable
        process.arguments = args
        process.standardInput = input
        process.standardOutput = output
        process.standardError = output
        try process.run()
        if let password {
            try input.fileHandleForWriting.write(contentsOf: Data((password + "\n").utf8))
        }
        try input.fileHandleForWriting.close()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(data: data, encoding: .utf8) ?? "")
    }
    static func files(in folder: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]).filter {
            $0.pathExtension.lowercased() == "pdf" && !$0.lastPathComponent.lowercased().hasPrefix("merged") && (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
        }.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }
    static func write(inputs: [URL], folder: URL, name: String, password: String? = nil) throws -> (URL, String) {
        guard !inputs.isEmpty else { throw PDFError(message: "Choose at least one PDF.") }
        if let password, password.contains("\n") || password.contains("\r") { throw PDFError(message: "Passwords containing line breaks are not supported.") }
        let fm = FileManager.default
        let scratch = folder.appendingPathComponent(".pdfdesk-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: scratch, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: scratch) }
        let temp = scratch.appendingPathComponent("result.pdf")
        let args: [String]
        if password != nil {
            args = ["--password-file=-", "--decrypt", inputs[0].path, temp.path]
        } else {
            args = ["--empty", "--pages"] + inputs.flatMap { [$0.path, "1-z"] } + ["--", temp.path]
        }
        let (status, details) = try run(args, password: password)
        guard status == 0 || status == 3 else {
            throw PDFError(message: details.lowercased().contains("password") ? "The PDF requires a valid password. Use Unlock PDF with the correct password, then merge the unlocked copy." : "qpdf could not process these files.\n" + String(details.prefix(2000)))
        }
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: temp.path)
        let (check, checkDetails) = try run(["--check", temp.path])
        guard check == 0 || check == 3 else { throw PDFError(message: "Output validation failed.\n" + String(checkDetails.prefix(2000))) }
        if password != nil {
            let (encrypted, _) = try run(["--is-encrypted", temp.path])
            guard encrypted == 2 else { throw PDFError(message: "Output is still encrypted; no file was saved.") }
        }
        var number = 1
        while true {
            let suffix = number == 1 ? "" : " (\(number))"
            let target = folder.appendingPathComponent(name + suffix + ".pdf")
            // link is atomic and fails if the destination already exists.
            if link(temp.path, target.path) == 0 {
                return (target, status == 3 || check == 3 ? "Saved with qpdf warnings:\n" + details + checkDetails : "")
            }
            if errno == EEXIST { number += 1; continue }
            throw PDFError(message: "Could not save the PDF: " + String(cString: strerror(errno)))
        }
    }
}

extension PDFEngine {
    static func job(_ specification: [String: Any]) throws -> (Int32, String) {
        let data = try JSONSerialization.data(withJSONObject: specification, options: [.sortedKeys])
        let process = Process(), input = Pipe(), output = Pipe()
        process.executableURL = executable
        process.arguments = ["--job-json-file=/dev/stdin"]
        process.standardInput = input; process.standardOutput = output; process.standardError = output
        try process.run()
        // Drain concurrently so a large diagnostic cannot block the writer.
        let captured = Capture()
        let done = DispatchGroup(); done.enter()
        DispatchQueue.global().async { captured.data = output.fileHandleForReading.readDataToEndOfFile(); done.leave() }
        do { try input.fileHandleForWriting.write(contentsOf: data); try input.fileHandleForWriting.close() }
        catch { try? input.fileHandleForWriting.close(); process.terminate(); throw error }
        process.waitUntilExit(); done.wait()
        return (process.terminationStatus, String(data: captured.data, encoding: .utf8) ?? "")
    }
    final class Capture: @unchecked Sendable { var data = Data() }
    static func transform(input: URL, name: String, options: [String: Any], password: String, split: Bool = false) throws -> (URL, String) {
        let forbidden: Set<String> = ["inputFile","outputFile","replaceInput","jobJsonFile","passwordFile","empty","jsonOutput","jsonInput","linearizePass1","jsonStreamPrefix"]
        guard forbidden.isDisjoint(with: options.keys) else { throw PDFError(message: "Input and output paths are managed by PDF Desk.") }
        let fm = FileManager.default, folder = input.deletingLastPathComponent()
        let scratch = folder.appendingPathComponent(".pdfdesk-" + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: scratch, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? fm.removeItem(at: scratch) }
        let output = scratch.appendingPathComponent("result.pdf")
        var spec = options; spec["inputFile"] = input.path; spec["outputFile"] = output.path; spec["password"] = password
        let (code, diagnostic) = try job(spec)
        guard code == 0 || code == 3 else { throw PDFError(message: String(diagnostic.prefix(4000))) }
        let outputs = try fm.contentsOfDirectory(at: scratch, includingPropertiesForKeys: nil).filter { $0.pathExtension == "pdf" }
        guard !outputs.isEmpty else { throw PDFError(message: "No PDF was produced by these settings.") }
        let encrypt = options["encrypt"] as? [String: Any]
        let verificationPassword = encrypt?["userPassword"] as? String ?? (options["decrypt"] == nil ? password : "")
        var warnings = code == 3 ? diagnostic : ""
        for file in outputs {
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
            let (check, info) = try job(["inputFile":file.path,"password":verificationPassword,"check":""])
            guard check == 0 || check == 3 else { throw PDFError(message: "Output validation failed. " + String(info.prefix(3000))) }
            if check == 3 { warnings += info }
            if options["decrypt"] != nil {
                let (encrypted, _) = try run(["--is-encrypted",file.path])
                guard encrypted == 2 else { throw PDFError(message: "The output is still encrypted.") }
            }
        }
        var n = 1
        while true {
            let suffix = n == 1 ? "" : " (\(n))"
            let target = folder.appendingPathComponent(name + suffix + (split ? "" : ".pdf"), isDirectory: split)
            if split {
                if renamex_np(scratch.path, target.path, UInt32(RENAME_EXCL)) == 0 { return (target,warnings) }
            } else {
                if link(output.path,target.path) == 0 { return (target,warnings) }
            }
            if errno == EEXIST || errno == ENOTEMPTY { n += 1; continue }
            throw PDFError(message: "Could not save output: " + String(cString:strerror(errno)))
        }
    }
}
