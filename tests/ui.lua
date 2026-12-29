-- Smoke test full-screen controls with KOReader widget doubles.
local function noop() end
local function instantiate(cls,t)
    setmetatable(t,{__index=cls})
    if t.init then t:init() end
    return t
end
local base={new=instantiate,extend=instantiate}
local ui={show=function(_,v) uiShown=v end,close=noop,setDirty=noop,nextTick=function(_,f) f() end,
 getTopmostVisibleWidget=function() return uiShown end}
G_reader_settings={readSetting=noop,isTrue=noop,saveSetting=noop}
for _,k in ipairs({"ui/widget/container/inputcontainer","ui/widget/container/widgetcontainer","ui/geometry",
"ui/gesturerange","ui/widget/infomessage","ui/widget/confirmbox","ui/event","ui/widget/inputdialog","json","util"}) do package.loaded[k]=base end
package.loaded["ui/uimanager"]=ui
package.loaded["ui/font"]={getFace=noop}
package.loaded["ui/widget/textwidget"]={new=instantiate,getSize=function()return {w=55,h=24} end,paintTo=noop,free=noop}
package.loaded.device={screen={getWidth=function() return 1072 end,getHeight=function() return 1448 end}}
package.loaded["ffi/blitbuffer"]={ColorRGB32=function()return {} end}
local bb={paintRoundedRectRGB32=noop,paintBorder=noop,paintRectRGB32=noop,paintCircle=noop}
local plugin=dofile("./main.lua")
local function paint() uiShown:paintTo(bb,0,0) end
local function tap(x,y)
    uiShown:onTapMap(nil,{pos={x=x*1072,y=y*1448}})
    paint()
end
local nodes={Martin={kind="person",history={{text="A son"}},links={Harry="father"}},
 Harry={kind="person",history={},links={Martin="son"}}}
plugin:directory(nodes,"Story so far")
paint()
tap(.5,.305)
assert(uiShown.name=="Harry")
tap(.87,.135)
assert(uiShown.mode=="tree")
tap(.18,.75)
assert(uiShown.name=="Martin")
tap(.38,.135)
tap(.74,.405)
assert(uiShown.arc)
tap(.62,.135)
assert(uiShown.names[1]=="Harry")
tap(.875,.94)
assert(uiShown.mode=="profile")
local closed=false
plugin.ui={document={file="test.epub",getPageXPointer=function()return "boundary" end,
getToc=function() return {{page=1},{page=11}} end,getPageCount=function() return 20 end},
getCurrentPage=function()return 11 end,xray={book_data={characters={{name="Martin",visible_from={chapter_index=1}}}}}}
local buttons={}
plugin:onDictButtonsReady({word="martin",onClose=function()closed=true end},buttons)
buttons[1][1].callback()
assert(closed and uiShown.name=="Martin" and not uiShown.browse)
paint()
print("UI checks passed")
local saved={}
plugin.ui.doc_settings={readSetting=function(_,k)return saved[k] end,saveSetting=function(_,k,v)saved[k]=v end}
plugin.ui.document.getPageXPointer=function(_,p)return p end
plugin.ui.document.getTextFromXPointers=function(_,a,b) assert(b<=11);return "Pug met Martin." end
plugin.atlas_range={first=1,last=10,boundary=11}
assert(not plugin:recover("Pu"))
assert(plugin:recover("Pug")=="Pug" and saved.storyatlas_found.Pug.finish==11)
local cast={Brendan={kind="person",links={},history={}}}
local labels={}
package.loaded["ui/widget/textwidget"].new=function(cls,t)
    labels[t.text]=true
    return instantiate(cls,t)
end
for i=1,16 do
    cast["Name"..i]={kind="person",links={},history={}}
    cast.Brendan.links["Name"..i]="role"..i
end
G_reader_settings.isTrue=function()return true end
plugin:map(cast,"Brendan")
paint()
assert(labels.role1 and labels.role10)
tap(.625,.94)
for i=1,16 do assert(labels["role"..i]) end
plugin:directory(cast,"Story so far")
paint()
tap(.62,.211)
tap(.62,.211)
assert(uiShown.cols==3)
print("large map, colour layout and recovery checks passed")
