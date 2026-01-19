import SwiftUI
import UniformTypeIdentifiers

struct TextDocument: FileDocument {
    var text: String
    
    init(text: String = "") {
        self.text = text
    }
    
    static var readableContentTypes: [UTType] { [.plainText] }
    
    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents {
            text = String(decoding: data, as: UTF8.self)
        } else {
            text = ""
        }
    }
    
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = text.data(using: .utf8)!
        return FileWrapper(regularFileWithContents: data)
    }
}

struct ContentView: View {
    @StateObject private var viewModel = ContentViewModel()
    @State private var isImporterPresented = false
    @State private var isExporterPresented = false
    @State private var documentToExport = TextDocument()
    
    var body: some View {
        HSplitView {
            LeftColumnView(
                viewModel: viewModel,
                isImporterPresented: $isImporterPresented
            )
            .frame(minWidth: 250, maxWidth: 350)
            
            MiddleColumnView(
                viewModel: viewModel,
                isExporterPresented: $isExporterPresented,
                documentToExport: $documentToExport
            )
            .frame(minWidth: 400)
            
            RightColumnView(viewModel: viewModel)
                .frame(minWidth: 300)
        }
        .fileImporter(
            isPresented: $isImporterPresented,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let sourceURL = urls.first else { return }
                
                viewModel.currentFileName = sourceURL.lastPathComponent
                let safeFileName = "uploaded_audio_\(UUID().uuidString).\(sourceURL.pathExtension)"
                let safeURL = FileManager.default.temporaryDirectory.appendingPathComponent(safeFileName)
                
                do {
                    guard sourceURL.startAccessingSecurityScopedResource() else {
                        print("Failed to access security scoped resource")
                        return
                    }
                    
                    try? FileManager.default.removeItem(at: safeURL)
                    
                    try FileManager.default.copyItem(at: sourceURL, to: safeURL)
                    
                    sourceURL.stopAccessingSecurityScopedResource()
                    
                    DispatchQueue.main.async {
                        viewModel.audioService.recordedFileURL = safeURL
                        
                        Task {
                            await viewModel.loadAndTranscribe(url: safeURL)
                        }
                    }
                    
                } catch {
                    print("Error copying file: \(error.localizedDescription)")
                    sourceURL.stopAccessingSecurityScopedResource()
                }
                
            case .failure(let error):
                print("Import failed: \(error.localizedDescription)")
            }
        }
        .fileExporter(
            isPresented: $isExporterPresented,
            document: documentToExport,
            contentType: .plainText,
            defaultFilename: "transcript.txt"
        ) { _ in }
    }
}

struct LeftColumnView: View {
    @ObservedObject var viewModel: ContentViewModel
    @Binding var isImporterPresented: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Input Source")
                .font(.headline)
                .padding(.top)
            
            VStack(alignment: .leading) {
                Text("Language").font(.caption).foregroundStyle(.secondary)
                Picker("", selection: $viewModel.selectedLanguage) {
                    ForEach(Language.all) { lang in
                        Text(lang.name).tag(lang)
                    }
                }
                .labelsHidden()
            }
            .disabled(viewModel.audioService.isRecording)
            
            Divider()
            
