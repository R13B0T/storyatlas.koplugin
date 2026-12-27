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

function Map:init()
    self.dimen = Geom:new{x=0, y=0, w=Screen:getWidth(), h=Screen:getHeight()}
    self.ges_events = { TapMap = {GestureRange:new{ges="tap", range=self.dimen}} }
    self.enabled = self.enabled or {person=true, place=true, term=true}
    self:filterLinks()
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
end

local sky = BB.ColorRGB32(27, 36, 49, 255)
local outline = BB.ColorRGB32(133, 152, 168, 255)
local paper = BB.ColorRGB32(247, 244, 231, 255)
local mist = BB.ColorRGB32(204, 218, 223, 255)
local amber = BB.ColorRGB32(250, 200, 119, 255)
local teal = BB.ColorRGB32(133, 221, 211, 255)

function Map:paintTo(bb, x, y)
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
    local colours = {person=amber, place=teal, term=BB.ColorRGB32(229,170,217,255)}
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
    label("Story Atlas",cx,h*.045,26,w*.9,paper,true)
    label(self.scope or "Story so far",cx,h*.09,16,w*.9,mist)
    for i,category in ipairs(categories) do
        local px = w*(i-.5)/3
        local top, height, width = floor(h*.128),floor(h*.06),floor(w*.305)
        local left = floor(px-width/2)
        local on = self.enabled[category.kind]
        local bg = on and paper or sky
        local fg = on and sky or mist
        if on then rounded(bb,x+left,y+top,width,height,bg,10)
        else bb:paintBorder(x+left,y+top,width,height,1,outline,10) end
        marker(category.kind,left+width*.13,top+height/2,6,fg)
        label(category.label.." "..self.counts[category.kind],px+width*.05,top+height/2,15,width*.73,fg,on,bg)
    end

    local count = math.min(4,#self.names-self.offset)
    for i=1,count do
        local other = self.names[self.offset+i]
        local upper = i<=2
        local single = count==1 or (count==3 and i==3)
        local px = single and cx or floor(w*(i%2==1 and .25 or .75))
        local py = floor(h*(upper and .37 or .68))
        local dx, dy = px-cx, py-cy
        local steps = math.max(math.abs(dx),math.abs(dy))
        -- Taper the radial stroke into the outer ring. The final quarter
        -- echoes the destination marker without colouring the text.
        local kind = self.nodes[other].kind
        for step=0,steps do
            local t = step/steps
            local weight = t < .25 and 3 or 2
            local ink = t > .76 and colours[kind] or outline
            rect(bb,x+cx+floor(dx*t+.5),y+cy+floor(dy*t+.5),weight,weight,ink)
        end
        local direction = upper and -1 or 1
        bb:paintCircle(x+px,y+py,15,outline)
        bb:paintCircle(x+px,y+py,14,sky)
        marker(kind,px,py,8,colours[kind])
        label(other,px,py+direction*h*.041,20,w*.46,paper,true)
        label(self.nodes[self.name].links[other],px,py+direction*h*.08,14,w*.46,mist)
        table.insert(self.targets,{x=px,top=py-h*(upper and .11 or .03),
            bottom=py+h*(upper and .03 or .11),action=function() self.follow(other,self.enabled) end})
    end
    local radius = math.max(18,floor(math.min(w,h)*.03))
    bb:paintCircle(x+cx,y+cy,radius,outline)
    bb:paintCircle(x+cx,y+cy,radius-2,sky)
    marker(self.nodes[self.name].kind,cx,cy,floor(radius*.50),colours[self.nodes[self.name].kind])
    label(self.name,cx,cy+h*.057,24,w*.78,paper,true)
    table.insert(self.targets,{x=cx,top=cy-radius,bottom=cy+h*.09,action=self.details})
    if count==0 then label("No visible connections",cx,h*.71,18,w*.9,mist) end
    local total = #self.names
    local status = total==0 and "0 connections" or string.format("%d–%d of %d connections",
        self.offset+1,self.offset+count,total)
    label(status,cx,h*.84,15,w*.9,mist)
    rect(bb,x+floor(w*.06),y+floor(h*.88),floor(w*.88),1,outline)
    label("Close",w*.125,h*.94,16,w*.24,paper)
    label("Previous",w*.375,h*.94,16,w*.24,self.offset>0 and paper or outline)
    label("Next",w*.625,h*.94,16,w*.24,self.offset+4<total and paper or outline)
    label("Card",w*.875,h*.94,16,w*.24,paper,true)
end

function Map:onTapMap(_, ges)
    local x,y = ges.pos.x,ges.pos.y
    local w,h = self.dimen.w,self.dimen.h
    if y>=h*.12 and y<=h*.196 then
        local category = categories[math.floor(x*3/w)+1]
        if category then
            self.enabled[category.kind] = not self.enabled[category.kind]
            self:filterLinks()
            UI:setDirty(self,"ui")
        end
        return true
    end
    if y>h*.89 then
        local index = math.floor(x*4/w)
        if index==0 then UI:close(self)
        elseif index==3 then UI:close(self); self.details()
        elseif index==1 and self.offset>0 then self.offset=self.offset-4; UI:setDirty(self,"ui")
        elseif index==2 and self.offset+4<#self.names then self.offset=self.offset+4; UI:setDirty(self,"ui") end
        return true
    end
    for _,t in ipairs(self.targets or {}) do
        if math.abs(x-t.x)<self.dimen.w*.22 and y>t.top and y<t.bottom then
            UI:close(self)
            t.action()
            return true
        end
    end
    return true
end

return Map
