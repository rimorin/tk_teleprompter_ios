import Foundation
import JavaScriptCore
let c = JSContext()!
let a = Date()
let r = c.evaluateScript("let s=0; for (let i=0;i<30000000;i++) s=(s+i*7)%1000003; s")!
print("hot loop:", r.toInt32(), String(format: "%.0f ms", Date().timeIntervalSince(a) * 1000))
