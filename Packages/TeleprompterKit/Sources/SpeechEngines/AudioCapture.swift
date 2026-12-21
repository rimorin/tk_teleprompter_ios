@preconcurrency import AVFoundation

/// The microphone, converted to the 16 kHz mono Float32 every engine takes, plus a loudness reading
/// per buffer for the level ring. Audio stays in memory and is never written anywhere.
public final class AudioCapture: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private var continuation: AsyncStream<AVAudioPCMBuffer>.Continuation?

    public init() {}

    /// Ends the stream: the engine finishes what it heard, then the microphone turns off.
    public func stop() {
        continuation?.finish()
    }

    /// Starts the microphone. `level` gets each buffer's loudness in dBFS, on the audio thread.
    public func start(level: @escaping @Sendable (Float) -> Void) throws -> AsyncStream<AVAudioPCMBuffer> {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, let converter = AVAudioConverter(from: format, to: SpeechAudio.format) else {
            throw EngineError.unavailable("No microphone is available.")
        }
        let (stream, continuation) = AsyncStream<AVAudioPCMBuffer>.makeStream(bufferingPolicy: .bufferingNewest(64))
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
            guard let converted = converter.convertBuffer(buffer) else { return }
            level(Self.loudness(converted))
            continuation.yield(converted)
        }
        continuation.onTermination = { [engine] _ in
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
        }
        self.continuation = continuation
        engine.prepare()
        try engine.start()
        return stream
    }

    /// RMS loudness in dBFS.
    public static func loudness(_ buffer: AVAudioPCMBuffer) -> Float {
        let samples = UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))
        let meanSquare = samples.reduce(0) { $0 + $1 * $1 } / Float(max(samples.count, 1))
        return 10 * log10(max(meanSquare, 1e-10))
    }
}

extension AVAudioConverter {
    /// One live buffer through the converter, keeping its state (resampler history) for the next.
    func convertBuffer(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        let ratio = outputFormat.sampleRate / inputFormat.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 1
        guard let out = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else { return nil }
        var consumed = false
        var error: NSError?
        convert(to: out, error: &error) { _, status in
            if consumed {
                status.pointee = .noDataNow
                return nil
            }
            consumed = true
            status.pointee = .haveData
            return buffer
        }
        return error == nil && out.frameLength > 0 ? out : nil
    }
}
