import Foundation
import SpeechEngines
import TeleprompterBench

// tpbench <engine|all> <script.txt> <audio.wav> [--realtime] [--json]
// Runs on-device engines over a recording of a script on the Mac, to compare them before the phone.

let args = CommandLine.arguments.dropFirst()
let flags = Set(args.filter { $0.hasPrefix("--") })
let positional = args.filter { !$0.hasPrefix("--") }
guard positional.count == 3 else {
    let names = EngineKind.allCases.map(\.rawValue).joined(separator: "|")
    FileHandle.standardError.write(Data("usage: tpbench <\(names)|all> <script.txt> <audio.wav> [--realtime] [--json]\n".utf8))
    exit(2)
}
let kinds = positional[0] == "all" ? EngineKind.allCases : [EngineKind(rawValue: positional[0])!]
let script = try String(contentsOfFile: positional[1], encoding: .utf8)
let audio = URL(filePath: positional[2])

var results: [BenchResult] = []
for kind in kinds {
    let engine = makeEngine(kind, scriptTerms: [])
    do {
        if !(await engine.isInstalled()) {
            FileHandle.standardError.write(Data("\(kind.name): downloading model…\n".utf8))
        }
        let r = try await Bench.run(engine, script: script, audio: audio, realTime: flags.contains("--realtime"))
        results.append(r)
        if !flags.contains("--json") {
            print(String(
                format: "%-16@ WER %5.1f%%  reached %5.1f%%  RTF %.3f  first word %@  finish lag %.2fs  %d updates%@",
                kind.name as NSString, r.wer * 100, r.coverage * 100, r.realTimeFactor,
                r.firstWordSeconds.map { String(format: "%.2fs", $0) } ?? "—", r.finishLagSeconds, r.updates,
                r.monotonic ? "" : "  CURSOR WENT BACK"))
        }
    } catch {
        FileHandle.standardError.write(Data("\(kind.name): \(error.localizedDescription)\n".utf8))
    }
}
if flags.contains("--json") {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    print(String(decoding: try encoder.encode(results), as: UTF8.self))
}
