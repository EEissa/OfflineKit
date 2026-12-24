import Foundation

/// Keep one writer per file. A new UUID identifies a logical change across retries.
public actor Outbox<Value: Codable & Sendable> {
  public struct Entry: Codable, Sendable {
    public let id: UUID
    public let value: Value
  }

  public enum QueueError: Error { case duplicateEntry, wrongAcknowledgement }
  private let file: URL
  private var items: [Entry]

  public init(file: URL) throws {
    self.file = file
    if FileManager.default.fileExists(atPath: file.path) {
      let saved = try JSONDecoder().decode([Entry].self, from: Data(contentsOf: file))
      guard Set(saved.map(\.id)).count == saved.count else { throw QueueError.duplicateEntry }
      items = saved
    } else {
      items = []
    }
  }

  public var next: Entry? { items.first }
  public var count: Int { items.count }

  @discardableResult
  public func enqueue(_ value: Value) throws -> UUID {
    let entry = Entry(id: UUID(), value: value)
    try commit(items + [entry])
    return entry.id
  }

  /// A stale acknowledgement must never remove a different change.
  public func acknowledge(_ id: UUID) throws {
    guard items.first?.id == id else { throw QueueError.wrongAcknowledgement }
    try commit(Array(items.dropFirst()))
  }

  private func commit(_ replacement: [Entry]) throws {
    let bytes = try JSONEncoder().encode(replacement)
    try bytes.write(to: file, options: .atomic)
    items = replacement
  }
}
