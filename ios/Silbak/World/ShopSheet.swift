import SwiftUI
import SilbakGame

/// The trader's stall (WORLD-PLAN §5.2, phases 4 and 7): everything for the
/// hut and the yard and things to wear, a tab each, with its price, the purse, and a one-tap
/// buy. Furniture is sold up to `copyLimit` times. Spending goes through `PlayerRecord`, so a
/// purchase is one spend in the ledger. Coins are never banana: buying isn't
/// "correct".
struct ShopSheet: View {
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @State private var chosen: CatalogItem?
    @State private var tab = Tab.hut

    private enum Tab: String, CaseIterable {
        case hut, yard, wear

        /// Its shelves, in order.
        var shelves: [(title: String, holds: (CatalogItem) -> Bool)] {
            switch self {
            case .hut: [("For the floor", { $0.placement == .floor }), ("For the wall", { $0.placement == .wall })]
            case .yard: [("For the yard", { $0.placement == .yard })]
            case .wear: WearSlot.allCases.map { slot in (slot.title, { $0.wear == slot }) }
            }
        }
    }

    var body: some View {
        let inventory = app.inventory
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.space5) {
                header
                if app.balance < 0 {
                    Text("Your purse is below zero after two devices spent the same coins. Buying opens again once it's back above zero. Nothing you own is taken away.")
                        .font(.silbak(.body, 14))
                        .foregroundStyle(Theme.moss)
                        .fixedSize(horizontal: false, vertical: true)
                }
                tabs
                ForEach(tab.shelves, id: \.title) { shelf in
                    section(shelf.title, app.catalog.items.filter(shelf.holds), inventory)
                }
            }
            .padding(Theme.space4)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
        .presentationDragIndicator(.visible)
        .sheet(item: $chosen) { item in
            if item.wear != nil {
                WearDetail(item: item)
            } else {
                ItemDetail(item: item) {
                    chosen = nil
                    navigator.bagArea = item.placement.areas.first
                    navigator.open(.hut)
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: Theme.space3) {
            Text("Trader")
                .font(.silbak(.display, 24, relativeTo: .title2))
                .foregroundStyle(Theme.forest)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Purse(balance: app.balance)
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.moss)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Close")
        }
    }

    private var tabs: some View {
        HStack(spacing: Theme.space2) {
            ForEach(Tab.allCases, id: \.self) { t in
                let on = t == tab
                Button { tab = t } label: {
                    Text(t.rawValue.capitalized)
                        .font(.silbak(.bodyMedium, 16, relativeTo: .body))
                        .foregroundStyle(on ? Theme.paper : Theme.forest)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(on ? Theme.bark : Theme.rock.opacity(0.45), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    private func section(_ title: String, _ items: [CatalogItem], _ inventory: Inventory) -> some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            Text(title)
                .font(.silbak(.display, 20, relativeTo: .title3))
                .foregroundStyle(Theme.forest)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: Theme.space3), GridItem(.flexible(), spacing: Theme.space3)],
                      spacing: Theme.space3 + Theme.reliefLift) {
                ForEach(items) { item in
                    ShopCard(item: item, owned: inventory.count(item.id), affordable: app.balance >= item.price) {
                        chosen = item
                    }
                }
            }
        }
    }
}

/// The balance, as the clearing's top bar shows it.
struct Purse: View {
    let balance: Int

    var body: some View {
        HStack(spacing: Theme.space1) {
            CoinGlyph()
            Text("\(balance)")
                .font(.silbak(.monoMedium, 15, relativeTo: .subheadline))
                .foregroundStyle(Theme.forest)
                .monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(balance) coins")
    }
}

/// "Floor · 2×2" or "Wall · 2 wide".
func footprint(_ item: CatalogItem) -> String {
    switch item.placement {
    case .floor: "Floor · \(item.size.w)×\(item.size.d)"
    case .yard: "Yard · \(item.size.w)×\(item.size.d)"
    case .wear: "Wear · \(item.wear?.title ?? "")"
    case .wall: item.size.w == 1 ? "Wall · 1 wide" : "Wall · \(item.size.w) wide"
    }
}

/// The same, read aloud.
func spokenFootprint(_ item: CatalogItem) -> String {
    switch item.placement {
    case .floor: "for the floor, \(item.size.w) by \(item.size.d) tiles"
    case .yard: "for the yard, \(item.size.w) by \(item.size.d) tiles"
    case .wear: "for your ape to wear"
    case .wall: "for the wall, \(item.size.w) wide"
    }
}

private struct ShopCard: View {
    let item: CatalogItem
    let owned: Int
    let affordable: Bool
    var open: () -> Void

