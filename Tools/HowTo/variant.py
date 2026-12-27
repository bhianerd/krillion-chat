# Mia: as shipped. Bea: waits for the name box to go away first. Cal: moves the sheet only once sent.
p = "MessagesExtension/MessagesViewController.swift"
s = open(p).read()
a = "self?.sendCard(play, used: used) }"
b = """        model.showCard(play)
        requestPresentationStyle(.compact)"""
assert s.count(a) == 1 and s.count(b) == 1
s = s.replace(a, "DispatchQueue.main.asyncAfter(deadline: .now() + (play.to == \"Bea\" ? 0.8 : 0)) { self?.sendCard(play, used: used) } }")
s = s.replace(b, """        model.showCard(play)
        DispatchQueue.main.asyncAfter(deadline: .now() + (play.to == "Cal" ? 1.5 : 0)) { [weak self] in self?.requestPresentationStyle(.compact) }""")
s = s.replace('testLog.notice("card picture=', 'testLog.notice("card picture to=\\(play.to, privacy: .public) ')
open(p, "w").write(s)

# The simulator's chat gets a new key after a restart, so log it and pin it to keep the cards.
p = "MessagesExtension/Club.swift"
s = open(p).read()
a = "static func key(local: UUID, remote: [UUID]) -> String {"
assert s.count(a) == 1
s = s.replace(a, a + """
        testLog.notice("card send ids local=\\(local.uuidString.prefix(8), privacy: .public) remote=\\(remote.map { String($0.uuidString.prefix(8)) }.joined(separator: "+"), privacy: .public)")
        if true { return "pinned" }""")
s = s.replace("        ([local] + remote).map", "        return ([local] + remote).map")
s = "import os\n" + s
open(p, "w").write(s)
