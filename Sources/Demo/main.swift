import Foundation
import OfflineKit

// In production both operations belong to the same server transaction.
struct CounterServer {
  var applied = Set<UUID>()
  var total = 0
  mutating func deliver(_ change: Outbox<Int>.Entry) {
    let fresh = applied.insert(change.id).inserted
    if fresh { total += change.value }
    print("\(fresh ? "Applied" : "Duplicate") +\(change.value) · balance \(total)")
  }
}
let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at: file) }
var server = CounterServer()
do {
  let first = try Outbox<Int>(file: file)
  try await first.enqueue(5)
  try await first.enqueue(3)
  if let item = await first.next { server.deliver(item) }
  print("Reply lost. Restarting the client…")
}
let restored = try Outbox<Int>(file: file)
while let item = await restored.next {
  server.deliver(item)
  try await restored.acknowledge(item.id)
}
print("Pending: \(await restored.count)")
