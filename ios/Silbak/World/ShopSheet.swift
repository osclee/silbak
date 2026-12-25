import SwiftUI
import SilbakGame

/// The trader's stall (WORLD-PLAN §5.2, phase 4): everything for the hut,
/// with its price, the purse, and a buy that asks first. Each item is sold
/// once and shows as owned after. Spending goes through `PlayerRecord`, so a
/// purchase is one spend in the ledger. Coins are never banana: buying isn't
/// "correct".
struct ShopSheet: View {
    @Environment(AppState.self) private var app
    @Environment(Navigator.self) private var navigator
    @Environment(\.dismiss) private var dismiss
    @State private var chosen: CatalogItem?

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
                section("For the floor", app.catalog.items.filter { $0.placement == .floor }, inventory)
                section("For the wall", app.catalog.items.filter { $0.placement == .wall }, inventory)
            }
            .padding(Theme.space4)
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper)
        .presentationDragIndicator(.visible)
        .sheet(item: $chosen) { item in
            ItemDetail(item: item) {
                chosen = nil
                navigator.open(.hut)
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

    private func section(_ title: String, _ items: [CatalogItem], _ inventory: Inventory) -> some View {
        VStack(alignment: .leading, spacing: Theme.space2) {
            Text(title)
                .font(.silbak(.display, 20, relativeTo: .title3))
                .foregroundStyle(Theme.forest)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: Theme.space3), GridItem(.flexible(), spacing: Theme.space3)],
                      spacing: Theme.space3 + Theme.reliefLift) {
                ForEach(items) { item in
                    ShopCard(item: item, owned: inventory.isOwned(item.id), affordable: app.balance >= item.price) {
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
    case .wall: item.size.w == 1 ? "Wall · 1 wide" : "Wall · \(item.size.w) wide"
    }
}

/// The same, read aloud.
func spokenFootprint(_ item: CatalogItem) -> String {
    switch item.placement {
    case .floor: "for the floor, \(item.size.w) by \(item.size.d) tiles"
    case .wall: "for the wall, \(item.size.w) wide"
    }
}

private struct ShopCard: View {
    let item: CatalogItem
    let owned: Bool
    let affordable: Bool
    var open: () -> Void

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: Theme.space2) {
                ItemIcon(item: item)
                    .frame(height: 76)
                    .frame(maxWidth: .infinity)
                    .opacity(owned ? 0.75 : 1)
                Text(item.name)
                    .font(.silbak(.bodyMedium, 15, relativeTo: .subheadline))
                    .foregroundStyle(Theme.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(footprint(item))
                    .font(.silbak(.mono, 11, relativeTo: .caption2))
                    .foregroundStyle(Theme.mist)
                if owned {
                    Text("Owned")
                        .font(.silbak(.monoMedium, 13, relativeTo: .footnote))
                        .foregroundStyle(Theme.mist)
                } else {
                    HStack(spacing: Theme.space1) {
                        CoinGlyph(size: 14)
                        Text("\(item.price)")
                            .font(.silbak(.monoMedium, 13, relativeTo: .footnote))
                            .foregroundStyle(affordable ? Theme.paper : Theme.mist.opacity(0.7))
                            .monospacedDigit()
                    }
                }
            }
            .padding(Theme.space3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .relief(owned ? Theme.bark : Theme.card, edge: owned ? Theme.reliefEdgeBark : Theme.reliefEdgeCard, lift: Theme.reliefLiftSmall)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.name), \(spokenFootprint(item))")
        .accessibilityValue(owned ? "Owned" : affordable ? "\(item.price) coins" : "\(item.price) coins, more than you have")
        .accessibilityAddTraits(.isButton)
    }
}

/// One item up close: the drawing, what it is, and the buy, which asks
/// first ("Buy Nest bed for 180 coins? You'll have 32 left.").
private struct ItemDetail: View {
    let item: CatalogItem
    var goToHut: () -> Void
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false
    @State private var bought = 0
    @State private var note: String?

    var body: some View {
        let owned = app.inventory.isOwned(item.id)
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
            if owned {
                action("Place it in your hut", action: goToHut)
            } else {
                action("Buy for \(item.price)", coin: true, enabled: app.balance >= item.price && app.balance >= 0) {
                    confirming = true
                }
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
        .onAppear { note = owned ? "You own this." : affordNote }
        .alert("Buy \(item.name) for \(item.price) coins?", isPresented: $confirming) {
            Button("Buy") { buy() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You'll have \(app.balance - item.price) left.")
        }
    }

    private var affordNote: String? {
        if app.balance < 0 { return "Buying opens again once your purse is back above zero." }
        if app.balance < item.price { return "You need \(item.price - app.balance) more. Every daily you finish pays." }
        return nil
    }

    private func buy() {
        switch app.buy(item.id) {
        case .bought:
            bought += 1
            SoundPlayer.shared.play(.buy)
            note = "It's yours. It's waiting in your hut's inventory."
            UIAccessibility.post(notification: .announcement, argument: "Bought \(item.name)")
        case .owned: note = "You own this."
        case .cannotAfford, .blocked: note = affordNote
        case .unknown: note = "The trader doesn't have that."
        }
    }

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
}