    private var soldOut: Bool { owned >= item.copyLimit }

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: Theme.space2) {
                Group { if item.wear != nil { WearIcon(item: item) } else { ItemIcon(item: item) } }
                    .frame(height: 76)
                    .frame(maxWidth: .infinity)
                    .opacity(soldOut ? 0.75 : 1)
                Text(item.name)
                    .font(.silbak(.bodyMedium, 15, relativeTo: .subheadline))
                    .foregroundStyle(Theme.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(footprint(item))
                    .font(.silbak(.mono, 11, relativeTo: .caption2))
                    .foregroundStyle(Theme.mist)
                HStack(spacing: Theme.space1) {
                    if !soldOut {
                        CoinGlyph(size: 14)
                        Text("\(item.price)")
                            .foregroundStyle(affordable ? Theme.paper : Theme.mist.opacity(0.7))
                            .monospacedDigit()
                    }
                    if !soldOut { Spacer(minLength: 0) }
                    if owned > 0 {
                        Text(item.copyLimit == 1 ? "Owned" : "Own \(owned)").foregroundStyle(Theme.mist)
                    }
                }
                .font(.silbak(.monoMedium, 13, relativeTo: .footnote))
            }
            .padding(Theme.space3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(soldOut ? Theme.bark : Theme.card, edge: soldOut ? Theme.reliefEdgeBark : Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.name), \(spokenFootprint(item))")
        .accessibilityValue(spoken)
        .accessibilityAddTraits(.isButton)
    }

    private var spoken: String {
        let have = owned == 0 ? nil : item.copyLimit == 1 ? "Owned" : "You own \(owned)"
        let price = soldOut ? nil : affordable ? "\(item.price) coins" : "\(item.price) coins, more than you have"
        return [price, have].compactMap { $0 }.joined(separator: ". ")
    }
}

/// One item up close: the drawing, what it is, and the buy.
private struct ItemDetail: View {
    let item: CatalogItem
    var goToHut: () -> Void
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var bought = 0
    @State private var note: String?

    var body: some View {
        let owned = app.inventory.count(item.id), soldOut = owned >= item.copyLimit
        VStack(spacing: Theme.space4) {
            ItemIcon(item: item)
                .frame(height: 150)
                .padding(.top, Theme.space5)
            VStack(spacing: Theme.space1) {
                Text(item.name)
                    .font(.silbak(.display, 26, relativeTo: .title))
                    .foregroundStyle(Theme.paper)
                    .reliefSplit()
                    .accessibilityAddTraits(.isHeader)
                Text(footprint(item))
                    .font(.silbak(.mono, 13, relativeTo: .footnote))
                    .foregroundStyle(Theme.mist)
                    .accessibilityLabel(spokenFootprint(item))
            }
            if let note {
                Text(note)
                    .font(.silbak(.body, 14))
                    .foregroundStyle(Theme.mist)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if owned > 0 {
                let place = item.placement == .yard ? "yard" : "hut"
                action(app.inventory.stored.contains { $0.item.id == item.id } ? "Place it in your \(place)" : "Go to your \(place)", action: goToHut)
            }
            if !soldOut {
                action(owned > 0 ? "Buy another for \(item.price)" : "Buy for \(item.price)", coin: true,
                       enabled: app.balance >= item.price && app.balance >= 0, action: buy)
                Purse(balance: app.balance)
                    .padding(.horizontal, Theme.space3)
                    .padding(.vertical, Theme.space1)
                    .background(Theme.paper, in: Capsule())
            }
        }
        .padding(.horizontal, Theme.space4)
        .padding(.bottom, Theme.space4)
        .frame(maxWidth: .infinity)
        .background(Theme.card)
        .presentationDetents([.medium])
        .presentationBackground(Theme.card)
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.success, trigger: bought)
        .onAppear { note = owned > 0 ? ownNote : affordNote }
    }

    private var ownNote: String {
        let n = app.inventory.count(item.id)
        return n >= item.copyLimit ? "You own \(n), all the trader will sell you." : "You own \(n)."
    }

    private var affordNote: String? { cannotBuy(item, balance: app.balance) }

