import Foundation

/// A local receipt for each completed weekly title. No new data goes into game links.
struct WeeklyPrizes {
    let chat: String
    var defaults: UserDefaults = .standard
    private var key: String { "weekly.prizes.2." + chat }
    /// Which card each pack gave (its place in `Card.deck`), or -1 while the pack is still sealed.
    /// 1.20 brought a whole new deck, so every pack opened before it is sealed again: nobody loses a
    /// pack, and everyone picks from the new cards. The old record is only read, never changed.
    var receipts: [String:Int] {
        saved ?? older.mapValues { _ in -1 }
    }
    private var saved: [String:Int]? { defaults.dictionary(forKey: key) as? [String:Int] }
    private var older: [String:Int] { defaults.dictionary(forKey: "weekly.prizes.1." + chat) as? [String:Int] ?? [:] }
    /// Packs opened before the new deck are sealed again and none has been reopened yet: say why.
    var justResealed: Bool { older.values.contains { $0 >= 0 } && !receipts.values.contains { $0 >= 0 } }
    private var playsKey: String { key + ".played" }
    var played: [String:Int] { defaults.dictionary(forKey: playsKey) as? [String:Int] ?? [:] }
    func mark(_ slot: Int, undo: Bool = false) {
        guard !chat.isEmpty, Card.deck.indices.contains(slot) else { return }
        var entries = played
        let next = entries[String(slot), default: 0] + (undo ? -1 : 1)
        guard next >= 0, next <= receipts.values.filter({ $0 == slot }).count else { return }
        entries[String(slot)] = next
        defaults.set(entries, forKey: playsKey)
    }
    // Reserve -1 for a banked, unopened pack. Reopening a chat can't reroll it.
    func grant(_ weeks: [String]) {
        guard !chat.isEmpty else { return }
        var saved = receipts
        for week in weeks where saved[week] == nil { saved[week] = -1 }
        if saved != receipts { defaults.set(saved, forKey:key) }
    }
    static let packs = ["Daydream Dispatch", "Pixel Pals", "Sketchbook Social", "Inkstorm"]
    static let pools = (0..<4).map { pack in Card.deck.indices.filter { Card.deck[$0].pack == pack } }

    /// Reply cards you own and haven't used up, for answering a friend's card.
    var unplayedReplies: [Int] {
        let owned = Dictionary(grouping: receipts.values.filter { $0 >= 0 }, by: { $0 }).mapValues(\.count)
        return owned.filter { Card.deck[$0.key].reply && played[String($0.key), default: 0] < $0.value }.keys.sorted()
    }

    /// Opening a pack shows five cards, and you keep two.
    static let choices = 5
    static let keeps = 2
    private var offersKey: String { key + ".offers" }
    /// Cards shown in a pack that is open but not yet kept. Saved, so leaving can't reroll them.
    var offers: [String:[Int]] { defaults.dictionary(forKey: offersKey) as? [String:[Int]] ?? [:] }

    /// Open a pack: five different cards, each rolled with the usual rarity odds. A pack left open in
    /// an older version keeps the cards it already showed and gets the missing ones.
    func offer(_ week: String, pack: Int) -> [Int]? {
        guard !chat.isEmpty, receipts[week] == -1 else { return nil }
        let shown = offers[week] ?? []
        if shown.count == Self.choices { return shown }
        let pack = shown.first.map { Card.deck[$0].pack } ?? pack
        guard Self.pools.indices.contains(pack) else { return nil }
        var picks = shown
        var attempts = 0
        while picks.count < Self.choices && attempts < 400 {
            attempts += 1
            let roll = Int.random(in:0..<10)
            let tier = roll < 6 ? 0 : roll < 9 ? 1 : 2
            let open = Self.pools[pack].filter { Card.deck[$0].tier == tier && !picks.contains($0) }
            guard let id = open.randomElement() else { continue }
            picks.append(id)
        }
        guard picks.count == Self.choices else { return nil }
        var saved = offers
        saved[week] = picks
        defaults.set(saved, forKey:offersKey)
        return picks
    }

