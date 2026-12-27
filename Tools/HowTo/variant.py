import sys
p = "MessagesExtension/MessagesViewController.swift"
s = open(p).read()
a = "self?.sendCard(play, used: used) }"
b = "        layout.image = picture\n        layout.caption = play.headline"
assert s.count(a) == 1 and s.count(b) == 1
v = sys.argv[1]
if v == "delay":
    s = s.replace(a, "DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { self?.sendCard(play, used: used) } }")
if v == "jpeg":
    s = s.replace(b, b.replace("= picture", "= picture.flatMap { $0.jpegData(compressionQuality: 0.9) }.flatMap(UIImage.init(data:))"))
open(p, "w").write(s)
