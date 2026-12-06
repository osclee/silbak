// Headless playtest harness — the Swift twin of packages/engine/scripts/playtest-cli.ts,
// with the same interface and output, so a player (human or agent) can play
// a puzzle blind: troop + clues only, never the solution.
//
//   silbak-playtest info <puzzleNumber>
//   silbak-playtest guess <puzzleNumber> <id0,id1,...>
//
// `info` prints the puzzle as JSON with no solution field — it prints the
// stripped `Puzzle`, which has none to print. `guess` takes a permutation of
// ape ids and prints real grade() feedback plus `solved`. Each invocation
// regenerates the puzzle from its number; there is no state file.

#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif
import SilbakEngine

/// Minimal ordered JSON, pretty-printed exactly like `JSON.stringify(v, null, 2)`
/// so output is byte-comparable with the TypeScript CLI.
indirect enum JSON {
    case string(String)
    case int(Int)
    case bool(Bool)
    case array([JSON])
    case object([(String, JSON)])

    func render(_ indent: String = "") -> String {
        let inner = indent + "  "
        switch self {
        case let .string(s): return quote(s)
        case let .int(n): return String(n)
        case let .bool(b): return b ? "true" : "false"
        case let .array(items):
            if items.isEmpty { return "[]" }
            return "[\n" + items.map { inner + $0.render(inner) }.joined(separator: ",\n") + "\n\(indent)]"
        case let .object(pairs):
            if pairs.isEmpty { return "{}" }
            return "{\n" + pairs.map { "\(inner)\(quote($0.0)): \($0.1.render(inner))" }.joined(separator: ",\n") + "\n\(indent)}"
        }
    }

    func compact() -> String {
        switch self {
        case let .object(pairs): "{" + pairs.map { "\(quote($0.0)):\($0.1.compact())" }.joined(separator: ",") + "}"
        case let .array(items): "[" + items.map { $0.compact() }.joined(separator: ",") + "]"
        default: render()
        }
    }
}

private func quote(_ s: String) -> String {
    var out = "\""
    for scalar in s.unicodeScalars {
        switch scalar {
        case "\"": out += "\\\""
        case "\\": out += "\\\\"
        case "\n": out += "\\n"
        case "\r": out += "\\r"
        case "\t": out += "\\t"
        case _ where scalar.value < 0x20:
            let hex = String(scalar.value, radix: 16)
            out += "\\u" + String(repeating: "0", count: 4 - hex.count) + hex
        default: out.unicodeScalars.append(scalar)
        }
    }
    return out + "\""
}

private func json(_ p: Puzzle) -> JSON {
    .object([
        ("number", .int(p.number)),
        ("dateKey", .string(p.dateKey)),
        ("engineVersion", .int(p.engineVersion)),
        ("troop", .array(p.troop.map { a in
            .object([
                ("id", .int(a.id)),
                ("name", .string(a.name)),
                ("age", .string(a.age.rawValue)),
                ("build", .string(a.build.rawValue)),
                ("silver", .string(a.silver.rawValue)),
                ("scar", .bool(a.scar)),
            ])
        })),
        ("clues", .array(p.clues.map { .object([("kind", .string($0.kind.rawValue)), ("text", .string($0.text))]) })),
        ("space", .int(p.space)),
        ("par", .int(p.par)),
    ])
}

private func fail(_ msg: String) -> Never {
    // write(2) rather than fputs(stderr): Glibc's `stderr` is a mutable
    // global, which Swift 6's strict concurrency rejects on Linux.
    let line = JSON.object([("error", .string(msg))]).compact() + "\n"
    _ = line.withCString { write(2, $0, strlen($0)) }
    exit(1)
}

private func parsePuzzleNumber(_ raw: String?) -> Int {
    guard let raw, let n = Int(raw.trimmingWhitespace), n >= 1 else {
        fail("invalid puzzle number: \(raw ?? "undefined")")
    }
    return n
}

extension String {
    fileprivate var trimmingWhitespace: Substring {
        drop { $0.isWhitespace }.reversed().drop { $0.isWhitespace }.reversed().reduce(into: "") { $0.append($1) }
    }
}

let args = Array(CommandLine.arguments.dropFirst())

switch args.first {
case "info":
    let n = parsePuzzleNumber(args.dropFirst().first)
    print(json(stripSolution(generate(dateKey(forPuzzleNumber: n)))).render())

case "guess":
    let n = parsePuzzleNumber(args.dropFirst().first)
    let usage = (0..<troopSize).map { "id\($0)" }.joined(separator: ",")
    guard args.count >= 3 else { fail("usage: guess <puzzleNumber> <\(usage)>") }

    let parts = args[2].split(separator: ",", omittingEmptySubsequences: false).map { Int(String($0).trimmingWhitespace) }
    guard parts.count == troopSize, parts.allSatisfy({ $0 != nil && (0..<troopSize).contains($0!) }) else {
        fail("guess must be \(troopSize) comma-separated ape ids, each 0-\(troopSize - 1)")
    }
    let ids = parts.map { $0! }
    guard Set(ids).count == troopSize else {
        fail("guess ids must be a permutation of 0..\(troopSize - 1) — no repeats, none missing")
    }

    let generated = generate(dateKey(forPuzzleNumber: n))
    let feedback = grade(ids, generated.solution)
    print(JSON.object([
        ("feedback", .object([("exact", .int(feedback.exact))])),
        ("solved", .bool(feedback.isSolved)),
    ]).render())

default:
    fail("usage: silbak-playtest info <puzzleNumber> | guess <puzzleNumber> <id0,id1,...>")
}
