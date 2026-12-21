@preconcurrency import AVFoundation

/// A recording played to an engine as if it were the microphone: 16 kHz mono buffers of
/// `chunkSeconds`, each released when its audio would have been spoken (or all at once).
public enum AudioFile {
    public static func buffers(
        _ url: URL, chunkSeconds: Double = 0.1, realTime: Bool
    ) throws -> (stream: AsyncStream<AVAudioPCMBuffer>, seconds: Double) {
        let file = try AVAudioFile(forReading: url)
        guard let converter = AVAudioConverter(from: file.processingFormat, to: SpeechAudio.format) else {
            throw EngineError.unavailable("Cannot read \(url.lastPathComponent).")
        }
        let source = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
        try file.read(into: source)
        let capacity = AVAudioFrameCount(Double(file.length) * 16_000 / file.processingFormat.sampleRate) + 1
        let all = AVAudioPCMBuffer(pcmFormat: SpeechAudio.format, frameCapacity: capacity)!
        var consumed = false
        var error: NSError?
        converter.convert(to: all, error: &error) { _, status in
            status.pointee = consumed ? .endOfStream : .haveData
            defer { consumed = true }
            return consumed ? nil : source
        }
        if let error { throw error }

        let chunk = Int(16_000 * chunkSeconds)
        let samples = Array(UnsafeBufferPointer(start: all.floatChannelData![0], count: Int(all.frameLength)))
        let total = samples.count
        let stream = AsyncStream<AVAudioPCMBuffer> { continuation in
            let task = Task {
                let clock = ContinuousClock()
                let start = clock.now
                for offset in stride(from: 0, to: total, by: chunk) {
                    let n = min(chunk, total - offset)
                    let buffer = AVAudioPCMBuffer(pcmFormat: SpeechAudio.format, frameCapacity: AVAudioFrameCount(n))!
                    buffer.frameLength = AVAudioFrameCount(n)
                    samples.withUnsafeBufferPointer { buffer.floatChannelData![0].update(from: $0.baseAddress! + offset, count: n) }
                    if realTime { try? await clock.sleep(until: start + .seconds(Double(offset) / 16_000)) }
                    if Task.isCancelled { break }
                    continuation.yield(buffer)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
        return (stream, Double(total) / 16_000)
    }
}