    /// Keep two of the offered cards. The rest are gone. The second is saved under the pack's own key
    /// with "#2" on the end, so packs kept in older versions still read the same.
    @discardableResult
    func choose(_ week: String, _ ids: [Int]) -> Bool {
        var saved = receipts
        guard saved[week] == -1, let picks = offers[week], ids.count == Self.keeps, Set(ids).count == ids.count,
              ids.allSatisfy({ picks.contains($0) }) else { return false }
        saved[week] = ids[0]
        saved[week + "#2"] = ids[1]
        defaults.set(saved, forKey:key)
        var pending = offers
        pending[week] = nil
        defaults.set(pending, forKey:offersKey)
        return true
    }

    /// Open a pack and keep its first two cards. Used by tests.
    func pull(_ week: String, pack:Int = 0) -> [Int]? {
        guard let picks = offer(week, pack:pack), choose(week, Array(picks.prefix(Self.keeps))) else { return nil }
        return Array(picks.prefix(Self.keeps))
    }

    /// One free pack per phone, banked in the first chat whose card shelf opens, so everyone can
    /// try a pack before winning a week. Stored apart from week keys, so it never blocks a win.
    static let freebieWeek = "free"
    static let freebieMarker = "weekly.prizes.freebie.1"
    @discardableResult
    func grantFreebie() -> Bool {
        guard !chat.isEmpty, !defaults.bool(forKey:Self.freebieMarker) else { return false }
        grant([Self.freebieWeek])
        defaults.set(true, forKey:Self.freebieMarker)
        return true
    }
}

#if canImport(UIKit)
import SwiftUI

private struct VictoryPack: View {
    let pack: Int
    let count: Int
    let saved: [Int]?
    let name: (Int) -> String
    let open: () -> [Int]?
    let keep: ([Int]) -> Bool
    let finish: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var offer: [Int]?
    @State private var focus = 0
    @State private var picked: [Int] = []
    @State private var torn = false
    @State private var revealed = false
    @State private var arrived = false
    @State private var kept = false

    private var wrapper: some View {
        Image("Pack\(pack)").resizable().scaledToFit().frame(width:144,height:232)
    }
    private func tierName(_ id: Int) -> String { ["Common","Rare","Legendary"][Card.deck[id].tier] }

    var body: some View {
        VStack(spacing:10) {
            Label(WeeklyPrizes.packs[pack],systemImage:"crown.fill").font(.headline)
            if let offer, revealed {
                choices(offer)
            } else {
                Button {
                    guard offer == nil, let ids = open() else { return }
                    offer = ids
                } label: {
                    ZStack {
                        ForEach(0..<12,id: \.self) { index in
                            Image(systemName:"sparkle")
                                .foregroundStyle(index.isMultiple(of:2) ? Palette.butter : Palette.mint)
                                .offset(y:torn ? -124 : -52)
                                .rotationEffect(.degrees(Double(index)*30))
                                .opacity(torn ? 0 : (offer == nil ? 0 : 1))
                                .animation(reduce ? nil : .easeOut(duration:0.58),value:torn)
                        }
                        wrapper.mask(alignment:.top) { Rectangle().frame(height:30) }
                            .offset(x:torn ? 55 : 0,y:torn ? -48 : 0)
                            .rotationEffect(.degrees(torn ? 16 : 0))
                            .opacity(torn ? 0 : 1)
                        wrapper.mask(alignment:.bottom) { Rectangle().frame(height:202) }
                            .offset(y:torn ? 176 : 0)
                            .opacity(torn ? 0 : 1)
                    }
                    .frame(maxWidth:.infinity).frame(height:236).clipped()
                    .scaleEffect(arrived || reduce ? 1 : 0.65)
                    .rotationEffect(.degrees(arrived || reduce ? 0 : -9))
                }.buttonStyle(.plain).disabled(offer != nil)
                .accessibilityLabel("Open \(WeeklyPrizes.packs[pack])")
                Text(offer == nil ? "Tap to open · Pick 2 of 5" + (count > 1 ? " · \(count) ready" : "") : "Opening…")
                    .font(.subheadline.bold())
            }
        }
        .padding(12).background(DoodleCard(fill:.white.opacity(0.55),seed:8,corner:18))
        .onAppear {
            if let saved { offer = saved; torn = true; revealed = true }
            withAnimation(reduce ? nil : .spring(duration:0.5,bounce:0.35)) { arrived = true }
        }
        .sensoryFeedback(.impact(weight:.light),trigger:torn)
        .sensoryFeedback(.selection,trigger:focus)
        .sensoryFeedback(.impact(weight:.light),trigger:picked)
        .sensoryFeedback(.success,trigger:kept)
        .task(id:offer) {
            guard offer != nil, !revealed else { return }
            if !reduce {
                withAnimation(.easeOut(duration:0.25)) { torn = true }
                try? await Task.sleep(for:.milliseconds(260))
                guard !Task.isCancelled else { return }
            } else { torn = true }
            withAnimation(reduce ? nil : .spring(duration:0.5,bounce:0.24)) { revealed = true }
        }
    }

