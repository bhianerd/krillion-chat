import Foundation

/// A local receipt for each completed weekly title. No new data goes into game links.
struct WeeklyPrizes {
    let chat: String
    var defaults: UserDefaults = .standard
    private var key: String { "weekly.prizes.1." + chat }
    var receipts: [String:Int] { defaults.dictionary(forKey: key) as? [String:Int] ?? [:] }
    private var playsKey: String { key + ".played" }
    var played: [String:Int] { defaults.dictionary(forKey: playsKey) as? [String:Int] ?? [:] }
    func mark(_ slot: Int, undo: Bool = false) {
        guard !chat.isEmpty, (0..<165).contains(slot) else { return }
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
    // Original eight receipt IDs stay valid. Each base card has one chance in 100.
    static let alternateIDs = [0,1,2,3,8,9,10,11,12,13,4,5,6,64,65]
    static func base(_ slot: Int) -> Int {
        (100..<115).contains(slot) ? alternateIDs[slot-100] : slot
    }
    static func card(roll: Int, alternate: Bool = false) -> Int {
        if alternate, let index = alternateIDs.firstIndex(of:roll) { return 100 + index }
        return roll
    }
    static let packs = ["Daydream Dispatch", "Pixel Pals", "Sketchbook Social", "Inkstorm"]
    static let pools = [[0, 4, 6, 9, 11, 14, 16, 18, 20, 22, 26, 29, 31, 33, 38, 47, 55, 60, 64, 66, 68, 70, 72, 74, 76, 80, 86, 89, 115, 117, 119, 121, 123, 125, 127, 129, 131, 133, 135, 137, 139], [1, 5, 8, 10, 12, 15, 17, 19, 21, 23, 28, 30, 32, 36, 39, 51, 56, 61, 65, 67, 69, 71, 73, 75, 77, 84, 87, 95, 116, 118, 120, 122, 124, 126, 128, 130, 132, 134, 136, 138], [2, 7, 24, 27, 35, 40, 42, 44, 46, 49, 52, 54, 58, 62, 78, 81, 83, 88, 91, 93, 96, 98, 141, 143, 145, 147, 149, 151, 153, 155, 157, 159, 161, 163], [3, 13, 25, 34, 37, 41, 43, 45, 48, 50, 53, 57, 59, 63, 79, 82, 85, 90, 92, 94, 97, 99, 140, 142, 144, 146, 148, 150, 152, 154, 156, 158, 160, 162, 164]]
    static let titles = ["Blind Masterpiece", "One Line Only", "Pocket Portrait", "Cloud News", "Sticker Signal", "Paper Pen Pal", "Speed Scribble", "Secret Stamp", "Sound Sketch", "Page Turn", "Map Mischief", "Doodle Duet", "Ink Relay", "Tiny Cinema", "Parallel Pages", "Paper Radio", "Split Screen", "Window Gallery", "Ink Exchange", "Comic Chain", "Tiny Festival", "Museum Online", "Drawing Club", "Recipe Relay", "Pen Pal Pact", "Cafe Canvas", "Twin Marks", "Bench Sketch", "Color Hunt", "Napkin Art", "Silent Studio", "Market Muse", "Wrong Way", "Shadow Show", "Chalk Talk", "Fruit Faces", "Paper Derby", "Book Covers", "Mural Hunt", "Tiny Market", "Brunch Brush", "Garden Gallery", "Pocket Museum", "Neon Notes", "Poster Party", "Gallery Quest", "Menu Magic", "Comic Convention", "Paper Palace", "Memory Book"]
    static let challenges = ["On a call, draw each other without looking at the page. Reveal together.", "Send a voice note imitating a mystery animal. I get three guesses.", "Send a tiny portrait of me made from five keyboard symbols.", "Record a weather forecast for the nearest window in your best news voice.", "Describe a movie in four emoji. I’ll send back my guess.", "Write a three-line postcard from a place you made up.", "We each have a minute to find something orange and send a photo.", "Send a photo of one tiny detail. I’ll guess the whole object.", "Send the sound of an everyday object. Let me guess what made it.", "Send a picture of our mornings at the same hour in our own time zones.", "Invent fake directions to the moon. Send them as a voice memo.", "Take a ten-minute call and show each other one thing worth sketching.", "On a call, tell a story one sentence at a time. End with a plot twist.", "Make a ten-second silent movie and let me dub the dialogue.", "On video, build matching towers from whatever is on our desks.", "Host a two-minute radio show over a call. I’ll be the surprise guest.", "Write three trivia questions about us and host a tiny quiz on a call.", "Trade three photos of the same color from our own neighborhoods.", "Send me half a drawing. I’ll finish it and send you the result.", "Trade voice notes to make a bedtime story with a very silly ending.", "Host a video premiere of our two homemade one-minute movies.", "Give each other live tours of our favorite local spots over a call.", "Plan a video game night with a handmade invitation and a prize speech.", "Cook the same recipe on video and give each plate a fancy name.", "Trade a photo a day for a week. Make a shared album with absurd captions.", "Pack a picnic together and draw a treasure map to the spot.", "Walk together until we find two matching things. Take a victory photo.", "Find a park bench and invent the story of how it got there.", "Pick a color each and race to spot five examples on our walk.", "Meet at a cafe and draw each other on napkins without lifting the pen.", "Take a five-minute silent walk and compare what we noticed.", "Visit a market and find the funniest-shaped fruit together.", "Take turns picking the next turn on a short neighborhood walk.", "Make a shadow animal together and photograph the result.", "Draw a tiny chalk maze together on a permitted sidewalk.", "Meet up and make faces on our plates using fruit.", "Race two paper boats in a basin. Give the winner a grand title.", "Visit a library and pick a book for each other by cover alone.", "Find a mural together and recreate one of the poses.", "Browse a thrift shop together and find the most mysterious object.", "Make pancakes together in the shape of our initials.", "Go to a garden and sketch the same leaf from opposite sides.", "Build a tiny tabletop museum together and give each other a tour.", "Take an evening stroll together and photograph three colorful lights.", "Host a living-room tournament with three silly games and a paper trophy.", "Plan a half-day adventure with three mystery stops and a shared snack.", "Cook a themed dinner together and make a hand-lettered menu.", "Host a game afternoon together and design a team flag.", "Build a blanket city together and watch a movie from inside it.", "Spend an afternoon making a scrapbook page about our best adventure."]
    static func tier(_ i:Int) -> Int {
        if i >= 115 { let k = (i-115)%25; return k < 15 ? 0 : k < 20 ? 1 : 2 }
        return i == 7 || i >= 91 ? 2 : ((4...6).contains(i) || i >= 64 ? 1 : 0)
    }
    /// Remote packs (0, 1) hold cards to play apart; in-person packs (2, 3) hold meet-up cards.
    static func remote(_ id: Int) -> Bool {
        let b = base(id)
        return b >= 115 ? b < 140 : pools[0].contains(b) || pools[1].contains(b)
    }

    static let choices = 4
    private var offersKey: String { key + ".offers" }
    /// Cards shown in a pack that is open but not yet kept. Saved, so leaving can't reroll them.
    var offers: [String:[Int]] { defaults.dictionary(forKey: offersKey) as? [String:[Int]] ?? [:] }

    /// Open a pack: four different cards, each rolled with the usual rarity and alternate-art odds.
    func offer(_ week: String, pack: Int) -> [Int]? {
        guard !chat.isEmpty, receipts[week] == -1 else { return nil }
        if let saved = offers[week], saved.count == Self.choices { return saved }
        guard Self.pools.indices.contains(pack) else { return nil }
        var picks: [Int] = []
        var attempts = 0
        while picks.count < Self.choices && attempts < 400 {
            attempts += 1
            let roll = Int.random(in:0..<10)
            let tier = roll < 6 ? 0 : roll < 9 ? 1 : 2
            let open = Self.pools[pack].filter { Self.tier($0) == tier && !picks.map(Self.base).contains($0) }
            guard let baseID = open.randomElement() else { continue }
            picks.append(Self.card(roll:baseID, alternate:Int.random(in:0..<5) == 0))
        }
        guard picks.count == Self.choices else { return nil }
        var saved = offers
        saved[week] = picks
        defaults.set(saved, forKey:offersKey)
        return picks
    }

    /// Keep one of the offered cards. The other three are gone.
    @discardableResult
    func choose(_ week: String, _ id: Int) -> Bool {
        var saved = receipts
        guard saved[week] == -1, let picks = offers[week], picks.contains(id) else { return false }
        saved[week] = id
        defaults.set(saved, forKey:key)
        var pending = offers
        pending[week] = nil
        defaults.set(pending, forKey:offersKey)
        return true
    }

    /// Open a pack and keep its first card. Used by tests.
    func pull(_ week: String, pack:Int = 0) -> Int? {
        guard let picks = offer(week, pack:pack), choose(week, picks[0]) else { return nil }
        return picks[0]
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
import Messages
import SwiftUI

import ImageIO

private func prizeMovie(_ id: Int) -> URL? {
    Bundle.main.url(forResource: "PrizeMotion\(id)", withExtension: "gif")
}

// Decode only the open prize. The binder and Reduce Motion use the static PNG.
private struct PrizeLoop: UIViewRepresentable {
    let id: Int
    let url: URL
    func makeUIView(context: Context) -> UIImageView {
        let image = UIImageView(image: UIImage(named:"Prize\(id)"))
        image.contentMode = .scaleAspectFit
        image.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        image.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return image }
        var frames: [UIImage] = []
        var duration: Double = 0
        for n in 0..<CGImageSourceGetCount(source) {
            guard let cg = CGImageSourceCreateImageAtIndex(source, n, nil) else { continue }
            let props = CGImageSourceCopyPropertiesAtIndex(source,n,nil) as? [String:Any]
            let gif = props?[kCGImagePropertyGIFDictionary as String] as? [String:Any]
            let delay = gif?[kCGImagePropertyGIFDelayTime as String] as? Double ?? 0.08
            let frame = UIImage(cgImage:cg)
            frames += Array(repeating:frame, count:max(1,Int((delay*12).rounded())))
            duration += delay
        }
        if !frames.isEmpty {
            image.animationImages = frames
            image.animationDuration = duration
            image.startAnimating()
        }
        return image
    }
    func updateUIView(_ uiView: UIImageView, context: Context) {}
    static func dismantleUIView(_ uiView: UIImageView, coordinator: ()) {
        uiView.stopAnimating()
        uiView.animationImages = nil
    }
}

// Set 02 cards are an original card's scene under a frame cut from the original art
// (Tools/card_frames.py), with the words set in the cards' own type and colors.
@MainActor private var cardCache: [Int:UIImage] = [:]

@MainActor func cardImage(_ id:Int) -> UIImage {
    if id < 115 { return UIImage(named:"Prize\(id)") ?? UIImage() }
    if let cached = cardCache[id] { return cached }
    let image = expansionCard(id)
    cardCache[id] = image
    return image
}

private func expansionCard(_ id:Int) -> UIImage {
    let k = id-115
    let tier = WeeklyPrizes.tier(id)
    let remote = k < 25
    let size = CGSize(width:380,height:528)
    let ink = UIColor(red:0.31,green:0.22,blue:0.38,alpha:1)
    let muted = UIColor(red:0.55,green:0.48,blue:0.58,alpha:1)
    let scene = [0, 23, 31, 39, 4, 11, 44, 21, 15, 9, 14, 17, 22, 50, 27, 95, 1, 82, 62, 32, 97, 84, 89, 83, 99, 88, 46, 47, 19, 42, 2, 18, 34, 13, 7, 58, 57, 40, 79, 37, 98, 54, 6, 10, 96, 94, 93, 92, 59, 91][k]
    func face(_ size:CGFloat,_ weight:UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize:size,weight:weight)
        return UIFont(descriptor:base.fontDescriptor.withDesign(.rounded) ?? base.fontDescriptor,size:size)
    }
    func text(_ string:String,_ rect:CGRect,_ font:UIFont,_ color:UIColor,align:NSTextAlignment = .center) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = align
        paragraph.lineBreakMode = .byWordWrapping
        let value = NSAttributedString(string:string,attributes:[.font:font,.foregroundColor:color,.paragraphStyle:paragraph])
        let bounds = value.boundingRect(with:CGSize(width:rect.width,height:.greatestFiniteMagnitude),options:[.usesLineFragmentOrigin],context:nil)
        value.draw(with:CGRect(x:rect.minX,y:rect.midY-ceil(bounds.height)/2,width:rect.width,height:ceil(bounds.height)),options:[.usesLineFragmentOrigin],context:nil)
    }
    func fitted(_ string:String,_ start:CGFloat,_ weight:UIFont.Weight,width:CGFloat,lines:Int,floor:CGFloat) -> UIFont {
        var font = face(start,weight)
        while font.pointSize > floor {
            let h = (string as NSString).boundingRect(with:CGSize(width:width,height:.greatestFiniteMagnitude),options:[.usesLineFragmentOrigin],attributes:[.font:font],context:nil).height
            if h <= font.lineHeight * CGFloat(lines) + 1 { break }
            font = face(font.pointSize-0.5,weight)
        }
        return font
    }
    let format = UIGraphicsImageRendererFormat.default()
    format.scale = 2
    return UIGraphicsImageRenderer(size:size,format:format).image { _ in
        UIImage(named:"Prize\(scene)")?.draw(in:CGRect(origin:.zero,size:size))
        UIImage(named:"CardFrame\(tier)\(remote ? "Remote" : "Inperson")")?.draw(in:CGRect(origin:.zero,size:size))
        let title = WeeklyPrizes.titles[k]
        text(title,CGRect(x:56,y:28,width:268,height:46),fitted(title,25,.heavy,width:268,lines:1,floor:17),ink)
        text("#\(k+101)",CGRect(x:270,y:292,width:80,height:28),face(15,.bold),muted,align:.right)
        text(remote ? "Play it apart: a call, a text or a voice note." : "Save this one for when you meet up.",
             CGRect(x:34,y:332,width:312,height:40),face(14.5,.medium),muted)
        let dare = WeeklyPrizes.challenges[k]
        text(dare,CGRect(x:44,y:381,width:292,height:69),fitted(dare,17.5,.bold,width:292,lines:3,floor:12),ink)
        text("Daily Doodle Club  ·  Set 02",CGRect(x:95,y:467,width:190,height:28),face(12,.bold),ink)
    }
}

