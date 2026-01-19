import Foundation
import SwiftUI
import Combine
import WhisperKit

class TranscriptionService: ObservableObject {
    private var pipe: WhisperKit?
    
    @MainActor @Published var isModelLoading = false
    @MainActor @Published var loadingProgress: String = "Waiting..."
    
    func initialize() async throws {
        if pipe != nil { return }
        
        await MainActor.run {
            isModelLoading = true
            loadingProgress = "Initializing AI Brain..."
        }
        
        let newPipe = try await Task.detached(priority: .userInitiated) {
            return try await WhisperKit(model: "tiny", verbose: true)
        }.value
        
        await MainActor.run {
            self.pipe = newPipe
            self.isModelLoading = false
            self.loadingProgress = "Ready"
        }
    }
    
    @MainActor
    func transcribe(audioURL: URL, languageCode: String) async throws -> String {
        if pipe == nil { try await initialize() }
        guard let validPipe = pipe else { return "Error: Model failed to load." }
        
        print("[Log] Starting Audio Conversion...")
        let convertedURL = try await AudioUtils.convertTo16kHzWav(url: audioURL)
        
        print("[Log] Audio Converted. Starting Transcription for language: \(languageCode)")
        
        let transcriptionText = try await Task.detached(priority: .userInitiated) {
            let options = DecodingOptions(
                language: languageCode == "auto" ? nil : languageCode
            )
            
            let results = try await validPipe.transcribe(
                audioPath: convertedURL.path,
                decodeOptions: options
            )
            
            return results.map { $0.text }.joined(separator: " ")
        }.value
        
        try? FileManager.default.removeItem(at: convertedURL)
        return transcriptionText
    }
}