    // Five cards fan in face up. Tap one to look closer, pick two, then keep them.
    private func choices(_ ids: [Int]) -> some View {
        let chosen = ids[min(focus,ids.count-1)]
        return VStack(spacing:12) {
            Text(picked.isEmpty ? "Pick two to keep" : picked.count == 1 ? "Pick one more" : "Keep these two?").font(.subheadline.bold())
            Image(uiImage:cardImage(chosen)).resizable().scaledToFit().frame(maxWidth:250)
                .shadow(color:Palette.butter.opacity(Card.deck[chosen].tier == 2 ? 0.9 : 0.35),radius:10)
                .id(chosen).transition(.scale(scale:0.9).combined(with:.opacity))
                .accessibilityLabel(name(chosen))
            HStack(spacing:8) {
                ForEach(Array(ids.enumerated()),id:\.offset) { index, id in
                    Button { withAnimation(reduce ? nil : .spring(duration:0.3)) { focus = index } } label: {
                        VStack(spacing:4) {
                            Image(uiImage:cardImage(id)).resizable().scaledToFit()
                                .overlay(RoundedRectangle(cornerRadius:6).stroke(focus == index ? Palette.ink : .clear,lineWidth:3))
                                .scaleEffect(focus == index ? 1.06 : 1)
                                .overlay(alignment:.topTrailing) {
                                    if picked.contains(id) {
                                        Image(systemName:"checkmark.circle.fill").font(.title3)
                                            .foregroundStyle(Palette.ink,Palette.mint).offset(x:5,y:-7)
                                    }
                                }
                            Text(tierName(id)).font(.caption2.bold()).foregroundStyle(focus == index ? Palette.ink : Palette.softInk)
                        }
                    }.buttonStyle(.plain)
                    .rotation3DEffect(.degrees(revealed || reduce ? 0 : 90),axis:(x:0,y:1,z:0))
                    .animation(reduce ? nil : .spring(duration:0.45,bounce:0.2).delay(Double(index)*0.08),value:revealed)
                    .accessibilityLabel("\(tierName(id)): \(name(id))" + (picked.contains(id) ? ", picked" : ""))
                    .accessibilityAddTraits(focus == index ? .isSelected : [])
                }
            }
            HStack(spacing:8) {
                if picked.contains(chosen) {
                    Button { picked.removeAll { $0 == chosen } } label: { Text("Put back").lineLimit(1) }
                        .buttonStyle(PillStyle(fill:.white.opacity(0.85)))
                } else if picked.count < WeeklyPrizes.keeps {
                    Button { picked.append(chosen) } label: { Text("Pick \(name(chosen))").lineLimit(1).minimumScaleFactor(0.7) }
                        .buttonStyle(PillStyle(fill:Palette.butter))
                }
                if picked.count == WeeklyPrizes.keeps {
                    Button {
                        guard !kept, keep(picked) else { return }
                        kept = true
                        finish(picked[0])
                    } label: { Text("Keep both").lineLimit(1) }
                        .buttonStyle(PillStyle(fill:Palette.mint))
                }
            }
            Text("The other three go back in the pack.").font(.caption).foregroundStyle(Palette.softInk)
        }
    }
}

