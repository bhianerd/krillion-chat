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