private struct PrizeDisplay: View {
    let id: Int
    let finish: String
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        if let url = prizeMovie(id) {
            if reduce {
                Image(uiImage:cardImage(id)).resizable().scaledToFit()
            } else {
                Color.clear.aspectRatio(380.0/528, contentMode:.fit)
                    .overlay(PrizeLoop(id:id,url:url).id(id))
            }
        } else {
            FoilPrize(id:id,finish:finish)
        }
    }
}

private struct FoilPrize: View {
    let id: Int
    let finish: String
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var tilt = CGSize.zero
    private var colors: [Color] {
        switch finish {
        case "Ghost": return [.clear,.cyan,.white,.clear]
        case "Ultimate": return [.clear,.orange,.yellow,.white,.clear]
        case "Sunburst": return [.clear,.yellow,.white,.orange,.clear]
        case "Starlight": return [.clear,.indigo,.mint,.white,.clear]
        default: return [.clear,.cyan,.purple,.pink,.yellow,.clear]
        }
    }
    var body: some View {
        Image(uiImage:cardImage(id)).resizable().scaledToFit()
            .overlay {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let center = 0.5 + tilt.width / 170
                    let rare = finish == "Silver"
                    LinearGradient(colors:colors, startPoint:UnitPoint(x:center-0.35,y:0.36),
                                   endPoint:UnitPoint(x:center+0.35,y:0.65))
                        .opacity(finish == "Satin" ? 0.035 : 0.12 + abs(tilt.width)/420)
                        .blendMode(.screen)
                        .frame(width:rare ? w*0.85 : w*0.96, height:rare ? h*0.37 : h*0.96)
                        .clipShape(RoundedRectangle(cornerRadius:rare ? 1 : 15))
                        .position(x:w*0.5,y:h*(rare ? 0.345 : 0.50))
                }.allowsHitTesting(false)
            }
            .rotation3DEffect(.degrees(reduce ? 0 : tilt.width/6),axis:(x:0,y:1,z:0))
            .rotation3DEffect(.degrees(reduce ? 0 : -tilt.height/8),axis:(x:1,y:0,z:0))
            .simultaneousGesture(DragGesture(minimumDistance:6).onChanged { drag in
                tilt = CGSize(width:max(-78,min(78,drag.translation.width)),height:max(-64,min(64,drag.translation.height)))
            }.onEnded { _ in withAnimation(reduce ? nil : .easeOut(duration:0.26)) { tilt = .zero } })
    }
}

