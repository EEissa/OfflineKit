import Foundation
import OfflineKit
import Testing

private func temporary() -> URL {
  FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
}

@Test func restorePreservesOrderAndIdentity() async throws {
  let file = temporary()
  defer { try? FileManager.default.removeItem(at: file) }
  let queue = try Outbox<String>(file: file)
  let a = try await queue.enqueue("a")
  let b = try await queue.enqueue("b")
  let restored = try Outbox<String>(file: file)
  #expect(await restored.next?.id == a)
  #expect(await restored.next?.value == "a")
  try await restored.acknowledge(a)
  #expect(await restored.next?.id == b)
  try await restored.acknowledge(b)
  let last = try Outbox<String>(file: file)
  #expect(await last.count == 0)
}

@Test func staleAckCannotConsumeNextItem() async throws {
  let file = temporary()
  defer { try? FileManager.default.removeItem(at: file) }
  let queue = try Outbox<Int>(file: file)
  let a = try await queue.enqueue(1)
  let b = try await queue.enqueue(2)
  try await queue.acknowledge(a)
  await #expect(throws: Outbox<Int>.QueueError.wrongAcknowledgement) {
    try await queue.acknowledge(a)
  }
  #expect(await queue.next?.id == b)
}

@Test func corruptFileIsPreserved() throws {
  let file = temporary()
  defer { try? FileManager.default.removeItem(at: file) }
  let bytes = Data("oops".utf8)
  try bytes.write(to: file)
  #expect(throws: DecodingError.self) { try Outbox<Int>(file: file) }
  #expect(try Data(contentsOf: file) == bytes)
}

@Test func failedWriteLeavesMemoryUntouched() async throws {
  let queue = try Outbox<Int>(file: temporary().appendingPathComponent("missing"))
  await #expect(throws: (any Error).self) { try await queue.enqueue(1) }
  #expect(await queue.count == 0)
}

@Test func concurrentWritersKeepAllEntries() async throws {
  let file = temporary()
  defer { try? FileManager.default.removeItem(at: file) }
  let queue = try Outbox<Int>(file: file)
  try await withThrowingTaskGroup(of: Void.self) { tasks in
    for n in 0..<25 { tasks.addTask { _ = try await queue.enqueue(n) } }
    try await tasks.waitForAll()
  }
  let reopened = try Outbox<Int>(file: file)
  #expect(await reopened.count == 25)
}
