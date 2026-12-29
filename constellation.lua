local Input = require("ui/widget/container/inputcontainer")
local Screen = require("device").screen
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local Text = require("ui/widget/textwidget")
local Font = require("ui/font")
local BB = require("ffi/blitbuffer")
local UI = require("ui/uimanager")

local Map = Input:extend{ covers_fullscreen = true }

local categories = {
    {kind="person", label="People"}, {kind="place", label="Places"}, {kind="term", label="Terms"},
}

local page_size = 14
local scales = {1, 1.5, 2.25}

function Map:init()
    self.dimen = Geom:new{x=0, y=0, w=Screen:getWidth(), h=Screen:getHeight()}
    self.ges_events = { TapMap = {GestureRange:new{ges="tap", range=self.dimen}} }
    for event, gesture in pairs({MapPan="pan", MapPanRelease="pan_release", MapSwipe="swipe"}) do
        self.ges_events[event] = {GestureRange:new{ges=gesture, range=self.dimen}}
    end
    self.theme = G_reader_settings:readSetting("storyatlas_map_theme") == "light" and "light" or "dark"
    self.colour=G_reader_settings:isTrue("storyatlas_directory_colour")
    self.zoom = 1
    self.enabled = self.enabled or {person=true, place=true, term=true}
    if not self.browse then self:filterLinks() end
end

function Map:filterLinks()
    self.names = {}
    self.counts = {person=0, place=0, term=0}
    for other in pairs(self.nodes[self.name].links) do
        local kind = self.nodes[other].kind
        if self.counts[kind] then
            self.counts[kind] = self.counts[kind]+1
            if self.enabled[kind] then table.insert(self.names, other) end
        end
    end
    table.sort(self.names)
    self.offset = 0
    self.pan_x, self.pan_y = 0, 0
end

local rgb = BB.ColorRGB32
local palettes = {
    dark = {
        tiles={person=rgb(118,68,4,255),place=rgb(0,76,100,255),term=rgb(111,26,80,255)},
        background=rgb(27,36,49,255), text=rgb(247,244,231,255),
        muted=rgb(204,218,223,255), line=rgb(133,152,168,255),
        markers={person=rgb(250,200,119,255), place=rgb(133,221,211,255), term=rgb(229,170,217,255)},
    },
    light = {
        tiles={person=rgb(255,207,80,255),place=rgb(91,215,239,255),term=rgb(248,150,208,255)},
        background=rgb(250,248,241,255), text=rgb(34,43,55,255),
        muted=rgb(66,79,86,255), line=rgb(113,126,132,255),
        markers={person=rgb(150,86,13,255), place=rgb(16,107,105,255), term=rgb(134,60,121,255)},
    },
}

function Map:pages(count,pill,text,refresh)
    local function move(d)
        self.page=math.max(1,math.min(count,self.page+d))
        refresh()
    end
    if count>1 then
        pill("Previous",.19,.942,.3,false,function() move(-1) end)
        pill("Next",.81,.942,.3,false,function() move(1) end)
    end
    text(self.page.." / "..count,.5,.942,15,.28)
end