private struct VictoryPack: View {
    let pack: Int
    let count: Int
    let saved: [Int]?
    let name: (Int) -> String
    let open: () -> [Int]?
    let keep: (Int) -> Bool
    let finish: (Int) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var offer: [Int]?
    @State private var focus = 0
    @State private var torn = false
    @State private var revealed = false
    @State private var arrived = false
    @State private var kept = false

    private var wrapper: some View {
        Image("Pack\(pack)").resizable().scaledToFit().frame(width:144,height:232)
    }
    private func tierName(_ id: Int) -> String { ["Common","Rare","Legendary"][WeeklyPrizes.tier(WeeklyPrizes.base(id))] }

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
                Text(offer == nil ? "Tap to open · Pick 1 of 4" + (count > 1 ? " · \(count) ready" : "") : "Opening…")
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

    // Four cards fan in face up. Tap one to look closer, then keep it.
    private func choices(_ ids: [Int]) -> some View {
        let chosen = ids[min(focus,ids.count-1)]
        return VStack(spacing:12) {
            Text("Pick one to keep").font(.subheadline.bold())
            Image(uiImage:cardImage(chosen)).resizable().scaledToFit().frame(maxWidth:250)
                .shadow(color:Palette.butter.opacity(WeeklyPrizes.tier(WeeklyPrizes.base(chosen)) == 2 ? 0.9 : 0.35),radius:10)
                .id(chosen).transition(.scale(scale:0.9).combined(with:.opacity))
                .accessibilityLabel(name(chosen))
            HStack(spacing:8) {
                ForEach(Array(ids.enumerated()),id:\.offset) { index, id in
                    Button { withAnimation(reduce ? nil : .spring(duration:0.3)) { focus = index } } label: {
                        VStack(spacing:4) {
                            Image(uiImage:cardImage(id)).resizable().scaledToFit()
                                .overlay(RoundedRectangle(cornerRadius:6).stroke(focus == index ? Palette.ink : .clear,lineWidth:3))
                                .scaleEffect(focus == index ? 1.06 : 1)
                            Text(tierName(id)).font(.caption2.bold()).foregroundStyle(focus == index ? Palette.ink : Palette.softInk)
                        }
                    }.buttonStyle(.plain)
                    .rotation3DEffect(.degrees(revealed || reduce ? 0 : 90),axis:(x:0,y:1,z:0))
                    .animation(reduce ? nil : .spring(duration:0.45,bounce:0.2).delay(Double(index)*0.08),value:revealed)
                    .accessibilityLabel("\(tierName(id)): \(name(id))")
                    .accessibilityAddTraits(focus == index ? .isSelected : [])
                }
            }
            Button {
                guard !kept, keep(chosen) else { return }
                kept = true
                finish(chosen)
            } label: { Text("Keep \(name(chosen))").lineLimit(1).minimumScaleFactor(0.7) }
                .buttonStyle(PillStyle(fill:Palette.butter))
            Text("The other three go back in the pack.").font(.caption).foregroundStyle(Palette.softInk)
        }
    }
}

