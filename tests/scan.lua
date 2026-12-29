local scan=dofile("scan.lua")
local toc={{page=1},{page=11},{page=21}}
local a={chapter_index=1}
local b={chapter_index=2,chapter_pct=.5}
local future={chapter_index=3}
local book={characters={
 {name="Martin",visible_from=a,description="Future reveal",aliases={"M","Mystery"},
 alias_visible_from={m=a,mystery=future},
 states={{chapter_index=1,description="Martin is one of Duke Harry’s sons and brother to Brendan."},
 {chapter_index=3,description="Future reveal"}},
 links={{name="Brendan",relation="brother",visible_from=a},{name="Bethany",relation="friend",visible_from=b},
 {name="Secret",relation="enemy",visible_from=future},"Secret"}},
 {name="Brendan",visible_from=a},{name="Duke Harry",visible_from=a},
 {name="Bethany",visible_from=b},{name="Secret",visible_from=future},{name="Unknown"}},
 locations={{name="Keep",visible_from=a}},terms={{name="Guard",visible_from=a}}}
local function view(p,first)
 local nodes=dofile("identity.lua").combine({},scan.read(book,toc,30,p,first or 1))
 scan.repair(nodes)
 return nodes
end
assert(not next(view(9)))
local v=view(15)
assert(v.Martin.links["Duke Harry"]=="father" and v["Duke Harry"].links.Martin=="son")
assert(v.Martin.links.Brendan=="brother" and not v.Martin.links.Bethany)
assert(v.Martin.aliases.m and not v.Martin.aliases.mystery)
assert(#v.Martin.history==1 and not v.Secret and not v.Unknown)
assert(v.Keep.kind=="place" and v.Guard.kind=="term")
assert(view(16).Bethany.links.Martin=="friend")
assert(not view(16,11).Martin)
assert(view(30).Secret and not view(10).Secret)
assert(not book.characters[3].links)
print("scan checks passed")
