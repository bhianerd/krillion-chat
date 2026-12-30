"""Writes MessagesExtension/CardDeck.swift from Tools/cards.json. Run from the repository root."""
import json
cards = json.load(open('Tools/cards.json'))
tier = ['common', 'rare', 'legendary']
rows = [f"        .init({json.dumps(c['title'], ensure_ascii=False)}, {json.dumps(c['task'], ensure_ascii=False)}, "
        f"pack: {c['pack']}, tier: {tier.index(c['rarity'])}{', reply: true' if c['kind'] == 'reply' else ''})," for c in cards]
open('MessagesExtension/CardDeck.swift', 'w').write('''// Written by Tools/make_deck.py from Tools/cards.json. Edit the JSON, not this file.

/// One card: an everyday favor or plan a friend owes you, or a reply to somebody else's card.
struct Card {
    let title: String
    /// Reads on from "Sam owes you…", or is the whole answer on a reply card.
    let task: String
    let pack: Int
    /// 0 common, 1 rare, 2 legendary.
    let tier: Int
    let reply: Bool

    init(_ title: String, _ task: String, pack: Int, tier: Int, reply: Bool = false) {
        self.title = title; self.task = task; self.pack = pack; self.tier = tier; self.reply = reply
    }

    /// Packs 0 and 1 are for playing apart, 2 and 3 for meeting up.
    var remote: Bool { pack < 2 }

    /// Card #1 is at index 0. The index is what's saved on phones and sent in bubbles, so only add to the end.
    static let deck: [Card] = [
''' + '\n'.join(rows) + '\n    ]\n}\n')
