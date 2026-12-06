/// A set of apes sharing one visible trait value — the thing a
/// trait-quantified clue talks about. Carries every phrasing a clue needs so
/// the words are decided in one place and always match the rung labels the
/// player reads them against (DESIGN.md §4: clarity beats flavour whenever
/// flavour could change the parse).
public struct TraitClass: Sendable {
    public let members: [ApeId]
    public var size: Int { members.count }
    /// "elder", "heavy ape", "ape with no silver" — after "every" / "no".
    public let singular: String
    /// "an elder", "a heavy ape" — as a subject or object.
    public let article: String
    /// "elders", "heavy apes" — after "the two" / "of the three".
    public let plural: String
    /// "is an elder", "has no silver" — predicate on a named rung.
    public let `is`: String
    /// "is not an elder", "has some silver".
    public let isNot: String
}

private let minClass = 2
private let maxClass = 4

private struct Wording {
    var singular: String
    var article: String
    var plural: String
    var `is`: String
    var isNot: String
}

private func noun(_ singular: String, _ article: String, plural: String? = nil) -> Wording {
    Wording(
        singular: singular,
        article: "\(article) \(singular)",
        plural: plural ?? "\(singular)s",
        is: "is \(article) \(singular)",
        isNot: "is not \(article) \(singular)"
    )
}

/// Build and silver read as adjectives on the rung ("heavy", "part-silver"),
/// so the predicate forms use the bare adjective rather than "is a heavy ape".
private func adjective(_ adj: String, _ article: String, isNot: String? = nil) -> Wording {
    var w = noun("\(adj) ape", article)
    w.is = "is \(adj)"
    w.isNot = isNot ?? "is not \(adj)"
    return w
}

private func ageWords(_ age: Age) -> Wording {
    switch age {
    case .juvenile: noun("juvenile", "a")
    case .subadult: noun("subadult", "a")
    case .prime: noun("prime", "a")
    case .elder: noun("elder", "an")
    }
}

private func buildWords(_ build: Build) -> Wording {
    adjective(build.rawValue, "a")
}

private func silverWords(_ silver: Silver) -> Wording {
    switch silver {
    case .none:
        Wording(
            singular: "ape with no silver",
            article: "an ape with no silver",
            plural: "apes with no silver",
            is: "has no silver",
            isNot: "has some silver"
        )
    case .flecked: adjective("flecked", "a")
    case .partSilver: adjective("part-silver", "a")
    case .full: adjective("full-silver", "a")
    }
}

private let scarredWords = adjective("scarred", "a")
private let unscarredWords = adjective("unscarred", "an", isNot: "is scarred")

/// Every trait class of 2–4 apes in the troop. Size 1 is excluded because a
/// class clue about one ape is a named clue in disguise; the whole troop is
/// excluded because "every ape" says nothing. Order is fixed by trait then
/// value so generation stays deterministic.
public func traitClasses(_ apes: [Ape]) -> [TraitClass] {
    var out: [TraitClass] = []
    func push(_ members: [ApeId], _ w: Wording) {
        guard members.count >= minClass, members.count <= maxClass, members.count < troopSize else { return }
        out.append(TraitClass(members: members, singular: w.singular, article: w.article, plural: w.plural, is: w.is, isNot: w.isNot))
    }

    for age in Age.allCases {
        push(apes.filter { $0.age == age }.map(\.id), ageWords(age))
    }
    for build in Build.allCases {
        push(apes.filter { $0.build == build }.map(\.id), buildWords(build))
    }
    for silver in Silver.allCases {
        push(apes.filter { $0.silver == silver }.map(\.id), silverWords(silver))
    }
    push(apes.filter(\.scar).map(\.id), scarredWords)
    push(apes.filter { !$0.scar }.map(\.id), unscarredWords)

    return out
}