struct WinnerShelf: View {
    let chat: String
    /// Names from this chat's leaderboard, offered when you pick who owes you.
    let friends: [String]
    /// Plays a card on the friend with this name.
    let send: (Int, String) -> Void
    @State private var receipts: [String:Int] = [:]
    @State private var expanded: Bool
    @State private var selected: Int?
    init(chat: String, friends: [String] = [], expanded: Bool = false, selected: Int? = nil, showAll: Bool = false, send: @escaping (Int, String) -> Void) {
        self.chat = chat
        self.friends = friends
        self.send = send
        _expanded = State(initialValue:expanded)
        _selected = State(initialValue:selected)
        _showAll = State(initialValue:showAll)
    }
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var played: [String:Int] = [:]
    @State private var pack = 0
    @State private var showAll: Bool
    @State private var naming = false
    @State private var typedFriend = ""
    private func caption(_ id: Int) -> String {
        let card = Card.deck[id]
        return card.title + ". " + (card.reply ? "" : "A friend owes you ") + card.task
    }
    private func name(_ id: Int) -> String { Card.deck[id].title }
    private func pendingPack(_ ids: [Int]?) -> Int? {
        guard let id = ids?.first else { return nil }
        return WeeklyPrizes.pools.firstIndex { $0.contains(id) }
    }
    private var slots: [Int] { Array(Card.deck.indices) }
    private var packs: [String] { receipts.keys.filter { receipts[$0] == -1 }.sorted() }
    private var book: WeeklyPrizes { WeeklyPrizes(chat:chat) }
    private func count(_ i: Int) -> Int { receipts.values.filter { $0 == i }.count }
    private var total: Int { Set(receipts.values.filter { $0 >= 0 }).count }
    private var tint: Color { Palette.butter }
    private var ink: Color { Palette.ink }
    var body: some View {
        VStack(spacing:10) {
            Button {
                expanded.toggle()
                selected = nil
            } label: {
                HStack {
                    Image("Pack2").resizable().scaledToFit().frame(width:36,height:46).clipShape(RoundedRectangle(cornerRadius:5)).rotationEffect(.degrees(-7))
                    Text("Card collection").font(.headline)
                    Spacer()
                    Text("\(total) / 150").monospacedDigit()
                    Image(systemName:expanded ? "chevron.up" : "chevron.down")
                }.padding(14).background(DoodleCard(fill:tint,seed:5,corner:16)).foregroundStyle(ink)
            }.buttonStyle(.plain)
            if let next = packs.first {
                let pending = book.offers[next]
                if pending == nil {
                    Text(book.justResealed ? "The cards are all new, so your packs are sealed again. Choose one to open." : next == WeeklyPrizes.freebieWeek ? "A free pack, on the house. Choose one to open." : "You won a pack. Choose one to open.")
                        .font(.subheadline.bold()).multilineTextAlignment(.center)
                    LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:10),count:2),spacing:10) {
                        ForEach(0..<4,id:\.self) { choice in
                            Button { withAnimation(reduce ? nil : .spring(duration:0.3)) { pack = choice } } label: {
                                HStack(spacing:8) {
                                    Image("Pack\(choice)").resizable().scaledToFit().frame(width:30,height:48)
                                    VStack(alignment:.leading,spacing:2) {
                                        Text(WeeklyPrizes.packs[choice]).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.7)
                                        Text(choice < 2 ? "Remote" : "In person").font(.caption)
                                    }
                                    Spacer(minLength:0)
                                }.padding(8).frame(maxWidth:.infinity)
                                .background(pack == choice ? tint : Color.white.opacity(0.6),in:RoundedRectangle(cornerRadius:12))
                                .overlay(RoundedRectangle(cornerRadius:12).stroke(ink.opacity(pack == choice ? 0.7 : 0.2),lineWidth:1.5))
                            }.buttonStyle(.plain)
                            .accessibilityAddTraits(pack == choice ? .isSelected : [])
                        }
                    }
                }
                VictoryPack(pack:pendingPack(pending) ?? pack,count:packs.count,saved:pending,name:name,
                            open:{ book.offer(next,pack:pack) },keep:{ book.choose(next,$0) }) { id in
                    receipts = book.receipts
                    expanded = true
                    selected = id
                }.id("\(next)-\(pending == nil ? pack : -1)")
                Text("Remote packs hold cards you can play apart. In-person packs are for meeting up.")
                    .font(.caption).multilineTextAlignment(.center).foregroundStyle(Palette.softInk)
            } else if expanded {
                Text("Win the weekly crown in this chat to earn a pack. Tied leaders each get one.")
                    .font(.subheadline).multilineTextAlignment(.center)
            }
            if expanded {
                Text("Each card in a pack: Common 60% · Rare 30% · Legendary 10%.")
                    .font(.caption).multilineTextAlignment(.center).foregroundStyle(Palette.softInk)
                if let id = selected {
                    Text("\(["Common","Rare","Legendary"][Card.deck[id].tier]) · Drag to tilt").font(.caption.bold())
                    FoilCard(id:id).frame(maxWidth:310)
                        .accessibilityLabel(caption(id)).id(id)
                        .transition(.scale(scale:0.65).combined(with:.opacity))
                    let used = played[String(id), default: 0]
                    let remaining = count(id) - used
                    if remaining > 0 { play(id) }
                    if used > 0 {
                        Button("Undo play") { book.mark(id, undo:true); played = book.played }.buttonStyle(.bordered)
                    }
                    if used > 0 { Text("Played on this device · Kept in your collection").font(.caption) }
                }
                HStack {
                    Text(showAll ? "All 150 cards" : "Your cards").font(.headline)
                    Spacer()
                    Button(showAll ? "Show mine" : "Show all 150") { showAll.toggle() }.font(.subheadline.bold())
                }
                if !showAll && total == 0 {
                    Text(packs.isEmpty ? "No cards yet. Show all 150 to see what you can win." : "No cards yet. Open your pack above.")
                        .font(.subheadline).foregroundStyle(Palette.softInk)
                }
                LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:4),spacing:10) {
                    ForEach(showAll ? slots : slots.filter { count($0) > 0 },id:\.self) { i in
                        let copies = count(i)
                        Button { selected = i } label: {
                            VStack(spacing:3) {
                                if copies > 0 {
                                    Image(uiImage:cardImage(i)).resizable().scaledToFit()
                                        .opacity(played[String(i), default: 0] >= copies ? 0.45 : 1)
                                } else {
                                    RoundedRectangle(cornerRadius:8).fill(ink).aspectRatio(380.0/528,contentMode:.fit)
                                        .overlay(Image(systemName:"lock.fill").foregroundStyle(tint))
                                }
                                Text(String(format:"%03d",i+1) + (copies > 1 ? " ×\(copies)" : "")).font(.caption.monospacedDigit())
                            }
                        }.disabled(copies == 0).buttonStyle(.plain)
                        .accessibilityLabel(copies == 0 ? "Card \(i+1), locked" : caption(i) + ", \(copies) copies")
                    }
                }
            }
        }.fontDesign(.rounded).foregroundStyle(Palette.ink).onAppear {
            book.grantFreebie()
            receipts = book.receipts
            played = book.played
        }
        .alert("Who owes you this?", isPresented:$naming) {
            TextField("Friend's name", text:$typedFriend).autocorrectionDisabled()
            Button("Send") {
                let friend = CardPlay.clean(typedFriend)
                typedFriend = ""
                if let id = selected, !friend.isEmpty { send(id, friend) }
            }
            Button("Cancel", role:.cancel) { typedFriend = "" }
        } message: { Text("Their name goes on the card in the chat.") }
    }

    /// Pick who owes you, and the card goes to the chat. Reply cards wait for a friend's card instead.
    @ViewBuilder private func play(_ id: Int) -> some View {
        if Card.deck[id].reply {
            Text("Hold on to this one. When a friend plays a card on you, tap it in the chat to reply with this.")
                .font(.subheadline).multilineTextAlignment(.center)
        } else {
            Text("Who owes you this?").font(.subheadline.bold())
            LazyVGrid(columns:[GridItem(.adaptive(minimum:110),spacing:8)],spacing:8) {
                ForEach(friends,id:\.self) { friend in
                    Button { send(id, friend) } label: { Text(friend).lineLimit(1).minimumScaleFactor(0.7) }
                        .buttonStyle(PillStyle(fill:tint))
                }
                Button { naming = true } label: { Text(friends.isEmpty ? "Type a name" : "Someone else") }
                    .buttonStyle(PillStyle(fill:friends.isEmpty ? tint : .white.opacity(0.85)))
            }
            Text("Your card goes to the chat. They tap it when it's done.").font(.caption)
        }
    }
}

#endif
