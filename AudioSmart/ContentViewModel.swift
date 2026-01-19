import SwiftUI
import Combine

class ContentViewModel: ObservableObject {
    @MainActor @Published var transcript: String = ""
    @MainActor @Published var summary: String = ""
    @MainActor @Published var emotion: String = ""
    @MainActor @Published var chatHistory: [ChatMessage] = []
    
    @MainActor @Published var state: AppState = .idle
    @MainActor @Published var errorMessage: String?
    @MainActor @Published var selectedLanguage: Language = .defaultLang
    @MainActor @Published var isChatting = false
    
    @MainActor @Published var currentFileName: String = "No File Selected"
    
    private let transcriber = TranscriptionService()
    let audioService = AudioService()
    private var cancellables = Set<AnyCancellable>()
    
    enum AppState {
        case idle, loadingModel, processingAudio, waitingForEdits, generatingSummary, finished
    }
    
    @MainActor var formattedSummary: AttributedString {
        do {
            return try AttributedString(markdown: summary, options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace))
        } catch {
            return AttributedString(summary)
        }
    }
    
    init() {
        audioService.objectWillChange
            .sink { [weak self] _ in
                DispatchQueue.main.async { self?.objectWillChange.send() }
            }
            .store(in: &cancellables)
    }
    
    @MainActor
    func loadAndTranscribe(url: URL) async {
        do {
            self.transcript = ""
            self.summary = ""
            self.emotion = ""
            self.chatHistory = []
            
            let tempCopyURL = FileManager.default.temporaryDirectory.appendingPathComponent("input_temp_\(UUID().uuidString).\(url.pathExtension)")
            try? FileManager.default.removeItem(at: tempCopyURL)
            try FileManager.default.copyItem(at: url, to: tempCopyURL)
            
            state = .loadingModel
            try await transcriber.initialize()
            
            state = .processingAudio
            let text = try await transcriber.transcribe(audioURL: tempCopyURL, languageCode: selectedLanguage.code)
            
            self.transcript = text
            state = .waitingForEdits
            
            let detectedEmotion = try await OllamaService.detectEmotion(from: text)
            self.emotion = detectedEmotion.trimmingCharacters(in: .whitespacesAndNewlines)
            
            try? FileManager.default.removeItem(at: tempCopyURL)
            
        } catch {
            self.errorMessage = "Error: \(error.localizedDescription)"
            state = .idle
        }
    }
    
    @MainActor
    func generateFinalSummary() async {
        state = .generatingSummary
        do {
            let result = try await OllamaService.generateSummary(from: transcript, targetLanguage: selectedLanguage.name)
            self.summary = result
            state = .finished
        } catch {
            self.errorMessage = "Error: \(error.localizedDescription)"
            state = .waitingForEdits
        }
    }
    
    @MainActor
    func sendChatMessage(message: String) async {
        let userMsg = ChatMessage(isUser: true, content: message)
        chatHistory.append(userMsg)
        isChatting = true
        
        do {
            let response = try await OllamaService.chatWithTranscript(
                history: chatHistory,
                context: transcript,
                question: message
            )
            let aiMsg = ChatMessage(isUser: false, content: response)
            chatHistory.append(aiMsg)
        } catch {
            let errorMsg = ChatMessage(isUser: false, content: "Error: \(error.localizedDescription)")
            chatHistory.append(errorMsg)
        }
        isChatting = false
    }
}
