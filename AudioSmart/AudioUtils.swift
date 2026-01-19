import Foundation
import AVFoundation

struct AudioUtils {
    static func convertTo16kHzWav(url: URL) async throws -> URL {
        let asset = AVAsset(url: url)
        
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        guard let track = tracks.first else {
            throw NSError(domain: "AudioUtils", code: -1, userInfo: [NSLocalizedDescriptionKey: "No audio track found."])
        }
        
        let reader = try AVAssetReader(asset: asset)
        
        let readerSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]
        let readerOutput = AVAssetReaderTrackOutput(track: track, outputSettings: readerSettings)
        reader.add(readerOutput)
        
        let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent("clean_audio_\(UUID().uuidString).wav")
        try? FileManager.default.removeItem(at: outputURL)
        
        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .wav)
        
        let writerSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false,        
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]
        
        let writerInput = AVAssetWriterInput(mediaType: .audio, outputSettings: writerSettings)
        writerInput.expectsMediaDataInRealTime = false
        writer.add(writerInput)
        
        reader.startReading()
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)
        
        await withCheckedContinuation { continuation in
            let queue = DispatchQueue(label: "audio.conversion.queue")
            writerInput.requestMediaDataWhenReady(on: queue) {
                while writerInput.isReadyForMoreMediaData {
                    if let buffer = readerOutput.copyNextSampleBuffer() {
                        writerInput.append(buffer)
                    } else {
                        writerInput.markAsFinished()
                        writer.finishWriting { continuation.resume() }
                        break
                    }
                }
            }
        }
        
        if reader.status == .failed {
            throw reader.error ?? NSError(domain: "AudioUtils", code: -1, userInfo: [NSLocalizedDescriptionKey: "Conversion failed"])
        }
        
        return outputURL
    }
}
