import Foundation
import AppKit
import PDFKit
import CryptoKit

@main struct Tests {
 static func main() throws {
  let fm = FileManager.default
  let dir = fm.temporaryDirectory.appendingPathComponent("pdfdesk-tests-" + UUID().uuidString)
  try fm.createDirectory(at: dir, withIntermediateDirectories: true)
  defer { try? fm.removeItem(at: dir) }
  func make(_ name: String, _ title: String) throws -> URL {
   let view = NSTextView(frame: NSRect(x: 0, y: 0, width: 400, height: 400)); view.string = title
   let data = view.dataWithPDF(inside: view.bounds)
   let url = dir.appendingPathComponent(name); try data.write(to: url); return url
  }
  let a = try make("2 - First.pdf", "FIRST PAGE"), b = try make("10 - Second.pdf", "SECOND PAGE")
  let originalA = try Data(contentsOf: a), originalB = try Data(contentsOf: b)
  assert((try! PDFEngine.files(in: dir)).map { $0.lastPathComponent } == [a,b].map { $0.lastPathComponent })
  let (merged, _) = try PDFEngine.write(inputs: [b,a], folder: dir, name: "Merged")
  let pdf = PDFDocument(url: merged)!
  assert(pdf.pageCount == 2)
  assert(pdf.page(at: 0)!.string!.contains("SECOND PAGE"))
  assert(pdf.page(at: 1)!.string!.contains("FIRST PAGE"))
  let (next, _) = try PDFEngine.write(inputs: [a,b], folder: dir, name: "Merged")
  assert(next.lastPathComponent == "Merged (2).pdf")
  assert((try! PDFEngine.files(in: dir)).map { $0.lastPathComponent } == [a,b].map { $0.lastPathComponent })
  let protected = dir.appendingPathComponent("Protected.pdf")
  let (code, _) = try PDFEngine.run([a.path,"--encrypt","test secret","owner secret","256","--",protected.path])
  assert(code == 0)
  do { _ = try PDFEngine.write(inputs: [protected], folder: dir, name: "Bad", password: "wrong"); fatalError("Wrong password accepted") } catch {}
  assert(!fm.fileExists(atPath: dir.appendingPathComponent("Bad.pdf").path))
  let (unlocked, _) = try PDFEngine.write(inputs: [protected], folder: dir, name: "Unlocked", password: "test secret")
  assert(PDFDocument(url: unlocked)!.page(at: 0)!.string!.contains("FIRST PAGE"))
  let (encryption, _) = try PDFEngine.run(["--is-encrypted",unlocked.path]); assert(encryption == 2)
  assert((try! Data(contentsOf: a)) == originalA); assert((try! Data(contentsOf: b)) == originalB)
  let (secured, _) = try PDFEngine.transform(input: a, name: "Secured", options: ["encrypt":["userPassword":"new secret","ownerPassword":"owner secret","256bit":["print":"full"]]], password: "")
  let (plain, _) = try PDFEngine.transform(input: secured, name: "Plain", options: ["decrypt":""], password: "new secret")
  assert(PDFDocument(url: plain)!.page(at: 0)!.string!.contains("FIRST PAGE"))
  let (optimized, _) = try PDFEngine.transform(input: merged, name: "Optimized", options: ["compressStreams":"y","recompressFlate":"","objectStreams":"generate","linearize":""], password: "")
  assert(PDFDocument(url: optimized)!.pageCount == 2)
  let (extracted, _) = try PDFEngine.transform(input: merged, name: "Extracted", options: ["pages":[["file":merged.path,"range":"2","password":""]],"rotate":["+90:1-z"]], password: "")
  assert(PDFDocument(url: extracted)!.pageCount == 1)
  assert(PDFDocument(url: extracted)!.page(at: 0)!.rotation == 90)
  let (split, _) = try PDFEngine.transform(input: merged, name: "Split", options: ["splitPages":"1"], password: "", split: true)
  assert((try! fm.contentsOfDirectory(atPath: split.path)).count == 2)
  let (cleaned, _) = try PDFEngine.transform(input: a, name: "Cleaned", options: ["removeMetadata":"","removeInfo":"","flattenAnnotations":"all"], password: "")
  assert(PDFDocument(url: cleaned)!.pageCount == 1)
  let (layered, _) = try PDFEngine.transform(input: a, name: "Layered", options: ["overlay":[["file":b.path,"from":"1","repeat":"1","to":"1-z","password":""]]], password: "")
  let layerText = PDFDocument(url: layered)!.page(at: 0)!.string!
  assert(layerText.contains("FIRST PAGE") && layerText.contains("SECOND PAGE"))
  let (inspection, count) = try PDFEngine.job(["inputFile": merged.path,"showNpages":""])
  assert(inspection == 0 && count.trimmingCharacters(in: .whitespacesAndNewlines) == "2")
  let (repeatOutput, _) = try PDFEngine.transform(input: a, name: "Cleaned", options: [:], password: "")
  assert(repeatOutput.lastPathComponent == "Cleaned (2).pdf")
  print("PASS: AES-256 protection, JSON password pipe, decryption, linearization, extraction, rotation, splitting, cleanup, overlay, inspection, duplicate protection")
  let advancedFlags = ["qdf","preserveUnreferenced","newlineBeforeEndstream","noOriginalObjectIds","linearize","decrypt","removeRestrictions","coalesceContents","flattenRotation","generateAppearances","keepInlineImages","externalizeInlineImages","optimizeImages","recompressFlate","removeAcroform","removeInfo","removeMetadata","removePageLabels","removeStructure","preserveUnreferencedResources","suppressRecovery","ignoreXrefStreams","deterministicId"]
  for flag in advancedFlags {
   _ = try PDFEngine.transform(input: a, name: "Advanced-" + flag, options: [flag:""], password: "")
  }
  _ = try PDFEngine.transform(input: a, name: "Normalized", options: ["normalizeContent":"y"], password: "")
  print("PASS: all advanced checkbox flags accepted by qpdf")
  let corrupt = dir.appendingPathComponent("broken.pdf"); try Data("not a pdf".utf8).write(to: corrupt)
  do { _ = try PDFEngine.write(inputs: [corrupt], folder: dir, name: "Broken result"); fatalError("Corrupt PDF accepted") } catch {}
  let left = try fm.contentsOfDirectory(atPath: dir.path); assert(!left.contains { $0.hasPrefix(".pdfdesk-") })
  print("PASS: natural sort, merge order and page count, unique output names, previous-output exclusion, incorrect password, decryption, source integrity, corrupt PDF, temporary cleanup")
 }
}
