-- Read only the loaded X-Ray book. Never execute a sidecar or change its tables.
local Scan = {}
local function str(s) return type(s)=="string" and s:match("%S") and s or nil end
local function list(t) return type(t)=="table" and t or {} end

-- Chapter-only snapshots may describe the entire chapter. Wait for its end.
local function position(g,toc,last)
    if type(g)~="table" then return end
    local i=tonumber(g.chapter_index)
    local start=i and toc[i] and tonumber(toc[i].page)
    if not start or start<1 then return end
    local stop=toc[i+1] and tonumber(toc[i+1].page) or last+1
    if stop<=start or stop>last+1 then return end
    local pct=tonumber(g.chapter_pct)
    local hint=tonumber(g.page_hint or g.page)
    local at=stop-1
    if pct and pct>=0 and pct<=1 then
        at=math.min(at,start+math.floor(pct*(stop-start)))
    end
    if hint and g.ch_start_page==start and g.ch_end_page==stop-1 then
        at=math.max(at,hint)
    end
    return at
end

function Scan.read(book,toc,last,limit,first)
    local nodes,entries,aliases={},{},{}
    local function allowed(g)
        local p=position(g,toc,last)
        if p and p<=limit then return p end
    end
    local function alias(s,name)
        local k=s:lower()
        if aliases[k]==nil then aliases[k]=name
        elseif aliases[k]~=name then aliases[k]=false end
    end
    for field,kind in pairs({characters="person",locations="place",terms="term"}) do
        for _,e in ipairs(list(book[field])) do
            if type(e)=="table" and str(e.name) and (not e.visible_from or allowed(e.visible_from)) then
                local history={}
                for index,s in ipairs(list(e.states)) do
                    local p=allowed(s)
                    if p and p>=first and (str(s.description) or str(s.change)) then
                        table.insert(history,{text=str(s.description) or s.change,page=p,index=index,change=str(s.change)})
                    end
                end
                table.sort(history,function(a,b) return a.page<b.page or (a.page==b.page and a.index<b.index) end)
                local gate=allowed(e.visible_from)
                -- A mutable base biography can contain later events.
                if #history==0 and gate and gate>=first then
                    history[1]={page=gate,text="Appears in X-Ray."}
                end
                if #history>0 then
                    nodes[e.name]={kind=kind,history=history,links={},aliases={}}
                    entries[e.name]=e
                    alias(e.name,e.name)
                    for _,a in ipairs(list(e.aliases)) do
                        if str(a) and allowed(list(e.alias_visible_from)[a:lower()]) then alias(a,e.name);nodes[e.name].aliases[a:lower()]=true end
                    end
                end
            end
        end
    end
    for a,n in pairs(aliases) do if n then nodes[n].aliases[a]=true end end
    local inverse={father="child",mother="child",parent="child",child="parent",son="parent",
        daughter="parent",brother="sibling",sister="sibling",sibling="sibling",friend="friend",spouse="spouse"}
    for name,e in pairs(entries) do
        for _,l in ipairs(list(e.links)) do
            local p=type(l)=="table" and allowed(l.visible_from)
            local target=p and str(l.name) and (nodes[l.name] and l.name or aliases[l.name:lower()])
            if target and target~=name and p>=first then
                local r=str(l.relation) or "connected"
                nodes[name].links[target]=r
                nodes[target].links[name]=nodes[target].links[name] or inverse[r:lower()] or "connected"
            end
        end
    end
    return nodes
end

