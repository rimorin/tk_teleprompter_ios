import Foundation
import JavaScriptCore

func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e6 }
func rssMB() -> Double {
  var info = mach_task_basic_info(); var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / 4)
  _ = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count) } }
  return Double(info.resident_size) / 1_048_576
}
func pct(_ a: [Double], _ p: Double) -> Double { let s = a.sorted(); return s[min(s.count - 1, Int(Double(s.count) * p))] }
func report(_ name: String, _ t: [Double]) {
  let mean = t.reduce(0, +) / Double(t.count)
  print(String(format: "%@: n=%d mean=%.3f ms p50=%.3f p95=%.3f max=%.3f", name, t.count, mean, pct(t, 0.5), pct(t, 0.95), t.max()!))
}

let src = try! String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
let rss0 = rssMB()
let t0 = now()
let jsc = JSContext()!
jsc.exceptionHandler = { _, e in print("JS error:", e!.toString()!) }
jsc.evaluateScript(src)
let tp = jsc.objectForKeyedSubscript("TP")!
print(String(format: "context+eval bundle: %.2f ms, RSS +%.1f MB", now() - t0, rssMB() - rss0))

var noop: [Double] = []
for i in 0..<20000 { let a = now(); _ = tp.invokeMethod("noop", withArguments: ["x\(i)"])!.toString(); noop.append(now() - a) }
report("bridge no-op call (string in/out)", Array(noop.suffix(10000)))

for copies in [1, 10, 40] {
  let text = tp.invokeMethod("script", withArguments: [copies])!.toString()!
  var a = now()
  let n = tp.invokeMethod("load", withArguments: [text])!.toInt32()
  print(String(format: "\n[%dx script, %d words] load (parse+context): %.2f ms", copies, n, now() - a))
  let evJSON = tp.invokeMethod("events", withArguments: [text, 7])!.toString()!
  let evs = try! JSONSerialization.jsonObject(with: evJSON.data(using: .utf8)!) as! [[String: Any]]
  let evStrings = evs.map { String(data: try! JSONSerialization.data(withJSONObject: $0), encoding: .utf8)! }
  var tj: [Double] = []
  var last = ""
  for s in evStrings { a = now(); last = tp.invokeMethod("stepJSON", withArguments: [s])!.toString()!; tj.append(now() - a) }
  report("update via JSON string", tj); print("  final:", last)
  _ = tp.invokeMethod("load", withArguments: [text])
  var to: [Double] = []
  for e in evs { a = now(); let r = tp.invokeMethod("stepObj", withArguments: [e])!.toDictionary()!; _ = r["c"]; to.append(now() - a) }
  report("update via JSValue dictionary", to)
}
print(String(format: "\nRSS total +%.1f MB", rssMB() - rss0))