            VStack(spacing: 12) {
                Button(action: { isImporterPresented = true }) {
                    Label("Import Audio File", systemImage: "folder")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.audioService.isRecording)
                
                Button(action: {
                    if viewModel.audioService.isRecording {
                        stopRecording()
                    } else {
                        startRecording()
                    }
                }) {
                    HStack {
                        Image(systemName: viewModel.audioService.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                            .font(.title2)
                            .foregroundColor(viewModel.audioService.isRecording ? .white : .red)
                        
                        VStack(alignment: .leading) {
                            Text(viewModel.audioService.isRecording ? "Stop Recording" : "Start Recording")
                                .fontWeight(.medium)
                            if viewModel.audioService.isRecording {
                                Text("Recording...").font(.caption)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(viewModel.audioService.isRecording ? Color.red : Color.clear)
                    .cornerRadius(8)
                }
                .buttonStyle(.bordered)
            }
            
            Divider()
            
            if let url = viewModel.audioService.recordedFileURL, !viewModel.audioService.isRecording {
                VStack(alignment: .leading) {
                    Text("Playback").font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Button(action: {
                            if viewModel.audioService.isPlaying {
                                viewModel.audioService.stopPlayback()
                            } else {
                                viewModel.audioService.startPlayback(url: url)
                            }
                        }) {
                            Image(systemName: viewModel.audioService.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                .font(.largeTitle)
                        }
                        .buttonStyle(.plain)
                        
                        Text(viewModel.currentFileName)
                            .font(.caption)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        
                        Spacer()
                        
                        Button(action: {
                            saveAudio(sourceUrl: url)
                        }) {
                            Image(systemName: "arrow.down.circle")
                                .font(.title2)
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Save Audio File")
                        
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
                }
            }
            
            Spacer()
            
            if !viewModel.emotion.isEmpty {
                VStack(alignment: .leading) {
                    Text("Tone Analysis")
                        .font(.caption).fontWeight(.bold)
                    Text(viewModel.emotion)
                        .font(.title)
                        .foregroundColor(.blue)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }
    
    func startRecording() {
        viewModel.audioService.startRecording()
    }
    
    func stopRecording() {
        viewModel.audioService.stopRecording()
        viewModel.currentFileName = "New Recording"
        if let url = viewModel.audioService.recordedFileURL {
            Task { await viewModel.loadAndTranscribe(url: url) }
        }
    }
    
    func saveAudio(sourceUrl: URL) {
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [.audio]
        savePanel.canCreateDirectories = true
        savePanel.isExtensionHidden = false
        savePanel.title = "Save Audio Recording"
        savePanel.nameFieldStringValue = viewModel.currentFileName == "New Recording" ? "MyRecording.m4a" : viewModel.currentFileName
        
        savePanel.begin { response in
            if response == .OK, let targetUrl = savePanel.url {
                do {
                    try? FileManager.default.removeItem(at: targetUrl)
                    try FileManager.default.copyItem(at: sourceUrl, to: targetUrl)
                } catch {
                    print("Save failed: \(error)")
                }
            }
        }
    }
}

struct MiddleColumnView: View {
    @ObservedObject var viewModel: ContentViewModel
    @Binding var isExporterPresented: Bool
    @Binding var documentToExport: TextDocument
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Transcription")
                    .font(.headline)
                Spacer()
                
                Button(action: {
                    documentToExport = TextDocument(text: viewModel.transcript)
                    isExporterPresented = true
                }) {
                    Label("Save Text", systemImage: "arrow.down.doc")
                }
                .disabled(viewModel.transcript.isEmpty || viewModel.audioService.isRecording)
            }
            .padding([.top, .horizontal])
            
            TextEditor(text: $viewModel.transcript)
                .font(.body)
                .padding()
                .background(Color(nsColor: .textBackgroundColor))
                .disabled(viewModel.audioService.isRecording)
        }
    }
}

struct RightColumnView: View {
    @ObservedObject var viewModel: ContentViewModel
    
    var body: some View {
        TabView {
            VStack {
                if viewModel.state == .generatingSummary {
                    ProgressView("Analyzing...")
                } else if viewModel.summary.isEmpty {
                    VStack(spacing: 15) {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 40))
                            .foregroundColor(.purple)
                        
                        Text("Ready to Analyze")
                            .font(.headline)
                        
                        Button("Generate AI Summary") {
                            Task { await viewModel.generateFinalSummary() }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.transcript.isEmpty)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        Text(viewModel.formattedSummary)
                            .padding()
                            .textSelection(.enabled)
                    }
                }
            }
            .tabItem { Label("Summary", systemImage: "list.clipboard") }
            
            ChatBotView(viewModel: viewModel)
                .tabItem { Label("AI Chat", systemImage: "bubble.left.and.bubble.right.fill") }
        }
        .disabled(viewModel.audioService.isRecording)
    }
}

struct ChatBotView: View {
    @ObservedObject var viewModel: ContentViewModel
    @State private var chatInput: String = ""
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    ForEach(viewModel.chatHistory) { msg in
                        HStack(alignment: .top) {
                            if msg.isUser { Spacer() }
                            
                            Text(msg.content)
                                .padding(10)
                                .background(msg.isUser ? Color.blue : Color(nsColor: .controlBackgroundColor))
                                .foregroundColor(msg.isUser ? .white : .primary)
                                .cornerRadius(12)
                                .shadow(radius: 1)
                            
                            if !msg.isUser { Spacer() }
                        }
                    }
                    
                    if viewModel.isChatting {
                        HStack {
                            ProgressView()
                                .controlSize(.small)
                            Text("Thinking...")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .padding(.leading)
                    }
                }
                .padding()
            }
            
            HStack {
                TextField("Ask about the transcript...", text: $chatInput)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(sendMsg)
                
                Button(action: sendMsg) {
                    Image(systemName: "paperplane.fill")
                }
                .disabled(chatInput.isEmpty || viewModel.isChatting)
            }
            .padding()
            .background(Color(nsColor: .windowBackgroundColor))
        }
    }
    
    func sendMsg() {
        guard !chatInput.isEmpty else { return }
        let msg = chatInput
        chatInput = ""
        Task { await viewModel.sendChatMessage(message: msg) }
    }
}
