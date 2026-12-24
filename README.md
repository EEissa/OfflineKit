# OfflineKit

**The server saved your edit. Your phone never got the reply. What should happen on restart?**

A tiny Swift actor and a reproducible lost-acknowledgement demo. Queue two increments offline, lose the first response and reopen the file.

```sh
swift run outbox
swift test
```

```text
Applied +5 · balance 5
Reply lost. Restarting the client…
Duplicate +5 · balance 5
Applied +3 · balance 8
Pending: 0
```

## The client can only do half the work

1. Persist an entry with a fresh UUID. Retry it with that same UUID across launches.
2. The server records the UUID and the mutation in one transaction. The sample server uses a set in memory to illustrate the rule.
3. Remove the head only after the server acknowledges its exact UUID. An old acknowledgement cannot remove a later change.

```swift
let queue = try Outbox<String>(file: fileURL)
try await queue.enqueue("Draft title")
if let pending = await queue.next {
    try await send(pending.value, idempotencyKey: pending.id)
    try await queue.acknowledge(pending.id)
}
```

Supply your own file URL and send function. Use one actor per file and one drain loop. The parent directory must exist. If decoding fails, preserve the file for recovery. A failed write leaves the actor state unchanged.

## Trade-offs

This is an at-least-once queue assuming retries, with a full atomic JSON rewrite on each change. Use it for small, non-sensitive queues. It offers no encryption or multi-process locking. The first rejected entry blocks later changes. A production design needs a rejection policy, retry limits and durable server deduplication covering the full retry window.

Swift 6 · macOS 13+ demo · iOS 16+ library · no network required.
