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

function Map:paintTo(bb, x, y)
    local w, h = self.dimen.w, self.dimen.h
    local cx, cy = math.floor(w/2), math.floor(h/2)
    self.targets = {}
    bb:paintRect(x, y, w, h, BB.COLOR_WHITE)
    local function label(value, px, py, size, width)
        local t = Text:new{text=value, face=Font:getFace("cfont",size), max_width=width}
        local d = t:getSize()
        local left, top = x+math.floor(px-d.w/2), y+math.floor(py-d.h/2)
        bb:paintRect(left-3,top,d.w+6,d.h,BB.COLOR_WHITE)
        t:paintTo(bb,left,top)
        t:free()
    end
    local function target(name, px, py, relation, action)
        local above = py < cy
        local direction = above and -1 or 1
        table.insert(self.targets, {x=px, top=py-h*(above and .11 or .04),
            bottom=py+h*(above and .04 or .11), action=action})
        local place = self.nodes[name].kind == "place"
        if place then bb:paintRect(x+px-7,y+py-7,15,15,BB.COLOR_BLACK)
        else bb:paintCircle(x+px,y+py,8,BB.COLOR_BLACK) end
        label(name,px,py+direction*math.floor(h*.04),20,w*.46)
        if relation then label(relation,px,py+direction*math.floor(h*.085),14,w*.46) end
    end
    label("Story Atlas",cx,h*.07,23,w*.9)
    for i = 1,4 do
        local other = self.names[self.offset+i]
        if other then
            local px = math.floor(w*(i%2==1 and .25 or .75))
            local py = math.floor(h*(i<=2 and .25 or .72))
            local dx, dy = px-cx, py-cy
            local steps = math.max(math.abs(dx), math.abs(dy))
            for step = 0, steps do
                bb:paintRect(x+cx+math.floor(dx*step/steps+.5),
                    y+cy+math.floor(dy*step/steps+.5),2,2,BB.COLOR_DARK_GRAY)
            end
            target(other,px,py,self.nodes[self.name].links[other],function() self.follow(other) end)
        end
    end
    target(self.name,cx,cy,nil,self.details)
    label("Close",w*.2,h*.94,17,w*.35)
    if #self.names>4 then label("More links",w*.8,h*.94,17,w*.35) end
end

function Map:onTapMap(_, ges)
    local x,y = ges.pos.x,ges.pos.y
    if y>self.dimen.h*.89 then
        if x<self.dimen.w*.5 then UI:close(self)
        elseif #self.names>4 then
            self.offset = self.offset+4
            if self.offset>=#self.names then self.offset=0 end
            UI:setDirty(self,"ui")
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