-- Every read rebuilds these links from the already filtered snapshots.
-- Each pair describes the target from the source's perspective, then the reverse.
local roles={
    {"companion and informant to","companion","companion & informant"},
    {"informant to","recipient","informant"},
    {"companion to","companion","companion"},
    {"companion of","companion","companion"},
    {"childhood friend of","childhood friend","childhood friend"},
    {"friend of","friend","friend"},
    {"brother of","sibling","brother"},
    {"sister of","sibling","sister"},
    {"mother of","child","mother"},
    {"father of","child","father"},
    {"son of","parent","son"},
    {"daughter of","parent","daughter"},
    {"mentor to","student","mentor"},
    {"apprentice to","mentor","apprentice"},
}
local function reconcile(nodes,byname)
    local pending={}
    local function inspect(name,text)
        if not str(text) then return end
        text=text:gsub("%s+"," "):gsub("’","'")
        local lower=text:lower()
        local first=lower:match("^[%a]+")
        if lower:find("%f[%a]not%f[%A]") or lower:find("%f[%a]never%f[%A]") or
           lower:find("%f[%a]possibly%f[%A]") or lower:find("%f[%a]former%f[%A]") then return end
        for _,r in ipairs(roles) do
            local i,j=lower:find("%f[%a]"..r[1].." ")
            if i then
                local prefix=lower:sub(1,i-1)
                local subject=prefix:match("^(.-) is ") or prefix:match("^(.-) serves as ")
                if subject and byname[subject]~=name and not (prefix:find(" and serves as ",1,true) and (first=="an" or first=="a")) then return end
                if not subject and first~="a" and first~="an" and first~="the" and i~=1 then return end
                if prefix:find("[%.!?]") or prefix:find(" who is ") then return end
                local target=text:sub(j+1):match("^([%u][%a' %-]*)")
                if not target then return end
                target=target:gsub("%s+$","")
                local key=target:lower()
                local other=byname[key] or byname["the "..key]
                if not other then
                    -- Only create a reference for a proper name, never copy a
                    -- hidden biography, aliases or later relationships.
                    for word in target:gmatch("%S+") do
                        if not word:match("^%u") then return end
                    end
                    if #target>60 or nodes[target] then return end
                    other=target
                end
                if other~=name then pending[#pending+1]={name,other,r,text} end
                return
            end
        end
    end
    for name,v in pairs(nodes) do
        if v.kind=="person" then
            for _,facts in ipairs({v.history,v.scan or {}}) do
                for _,f in ipairs(facts) do inspect(name,f.text);inspect(name,f.change) end
            end
        end
    end
    for _,item in ipairs(pending) do
        local src,dst,r,text=item[1],item[2],item[3],item[4]
        if not nodes[dst] then
            nodes[dst]={kind="person",links={},aliases={},names={},
                history={{text="Mentioned in "..src.."’s summary. "..text}}}
        end
        local function set(a,b,label)
            local links=nodes[a].links
            if not links[b] or links[b]=="connected" or links[b]=="related" then links[b]=label end
        end
        set(src,dst,r[2]);set(dst,src,r[3])
    end
end

-- Only repair an explicit, named parent in a visible snapshot. Do not
-- resolve "his father", an ambiguous title, or an unrelated nearby name.
function Scan.repair(nodes)
    local byname={}
    for name,v in pairs(nodes) do
        if v.kind=="person" then
            byname[name:lower()]=name
            for alias in pairs(v.aliases or {}) do byname[alias]=name end
        end
    end
    reconcile(nodes,byname)
    for child,v in pairs(nodes) do
        if v.kind=="person" then
            local subject=child:lower():gsub("(%W)","%%%1")
            local function inspect(f)
                local s=(str(f.evidence) or f.text):lower():gsub("’","'")
                local parent=s:match("^"..subject.." is ([%a %-]+)'s son%f[%A]")
                    or s:match("^"..subject.." is one of ([%a %.%-]+)'s sons%f[%A]")
                    or s:match("^"..subject.." is the son of ([%a %-]+)[%.,]")
                    or s:match("^"..subject.."'s father is ([%a %-]+)[%.,]")
                local name=parent and byname[parent]
                if not name or name==child then return end
                local r=v.links[name]
                if r and r~="connected" and r~="parent" then return end
                local father=s:find("'s father is ",1,true) or parent:match("^duke ") or parent:match("^king ")
                v.links[name]=father and "father" or "parent"
                local back=nodes[name].links
                if not back[child] or back[child]=="connected" or back[child]=="child" then
                    back[child]=s:find(" son",1,true) and "son" or "child"
                end
            end
            for _,f in ipairs(v.history) do inspect(f) end
            for _,f in ipairs(v.scan or {}) do inspect(f) end
        end
    end
end
return Scan
