local Input = require("ui/widget/container/inputcontainer")
local Screen = require("device").screen
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local Text = require("ui/widget/textwidget")
local Font = require("ui/font")
local BB = require("ffi/blitbuffer")
local UI = require("ui/uimanager")

local Map = Input:extend{ covers_fullscreen = true }

function Map:init()
    self.dimen = Geom:new{x=0, y=0, w=Screen:getWidth(), h=Screen:getHeight()}
    self.ges_events = { TapMap = {GestureRange:new{ges="tap", range=self.dimen}} }
    self.names = {}
    for other in pairs(self.nodes[self.name].links) do table.insert(self.names, other) end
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
    local cx, cy = floor(w/2), floor(h*.49)
    self.targets = {}
    bb:paintRect(x,y,w,h,sky)

    local function label(value, px, py, size, width, colour, bold)
        local t = Text:new{text=value, face=Font:getFace("cfont",size),
            max_width=width, fgcolor=colour, bold=bold}
        local d = t:getSize()
        local left, top = x+floor(px-d.w/2), y+floor(py-d.h/2)
        bb:paintRect(left-3,top,d.w+6,d.h,sky)
        t:paintTo(bb,left,top)
        t:free()
    end
    local function marker(name, px, py, radius)
        if self.nodes[name].kind == "place" then
            bb:paintRoundedRect(x+px-radius,y+py-radius,2*radius,2*radius,teal,3)
        else
            bb:paintCircle(x+px,y+py,radius,amber)
        end
    end
    label("Story Atlas",cx,h*.055,26,w*.9,paper,true)
    label(self.scope or "Story so far",cx,h*.105,16,w*.9,mist)
    bb:paintRect(x+floor(w*.08),y+floor(h*.145),floor(w*.84),1,outline)

    local count = math.min(4,#self.names-self.offset)
    for i=1,count do
        local other = self.names[self.offset+i]
        local upper = i<=2
        local single = count==1 or (count==3 and i==3)
        local px = single and cx or floor(w*(i%2==1 and .25 or .75))
        local py = floor(h*(upper and .33 or .68))
        local dx, dy = px-cx, py-cy
        local steps = math.max(math.abs(dx),math.abs(dy))
        for step=0,steps do
            bb:paintRect(x+cx+floor(dx*step/steps+.5),y+cy+floor(dy*step/steps+.5),2,2,outline)
        end
        local direction = upper and -1 or 1
        marker(other,px,py,9)
        label(other,px,py+direction*h*.041,20,w*.46,paper,true)
        label(self.nodes[self.name].links[other],px,py+direction*h*.08,14,w*.46,mist)
        table.insert(self.targets,{x=px,top=py-h*(upper and .11 or .03),
            bottom=py+h*(upper and .03 or .11),action=function() self.follow(other) end})
    end
    local radius = math.max(18,floor(math.min(w,h)*.03))
    bb:paintCircle(x+cx,y+cy,radius,outline)
    bb:paintCircle(x+cx,y+cy,radius-2,sky)
    marker(self.name,cx,cy,floor(radius*.50))
    label(self.name,cx,cy+h*.057,24,w*.78,paper,true)
    table.insert(self.targets,{x=cx,top=cy-radius,bottom=cy+h*.09,action=self.details})
    local footer = #self.names>4 and ("More links  "..(self.offset/4+1).."/"..math.ceil(#self.names/4)) or "Open card"
    bb:paintRect(x+floor(w*.08),y+floor(h*.88),floor(w*.84),1,outline)
    label("Close",w*.23,h*.94,18,w*.4,mist)
    label(footer,w*.73,h*.94,18,w*.48,paper,true)
end

function Map:onTapMap(_, ges)
    local x,y = ges.pos.x,ges.pos.y
    if y>self.dimen.h*.89 then
        if x<self.dimen.w*.5 then UI:close(self)
        elseif #self.names>4 then
            self.offset = self.offset+4
            if self.offset>=#self.names then self.offset=0 end
            UI:setDirty(self,"ui")
        else
            UI:close(self)
            self.details()
        end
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
