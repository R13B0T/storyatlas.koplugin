-- Shared full-screen directory, profile and tree. Coordinates are screen fractions.
local UI=require("ui/uimanager")
local function tier(r)
    r=r:lower():gsub(" of$","")
    if r=="father" or r=="mother" or r=="parent" then return 1 end
    if r=="son" or r=="daughter" or r=="child" then return 3 end
    if r=="brother" or r=="sister" or r=="sibling" or r=="spouse" or r=="wife" or r=="husband" then return 2 end
end
local function summary(n)
    local s=n.scan and n.scan[#n.scan]
    if not s or s.text=="Appears in X-Ray." then s=n.history[#n.history] or s end
    if s and s.text~="Appears in X-Ray." then return s.text end
    local links={}
    for name,r in pairs(n.links) do links[#links+1]=r.." · "..name end
    table.sort(links)
    return links[1] or "No summary yet"
end
return function(self,draw,marker,box,p)
    local w,h=self.dimen.w,self.dimen.h
    local function text(s,x,y,size,width,bold,c,bg)
        draw(s,x*w,y*h,size,width*w,c or p.text,bold,bg)
    end
    local function hit(x,y,width,height,fn)
        table.insert(self.targets,{left=(x-width/2)*w,right=(x+width/2)*w,
            top=(y-height/2)*h,bottom=(y+height/2)*h,action=fn})
    end
    local function pill(s,x,y,width,on,fn,kind)
        local tint=on and self.colour and kind and p.tiles[kind]
        local bg=tint or (on and p.text or p.background)
        box(x,y,width,.053,bg)
        text(s,x,y,14,width-.02,true,tint and p.text or (on and p.background or p.text),bg)
        hit(x,y,width,.062,fn)
    end
    local function refresh() UI:setDirty(self,"ui") end
    local function go(n,mode)
        self.name,self.mode,self.page=n,mode or "profile",1
        refresh()
    end
    local n=self.nodes[self.name]
    text(n and self.name or self.scope,.50,.052,24,.65,true)
    pill("Close",.90,.05,.17,false,function() UI:close(self) end)
    pill(self.theme=="dark" and "Light" or "Dark",.10,.05,.17,false,function()
        self.theme=self.theme=="dark" and "light" or "dark"
        G_reader_settings:saveSetting("storyatlas_map_theme",self.theme)
        UI:setDirty(self,"full")
    end)
    local rows={}
    if not n then
        for i,pair in ipairs({{"person","People"},{"place","Places"},{"term","Terms"}}) do
            local k=pair[1]
            pill(pair[2],(i-.5)/3,.134,.30,self.enabled[k],function()
                self.enabled[k]=not self.enabled[k]; go(nil,"directory")
            end,k)
        end
        local query=self.query or ""
        pill(query=="" and "Search" or query.."  ×",.25,.211,.44,false,function()
            if query~="" then self.query=nil; go(nil,"directory"); return end
            local dialog
            dialog=require("ui/widget/inputdialog"):new{title="Search Story Atlas",buttons={{
                {text="Cancel",callback=function() UI:close(dialog) end},
                {text="Find",is_enter_default=true,callback=function()
                    self.raw=dialog:getInputText(); self.query=self.raw:lower():gsub("’","'"):match("^%s*(.-)%s*$"); UI:close(dialog); go(nil,"directory")
                end}}}}
            UI:show(dialog); dialog:onShowKeyboard()
        end)
        pill(self.cols==1 and "List" or self.cols.." columns",.62,.211,.25,false,function()
            self.cols=self.cols%3+1; G_reader_settings:saveSetting("storyatlas_layout",self.cols);go(nil,"directory")
        end)
        pill(self.colour and "Colour" or "Mono",.864,.211,.20,self.colour,function()
            self.colour=not self.colour;G_reader_settings:saveSetting("storyatlas_directory_colour",self.colour);refresh()
        end)
        for name,v in pairs(self.nodes) do
            local matches=name:lower():find(query,1,true)
            for alias in pairs(v.aliases or {}) do if alias:find(query,1,true) then matches=true end end
            if self.enabled[v.kind] and matches then
                rows[#rows+1]={name,v.review and "Review names" or summary(v),v.kind}
            end
        end
        table.sort(rows,function(a,b) return a[1]:lower()<b[1]:lower() end)
    else
        pill("Directory",.13,.135,.23,false,function() go(nil,"directory") end)
        pill("Profile",.38,.135,.22,self.mode=="profile",function() go(self.name) end)
        pill("Map",.62,.135,.21,false,function() UI:close(self); self.follow(self.name) end)
        pill("Family",.87,.135,.23,self.mode=="tree",function() go(self.name,"tree") end)
        for name,r in pairs(n.links) do
            rows[#rows+1]={name,r,self.nodes[name].kind}
        end
        table.sort(rows,function(a,b) return a[1]<b[1] end)
        if self.mode=="tree" then
            local groups={{},{},{}}
            for _,r in ipairs(rows) do
                local t=tier(r[2])
                if t then table.insert(groups[t],r) end
            end
            local pages=1
            for j,g in ipairs(groups) do
                pages=math.max(pages,math.ceil(#g/2))
                local y=.29+(j-1)*.23
                local start=(self.page-1)*2+1
                for idx=start,math.min(start+1,#g) do
                    local r=g[idx]
                    local x=idx==start and .18 or .82
                    self:branch(.5,.52,x,y,p.line)
                    pill(r[1],x,y,.30,false,function() go(r[1],"tree") end)
                    text(r[2],x,y+.05,13,.30)
                end
            end
            pill(self.name,.5,.52,.30,true,function() go(self.name) end)
            text("Parents",.5,.212,14,.5,true)
            text("Children",.5,.85,14,.5,true)
            if #groups[1]+#groups[2]+#groups[3]==0 then text("No family links revealed",.5,.37,16,.85) end
            self:pages(pages,pill,text,refresh)
            return
        end
        local story=summary(n)
        local names={}
        for _,alias in pairs(n.names or {}) do names[#names+1]=alias end
        table.sort(names)
        text(#names>0 and table.concat(names," · ") or "Overview · tap to read",.36,.211,14,.66,true,p.muted)
        pill(n.review and "Review names" or "Aliases",.845,.211,.27,n.review~=nil,self.aliases)
        -- Wrap by words and show full text on tap.
        local lines={""}
        for word in story:gmatch("%S+") do
            if #lines[#lines]+#word>36 and lines[#lines]~="" then lines[#lines+1]="" end
            lines[#lines]=lines[#lines].." "..word
        end
        for j=1,math.min(#lines,3) do
            text(lines[j]..(j==3 and #lines>3 and "…" or ""),.5,.22+j*.039,16,.92)
        end
        hit(.5,.28,.96,.17,function() self.read({text=story..(#names>0 and ("\n\nAlso known as "..table.concat(names,", ")) or "")}) end)
        pill("Connections",.26,.405,.44,not self.arc,function() self.arc=false;self.page=1;refresh() end)
        pill("Story arc",.74,.405,.44,self.arc,function() self.arc=true;self.page=1;refresh() end)
        if self.arc then
            rows={}
            local seen={}
            local function append(history,source)
                for i=#history,1,-1 do
                    local f=history[i]
                    local s=f.change or f.text
                    if not seen[s] then rows[#rows+1]={f.page and ("X-Ray · p. "..f.page) or source,s,n.kind,f};seen[s]=true end
                end
            end
            if n.scan then append(n.scan,"X-Ray") end
            append(n.history,n.fromScan and "X-Ray" or "Passage")
        end
    end
    local cols=n and 1 or self.cols
    local per=(n and 4 or 6)*cols
    local start=(self.page-1)*per
    for j=0,math.min(per,#rows-start)-1 do
        local r=rows[start+j+1]
        local x=(j%cols+.5)/cols
        local y=(n and .505 or .305)+math.floor(j/cols)*.103
        local width=.94/cols
        local title=r[1]
        if not self.colour and not n then title=title.." · "..r[3] end
        local bg=self.colour and p.tiles[r[3]] or p.background
        if self.colour then box(x,y,width,.094,bg) end
        marker(r[3],x*w,(y-.033)*h,math.max(5,math.floor(w*.008)),p.text)
        text(title,x,y-.005,17,width-.022,true,p.text,bg)
        text(r[2],x,y+.031,13,width-.022,false,self.colour and p.text or p.muted,bg)
        hit(x,y,width,.10,function()
            if r[4] then self.read({source=r[4].source,text=r[4].change and r[4].change.."\n\n"..r[4].text or r[4].text}) else self.arc=false;go(r[1]) end
        end)
    end
    if #rows==0 then
        text("No matching entries",.5,.56,17,.9)
        if not n and self.query and self.query~="" then
            pill("Find in read pages",.5,.65,.68,true,function() self.recover(self.raw) end)
        end
    end
    self:pages(math.max(1,math.ceil(#rows/per)),pill,text,refresh)
end