struct WinnerShelf: View {
    let chat: String
    let send: (Int) -> Void
    @State private var receipts: [String:Int] = [:]
    @State private var expanded: Bool
    @State private var selected: Int?
    init(chat: String, expanded: Bool = false, selected: Int? = nil, showAll: Bool = false, send: @escaping (Int) -> Void) {
        self.chat = chat
        self.send = send
        _expanded = State(initialValue:expanded)
        _selected = State(initialValue:selected)
        _showAll = State(initialValue:showAll)
    }
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var played: [String:Int] = [:]
    @State private var pack = 0
    @State private var showAll: Bool
    private let topics = ["Mischief", "Mischief", "Favors", "Favors", "Mischief", "Mischief", "Mischief", "Make plans", "Mischief", "Long distance", "Mischief", "Favors", "Counters", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Mischief", "Counters", "Mischief", "Mischief", "Mischief", "Mischief", "Favors", "Mischief", "Favors", "Mischief", "Counters", "Counters", "Mischief", "Mischief", "Mischief", "Favors", "Counters", "Favors", "Counters", "Mischief", "Mischief", "Favors", "Favors", "Favors", "Favors", "Favors", "Make plans", "Make plans", "Favors", "Make plans", "Favors", "Make plans", "Favors", "Make plans", "Make plans", "Make plans", "Favors", "Make plans", "Make plans", "Make plans", "Favors", "Counters", "Favors", "Make plans", "Make plans", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Long distance", "Make plans", "Long distance", "Long distance", "Long distance", "Counters", "Favors", "Make plans", "Counters", "Counters", "Make plans", "Make plans", "Long distance", "Make plans", "Make plans", "Long distance", "Make plans", "Make plans", "Favors", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans", "Make plans"]
    private let descriptions = [
        "Ink Witness. I drew a blank. It took me an hour. Draw the suspect who ate the last snack. I’ll run the lineup.",
        "Pop Quiz Panic. Studied all night. Wrong subject. I quiz you about my life. Bluff confidently on all three answers.",
        "Wrong Turn. You have arrived at the laundry pile. Come get lost with me on a walk. You’re in charge of getting us back.",
        "Snack Sketch. I was told there would be a pop tart. Bring two weird snacks to our next hangout. I get first pick.",
        "Autocomplete. One letter off. Emotionally miles away. Send a message using only predictive text. Read it like a poem.",
        "Extra Credit. I graded my own work. Weirdly, I got an A. Give me a report card for our last hangout. Include teacher comments.",
        "Museum Piece. Please do not feed the exhibits. Pick an object from your bag. Give me its museum audio tour.",
        "Big Doodle Energy. The Louvre has been notified. Cover a table in paper. Draw a whole city together over dinner.",
        "Fast Food. The toast has made a break for it. Invent a drive-thru jingle for my lunch. Sing it before I eat.",
        "Long Distance. Australia is on the other line. Take me on a video walk. I choose left or right at each corner.",
        "Study Break. The textbook is now a pillow. I pick a song. Give me a chair dance through the chorus.",
        "Air Mail. The Q is flying without U. Mail me a postcard. Draw the tourist attraction yourself.",
        "Rain Check. Cloudy with a chance of next week. I’m moving our plan. I owe you two replacement dates by tonight.",
        "Toaster Taxi. No seat belts. Two crumb trays. Pretend you’re my taxi driver. Give me the wildest local gossip.",
        "Where’s Earth?. Nobody checked behind the moon. Point to my hometown on a blank map. Defend your guess.",
        "Heavy Reading. Lift with your knees, not your thesis. Read a shampoo label to me like the final page of a thriller.",
        "Alphabet Soup. The vowels have gone overboard. Tell me about your day without using the letter S. Start again if caught.",
        "Hooked on Art. Caught a line. It was mine. Draw a fish from my description. You have to keep every weird detail.",
        "Bread Club. The plot is thickly sliced. Pitch me a bread subscription I can’t refuse. I hate bread now.",
        "World Cup. The ball is home to eight billion fans. Give me a halftime speech halfway through my next chore.",
        "Vanishing Act. Nothing to see here. Cancel a dare. My entire performance is this disappearing act.",
        "Say Cheese. Cheese is six letters. Disqualified. Recreate your school photo face. I’ll guess the year.",
        "First Contact. Mars asked us to stop drawing on it. Leave me a message as an alien explaining why Earth failed inspection.",
        "Jam Session. Preserves the beat surprisingly well. I pick three random words. Work them into a chorus about me.",
        "Exit Geography. The equator has come loose. Give me directions to the bathroom like it’s a lost temple.",
        "Substitute Hero. Page one is just an apology. Take over one tiny job on my to-do list. You get to choose it.",
        "Spellbound. Forgot the word. Spelled panic instead. Cast a spell on my next meal. It has to rhyme and involve a frog.",
        "Pencil Pileup. All sharp. No point. Help me sort one junk drawer. Claim one treasure as payment.",
        "Butter Side Down. Gravity has a favorite condiment. I name a minor inconvenience. Give it a full disaster movie trailer.",
        "Return to Sender. Insufficient postage. You just volunteered for the dare you sent me. Enjoy.",
        "Budget Cut. Funding has mysteriously vanished. Keep the plan, make it free. I’ll find us a zero-cost version.",
        "Word War. Both sides have declared a drawl. Try to make me say “what” in one minute. No mumbling.",
        "Lead Singer. The microphone is actually a sharpener. Sing the next thing you were going to tell me. Full commitment.",
        "Crumb Scene. The suspect is covered in evidence. Investigate a missing cookie. I play all three witnesses.",
        "Globe Trotter. Tried to eat Italy. Started with the boot. Map out our next trip across town with a bakery stop built in.",
        "Mirror Match. You look strangely familiar. I’ll do it if you copy every move right alongside me.",
        "Letter Opener. Awarded best supporting consonant. Help me write the first line of an email I’ve been avoiding.",
        "Split Decision. Accounting has entered the chat. Turn a treat into a trade. I get this one, you get the next.",
        "Incognitoast. Nobody suspects the bread in glasses. Give a slice of toast a disguise. Send me its new passport photo.",
        "Local Forecast. One cloud. Entirely personal. Send me a dramatic storm warning about your laundry pile.",
        "Paper Route. Delivered to the wrong decade. Drop off a library book for me. Pick your next read while there.",
        "Catch Some Zs. Z scored ten points in its sleep. You make breakfast next time. I’m sleeping in ten extra minutes.",
        "Pencil Cup. Keeper saved it. Eraser deleted the replay. Make my usual drink. Give it an unnecessarily fancy garnish.",
        "French Flight. The croissant took the window seat. Bring me a croissant next time we meet. I’ve got the coffee.",
        "Running Late. Skipped a time zone. Still late. Give me a five-minute warning before we need to leave. Twice.",
        "Open Book. The exam is now a very small boat. Read each other the first page of two books. Finish one together.",
        "Letter Catch. Finally caught the missing vowel. Take a walk and find all 26 letters on signs. No license plates.",
        "Bookworm. Chewed through the whole mystery. Find me a book short enough to finish on a lazy Sunday.",
        "Launch Brunch. Houston, we have a bagel. Get brunch this weekend. We each order what the other nearly picked.",
        "Spin Class. The instructor hasn’t stopped for years. Help me fold a load of laundry. I’ll handle the fitted sheet.",
        "Picture Day. Blinking was not on the syllabus. Hit a photo booth. Four frames to tell a complete crime story.",
        "Spell Check. Abracadabra has too many As. Proofread one risky text before I send it. Be brutal.",
        "Table Manners. Drew a fork. Ate with a spoon. Eat dinner with the wrong utensils. First spill clears the table.",
        "Great Bakescape. Made it out before the second toast cycle. Bake something from scratch together. One reads, one obeys.",
        "Atlas Shrugged. Leg day has been canceled worldwide. Pick a town with a weird name. Plan a full day there together.",
        "Oral Exam. The answer is on the tip of my page. Run a practice round with me before my next presentation.",
        "Vocabulary Test. Today’s word is definitely made up. Invent a word together and sneak it into three conversations today.",
        "Bad Landing. The outline survived. The shading did not. Make a parachute for an egg. Test it over the kitchen sink.",
        "Club Sandwich. The penthouse has extra pickles. Build each other a sandwich. Cut diagonally or explain yourself.",
        "Home Planet. Open house. Eight billion roommates. Water my plants next time I’m away. Name the dramatic one.",
        "Case Closed. Objection sustained. Veto one ingredient or song. You pick a replacement.",
        "Post It. Lost a letter in transit. Literally. Write me a ridiculous reminder for something I keep forgetting.",
        "Draw at Dawn. Both artists brought erasers to a duel. Meet for sunrise and sketch the view. Swap before coffee.",
        "Toast Malone. His first hit went double platinum crust. Make a toast bar. Rate three topping combos we’ve never tried.",
        "Planet of Fame. Saturn is furious about second place. Show me your oldest saved meme on a call. I’ll bring a challenger.",
        "Open Lines. Your call is being graded for quality. Call while we each make coffee. Hang up when both cups are empty.",
        "Font Crimes. The ransom note was in Comic Sans. Share screens. Redesign a terrible local sign together in five minutes.",
        "Dream Sketch. The pencil snores in dotted lines. Draw the last dream you remember on video. I’ll try to interpret it.",
        "Soggy Forecast. 100% chance of soup. Watch a bad disaster movie with me online. Predict who survives.",
        "Budget Orbit. Baggage allowance is one moon. Screen share a dream trip with a $20 budget. I’ll try to beat it.",
        "Speed Reader. Finished the race. Forgot the question. Race through the same short story on a call. Quiz each other after.",
        "Capital Gains. All that work just to become uppercase. Play online trivia together. We have to agree on every answer.",
        "Tour de Sketch. The wheels are still rough drafts. Draw my room from memory. I’ll reveal the real thing on video.",
        "Dip Champion. Went in crispy. Came out philosophical. Hold a chip and dip playoff. Four dips enter. One gets fridge space.",
        "Map Catch. Reeled in a whole peninsula. Drop a pin online. Explore the street together until we find a dog.",
        "Open Secret. The answer key is wearing a fake nose. Send three voice notes, one a lie. I get a call to cross-examine.",
        "Space Bar. An astronaut walks into a keyboard. Meet on video with a mystery drink. Guess mine in five questions.",
        "Camera Off. The footage was lost. I’ll do the dare live. No photos, video or recordings.",
        "Bread Winner. The crowd went bananas. Literally. Save me the crispy end piece next time we split a loaf.",
        "Travel Edition. Read the atlas for the plot. Be tourists for an hour. Take the photo locals refuse to take.",
        "Time Limit. The clock ate the rest. Shrink your challenge to 60 seconds. You run the timer.",
        "Escape Key. We can stay in after all. Swap going out for a night in. I’ll plan the home edition.",
        "Pencil Paparazzi. Artist caught tracing at the scene. Go on a photo walk. Only shoot things that look like faces.",
        "Cooking Class. Step one was already a disaster. Learn a new dish together from a video. No pausing the chef.",
        "Flat Earth. One slip and now it’s a placemat. Give me a virtual tour of your childhood street. I’ll do mine next.",
        "Deadline Season. The bottom sheet graduated last year. Set a timer. We have ten minutes to plan a night out for Friday.",
        "Vowel Choir. A E I O and sometimes a guy named Steve. Duet a song using only vowels. Keep going until we lose the tune.",
        "Grand Designs. The architect forgot an entrance. Design our dream house on a shared whiteboard. One room each turn.",
        "Bread Letter. Sent first crust. Arrived stale. Pack a picnic for each other. Swap bags at the park.",
        "Globe Battle. The continents are drifting apart again. Play a map guessing game together. Winner picks our next cuisine.",
        "Catch of the Day. The answer sheet took the bait. Find us a two-for-one deal for dinner. Send the menu.",
        "Word Sleuth. The silent letter refuses to talk. Write clues and hide a snack for each other. Race to solve both.",
        "Golden Pencil. The award speech needs a second page. Spend an afternoon making a tiny comic about the day we met.",
        "Toast of the Town. The crowd demanded an encore with butter. Open a one-night restaurant at home. Design a menu and dress up.",
        "World Tour. Visited six countries without leaving the rug. Visit three countries in one afternoon via local bakeries.",
        "Paper Record. The critics called it a real page turner. Record a two-minute radio show together. Play it back next year.",
        "Word Palace. The entire building is held up by one T. Make a board game from stuff in a drawer. Play until a rule breaks.",
        "Animated Legend. The flipbook demanded a stunt coordinator. Make a stop-motion film together. The villain must be a vegetable.",
        "Brunch Royalty. The crown is made of hash browns. Host a midnight breakfast together. Dress code is formal pajamas.",
        "Planet Doodle. We made a new world. It has terrible Wi-Fi. Make a time capsule together. Set a date to open it in a year.",
        "Ink Witness. I drew a blank. It took me an hour. Draw the suspect who ate the last snack. I’ll run the lineup.",
        "Pop Quiz Panic. Studied all night. Wrong subject. I quiz you about my life. Bluff confidently on all three answers.",
        "Wrong Turn. You have arrived at the laundry pile. Come get lost with me on a walk. You’re in charge of getting us back.",
        "Snack Sketch. I was told there would be a pop tart. Bring two weird snacks to our next hangout. I get first pick.",
        "Fast Food. The toast has made a break for it. Invent a drive-thru jingle for my lunch. Sing it before I eat.",
        "Long Distance. Australia is on the other line. Take me on a video walk. I choose left or right at each corner.",
        "Study Break. The textbook is now a pillow. I pick a song. Give me a chair dance through the chorus.",
        "Air Mail. The Q is flying without U. Mail me a postcard. Draw the tourist attraction yourself.",
        "Rain Check. Cloudy with a chance of next week. I’m moving our plan. I owe you two replacement dates by tonight.",
        "Toaster Taxi. No seat belts. Two crumb trays. Pretend you’re my taxi driver. Give me the wildest local gossip.",
        "Autocomplete. One letter off. Emotionally miles away. Send a message using only predictive text. Read it like a poem.",
        "Extra Credit. I graded my own work. Weirdly, I got an A. Give me a report card for our last hangout. Include teacher comments.",
        "Museum Piece. Please do not feed the exhibits. Pick an object from your bag. Give me its museum audio tour.",
        "Planet of Fame. Saturn is furious about second place. Show me your oldest saved meme on a call. I’ll bring a challenger.",
        "Open Lines. Your call is being graded for quality. Call while we each make coffee. Hang up when both cups are empty."
]
    private let finishes = ["Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Ghost", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Silver", "Ultimate", "Prism", "Starlight", "Sunburst", "Ghost", "Ultimate", "Prism", "Starlight", "Sunburst", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver"] + ["Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver", "Prism", "Prism", "Prism", "Prism", "Prism", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Satin", "Silver", "Silver", "Silver", "Silver", "Silver", "Prism", "Prism", "Prism", "Prism", "Prism"]
    private func caption(_ id:Int) -> String {
        id < 115 ? descriptions[id] : WeeklyPrizes.titles[id-115] + ". " + WeeklyPrizes.challenges[id-115]
    }
    private func name(_ id:Int) -> String {
        id >= 115 ? WeeklyPrizes.titles[id-115] : String(descriptions[WeeklyPrizes.base(id)].prefix { $0 != "." })
    }
    private func pendingPack(_ ids: [Int]?) -> Int? {
        guard let id = ids?.first else { return nil }
        return WeeklyPrizes.pools.firstIndex { $0.contains(WeeklyPrizes.base(id)) }
    }
    private var slots: [Int] {
        (Array(0..<100) + Array(115..<165)).flatMap { i -> [Int] in
            if let index = WeeklyPrizes.alternateIDs.firstIndex(of:i), count(100+index) > 0 {
                return [i,100+index]
            }
            return [i]
        }
    }
    private var packs: [String] { receipts.keys.filter { receipts[$0] == -1 }.sorted() }
    private var book: WeeklyPrizes { WeeklyPrizes(chat:chat) }
    private func count(_ i: Int) -> Int { receipts.values.filter { $0 == i }.count }
    private var total: Int { Set(receipts.values.filter { $0 >= 0 }.map(WeeklyPrizes.base)).count }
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
                    Text(next == WeeklyPrizes.freebieWeek ? "A free pack, on the house. Choose one to open." : "You won a pack. Choose one to open.")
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
                Text("Each card in a pack: Common 60% · Rare 30% · Legendary 10%. 15 cards can show alternate art.")
                    .font(.caption).multilineTextAlignment(.center).foregroundStyle(Palette.softInk)
                if let id = selected {
                    Text(finishes[id] + ((100..<115).contains(id) ? " · Alternate art" : "") + (prizeMovie(id) == nil ? " · Drag to tilt" : (reduce ? "" : " · Animated"))).font(.caption.bold())
                    PrizeDisplay(id:id,finish:finishes[id]).frame(maxWidth:310)
                        .accessibilityLabel(caption(id)).id(id)
                        .transition(.scale(scale:0.65).combined(with:.opacity))
                    let topic = id >= 115 ? (id < 140 ? "Long distance" : "Make plans") : topics[WeeklyPrizes.base(id)]
                    let used = played[String(id), default: 0]
                    let remaining = count(id) - used
                    Text("\(topic) · \(remaining) left").font(.subheadline.bold())
                    if remaining > 0 {
                        Button { send(id) } label: {
                            Label(topic == "Counters" ? "Reply with counter" : "Play in Messages", systemImage:"bubble.left.fill")
                                .font(.headline).padding(12).background(tint,in:Capsule()).foregroundStyle(ink)
                        }.buttonStyle(.plain)
                        Text("Tap Send, then mark it played here. Friends can counter or pass.").font(.caption)
                    }
                    HStack {
                        if remaining > 0 {
                            Button("Mark played") { book.mark(id); played = book.played }
                        }
                        if used > 0 {
                            Button("Undo play") { book.mark(id, undo:true); played = book.played }
                        }
                    }.buttonStyle(.bordered)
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
                                Text(String(format:"%03d",WeeklyPrizes.base(i)+1 - (i >= 115 ? 15 : 0)) + ((100..<115).contains(i) ? "★" : "") + (copies > 1 ? " ×\(copies)" : "")).font(.caption.monospacedDigit())
                            }
                        }.disabled(copies == 0).buttonStyle(.plain)
                        .accessibilityLabel(copies == 0 ? "Card \(i+1), locked" : caption(i) + ", \(copies) copies")
                    }
                }
            }
        }.fontDesign(.rounded).foregroundStyle(Palette.ink).onAppear {
            book.grantFreebie()
            receipts = book.receipts
        }
    }
}

@MainActor
func composePrize(_ id: Int, in conversation: MSConversation?) {
    guard let conversation else { return }
    if let url = prizeMovie(id) {
        conversation.insertAttachment(url, withAlternateFilename:"Weekly-prize.gif", completionHandler:nil)
        return
    }
    guard let data = cardImage(id).pngData() else { return }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("prize-\(id).png")
    do {
        try data.write(to:url,options:.atomic)
        conversation.insertAttachment(url, withAlternateFilename:"Weekly-prize.png", completionHandler:nil)
    } catch { return }
}
#endif
