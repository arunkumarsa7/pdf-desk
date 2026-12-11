import AppKit
import PDFKit
import UniformTypeIdentifiers

final class Controller: NSObject, NSApplicationDelegate, NSTableViewDataSource, NSTableViewDelegate, NSWindowDelegate {
    var window: NSWindow!
    let sidebar = NSStackView(), content = NSStackView()
    let titleLabel = NSTextField(labelWithString: ""), subtitle = NSTextField(wrappingLabelWithString: "")
    let status = NSTextField(wrappingLabelWithString: "Ready · Files stay on this Mac")
    let table = NSTableView(), preview = PDFView()
    let previewCard = NSStackView(), spinner = NSProgressIndicator()
    var previewToggle: NSButton!
    var addFilesButton: NSButton!
    var outputFolderButton: NSButton!
    var statusReset: DispatchWorkItem?
    let rowDragType = NSPasteboard.PasteboardType("local.pdfdesk.rows")
    var files: [URL] = [], folder: URL?, input: URL?, layer: URL?, result: URL?
    var page = "Merge", busy = false, diagnostic = ""
    var fields: [String: NSTextField] = [:], checks: [String: NSButton] = [:], choices: [String: NSPopUpButton] = [:]
    var navButtons: [NSButton] = []
    var actionButton: NSButton!, chooseButton: NSButton!, openButton: NSButton!, revealButton: NSButton!
    let modes = [("Merge","square.stack.3d.up"),("Pages","doc.on.doc"),("Unlock","lock.open"),("Protect","lock.shield"),("Optimize","arrow.down.right.and.arrow.up.left"),("Clean up","sparkles"),("Overlay","square.3.layers.3d"),("Inspect","doc.text.magnifyingglass"),("Advanced","slider.horizontal.3")]
    func button(_ text: String, _ action: Selector, symbol: String? = nil) -> NSButton {
        let b = NSButton(title:text,target:self,action:action); b.bezelStyle = .rounded
        if let symbol { b.image = NSImage(systemSymbolName:symbol,accessibilityDescription:nil); b.imagePosition = .imageLeading }
        return b
    }
    func label(_ text: String, size: CGFloat = 13, bold: Bool = false) -> NSTextField {
        let l = NSTextField(wrappingLabelWithString:text); l.font = .systemFont(ofSize:size,weight:bold ? .semibold : .regular); return l
    }
    func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.setActivationPolicy(.regular)
        let menu = NSMenu(); let appItem = NSMenuItem(); menu.addItem(appItem)
        let appMenu = NSMenu(); appMenu.addItem(withTitle:"About PDF Desk",action:#selector(about),keyEquivalent:""); appMenu.addItem(.separator()); appMenu.addItem(withTitle:"Quit PDF Desk",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q"); appItem.submenu = appMenu
        let editItem = NSMenuItem(); editItem.title = "Edit"; menu.addItem(editItem); let edit = NSMenu(title:"Edit"); editItem.submenu = edit
        for (name, selector, key) in [("Cut","cut:","x"),("Copy","copy:","c"),("Paste","paste:","v"),("Select All","selectAll:","a")] { edit.addItem(withTitle:name,action:Selector(selector),keyEquivalent:key) }
        NSApp.mainMenu = menu
        window = NSWindow(contentRect:NSRect(x:0,y:0,width:1120,height:760),styleMask:[.titled,.closable,.miniaturizable,.resizable,.fullSizeContentView],backing:.buffered,defer:false)
        window.delegate = self; window.title = "PDF Desk"; window.titlebarAppearsTransparent = true; window.minSize = NSSize(width:960,height:650); window.isReleasedWhenClosed = false
        let host = window.contentView!
        let side = NSVisualEffectView(); side.material = .sidebar; side.blendingMode = .behindWindow; side.translatesAutoresizingMaskIntoConstraints = false; host.addSubview(side)
        sidebar.orientation = .vertical; sidebar.alignment = .leading; sidebar.spacing = 9; sidebar.translatesAutoresizingMaskIntoConstraints = false; side.addSubview(sidebar)
        let brand = label("PDF Desk",size:22,bold:true); sidebar.addArrangedSubview(brand)
        let tag = label("LOCAL PDF TOOLKIT",size:10,bold:true); tag.textColor = .secondaryLabelColor; sidebar.addArrangedSubview(tag)
        sidebar.setCustomSpacing(28,after:tag)
        for (name,symbol) in modes {
            let b = button(name,#selector(navigate(_:)),symbol:symbol); b.identifier = NSUserInterfaceItemIdentifier(name); b.setButtonType(.toggle); b.bezelStyle = .accessoryBarAction; b.alignment = .left; b.font = .systemFont(ofSize:14,weight:.medium); sidebar.addArrangedSubview(b); b.widthAnchor.constraint(equalToConstant:155).isActive = true; b.heightAnchor.constraint(equalToConstant:34).isActive = true; navButtons.append(b)
        }
        let privacy = label("Offline by design\nNo accounts. No uploads.\nQuits when you close it.",size:11); privacy.textColor = .secondaryLabelColor; sidebar.addArrangedSubview(privacy); sidebar.setCustomSpacing(30,after:navButtons.last!)
        let main = NSStackView(); main.orientation = .vertical; main.alignment = .leading; main.spacing = 16; main.translatesAutoresizingMaskIntoConstraints = false; host.addSubview(main)
        titleLabel.font = .systemFont(ofSize:30,weight:.bold); main.addArrangedSubview(titleLabel); subtitle.textColor = .secondaryLabelColor; main.addArrangedSubview(subtitle)
        let selectRow = NSStackView(); selectRow.spacing = 10
        chooseButton = button("Choose folder…",#selector(choose),symbol:"folder"); selectRow.addArrangedSubview(chooseButton)
        addFilesButton = button("Add PDFs…",#selector(addFiles),symbol:"doc.badge.plus"); selectRow.addArrangedSubview(addFilesButton)
        outputFolderButton = button("Save to…",#selector(chooseOutput)); selectRow.addArrangedSubview(outputFolderButton)
        previewToggle = button("Preview",#selector(togglePreview),symbol:"sidebar.right"); previewToggle.setButtonType(.toggle); selectRow.addArrangedSubview(previewToggle)
        main.addArrangedSubview(selectRow)
        let body = NSStackView(); body.orientation = .horizontal; body.spacing = 18; body.alignment = .top; main.addArrangedSubview(body)
        let scroll = NSScrollView(); scroll.hasVerticalScroller = true; scroll.drawsBackground = false
        content.orientation = .vertical; content.alignment = .leading; content.spacing = 14; content.translatesAutoresizingMaskIntoConstraints = false
        let document = NSView(); document.translatesAutoresizingMaskIntoConstraints = false; document.addSubview(content); scroll.documentView = document
        body.addArrangedSubview(scroll)
        previewCard.orientation = .vertical; previewCard.alignment = .leading; previewCard.spacing = 10; previewCard.addArrangedSubview(label("PREVIEW",size:10,bold:true)); preview.autoScales = true; preview.displayMode = .singlePageContinuous; preview.backgroundColor = .windowBackgroundColor; previewCard.addArrangedSubview(preview); body.addArrangedSubview(previewCard)
        previewCard.widthAnchor.constraint(equalToConstant:260).isActive = true; preview.widthAnchor.constraint(equalTo:previewCard.widthAnchor).isActive = true; preview.heightAnchor.constraint(equalTo:body.heightAnchor,constant:-24).isActive = true
        let footer = NSStackView(); footer.spacing = 10
        actionButton = button("Merge PDFs",#selector(execute),symbol:"arrow.right.circle.fill"); actionButton.bezelColor = .systemTeal; footer.addArrangedSubview(actionButton)
        spinner.style = .spinning; spinner.controlSize = .small; spinner.isDisplayedWhenStopped = false; footer.addArrangedSubview(spinner)
        openButton = button("Open result",#selector(openResult)); revealButton = button("Show in Finder",#selector(reveal)); footer.addArrangedSubview(openButton); footer.addArrangedSubview(revealButton); footer.addArrangedSubview(button("Details",#selector(details))); main.addArrangedSubview(footer)
        status.font = .systemFont(ofSize:12); status.textColor = .secondaryLabelColor; main.addArrangedSubview(status)
        NSLayoutConstraint.activate([
            side.leadingAnchor.constraint(equalTo:host.leadingAnchor),side.topAnchor.constraint(equalTo:host.topAnchor),side.bottomAnchor.constraint(equalTo:host.bottomAnchor),side.widthAnchor.constraint(equalToConstant:200),
            sidebar.leadingAnchor.constraint(equalTo:side.leadingAnchor,constant:22),sidebar.trailingAnchor.constraint(equalTo:side.trailingAnchor,constant:-16),sidebar.topAnchor.constraint(equalTo:side.topAnchor,constant:58),
            main.leadingAnchor.constraint(equalTo:side.trailingAnchor,constant:26),main.trailingAnchor.constraint(equalTo:host.trailingAnchor,constant:-26),main.topAnchor.constraint(equalTo:host.topAnchor,constant:50),main.bottomAnchor.constraint(equalTo:host.bottomAnchor,constant:-22),
            body.widthAnchor.constraint(equalTo:main.widthAnchor),body.heightAnchor.constraint(greaterThanOrEqualToConstant:340),scroll.heightAnchor.constraint(equalTo:body.heightAnchor),
            document.widthAnchor.constraint(equalTo:scroll.contentView.widthAnchor),content.leadingAnchor.constraint(equalTo:document.leadingAnchor),content.trailingAnchor.constraint(equalTo:document.trailingAnchor,constant:-10),content.topAnchor.constraint(equalTo:document.topAnchor),content.bottomAnchor.constraint(equalTo:document.bottomAnchor),
            subtitle.widthAnchor.constraint(equalTo:main.widthAnchor),status.widthAnchor.constraint(equalTo:main.widthAnchor)
        ])
        let col = NSTableColumn(identifier:NSUserInterfaceItemIdentifier("file")); col.width = 420; table.addTableColumn(col); table.headerView = nil; table.rowHeight = 38; table.delegate = self; table.dataSource = self; table.usesAlternatingRowBackgroundColors = true; table.registerForDraggedTypes([rowDragType,.fileURL]); table.setDraggingSourceOperationMask(.move,forLocal:true); table.allowsMultipleSelection = true
        render(); window.center(); window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps:true)
    }
    func section(_ name: String, _ detail: String = "") {
        content.addArrangedSubview(label(name,size:15,bold:true))
        if !detail.isEmpty { let l = label(detail,size:12); l.textColor = .secondaryLabelColor; content.addArrangedSubview(l); l.widthAnchor.constraint(equalTo:content.widthAnchor).isActive = true }
    }
    func field(_ key:String,_ title:String,_ value:String = "",secure:Bool = false) {
        let row = NSStackView(); row.orientation = .vertical; row.alignment = .leading; row.spacing = 5
        row.addArrangedSubview(label(title,size:12))
        let f: NSTextField = secure ? NSSecureTextField() : NSTextField(); f.stringValue = value; f.placeholderString = secure ? "Not saved" : ""; f.bezelStyle = .roundedBezel; f.font = .systemFont(ofSize:13); row.addArrangedSubview(f); fields[key] = f
        content.addArrangedSubview(row); row.widthAnchor.constraint(equalTo:content.widthAnchor).isActive = true; f.widthAnchor.constraint(equalTo:row.widthAnchor).isActive = true
    }
    func check(_ key:String,_ title:String,_ on:Bool = false) {
        let b = NSButton(checkboxWithTitle:title,target:nil,action:nil); b.state = on ? .on : .off; checks[key] = b; content.addArrangedSubview(b)
    }
    func choice(_ key:String,_ title:String,_ options:[String]) {
        content.addArrangedSubview(label(title,size:12)); let p = NSPopUpButton(); p.addItems(withTitles:options); choices[key] = p; content.addArrangedSubview(p); p.widthAnchor.constraint(equalTo:content.widthAnchor).isActive = true
    }
    func render() {
        for v in content.arrangedSubviews { content.removeArrangedSubview(v); v.removeFromSuperview() }
        fields.removeAll(); checks.removeAll(); choices.removeAll()
        navButtons.forEach { $0.state = $0.title == page ? .on : .off }
        titleLabel.stringValue = ["Merge":"Bring your PDFs together","Pages":"Make every page count","Unlock":"A password-free copy","Protect":"Keep your PDF private","Optimize":"A leaner PDF","Clean up":"Clean, flatten, simplify","Overlay":"Layer your pages","Inspect":"Look inside your PDF","Advanced":"Fine-tune with qpdf"][page]!
        subtitle.stringValue = "Originals stay untouched. New files are saved beside the source, with unique names."
        chooseButton.title = page == "Merge" ? "Choose folder…" : "Choose PDF…"
        addFilesButton.isHidden = page != "Merge"; outputFolderButton.isHidden = page != "Merge"
        previewCard.isHidden = previewToggle.state != .on
        actionButton.title = page == "Inspect" ? "Run inspection" : page == "Merge" ? "Merge PDFs" : "Create new PDF"
        if page != "Merge" { section("Source",input?.lastPathComponent ?? "Choose a PDF to begin."); field("password","Current password, if needed",secure:true) }
        switch page {
        case "Merge":
            section("Merge order",folder.map { "Save to: " + $0.path } ?? "Add individual PDFs, choose a folder, or drop files below.")
            let scroll = NSScrollView(); scroll.documentView = table; scroll.hasVerticalScroller = true; scroll.borderType = .bezelBorder; content.addArrangedSubview(scroll); scroll.heightAnchor.constraint(equalToConstant:330).isActive = true; scroll.widthAnchor.constraint(equalTo:content.widthAnchor).isActive = true; table.reloadData()
            let row = NSStackView(views:[button("↑",#selector(up)),button("↓",#selector(down)),button("Remove",#selector(remove))]); row.spacing = 8; content.addArrangedSubview(row)
            section("Folder selection","Drag rows to reorder, or drop PDFs from Finder. Folder imports skip names beginning with “Merged”; individual selection includes them. Unlock protected files first.")
        case "Pages":
            section("Extract, reorder or split","Ranges accept 1-5,8,10-z. Use z-1 to reverse pages.")
            field("range","Page range","1-z")
            choice("rotation","Rotate selected output pages",["None","90° clockwise","180°","90° counterclockwise"])
            choice("split","Output",["One PDF","Separate PDF per page","Groups of pages"])
            field("group","Pages per group","2")
            check("flattenRotation","Bake rotation into page content")
        case "Unlock": section("Remove encryption","Provide the existing password above. The saved copy will open without a password.")
        case "Protect":
            section("AES-256 encryption","Use a separate owner password to control permissions. Reader apps may choose whether to enforce restrictions.")
            field("userPassword","New opening password",secure:true); field("confirm","Confirm opening password",secure:true); field("ownerPassword","Owner / permissions password",secure:true)
            choice("print","Printing",["Full quality","Low resolution","Not allowed"])
            check("extract","Allow text and image copying",true); check("annotate","Allow annotations",true); check("form","Allow form filling",true); check("assemble","Allow page assembly",true); check("modifyOther","Allow other changes",true)
        case "Optimize":
            section("Lossless by default","qpdf reorganizes PDF data. Image optimization is optional and may change image quality. File size is not guaranteed to shrink.")
            check("compressStreams","Compress content streams",true); check("recompressFlate","Recompress existing Flate streams",true)
            choice("compressionLevel","Compression level",["9","6","3","1"]); choice("objectStreams","Object streams",["generate","preserve","disable"])
            check("linearize","Optimize for fast web viewing"); check("optimizeImages","Optimize images (potentially lossy)")
            field("jpegQuality","JPEG quality if optimizing images (1–100)","85")
            check("removeUnreferencedResources","Remove unused page resources",true)
        case "Clean up":
            section("Document cleanup","Flattening makes annotations permanent and form fields non-interactive. Rewriting signed PDFs invalidates digital signatures. Metadata removal is not redaction.")
            check("removeMetadata","Remove XMP metadata"); check("removeInfo","Remove document information"); check("removePageLabels","Remove custom page labels")
            choice("flattenAnnotations","Flatten annotations",["Keep interactive","all","print","screen"])
            check("generateAppearances","Generate form field appearances"); check("coalesceContents","Combine page content streams"); check("flattenRotation","Bake page rotation into content")
        case "Overlay":
            section("Overlay or underlay","Choose a second PDF, such as a letterhead or watermark. Page 1 repeats by default.")
            content.addArrangedSubview(button(layer?.lastPathComponent ?? "Choose layer PDF…",#selector(chooseLayer)))
            choice("layerMode","Layer placement",["Overlay","Underlay"]); field("to","Destination pages","1-z"); field("from","Source pages","1"); field("repeat","Repeat source pages","1"); field("layerPassword","Layer password, if needed",secure:true)
        case "Inspect":
            section("Read-only inspection","Reports are displayed here. No PDF is created or changed.")
            choice("inspection","Report",["Check PDF integrity","Page count","Encryption details","Pages and images","Attachments","Cross-reference table","Linearization","JSON summary"])
        default: advancedFields()
        }
        openButton.isEnabled = result != nil; revealButton.isEnabled = result != nil
    }
    func advancedFields() {
        section("Additional qpdf controls","Enable only options you need. These advanced transformations can change compatibility, form behavior, or document structure. Passwords and output paths remain managed by the app.")
        let flags:[(String,String)] = [("qdf","Write editable QDF structure"),("preserveUnreferenced","Preserve unreferenced objects"),("newlineBeforeEndstream","Add newline before stream end"),("noOriginalObjectIds","Omit original object IDs"),("linearize","Linearize output"),("decrypt","Remove encryption"),("removeRestrictions","Remove document restrictions"),("coalesceContents","Combine content streams"),("flattenRotation","Flatten rotation"),("generateAppearances","Generate form appearances"),("keepInlineImages","Keep inline images"),("externalizeInlineImages","Externalize inline images"),("optimizeImages","Optimize images (potentially lossy)"),("recompressFlate","Recompress Flate streams"),("removeAcroform","Remove interactive form dictionary"),("removeInfo","Remove document information"),("removeMetadata","Remove XMP metadata"),("removePageLabels","Remove page labels"),("removeStructure","Remove structure / accessibility tree"),("preserveUnreferencedResources","Preserve unused resources"),("suppressRecovery","Do not repair damaged cross references"),("ignoreXrefStreams","Ignore cross-reference streams"),("deterministicId","Generate deterministic document ID")]
        for (key,name) in flags { check(key,name) }
        for (key,name,values) in [("normalizeContent","Normalize content newlines",["Default","y","n"]),("streamData","Stream data",["Default","compress","preserve","uncompress"]),("objectStreams","Object streams",["Default","generate","preserve","disable"]),("decodeLevel","Stream decoding",["Default","none","generalized","specialized","all"]),("compressStreams","Stream compression",["Default","y","n"]),("flattenAnnotations","Flatten annotations",["Default","all","print","screen"]),("removeUnreferencedResources","Unused resources",["Default","auto","yes","no"]),("passwordMode","Password encoding",["Default","auto","unicode","bytes","hex-bytes"])] { choice(key,name,values) }
        for (key,name) in [("minVersion","Minimum PDF version (optional, e.g. 1.7)"),("forceVersion","Force PDF version (optional)"),("compressionLevel","Compression level (0–9, optional)"),("jpegQuality","JPEG quality (1–100, optional)"),("iiMinBytes","Minimum inline image bytes (optional)"),("oiMinArea","Minimum image area (optional)"),("oiMinWidth","Minimum image width (optional)"),("oiMinHeight","Minimum image height (optional)"),("rotate","Rotation specification (optional, e.g. +90:1-z)")] { field(key,name) }
    }
    func numberOfRows(in tableView:NSTableView)->Int { files.count }
    func tableView(_ tableView:NSTableView,viewFor tableColumn:NSTableColumn?,row:Int)->NSView? { label(String(format:"%02d   ",row+1) + files[row].lastPathComponent) }
    func tableViewSelectionDidChange(_ notification:Notification) { if files.indices.contains(table.selectedRow) { preview.document = PDFDocument(url:files[table.selectedRow]) } }
    @objc func navigate(_ sender:NSButton) { guard !busy else { return }; page = sender.title; render() }
    @objc func choose() {
        let p = NSOpenPanel(); p.canChooseDirectories = page == "Merge"; p.canChooseFiles = page != "Merge"; if page != "Merge" { p.allowedContentTypes = [.pdf] }
        guard p.runModal() == .OK,let url = p.url else { return }
        do {
            if page == "Merge" { folder = url; files = try PDFEngine.files(in:url); preview.document = files.first.flatMap { PDFDocument(url:$0) } }
            else { input = url; preview.document = PDFDocument(url:url) }
            render(); status.stringValue = page == "Merge" ? "\(files.count) PDFs selected" : url.lastPathComponent
        } catch { show(error.localizedDescription) }
    }
    @objc func togglePreview() { previewCard.isHidden = previewToggle.state != .on }
    @objc func addFiles() {
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.pdf]; panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        appendFiles(panel.urls)
    }
    func appendFiles(_ urls:[URL], at position:Int? = nil) {
        let incoming = urls.filter { url in
            url.pathExtension.lowercased() == "pdf" && (try? url.resourceValues(forKeys:[.isRegularFileKey]).isRegularFile) == true && !files.contains { $0.standardizedFileURL == url.standardizedFileURL }
        }
        guard !incoming.isEmpty else { notify("No new PDF files to add."); return }
        if folder == nil { folder = incoming[0].deletingLastPathComponent() }
        let index = min(position ?? files.count,files.count)
        files.insert(contentsOf:incoming,at:index); render(); table.selectRowIndexes(IndexSet(integer:index),byExtendingSelection:false)
        notify("Added \(incoming.count) PDF\(incoming.count == 1 ? "" : "s"). Drag rows to change the order.")
    }
    @objc func chooseOutput() {
        let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.prompt = "Choose output folder"
        if panel.runModal() == .OK { folder = panel.url; render() }
    }
    func tableView(_ tableView:NSTableView,pasteboardWriterForRow row:Int)->NSPasteboardWriting? {
        guard !busy else { return nil }; let item = NSPasteboardItem(); item.setString(String(row),forType:rowDragType); return item
    }
    func tableView(_ tableView:NSTableView,validateDrop info:NSDraggingInfo,proposedRow row:Int,proposedDropOperation operation:NSTableView.DropOperation)->NSDragOperation {
        guard !busy,page == "Merge" else { return [] }
        tableView.setDropRow(row,dropOperation:.above)
        return info.draggingPasteboard.availableType(from:[rowDragType]) != nil ? .move : .copy
    }
    func tableView(_ tableView:NSTableView,acceptDrop info:NSDraggingInfo,row:Int,dropOperation:NSTableView.DropOperation)->Bool {
        guard !busy else { return false }
        if info.draggingPasteboard.availableType(from:[rowDragType]) != nil {
            let rows = (info.draggingPasteboard.pasteboardItems ?? []).compactMap { $0.string(forType:rowDragType).flatMap(Int.init) }.filter { files.indices.contains($0) }.sorted()
            guard !rows.isEmpty else { return false }
            let moved = rows.map { files[$0] }; let indices = Set(rows)
            files = files.enumerated().filter { !indices.contains($0.offset) }.map { $0.element }
            let destination = min(max(0,row - rows.filter { $0 < row }.count),files.count)
            files.insert(contentsOf:moved,at:destination); table.reloadData(); table.selectRowIndexes(IndexSet(integersIn:destination..<(destination+moved.count)),byExtendingSelection:false); return true
        }
        guard let urls = info.draggingPasteboard.readObjects(forClasses:[NSURL.self],options:[.urlReadingFileURLsOnly:true]) as? [URL] else { return false }
        appendFiles(urls,at:max(0,row)); return true
    }
    func notify(_ text:String) {
        statusReset?.cancel(); status.stringValue = text; status.textColor = .systemTeal
        let reset = DispatchWorkItem { [weak self] in self?.status.stringValue = ""; self?.status.textColor = .secondaryLabelColor }
        statusReset = reset; DispatchQueue.main.asyncAfter(deadline:.now()+4,execute:reset)
    }
    @objc func chooseLayer() { let p = NSOpenPanel(); p.allowedContentTypes = [.pdf]; if p.runModal() == .OK { layer = p.url; render() } }
    func move(_ d:Int) { let r = table.selectedRow; guard files.indices.contains(r),files.indices.contains(r+d) else { return }; files.swapAt(r,r+d); table.reloadData(); table.selectRowIndexes(IndexSet(integer:r+d),byExtendingSelection:false) }
    @objc func up(){ move(-1) }; @objc func down(){ move(1) }; @objc func remove(){ let rows = table.selectedRowIndexes; files = files.enumerated().filter { !rows.contains($0.offset) }.map { $0.element }; table.reloadData() }
    func value(_ k:String)->String { fields[k]?.stringValue ?? "" }; func selected(_ k:String)->String { choices[k]?.titleOfSelectedItem ?? "" }; func enabled(_ k:String)->Bool { checks[k]?.state == .on }
    func options() throws -> [String:Any] {
        var o:[String:Any] = [:]
        switch page {
        case "Pages":
            o["pages"] = [["file":input!.path,"range":value("range"),"password":value("password")]]
            let rotations = ["None":"","90° clockwise":"+90","180°":"+180","90° counterclockwise":"-90"]
            if let r = rotations[selected("rotation")],!r.isEmpty { o["rotate"] = [r + ":1-z"] }
            if selected("split") != "One PDF" { let n = selected("split") == "Separate PDF per page" ? "1" : value("group"); guard let number = Int(n),number > 0 else { throw PDFError(message:"Pages per group must be a positive integer.") }; o["splitPages"] = n }
            if enabled("flattenRotation") { o["flattenRotation"] = "" }
        case "Unlock": o["decrypt"] = ""
        case "Protect":
            guard !value("userPassword").isEmpty,!value("ownerPassword").isEmpty else { throw PDFError(message:"Enter both an opening password and an owner password.") }
            guard value("userPassword") == value("confirm") else { throw PDFError(message:"The opening passwords do not match.") }
            var permissions:[String:String] = ["print":["Full quality":"full","Low resolution":"low","Not allowed":"none"][selected("print")]!]
            for key in ["extract","annotate","form","assemble","modifyOther"] { permissions[key] = enabled(key) ? "y" : "n" }
            o["encrypt"] = ["userPassword":value("userPassword"),"ownerPassword":value("ownerPassword"),"256bit":permissions]
        case "Optimize":
            for k in ["recompressFlate","linearize","optimizeImages"] where enabled(k) { o[k] = "" }
            o["compressStreams"] = enabled("compressStreams") ? "y" : "n"; o["compressionLevel"] = selected("compressionLevel"); o["objectStreams"] = selected("objectStreams")
            if enabled("removeUnreferencedResources") { o["removeUnreferencedResources"] = "yes" }
            if enabled("optimizeImages") { guard let q = Int(value("jpegQuality")),(1...100).contains(q) else { throw PDFError(message:"JPEG quality must be between 1 and 100.") }; o["jpegQuality"] = value("jpegQuality") }
        case "Clean up":
            for (k,b) in checks where b.state == .on { o[k] = "" }; if selected("flattenAnnotations") != "Keep interactive" { o["flattenAnnotations"] = selected("flattenAnnotations") }
        case "Overlay":
            guard let layer else { throw PDFError(message:"Choose a layer PDF first.") }
            o[selected("layerMode").lowercased()] = [["file":layer.path,"password":value("layerPassword"),"to":value("to"),"from":value("from"),"repeat":value("repeat")]]
        case "Advanced":
            for (k,b) in checks where b.state == .on { o[k] = "" }
            for (k,p) in choices { if let v = p.titleOfSelectedItem,v != "Default" { o[k] = v } }
            for (k,f) in fields where k != "password" && !f.stringValue.isEmpty { if k == "rotate" { o[k] = [f.stringValue] } else { o[k] = f.stringValue } }
        default: break
        }
        return o
    }
    @objc func execute() {
        guard !busy else { return }
        if page == "Merge" {
            guard let folder,!files.isEmpty else { show("Choose a folder containing PDFs first."); return }
            let inputs = files; work { try PDFEngine.write(inputs:inputs,folder:folder,name:"Merged") }; return
        }
        guard let input else { show("Choose a PDF first."); return }
        if page == "Inspect" {
            let names = ["Check PDF integrity":"check","Page count":"showNpages","Encryption details":"showEncryption","Pages and images":"showPages","Attachments":"listAttachments","Cross-reference table":"showXref","Linearization":"showLinearization","JSON summary":"json"]
            let key = names[selected("inspection")]!; var spec:[String:Any] = ["inputFile":input.path,"password":value("password"),key:key == "json" ? "2" : ""]
            if key == "showPages" { spec["withImages"] = "" }
            setBusy(true)
            DispatchQueue.global().async { let response = Result { try PDFEngine.job(spec) }; DispatchQueue.main.async {
                self.setBusy(false); self.fields["password"]?.stringValue = ""
                switch response { case .success(let (code,text)): self.diagnostic = text; self.notify(code == 0 ? "✓ Inspection complete. No file changed." : "Inspection returned warnings or errors. See report."); self.details()
                case .failure(let error): self.show(error.localizedDescription) }
            }}; return
        }
        do {
            let o = try options(), password = value("password"), split = o["splitPages"] != nil
            let suffix = ["Pages":"Pages","Unlock":"Unlocked","Protect":"Protected","Optimize":"Optimized","Clean up":"Cleaned","Overlay":"Layered","Advanced":"Processed"][page]!
            let name = input.deletingPathExtension().lastPathComponent + " - " + suffix
            fields.values.filter { $0 is NSSecureTextField }.forEach { $0.stringValue = "" }
            work { try PDFEngine.transform(input:input,name:name,options:o,password:password,split:split) }
        } catch { show(error.localizedDescription) }
    }
    func setBusy(_ value:Bool) { busy = value; statusReset?.cancel(); status.textColor = .secondaryLabelColor; if value { spinner.startAnimation(nil) } else { spinner.stopAnimation(nil) }; addFilesButton.isEnabled = !value; outputFolderButton.isEnabled = !value; navButtons.forEach { $0.isEnabled = !value }; chooseButton.isEnabled = !value; actionButton.isEnabled = !value; table.isEnabled = !value; if value { status.stringValue = "Processing locally…"; result = nil; openButton.isEnabled = false; revealButton.isEnabled = false } }
    func work(_ operation:@escaping () throws -> (URL,String)) {
        setBusy(true)
        DispatchQueue.global(qos:.userInitiated).async {
            let answer = Result { try operation() }
            DispatchQueue.main.async {
                self.setBusy(false)
                switch answer {
                case .success(let (url,warning)):
                    self.result = url; self.diagnostic = warning.isEmpty ? "qpdf completed successfully. Output structure checked. Original files preserved." : warning
                    self.notify(warning.isEmpty ? "✓ Successfully saved \(url.lastPathComponent)" : "Saved with warnings — review Details.")
                    self.openButton.isEnabled = true; self.revealButton.isEnabled = true; if url.pathExtension == "pdf" { self.preview.document = PDFDocument(url:url); self.previewToggle.state = .on; self.previewCard.isHidden = false }
                case .failure(let error): self.status.stringValue = "No output saved. Originals unchanged."; self.diagnostic = error.localizedDescription; self.show(error.localizedDescription)
                }
            }
        }
    }
    func show(_ text:String) { let a = NSAlert(); a.messageText = "PDF Desk"; a.informativeText = String(text.prefix(4000)); a.runModal() }
    @objc func details() {
        let a = NSAlert(); a.messageText = "Operation report"; a.addButton(withTitle:"Close")
        let scroll = NSScrollView(frame:NSRect(x:0,y:0,width:650,height:420)); scroll.hasVerticalScroller = true
        let text = NSTextView(frame:scroll.bounds); text.isEditable = false; text.font = .monospacedSystemFont(ofSize:11,weight:.regular); text.string = diagnostic.isEmpty ? "No operation has run yet." : String(diagnostic.prefix(200000)); text.autoresizingMask = [.width]; scroll.documentView = text; a.accessoryView = scroll; a.runModal()
    }
    @objc func about() { show("PDF Desk 0.1.0\nA native, offline interface for qpdf.\nNo background agent, network calls, analytics, or saved passwords.\nqpdf installed at: \(PDFEngine.executable.path)") }
    @objc func openResult(){ if let result { NSWorkspace.shared.open(result) } }
    @objc func reveal(){ if let result { NSWorkspace.shared.activateFileViewerSelecting([result]) } }
    func windowShouldClose(_ sender: NSWindow) -> Bool { if busy { show("Wait for the current operation to finish before closing PDF Desk."); return false }; return true }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool { true }
    func applicationShouldTerminate(_ sender:NSApplication)->NSApplication.TerminateReply { if busy { show("Wait for the current operation to finish before quitting."); return .terminateCancel }; return .terminateNow }
}
@main struct Main { static func main(){ let app = NSApplication.shared; let delegate = Controller(); app.delegate = delegate; app.run(); withExtendedLifetime(delegate){} } }
