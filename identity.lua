local I={}
function I.key(name)
    return (name:gsub("’","'"):gsub("‘","'"):gsub("%s+"," "):gsub("^ ",""):gsub(" $",""):lower())
end
local function ordered(t)
    local a={}
    for k in pairs(t) do a[#a+1]=k end
    table.sort(a)
    return a
end
function I.find(nodes,s)
    local k=I.key(s)
    for name,v in pairs(nodes) do
        if I.key(name)==k or (v.aliases and v.aliases[k]) then return name end
    end
end
local function quality(s)
    if not s then return 0 end
    s=s:lower()
    if s=="connected" or s=="related" then return 1 end
    if s=="parent" or s=="child" or s=="sibling" then return 2 end
    return 3
end
-- Resolve names only after both sources have been restricted to this range.
function I.combine(localData,scan,manual)
    local parent,preferred,claims={},{},{}
    local function root(k)
        if parent[k] and parent[k]~=k then parent[k]=root(parent[k]) end
        return parent[k] or k
    end
    local function join(a,b)
        a,b=root(a),root(b)
        if a~=b then parent[b]=a end
    end
    local all={}
    for _,source in ipairs({localData,scan}) do
        for _,name in ipairs(ordered(source)) do
            local v=source[name]
            local k=I.key(name)
            all[#all+1]={name=name,k=k,v=v,scan=source==scan}
            preferred[k]=preferred[k] or name
            for alias in pairs(v.aliases or {}) do
                local a=I.key(alias)
                if a~=k then
                    if claims[a]==nil then claims[a]=k
                    elseif claims[a]~=k then claims[a]=false end
                end
            end
        end
    end
    -- A named alias in an unlocked biography can resolve an otherwise
    -- undated alias. Only accept a full, explicit identity statement.
    for _,row in ipairs(all) do
        if row.v.kind=="person" then
            for _,f in ipairs(row.v.history) do
                local text=I.key(f.text)
                local subject=row.k:gsub("(%W)","%%%1")
                local a=text:match("^"..subject..", known as ([%a %-]+)[%.,]")
                    or text:match("^"..subject.." is also known as ([%a %-]+)[%.,]")
                if a and preferred[a] and a~=row.k then
                    if claims[a]==nil then claims[a]=row.k
                    elseif claims[a]~=row.k then claims[a]=false end
                end
            end
        end
    end
    -- A bare name and a title are candidates, not proof. Merge only
    -- when the short profile explicitly introduces the titled name.
    local candidates={}
    local titles={lady=true,lord=true,duke=true,duchess=true,king=true,queen=true,
        captain=true,earl=true,prince=true,princess=true,sir=true}
    local people={}
    for _,row in ipairs(all) do if row.v.kind=="person" then people[row.k]=true end end
    for k in pairs(people) do
        local title,rest=k:match("^(%a+) (.+)$")
        local base=titles[title] and rest or k
        local short=base:match("^([^,]+), ") or base:match("^(%a+) ") or base
        if short~=k and people[short] then
            candidates[short]=candidates[short] or {}
            candidates[short][k]=true
        end
    end
    for _,row in ipairs(all) do
        local options=candidates[row.k]
        if options and claims[row.k]==nil then
            local key=next(options)
            if not next(options,key) then
                for _,f in ipairs(row.v.history) do
                    local text=I.key(f.text)
                    if text:sub(1,#key+4)==key.." is " or text:sub(1,#key+5)==key.." was " then
                        claims[row.k]=key
                    end
                end
            end
        end
    end
    for _,a in ipairs(ordered(claims)) do
        if claims[a] then join(claims[a],a) end
    end
    for _,group in ipairs(manual or {}) do
        local k=I.key(group[1])
        if preferred[k] then
            for _,n in ipairs(group) do if preferred[I.key(n)] then join(k,I.key(n)) end end
        end
    end
    local out,seen={},{}
    local function canonical(k) return preferred[root(k)] end
    for _,row in ipairs(all) do
        local name=canonical(row.k)
        local v=row.v
        local n=out[name] or {kind=v.kind,links={},history={},aliases={},names={}}
        out[name]=n
        n.aliases[row.k]=true
        if row.k~=root(row.k) then n.names[row.k]=row.name end
        local dest=n.history
        if row.scan then n.scan=n.scan or {}; dest=n.scan end
        seen[dest]=seen[dest] or {}
        for _,f in ipairs(v.history) do
            if not seen[dest][f.text] then
                dest[#dest+1]=f
                seen[dest][f.text]=true
            end
        end
        for other,r in pairs(v.links) do
            local target=canonical(I.key(other))
            if target and target~=name and quality(r)>quality(n.links[target]) then n.links[target]=r end
        end
    end
    for a,k in pairs(claims) do
        if k then
            local n=out[canonical(k)]
            n.aliases[a]=true
            if not n.names[a] and a~=root(k) then n.names[a]=a end
        end
    end
    for short,options in pairs(candidates) do
        for candidate in pairs(options) do
            local a,b=canonical(short),canonical(candidate)
            if a~=b then
                for _,pair in ipairs({{a,b},{b,a}}) do
                    local n=out[pair[1]]
                    n.review=n.review or {}
                    n.review[pair[2]]=true
                end
            end
        end
    end
    for _,n in pairs(out) do
        if n.scan then
            table.sort(n.scan,function(a,b) return a.page<b.page end)
            if #n.history==0 then n.history=n.scan;n.scan=nil;n.fromScan=true end
        end
    end
    return out
end
return I
