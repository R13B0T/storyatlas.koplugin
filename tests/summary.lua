local I,S=dofile("identity.lua"),dofile("scan.lua")
local text="An older demon archivist who hides from threats and serves as an uneasy companion and informant to Child."
local book={characters={{name="Belog",states={{chapter_index=1,description="An archivist."},
    {chapter_index=2,description=text}}},{name="Child",states={{chapter_index=3,description="Later detail"}}}}}
local function view(p)
    local nodes=I.combine({},S.read(book,{{page=1},{page=11},{page=21}},30,p,1))
    S.repair(nodes)
    return nodes
end
assert(not view(10).Child)
local v=view(20)
assert(v.Belog.links.Child=="companion" and v.Child.links.Belog=="companion & informant")
assert(not v.Child.history[1].text:find("Later detail"))
assert(view(30).Child.history[1].text=="Later detail")
assert(not view(10).Child)
local function person(t) return {kind="person",links={},history={{text=t}}} end
local a=I.combine({Bethany=person("Lady Bethany is a woman."),["Lady Bethany"]=person("A lady."),
    Jim=person("A man."),["Jim Dasher"]=person("A man."),["Jim Green"]=person("Another man.")},{})
assert(I.find(a,"Bethany")=="Lady Bethany" and not a.Bethany)
assert(a.Jim.review["Jim Dasher"] and a.Jim.review["Jim Green"])
local b={Belog=person(text),["The Child"]=person("A character.")}
S.repair(b)
assert(not b.Child and b.Belog.links["The Child"])
local c={Belog=person("Belog is not a friend of Alice.")}
S.repair(c)
assert(not c.Alice)
print("summary checks passed")
