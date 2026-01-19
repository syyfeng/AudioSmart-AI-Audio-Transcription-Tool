# AudioSmart - AI Transcriptor

**A privacy-first, offline audio intelligence dashboard for macOS.**

AudioSmart transforms your audio recordings and files into actionable insights completely on-device. By leveraging **WhisperKit** for transcription and **Ollama** for reasoning, no data ever leaves your Mac.

---

## Features

* **🔒 100% Offline & Private:** Uses local models for both transcription and analysis.
* **📝 High-Accuracy Transcription:** Powered by OpenAI's Whisper (via WhisperKit) running on the Apple Neural Engine.
* **🧠 AI Summary & Action Items:** Generates structured summaries and bulleted next steps using Llama 3.2.
* **💬 Context-Aware Chatbot:** Chat with your audio! The AI remembers the transcript and conversation history.
* **😊 Sentiment/Emotion Analysis:** Automatically detects the tone of the speaker (e.g., Excited, Concerned, Neutral).
* **🎙️ Built-in Recorder:** Record meetings or voice notes directly within the app.
* **📂 File Support:** Import `.m4a`, `.mp3`, or `.wav` files (with automatic Sandbox handling).
* **🌍 Multi-Language Support:** Force-transcribe in 50+ languages for better accuracy.

---

## Tech Stack

* **Language:** Swift (SwiftUI)
* **Transcription Engine:** [WhisperKit](https://github.com/argmaxinc/WhisperKit) (CoreML optimized)
* **Reasoning Engine:** [Ollama](https://ollama.com/) (running Llama 3.2 locally)
* **Audio Handling:** AVFoundation (Recorder & Player)
* **Architecture:** MVVM with Combine

---

## Prerequisites

Before running the app, you need to set up the local AI server:

1.  **Download Ollama:** Get it from [ollama.com](https://ollama.com).
2.  **Pull the Model:** Open your Terminal and run:
    ```bash
    ollama run **your preferred model**
    ```
3.  **Start the Server:** Ensure Ollama is running in the background.

---

## Installation & Setup

1.  **Clone the Repository**
    ```bash
    git clone [https://github.com/yourusername/AudioSmart.git](https://github.com/yourusername/AudioSmart.git)
    cd AudioSmart
    ```

2.  **Open in Xcode**
    Double-click `AudioSmart.xcodeproj`.

3.  **Configure Signing**
    * Click on the **Project** (Blue icon) > **Targets** > **Signing & Capabilities**.
    * Select your **Team**.
    * Ensure **App Sandbox** is enabled.

4.  **Verify Entitlements**
    Ensure the following are checked in *Signing & Capabilities*:
    * **Hardware:** Audio Input (for recording).
    * **Network:** Outgoing Connections (Client) (to talk to Ollama).
    * **File Access:** User Selected File (Read/Write).

5.  **Build & Run**
    Press `Cmd + R` to build for **My Mac**.

---

## Usage Guide

The app is divided into a clean 3-column layout:

* **Left Column (Input):**
    * Select your language.
    * Import an audio file or click the **Mic** icon to record.
    * Playback controls and "Tone Analysis" badge appear here.
* **Middle Column (Transcript):**
    * View real-time transcription.
    * Edit the text manually if needed.
    * Click "Save Text" to export to `.txt`.
* **Right Column (Intelligence):**
    * **Tab 1 (Summary):** Click "Generate AI Summary" to get a formatted breakdown of the audio.
    * **Tab 2 (Chat):** Ask questions like "What was discussed regarding the budget?" The AI uses the transcript as context.
