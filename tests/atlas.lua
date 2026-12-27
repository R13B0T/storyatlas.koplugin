local atlas = dofile("atlas.lua")
local function compare(a,b)
    if not a or not b then return nil end
    return a==b and 0 or (a<b and 1 or -1)
end
local sections = {
    {start=1,finish=5,facts={{name="Rowan",kind="person",note="Arrives at the dock.",target="Dock",target_kind="place",relation="visits",inverse="visited by"}}},
    {start=5,finish=9,facts={{name="Rowan",kind="person",note="Recognises her uncle.",target="Ferryman",target_kind="person",relation="niece of",inverse="uncle of"}}}
}
local function view(p) return atlas.visible(sections,p,compare) end
assert(next(view(4))==nil)
assert(view(5).Dock.links.Rowan=="visited by")
assert(view(8).Ferryman==nil)
assert(view(9).Ferryman.links.Rowan=="uncle of")
assert(#view(5).Rowan.history==1)
assert(next(view(nil))==nil)
local recent = atlas.visible(sections, 9, compare, 5)
assert(recent.Ferryman and not recent.Dock)
assert(#recent.Rowan.history == 1)
assert(next(atlas.visible(sections, 8, compare, 5)) == nil)