    private func buy() {
        switch app.buy(item.id) {
        case .bought:
            bought += 1
            SoundPlayer.shared.play(.buy)
            note = app.inventory.count(item.id) > 1 ? "In your bag. \(ownNote)" : "In your bag."
            UIAccessibility.post(notification: .announcement, argument: "Bought \(item.name)")
        case .owned: note = ownNote
        case .cannotAfford, .blocked: note = affordNote
        case .unknown: note = "The trader doesn't have that."
        }
    }
}

/// Why an item can't be bought just now, if it can't.
private func cannotBuy(_ item: CatalogItem, balance: Int) -> String? {
    if balance < 0 { return "Buying opens again once your purse is back above zero." }
    if balance < item.price { return "You need \(item.price - balance) more. Every daily you finish pays." }
    return nil
}

/// The trader's wide button.
@MainActor
private func action(_ title: String, coin: Bool = false, enabled: Bool = true, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        HStack(spacing: Theme.space2) {
            if coin { CoinGlyph(size: 16) }
            Text(title)
                .font(.silbak(.display, 17, relativeTo: .headline))
                .tracking(0.5)
                .textCase(.uppercase)
        }
        .foregroundStyle(enabled ? Theme.paper : Theme.mist.opacity(0.7))
        .frame(maxWidth: .infinity, minHeight: 44)
        .padding(.vertical, Theme.space1)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    // Not banana: buying isn't "correct", and it isn't the board's one
    // primary action.
    .relief(Theme.bark, edge: Theme.reliefEdgeBark)
    .disabled(!enabled)
}

/// Something to wear, tried on: your ape with it over what it has on now,
/// turnable, then the buy, then putting it on.
private struct WearDetail: View {
    let item: CatalogItem
    @Environment(AppState.self) private var app
    @State private var bought = 0
    @State private var note: String?

    var body: some View {
        let owned = app.inventory.isOwned(item.id), on = app.inventory.worn.values.contains { $0.id == item.id }
        VStack(spacing: Theme.space3) {
            TurnableApe(traits: tryingOn, size: 210)
                .padding(.top, Theme.space5)
            VStack(spacing: Theme.space1) {
                Text(item.name)
                    .font(.silbak(.display, 26, relativeTo: .title))
                    .foregroundStyle(Theme.paper)
                    .reliefSplit()
                    .accessibilityAddTraits(.isHeader)
                Text(on ? "On your ape now" : owned ? "In your wardrobe, at the hut's mirror" : "Trying it on")
                    .font(.silbak(.body, 14))
                    .foregroundStyle(Theme.mist)
                if let note {
                    Text(note)
                        .font(.silbak(.body, 14))
                        .foregroundStyle(Theme.mist)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            if on {
                action("Take it off") { if let slot = item.wear { app.takeOff(slot) } }
            } else if owned {
                action("Wear it now") { app.wear(item.id) }
            } else {
                action("Buy for \(item.price)", coin: true, enabled: app.balance >= item.price && app.balance >= 0, action: buy)
            }
            Purse(balance: app.balance)
                .padding(.horizontal, Theme.space3)
                .padding(.vertical, Theme.space1)
                .background(Theme.paper, in: Capsule())
        }
        .padding(.horizontal, Theme.space4)
        .padding(.bottom, Theme.space4)
        .frame(maxWidth: .infinity)
        .background(Theme.card)
        .presentationDetents([.fraction(0.72), .large])
        .presentationBackground(Theme.card)
        .presentationDragIndicator(.visible)
        .sensoryFeedback(.success, trigger: bought)
        .sensoryFeedback(.selection, trigger: on)
        .onAppear { note = owned ? nil : cannotBuy(item, balance: app.balance) }
    }

    /// Once owned, the ape shows what it really has on.
    private var tryingOn: FigureTraits {
        var traits = ClearingView.playerTraits(app)
        if !app.inventory.isOwned(item.id) { traits.outfit = traits.outfit.trying(item) }
        return traits
    }

    private func buy() {
        switch app.buy(item.id) {
        case .bought:
            bought += 1
            SoundPlayer.shared.play(.buy)
            note = nil
            UIAccessibility.post(notification: .announcement, argument: "Bought \(item.name)")
        case .owned: note = nil
        case .cannotAfford, .blocked: note = cannotBuy(item, balance: app.balance)
        case .unknown: note = "The trader doesn't have that."
        }
    }
}