function Map:paintTo(bb, x, y)
    local palette = palettes[self.theme]
    local sky, paper = palette.background, palette.text
    local outline, mist, colours = palette.line, palette.muted, palette.markers
    if not self.colour then colours={person=paper,place=paper,term=paper} end
    local w, h = self.dimen.w, self.dimen.h
    local floor = math.floor
    local rect = bb.paintRectRGB32 or bb.paintRect
    local rounded = bb.paintRoundedRectRGB32 or bb.paintRoundedRect
    local cx, cy = floor(w/2), floor(h*.49)
    self.targets = {}
    rect(bb,x,y,w,h,sky)

    local function label(value, px, py, size, width, colour, bold, background)
        local t = Text:new{text=value, face=Font:getFace("cfont",size),
            max_width=width, fgcolor=colour, bold=bold}
        local d = t:getSize()
        local left, top = x+floor(px-d.w/2), y+floor(py-d.h/2)
        rect(bb,left-3,top,d.w+6,d.h,background or sky)
        t:paintTo(bb,left,top)
        t:free()
    end
    local function marker(kind, px, py, r, colour)
        px,py = x+floor(px),y+floor(py)
        if kind == "place" then
            rect(bb,px-r,py-r,2*r+1,2*r+1,colour)
        elseif kind == "term" then
            for row=-r,r do
                local half = r-math.abs(row)
                rect(bb,px-half,py+row,2*half+1,1,colour)
            end
        else
            bb:paintCircle(px,py,r,colour)
        end
    end
    if self.browse then
        local function box(px,py,pw,ph,bg)
            local l,t,ww,hh=x+floor((px-pw/2)*w),y+floor((py-ph/2)*h),floor(pw*w),floor(ph*h)
            local r=floor(hh*.32)
            rounded(bb,l,t,ww,hh,bg,r)
            bb:paintBorder(l,t,ww,hh,1,outline,r)
        end
        self.branch=function(_,a,b,c,d,col)
            local mid=floor((a+c)*w/2)
            rect(bb,x+floor(math.min(a,(a+c)/2)*w),y+floor(b*h),floor(math.abs(c-a)*w/2)+2,2,col)
            if b~=d then rect(bb,x+mid,y+floor(math.min(b,d)*h),2,floor(math.abs(b-d)*h)+2,col) end
            rect(bb,x+floor(math.min(c,(a+c)/2)*w),y+floor(d*h),floor(math.abs(c-a)*w/2)+2,2,col)
        end
        self:browse(label,marker,box,palette)
        self.branch=nil
        return
    end
    local count = math.min(page_size,#self.names-self.offset)
    local scale = scales[self.zoom]
    local mid_y = floor(h*.506)
    local centre_x, centre_y = cx+self.pan_x, mid_y+self.pan_y
    local points = {}
    for i=1,count do
        local side = i%2==1 and -1 or 1
        local rows = floor((count+(side==-1 and 1 or 0))/2)
        local row = math.ceil(i/2)
        local v = rows==1 and 0 or (2*row-rows-1)/(rows-1)
        local px = floor(centre_x+side*w*scale*(.23-.07*v*v))
        local py = floor(centre_y+v*h*.25*scale)
        local name = self.names[self.offset+i]
        local kind = self.nodes[name].kind
        points[i] = {x=px,y=py,side=side,name=name,kind=kind}
        local dx,dy = px-centre_x,py-centre_y
        local steps = math.max(math.abs(dx),math.abs(dy),1)
        for step=0,steps do
            local t = step/steps
            local sx,sy = floor(centre_x+dx*t),floor(centre_y+dy*t)
            if sx>=0 and sx<w-2 and sy>h*.20 and sy<h*.80 then
                rect(bb,x+sx,y+sy,2,2,t>.82 and colours[kind] or outline)
            end
        end
    end
    for _,pt in ipairs(points) do
        local px,py = pt.x,pt.y
        if px>=9 and px<w-9 and py>h*.20 and py<h*.80 then
            bb:paintCircle(x+px,y+py,9,outline)
            bb:paintCircle(x+px,y+py,8,sky)
            marker(pt.kind,px,py,5,colours[pt.kind])
            local side = pt.side
            local room = side==-1 and px or w-px
            if room < w*.17 then
                side = -side
                room = w-room
            end
            local width = math.min(w*.29,room-18)
            local label_x = px+side*(width/2+13)
            local fill=self.colour and palette.tiles[pt.kind] or sky
            if self.colour then
                rounded(bb,x+floor(label_x-width/2),y+floor(py-h*.031),floor(width),floor(h*.062),fill,8)
            end
            label(pt.name,label_x,py-h*.013,16,width-8,paper,true,fill)
            label(self.nodes[self.name].links[pt.name],label_x,py+h*.014,13,width-8,paper,false,fill)
            local other = pt.name
            table.insert(self.targets,{left=math.min(px-12,label_x-width/2),right=math.max(px+12,label_x+width/2),
                top=py-h*.024,bottom=py+h*.024,action=function() self.follow(other,self.enabled) end})
        end
    end
    if centre_x>=18 and centre_x<w-18 and centre_y>h*.20 and centre_y<h*.80 then
        bb:paintCircle(x+centre_x,y+centre_y,18,outline)
        bb:paintCircle(x+centre_x,y+centre_y,16,sky)
        marker(self.nodes[self.name].kind,centre_x,centre_y,9,colours[self.nodes[self.name].kind])
        label(self.name,centre_x,centre_y+h*.034,21,w*.28,paper,true)
        table.insert(self.targets,{left=centre_x-w*.12,right=centre_x+w*.12,top=centre_y-18,
            bottom=centre_y+h*.052,action=self.details})
    end
    if count==0 then label("No visible connections",cx,h*.67,18,w*.9,mist) end
    rect(bb,x,y,w,floor(h*.20),sky)
    rect(bb,x,y+floor(h*.80),w,h-floor(h*.80),sky)
    label("Story Atlas",cx,h*.045,26,w*.48,paper,true)
    bb:paintBorder(x+floor(w*.76),y+floor(h*.018),floor(w*.22),floor(h*.055),1,outline,0)
    label(self.theme=="dark" and "Light mode" or "Dark mode",w*.87,h*.046,14,w*.20,paper)
    label(self.scope or "Story so far",cx,h*.09,16,w*.9,mist)
    for i,category in ipairs(categories) do
        local px = w*(i-.5)/3
        local top, height, width = floor(h*.128),floor(h*.06),floor(w*.305)
        local left = floor(px-width/2)
        local on = self.enabled[category.kind]
        local bg = on and (self.colour and palette.tiles[category.kind] or paper) or sky
        local fg = on and (self.colour and paper or sky) or mist
        if on then rect(bb,x+left,y+top,width,height,bg)
        else bb:paintBorder(x+left,y+top,width,height,1,outline,0) end
        marker(category.kind,left+width*.13,top+height/2,6,fg)
        label(category.label.." "..self.counts[category.kind],px+width*.05,top+height/2,15,width*.73,fg,on,bg)
    end

    local total = #self.names
    local status = total==0 and "0 connections" or string.format("%d–%d of %d connections",
        self.offset+1,self.offset+count,total)
    if total<=page_size then status=total.." connection"..(total==1 and "" or "s") end
    if count>0 and count<=2 and scale==1 then
        local history=self.nodes[self.name].history
        local latest=history and history[#history]
        if latest then label(latest.text,cx,h*.736,15,w*.88,mist) end
    end
    label("−",w*.08,h*.84,23,w*.11,self.zoom>1 and paper or outline)
    label("Fit",w*.22,h*.84,16,w*.15,paper)
    label(status,cx,h*.84,14,w*.48,mist)
    label("+",w*.90,h*.84,23,w*.15,self.zoom<#scales and paper or outline)
    rect(bb,x+floor(w*.06),y+floor(h*.88),floor(w*.88),1,outline)
    label("Close",w*.125,h*.94,16,w*.24,paper)
    if total>page_size then
    label("Previous",w*.375,h*.94,16,w*.24,self.offset>0 and paper or outline)
    label("Next",w*.625,h*.94,16,w*.24,self.offset+page_size<total and paper or outline)
    end
    label("Profile",w*.875,h*.94,16,w*.24,paper,true)
end

function Map:onTapMap(_, ges)
    local x,y = ges.pos.x,ges.pos.y
    local w,h = self.dimen.w,self.dimen.h
    if self.browse then
        for _,t in ipairs(self.targets or {}) do
            if x>=t.left and x<=t.right and y>=t.top and y<=t.bottom then t.action();break end
        end
        return true
    end
    if x>=w*.75 and y>=h*.012 and y<h*.08 then
        self.theme = self.theme=="light" and "dark" or "light"
        G_reader_settings:saveSetting("storyatlas_map_theme", self.theme)
        UI:setDirty(self,"full")
        return true
    end
    if y>=h*.12 and y<=h*.196 then
        local category = categories[math.floor(x*3/w)+1]
        if category then
            self.enabled[category.kind] = not self.enabled[category.kind]
            self:filterLinks()
            UI:setDirty(self,"ui")
        end
        return true
    end
    if y>=h*.80 and y<h*.89 then
        local old = scales[self.zoom]
        if x<w*.15 then self.zoom=math.max(1,self.zoom-1)
        elseif x<w*.31 then self.zoom=1
        elseif x>w*.78 then self.zoom=math.min(#scales,self.zoom+1)
        else return true end
        local ratio=scales[self.zoom]/old
        self:moveBy(self.pan_x*(ratio-1), self.pan_y*(ratio-1))
        return true
    end
    if y>h*.89 then
        local index = math.floor(x*4/w)
        if index==0 then UI:close(self)
        elseif index==3 then UI:close(self); self.details()
        elseif index==1 and self.offset>0 then self.offset=self.offset-page_size; UI:setDirty(self,"ui")
        elseif index==2 and self.offset+page_size<#self.names then self.offset=self.offset+page_size; UI:setDirty(self,"ui") end
        return true
    end
    for _,t in ipairs(self.targets or {}) do
        if x>=t.left and x<=t.right and y>h*.20 and y<h*.80 and y>t.top and y<t.bottom then
            UI:close(self)
            t.action()
            return true
        end
    end
    return true
end

function Map:moveBy(dx,dy)
    local extra = scales[self.zoom]-1
    local limit_x,limit_y = self.dimen.w*.52*extra,self.dimen.h*.32*extra
    self.pan_x = math.floor(math.max(-limit_x,math.min(limit_x,self.pan_x+dx)))
    self.pan_y = math.floor(math.max(-limit_y,math.min(limit_y,self.pan_y+dy)))
    UI:setDirty(self,"ui")
end

function Map:onMapPan(_,ges)
    if ges.relative then
        local start_y = ges.pos.y-ges.relative.y
        if start_y>self.dimen.h*.20 and start_y<self.dimen.h*.80 then
            self.drag = ges.relative
        end
    end
    return true
end

function Map:onMapPanRelease()
    if self.drag then self:moveBy(self.drag.x,self.drag.y); self.drag=nil end
    return true
end

function Map:onMapSwipe(_,ges)
    self.drag=nil
    if ges.end_pos and ges.pos.y>self.dimen.h*.20 and ges.pos.y<self.dimen.h*.80 then
        self:moveBy(ges.end_pos.x-ges.pos.x,ges.end_pos.y-ges.pos.y)
    end
    return true
end

return Map
