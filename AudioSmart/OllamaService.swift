import Foundation

struct OllamaService {
    
    // default is 11434
    static let endpoint = URL(string: "http://127.0.0.1:11434/api/generate")!
    
    static func queryOllama(prompt: String, model: String = "llama3.2") async throws -> String {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60
        
        let json: [String: Any] = [
            "model": model,
            "prompt": prompt,
            "stream": false
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: json)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        
        if let decoded = try? JSONDecoder().decode(OllamaResponse.self, from: data) {
            return decoded.response
        } else {
            return "Error: Could not parse Ollama response."
        }
    }

    // Generate Summary
    static func generateSummary(from text: String, targetLanguage: String) async throws -> String {
        let prompt = """
        Analyze the following transcript.
        1. Provide a concise summary.
        2. Extract actionable next steps (bullet points).
        
        IMPORTANT: Write your ENTIRE response in \(targetLanguage).
        
        Transcript:
        \(text)
        """
        return try await queryOllama(prompt: prompt)
    }
    
    // Detect Emotion
    static func detectEmotion(from text: String) async throws -> String {
        let prompt = """
        Analyze the sentiment of the following text.
        Return ONLY ONE word representing the dominant emotion (e.g., Happy, Neutral, Angry, Sad, Excited, Concerned).
        Do not write a sentence. Just one word.
        (If there is no speech in the audio, just output "--")
        
        Text:
        \(text)
        """
        return try await queryOllama(prompt: prompt)
    }
    
    // Chat
    static func chatWithTranscript(history: [ChatMessage], context: String, question: String) async throws -> String {
        
        var conversationScript = ""
                for msg in history {
                    let role = msg.isUser ? "User" : "Assistant"
                    conversationScript += "\n\(role): \(msg.content)"
                }
        
        let prompt = """
        You are a helpful assistant. Use the transcript context and the conversation history to answer the user's question.
        
        TRANSCRIPT CONTEXT:
        \(context)
        
        CONVERSATION HISTORY:
        \(conversationScript)
        
        USER QUESTION:
        \(question)
        """
        return try await queryOllama(prompt: prompt)
    }
}

// Data Models
struct OllamaResponse: Decodable { let response: String }

struct ChatMessage: Identifiable, Equatable {
    let id = UUID()
    let isUser: Bool
    let content: String
}
