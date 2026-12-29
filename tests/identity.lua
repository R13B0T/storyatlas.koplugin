local I=dofile("identity.lua")
local S=dofile("scan.lua")
local function person(links,text)
    return {kind="person",history={{text=text or "Note"}},links=links or {}}
end
local nodes={
 ["the Duke"]=person(),["The Duke"]=person(),
 ["Lair’ss"]=person(),["Lair'ss"]=person(),
 James=person({Jim="connected",Martin="friend"}),
 Jim=person({Martin="connected",James="connected"}),
 ["Jim Dasher"]=person({Brendan="brother"}),
 Martin=person({James="friend",Jim="connected",["Jim Dasher"]="connected"}),
 Brendan=person({["Jim Dasher"]="brother"})}
local a=I.combine(nodes,{},{{"Jim Dasher","Jim","James"}})
assert(a["The Duke"] and not a["the Duke"] and not a["Lair’ss"])
assert(I.find(a," jim ")=="Jim Dasher" and not a.James and not a.Jim)
assert(a.Martin.links["Jim Dasher"]=="friend" and not a.Martin.links.Jim)
assert(a["Jim Dasher"].links.Brendan=="brother" and not a["Jim Dasher"].links["Jim Dasher"])
assert(I.combine(nodes,{}).Jim)
local gate={chapter_index=1}
local book={characters={{name="Jim Dasher",visible_from=gate,aliases={"James","Jim"},
  alias_visible_from={james=gate,jim={chapter_index=2}}},
  {name="Jim",visible_from=gate},{name="Pug",visible_from=gate,states={{chapter_index=2,description="Hidden"}}}}}
local function view(p) return I.combine(nodes,S.read(book,{{page=1},{page=11}},20,p,1)) end
assert(view(10).Jim and not view(10).James and not view(20).Jim)
assert(view(10).Pug.history[1].text~="Hidden" and not view(9).Pug)
local b=I.combine({Henry=person(),Martin=person({},"Martin is Henry’s son.")},{})
S.repair(b)
assert(b.Martin.links.Henry=="parent" and b.Henry.links.Martin=="son")
print("identity checks passed")
