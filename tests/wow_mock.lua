-- Strict, deterministic WoW UI/event double. This is not an in-game renderer.
local W={objects={},time=0,wall=1000,timers={},level=10,xp=100,cap=1000,rested=0,instance="none",capped=false,combat=false,
    legacyConfig=42,legacyRank=0,legacyStaged=false}
local methods={}
local mt={__index=function(o,key) if o.kind=='Texture' and key=='SetTextColor' then return nil end;return methods[key] end}
local function object(kind,name,parent)
    local o=setmetatable({kind=kind,name=name,parent=parent,scripts={},points={},shown=true,scale=1,alpha=1,frameLevel=parent and parent.frameLevel+1 or 0,width=0,height=0},mt)
    W.objects[#W.objects+1]=o
    o.order=#W.objects
    if name then _G[name]=o end
    return o
end
function CreateFrame(kind,name,parent,template)
    local o=object(kind,name,parent);o.template=template
    if template=="InputBoxTemplate" then
        o.fontPath,o.fontSize,o.fontFlags="Fonts\\FRIZQT__.TTF",12,""
    elseif template=="UIPanelButtonTemplate" then
        o.fontString=o:CreateFontString(nil,"OVERLAY");o.fontString:SetPoint("CENTER");o.fontString:SetFont("Fonts\\FRIZQT__.TTF",14,"")
    elseif template=="BasicFrameTemplateWithInset" then
        o.TitleText=o:CreateFontString(nil,"OVERLAY");o.TitleText:SetPoint("TOP",0,-4)
        o.CloseButton=CreateFrame("Button",nil,o,"UIPanelButtonTemplate")
        o.CloseButton:SetSize(24,24);o.CloseButton:SetPoint("TOPRIGHT",0,0);o.CloseButton:SetText("×")
        o.CloseButton:SetScript("OnClick",function() o:Hide() end)
    elseif template and template:find("WowStyle1DropdownTemplate",1,true) then
        o.OnButtonStateChanged=function(self) self.Text:SetTextColor(1,1,1,1)end
        o.Background=o:CreateTexture(nil,"BACKGROUND")
        o.Arrow=o:CreateTexture(nil,"OVERLAY");o.Arrow:SetSize(18,18);o.Arrow:SetPoint("RIGHT",-1,0)
        o.Text=o:CreateFontString(nil,"OVERLAY");o.Text:SetHeight(10)
        o.Text:SetPoint("TOPRIGHT",o.Arrow,"LEFT");o.Text:SetPoint("TOPLEFT",9,-7)
        o.Text:SetFont("Fonts\\FRIZQT__.TTF",12,"")
    elseif template=="UICheckButtonTemplate" then
        o.Text=o:CreateFontString(nil,"OVERLAY");o.Text:SetPoint("LEFT",o,"RIGHT",-2,0)
    elseif template=="UISliderTemplate" then o:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal") end
    return o
end
function methods:CreateTexture(name,layer) local t=object("Texture",name,self);t.layer=layer;return t end
function methods:CreateFontString(name,layer) local t=object("FontString",name,self);t.layer=layer;return t end
function CreateFont(name) return object("Font",name) end
function methods:SetFontObject(font) self.fontObject=font;self.fontPath,self.fontSize,self.fontFlags=font:GetFont() end
function methods:SetSize(w,h) assert(w>=0 and h>=0);self.width,self.height=w,h end
function methods:SetWidth(w) assert(w>=0);self.width=w end
function methods:SetHeight(h) assert(h>=0);self.height=h end
function methods:SetScale(s) assert(s>0);self.scale=s end
function methods:GetEffectiveScale() return self.scale*(self.parent and self.parent:GetEffectiveScale() or 1) end
function methods:SetPoint(point,a,b,c,d)
    local relative,relativePoint,x,y
    if type(a)=="table" then relative=a;relativePoint=b or point;x=c or 0;y=d or 0
    else relative=self.parent;relativePoint=point;x=a or 0;y=b or 0 end
    for i,p in ipairs(self.points) do
        if p[1]==point then self.points[i]={point,relative,relativePoint,x,y};return end
    end
    self.points[#self.points+1]={point,relative,relativePoint,x,y}
end
function methods:ClearAllPoints() self.points={};self.all=nil end
function methods:SetAllPoints(other) self.all=other or self.parent end
local axes={TOPLEFT={0,1},TOP={.5,1},TOPRIGHT={1,1},LEFT={0,.5},CENTER={.5,.5},RIGHT={1,.5},BOTTOMLEFT={0,0},BOTTOM={.5,0},BOTTOMRIGHT={1,0}}
function methods:Rect()
    if self==UIParent then return 0,0,self.width*self.scale,self.height*self.scale end
    if self.all then return self.all:Rect() end
    local scale=self:GetEffectiveScale()
    local width,height=self.width*scale,self.height*scale
    if self.kind=="FontString" then
        if width==0 then width=self:GetStringWidth()*scale end
        if height==0 then height=(self.fontSize or 12)*1.25*scale end
    end
    local x,y=0,0
    local anchors={}
    for _,p in ipairs(self.points) do
        local rx,ry,rw,rh=p[2]:Rect();local rp=axes[p[3]]
        anchors[#anchors+1]={axes[p[1]][1],axes[p[1]][2],rx+rw*rp[1]+p[4]*scale,ry+rh*rp[2]+p[5]*scale}
    end
    if #anchors>=2 then
        local a,b=anchors[1],anchors[2]
        if a[1]~=b[1] then width=(b[3]-a[3])/(b[1]-a[1]) end
        if a[2]~=b[2] then height=(b[4]-a[4])/(b[2]-a[2]) end
    end
    if anchors[1] then x=anchors[1][3]-anchors[1][1]*width;y=anchors[1][4]-anchors[1][2]*height end
    return x,y,width,height
end
function methods:GetWidth() local _,_,w=self:Rect();return w/self:GetEffectiveScale() end
function methods:GetHeight() local _,_,_,h=self:Rect();return h/self:GetEffectiveScale() end
function methods:GetSize() return self:GetWidth(),self:GetHeight() end
function methods:GetCenter() local x,y,w,h=self:Rect();local s=self:GetEffectiveScale();return (x+w/2)/s,(y+h/2)/s end
function methods:GetLeft() local x=self:Rect();return x/self:GetEffectiveScale() end
function methods:GetBottom() local _,y=self:Rect();return y/self:GetEffectiveScale() end
function methods:GetTop() local _,y,_,h=self:Rect();return (y+h)/self:GetEffectiveScale() end
function methods:SetFrameLevel(n) self.frameLevel=n end
function methods:GetFrameLevel() return self.frameLevel end
function methods:SetFrameStrata(s) self.strata=s end
function methods:GetFrameStrata() return self.strata or (self.parent and self.parent:GetFrameStrata()) or "MEDIUM" end
function methods:SetAlpha(v) self.alpha=v end
function methods:SetClipsChildren(v) self.clipsChildren=v end
function methods:IsMouseOver() return W.hover==self or false end
function methods:SetDefaultText(text) self.defaultText=text;self.Text:SetText(text) end
function methods:GetParent() return self.parent end
function methods:SetScrollChild(child) self.scrollChild=child;child:ClearAllPoints();child:SetPoint("TOPLEFT",self,"TOPLEFT",0,self.scroll or 0) end
function methods:SetVerticalScroll(value) self.scroll=value;if self.scrollChild then self.scrollChild:SetPoint("TOPLEFT",self,"TOPLEFT",0,value) end end
function methods:EnableMouseWheel(value) self.mouseWheel=value end
function methods:GetMenuDescription() return self.menuDescription end
function methods:IsMenuOpen() return self.menuOpen==true end
function methods:SetupMenu(generator) self.generator=generator;self:GenerateMenu() end
MenuUtil = {}
function MenuUtil.TraverseMenu(root, visit)
    for _, entry in ipairs(root.entries) do if visit(entry) then return true end end
    return false
end
function methods:GenerateMenu()
    local root={entries={},SetScrollMode=function(self,height) self.scrollHeight=height end,AddMenuReleasedCallback=function(self,callback)self.released=callback end}
    function root:AddMenuAcquiredCallback(fn) self.acquired=fn end
    function root:CreateRadio(text,isSelected,select,value)
        local entry={label=text,value=value,isSelected=isSelected,select=select,IsRadio=function() return true end,
            AddInitializer=function(self,f)
                local previous=self.initializer
                self.initializer=previous and function(row) previous(row); f(row) end or f
            end}
        self.entries[#self.entries+1]=entry;return entry
    end
    self.generator(self,root);self.menuDescription=root
    local text=self.defaultText
    for _,entry in ipairs(root.entries) do if entry.isSelected(entry.value) then text=entry.label end end
    self.Text:SetText(text)
end
function methods:CloseMenu() local was=self.menuOpen;self.menuOpen=false;if was and self.menuDescription and self.menuDescription.released then self.menuDescription.released() end end
function methods:GetScript(event) return self.scripts[event] end
function methods:SetScript(event,f) self.scripts[event]=f end
function methods:HookScript(event,f) local old=self.scripts[event];self.scripts[event]=function(...) if old then old(...) end;f(...) end end
function methods:IsEventRegistered(e) return self.events and self.events[e] or false end
function methods:RegisterEvent(e)
    if self:IsEventRegistered(e) then return false end
    self.events=self.events or {}
    self.events[e]=true
    return true
end
function methods:RegisterUnitEvent(e) self:RegisterEvent(e) end
function methods:UnregisterEvent(event) self.events[event]=nil end
function methods:UnregisterAllEvents() self.events={} end
function methods:Show() local changed=not self.shown;self.shown=true;if changed and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide() local changed=self.shown;self.shown=false;if changed and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:SetShown(v) if v then self:Show() else self:Hide() end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetTexture(t) self.texture=t;return not W.textureMissing end
function methods:SetColorTexture(r,g,b,a) self.color={r,g,b,a or 1} end
function methods:SetVertexColor(r,g,b,a) self.tint={r,g,b,a or 1} end
function methods:SetTexCoord(...) self.coords={...} end
function methods:SetFont(path,size,flags)
    if W.fontFailures and W.fontFailures[path] then return false end
    self.fontPath,self.fontSize,self.fontFlags=path,size,flags
    if self.kind=="Font" then return end -- native Font:SetFont has no return
    return true
end
function methods:SetText(text) self.text=tostring(text);if self.fontString then self.fontString:SetText(text) end end
function methods:GetText() return self.text or "" end
function methods:SetTextColor(r,g,b,a) self.color={r,g,b,a or 1} end
function methods:GetStringWidth()
    local longest=0;for line in ((self.text or "").."\n"):gmatch("([^\n]*)\n") do longest=math.max(longest,#line) end
    if W.missingInfinity and self.text=="∞" then return 0 end
    local width=longest*(self.fontSize or 12)*(W.fontWidths and W.fontWidths[self.fontPath] or .52)
    if W.fontAdvances then
        width=0
        for char in (self.text or ''):gmatch('[%z\1-\127\194-\244][\128-\191]*') do
            width=width+(W.fontAdvances[char] or .6)*(self.fontSize or 12)
        end
    end
    return W.pixelMetrics and math.floor(width*self:GetEffectiveScale())/self:GetEffectiveScale() or width
end
methods.GetUnboundedStringWidth=methods.GetStringWidth
function methods:IsTruncated()
    local required=self:GetUnboundedStringWidth()+(W.pixelMetrics and 1/self:GetEffectiveScale() or 0)
    return self:GetWidth()+.00001<required or self:GetHeight()+.00001<self:GetStringHeight()
end
function methods:GetStringHeight()
    local _,breaks=(self.text or ""):gsub("\n","")
    return (breaks+1)*(self.fontSize or 12)*1.25
end
function methods:SetJustifyV(v) self.justifyV=v end
function methods:GetFont()
    local size=self.fontSize
    if size and W.fontHeightReadback then size=W.fontHeightReadback(size) end
    return self.fontPath,size,self.fontFlags
end
function methods:SetShadowColor() end
function methods:SetShadowOffset() end
function methods:GetFontString() return self.fontString end
function methods:SetRotation(value) self.rotation=value end
function methods:SetDisabledCheckedTexture(texture) self.disabledCheckedTexture=texture end
function methods:SetCheckedTexture(texture) self.checkedTexture=texture end
function methods:SetChecked(v) self.checked=v;if self.checkedTexture then self.checkedTexture:SetShown(v) end end
function methods:GetChecked() return self.checked end
function methods:SetHitRectInsets(...) self.hitInsets={...} end
function methods:SetJustifyH(v) self.justify=v end
function methods:SetWordWrap(v) self.wrap=v end
function methods:EnableMouse(v) self.mouse=v end
function methods:EnableMouseWheel(v) self.wheel=v end
function methods:SetMovable(v) self.movable=v end
function methods:SetClampedToScreen(v) self.clamped=v end
function methods:RegisterForDrag(...) self.dragButtons={...} end
function methods:RegisterForClicks(...) self.clickButtons={...} end
function methods:StartMoving() self.moving=true end
function methods:StopMovingOrSizing() self.moving=false end
function methods:SetTextInsets(...) self.textInsets={...} end
function methods:SetAutoFocus(v) self.autoFocus=v end
function methods:SetMaxLetters(v) self.maxLetters=v end
function methods:ClearFocus() end
function methods:SetBackdrop(v) self.backdrop=v end
function methods:SetBackdropColor(...) self.backdropColor={...} end
function methods:SetBackdropBorderColor(...) self.backdropBorder={...} end
function methods:SetEnabled(v) self.enabled=v end
function methods:IsEnabled() return self.enabled~=false end
function methods:SetOrientation() end
function methods:SetMinMaxValues(a,b) self.minimum,self.maximum=a,b end
function methods:SetValueStep(v) self.step=v end
function methods:SetObeyStepOnDrag(v) self.obeyStep=v end
function methods:SetThumbTexture(t) if type(t)=="table" then self.thumb=t else self.thumb=self:CreateTexture(nil,"OVERLAY");self.thumb:SetTexture(t) end end
function methods:GetThumbTexture() return self.thumb end
function methods:GetValue() return self.value end
function methods:SetValue(v)
    self.value=v
    if self.thumb then self.thumb:ClearAllPoints();self.thumb:SetPoint("CENTER",self,"LEFT",(v-self.minimum)/(self.maximum-self.minimum)*self.width,0) end
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end
end

UIParent=object("Frame","UIParent");UIParent:SetSize(1728,1080)
SLASH_XPISLAND_SND_XPISLAND1=nil
UISpecialFrames={};SlashCmdList={};XPIsland_SND_Options=nil -- fresh client lifetime
GameTooltipText={GetFont=function() return "Fonts\\FRIZQT__.TTF",12,"" end}
GameFontNormal=GameTooltipText
GameTooltip={SetOwner=function(_,owner,anchor) W.tooltip={owner=owner,anchor=anchor,lines={}} end,
AddLine=function(_,...) W.tooltip.lines[#W.tooltip.lines+1]={...} end,Show=function() W.tooltip.shown=true end,
Hide=function() if W.tooltip then W.tooltip.shown=false end end,
GetOwner=function() return W.tooltip and W.tooltip.owner end,
IsShown=function() return W.tooltip and W.tooltip.shown or false end}
DEFAULT_CHAT_FRAME={AddMessage=function(_,msg) W.lastMessage=msg end}
Settings={KEYBINDINGS_CATEGORY_ID=7,OpenToCategory=function(...) W.settingsOpened={...} end}
ColorPickerFrame=CreateFrame("Frame",nil,UIParent)
ColorPickerFrame:Hide()
function ColorPickerFrame:SetupColorPickerAndShow(info) W.colorInfo=info;self:Show() end
function ColorPickerFrame:GetExtraInfo() return W.colorInfo and W.colorInfo.extraInfo end
function ColorPickerFrame:GetColorRGB() return .1,.2,.3 end
function GetBuildInfo() return "1.60.1","70205","Oct 3 2026",16001 end
function GetTime() return W.time end
function GetServerTime() return W.wall end
function UnitLevel() return W.level end
function UnitXP() return W.xp end
function UnitXPMax() return W.cap end
function GetXPExhaustion() return W.rested end
C_Traits={
    GetConfigIDByTreeID=function(tree) assert(tree==1188);if W.legacyConfig~=false then return W.legacyConfig end end,
    ConfigHasStagedChanges=function(config) assert(config==W.legacyConfig);return W.legacyStaged end,
    GetNodeInfo=function(config,node)
        assert(config==W.legacyConfig and node==110301)
        if not W.legacyNodeUnavailable then return {activeRank=W.legacyRank} end
    end,
}
function UnitGUID() return "Player-1" end
function UnitName() return "Test" end
function GetRealmName() return "Realm" end
function UnitIsConnected() return W.connected~=false end
function IsInInstance() return W.instance~="none",W.instance end
function IsXPUserDisabled() return W.capped end
function GetMaxPlayerLevel() return 60 end
function GetMaxLevelForPlayerExpansion() return 60 end
function InCombatLockdown() return W.combat end
function GetBindingKey() return nil end
-- Forever 1.60.1.70338, 943764493e6b16d63ded3ab304150d1f05e58b57:
-- PlayerScriptDocumentation, GameRulesDocumentation and GameRulesUtil.lua.
-- The enum is an opaque numeric token; callers must pass that token unchanged.
Enum={GameRule={ExperienceBarDisabled=1}}
C_GameRules={IsGameRuleActive=function(rule)
    assert(rule==Enum.GameRule.ExperienceBarDisabled)
    if W.experienceDisabled~=nil then return W.experienceDisabled end
    return false
end}
GameRulesUtil={CanShowExperienceBar=function()
    return UnitLevel("player")<math.min(GetMaxPlayerLevel(),GetMaxLevelForPlayerExpansion())
        and not IsXPUserDisabled() and not C_GameRules.IsGameRuleActive(Enum.GameRule.ExperienceBarDisabled)
end}
function Logout() end
function Quit() end
function CancelLogout() end
function ReloadUI() end
C_UI={Reload=function() end}
function hooksecurefunc(a,b,c)
    local t,key,callback
    if type(a)=="table" then t,key,callback=a,b,c else t,key,callback=_G,a,b end
    local original=t[key];assert(type(original)=="function",key)
    t[key]=function(...) local r={original(...)};callback(...);return unpack(r) end
end
local function timer(delay,callback,repeatEvery)
    local t={at=W.time+delay,callback=callback,repeatEvery=repeatEvery,Cancel=function(self) self.cancelled=true end}
    W.timers[#W.timers+1]=t;return t
end
C_Timer={After=function(delay,f) return timer(delay,f) end,NewTimer=function(delay,f) return timer(delay,f) end,NewTicker=function(delay,f) return timer(delay,f,delay) end}
function W.advance(seconds)
    local deadline=W.time+seconds
    local iterations=0
    repeat
        iterations=iterations+1;assert(iterations<100000,"Timer loop")
        local at=deadline
        for _,t in ipairs(W.timers) do if not t.cancelled then at=math.min(at,math.max(W.time,t.at)) end end
        local elapsed=at-W.time;W.time=at;W.wall=W.wall+elapsed
        for _,o in ipairs(W.objects) do
            if elapsed>0 and o:IsVisible() and o.scripts.OnUpdate then o.scripts.OnUpdate(o,elapsed) end
        end
        local timers=W.timers;W.timers={}
        for _,t in ipairs(timers) do
            if not t.cancelled then
                if t.at<=W.time then
                    t.callback()
                    if t.repeatEvery and not t.cancelled then t.at=W.time+t.repeatEvery;W.timers[#W.timers+1]=t end
                else W.timers[#W.timers+1]=t end
            end
        end
    until W.time>=deadline
end

function W.event(event,...)
    for _,o in ipairs(W.objects) do
        if o.events and o.events[event] and o.scripts.OnEvent then o.scripts.OnEvent(o,event,...) end
    end
    if W.ns and W.ns.App then
        for _,record in ipairs(W.ns.App.log:Entries()) do assert(record.level~="Error",record.message) end
    end
end
function W.click(button,mouseButton)
    mouseButton=mouseButton or "LeftButton"
    if button.clickButtons then
        local registered=false
        for _,name in ipairs(button.clickButtons) do if name==mouseButton.."Up" then registered=true end end
        if not registered then return end
    elseif mouseButton~="LeftButton" then return end
    if button.kind=="DropdownButton" then button:GenerateMenu();button.menuOpen=true;return end
    if button.kind=="CheckButton" then button.checked=not button.checked end
    button.scripts.OnClick(button,mouseButton)
end
function W.inputClick(button)
    if button.mouse~=true or not button:IsEnabled() then return false end
    local owner=button
    while owner do if not owner:IsShown() then return false end;owner=owner.parent end
    W.click(button);return true
end
function W.choose(dropdown,value)
    assert(dropdown:IsVisible() and dropdown:IsEnabled(), 'open the page before choosing a dropdown value')
    dropdown:GenerateMenu()
    for _,e in ipairs(dropdown.menuDescription.entries) do
        if e.value==value then
            dropdown.menuOpen=true
            e.select(value)
            dropdown:CloseMenu()
            dropdown:GenerateMenu()
            -- SND defers the page refresh to OnUpdate after the popup closes.
            W.advance(1/60)
            return
        end
    end
    error("No dropdown entry: "..tostring(value))
end
StatusTrackingBarInfo={BarsEnum={Experience=1,Reputation=2,Honor=3}}
-- This is a frame, not a selector callback slot. Keep its state private so tests
-- can independently reject writes to Blizzard-owned Lua fields.
local stockShown=true
StatusTrackingBarManager={
    CanShowBar=function() return true end,
    IsShown=function() return stockShown end,
    Hide=function() assert(not W.combat);stockShown=false end,
    Show=function() assert(not W.combat);stockShown=true end,
}
COMBATLOG_XPGAIN_FIRSTPERSON="%s dies, you gain %d experience."
COMBATLOG_XPGAIN_EXHAUSTION1="%s dies, you gain %d experience. (%s exp %s bonus)"
COMBATLOG_XPGAIN_FIRSTPERSON_UNNAMED="You gain %d experience."

-- Count requested native-UI operations, not CPU/GPU duration.
local counted={"SetPoint","ClearAllPoints","SetSize","SetWidth","SetHeight","SetScale","SetFont","SetText","GetUnboundedStringWidth","GetStringHeight","SetColorTexture","SetVertexColor","SetTexCoord","SetTexture","SetAlpha","SetShown","EnableMouse","CreateTexture","CreateFontString"}
for _,name in ipairs(counted) do
    local original=methods[name]
    methods[name]=function(self,...)
        if W.work then W.work[name]=(W.work[name] or 0)+1 end
        return original(self,...)
    end
end
function W.beginWork() W.work={} end
function W.endWork() local result=W.work;W.work=nil;return result end
function BreakUpLargeNumbers(n)
    local s=tostring(n);local k
    repeat s,k=s:gsub("^(%d+)(%d%d%d)","%1,%2") until k==0
    return s
end
-- PlayerScriptDocumentation declares no request arguments or synchronous result.
-- SystemDocumentation declares TIME_PLAYED_MSG(totalTimePlayed, timePlayedThisLevel).
function RequestTimePlayed(...)
    assert(select('#',...)==0,'RequestTimePlayed has no silent/request-ID argument')
    W.playedRequests=(W.playedRequests or 0)+1
end
function W.load()
    local ns={}
    for line in io.lines("XPIsland/" .. "XPIsland.toc") do
        if line:match("%.lua$") then assert(loadfile("XPIsland/" .. line))("XPIsland", ns) end
    end
    W.ns=ns
    return ns
end

-- Test setup uses the same settings command boundary as user actions. 'position'
-- is convenient fixture input; production schema exposes its two finite axes.
function W.set(path,value)
    if path=='position' then return W.patch({['position.x']=value.x,['position.y']=value.y}) end
    local ok,err=W.ns.App:Set(path,value);assert(ok,err and err.message);return ok
end
function W.patch(values)
    local ok,err=W.ns.App:SetMany(values);assert(ok,err and err.message);return ok
end
function W.open(page)
    local o=W.ns.Options
    if not o.panel:IsShown() then o:Toggle(W.ns.owner) end
    if page then assert(o.panel:SelectPage(page)) end
    return o.panel
end
function W.control(id,page)
    local panel=W.ns.Options.panel;page=page or 'appearance'
    local function find()
        for _,declaration in ipairs(panel._pages)do
            if declaration.id==page then
                for si,section in ipairs(declaration.sections or {})do
                    for ci,c in ipairs(section.controls or {})do
                        if (c.id or tostring(ci))==id then return panel._pool[page..':'..si..':'..id]end
                    end
                end
            end
        end
    end
    local control=find();if not control then W.open(page);control=find()end
    assert(control,id);return control
end

function W.svg(path,root)
    local function xml(s) return (tostring(s):gsub("&","&amp;"):gsub("<","&lt;"):gsub('"','&quot;')) end
    local function color(c) return string.format("rgb(%d,%d,%d)",c[1]*255,c[2]*255,c[3]*255) end
    local f=assert(io.open(path,"w"));local rw,rh=UIParent:GetSize()
    f:write(string.format('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d"><rect width="100%%" height="100%%" fill="#242831"/>',rw,rh))
    local ordered={}
    for _,o in ipairs(W.objects) do
        local p=o;local include=not root
        while p do if p==root then include=true end;p=p.parent end
        if include and o:IsVisible() and (o.kind=="Texture" or o.kind=="FontString" or o.kind=="EditBox" or o.template) then ordered[#ordered+1]=o end
    end
    local layers={BACKGROUND=0,ARTWORK=1,OVERLAY=2}
    table.sort(ordered,function(a,b)
        local al=a.kind=="EditBox" and a.frameLevel*10+2 or a.parent.frameLevel*10+(layers[a.layer] or 0)
        local bl=b.kind=="EditBox" and b.frameLevel*10+2 or b.parent.frameLevel*10+(layers[b.layer] or 0)
        if al==bl then return a.order<b.order end
        return al<bl
    end)
    for i,o in ipairs(ordered) do
        local x,y,w,h=o:Rect();y=rh-y-h
        local c=o.color or o.tint or {1,1,1,1}
        if o.kind=='Texture' and o.color and o.tint then
            c={};for channel=1,4 do c[channel]=(o.color[channel] or 1)*(o.tint[channel] or 1) end
        end
        local alpha=1;local parent=o;local cx,cy,cw,ch=0,0,rw,rh
        while parent do
            alpha=alpha*(parent.alpha or 1)
            if parent.clipsChildren then
                local px,py,pw,ph=parent:Rect();py=rh-py-ph
                local right,bottom=math.min(cx+cw,px+pw),math.min(cy+ch,py+ph)
                cx,cy=math.max(cx,px),math.max(cy,py);cw,ch=math.max(0,right-cx),math.max(0,bottom-cy)
            end
            parent=parent.parent
        end
        f:write(string.format('<defs><clipPath id="object%d"><rect x="%f" y="%f" width="%f" height="%f"/></clipPath></defs><g opacity="%f" clip-path="url(#object%d)">',i,cx,cy,cw,ch,alpha,i))
        if o.template and o.kind~="EditBox" then
            -- Layout-only stand-ins: Blizzard's native art is not bundled here.
            local fill=o.backdropColor and color(o.backdropColor) or o.template=="UIPanelButtonTemplate" and "#681a16" or "#151515"
            local stroke=o.backdropBorder and color(o.backdropBorder) or "#66605a"
            f:write(string.format('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="3" fill="%s" stroke="%s" stroke-width="1"/>',x,y,w,h,fill,stroke))
            if o.kind=="DropdownButton" and o.Arrow and o.Arrow:IsShown() then
                f:write(string.format('<path d="M %f %f l 8 0 l -4 5 Z" fill="#d5b74c"/>',x+w-17,y+h/2-2))
            end
            if o.template=="UIPanelCloseButton" then
                f:write(string.format('<text x="%f" y="%f" fill="#ddd" font-size="18">×</text>',x+4,y+18))
            end
            if o.kind=="CheckButton" and o.checked then
                f:write(string.format('<text x="%.2f" y="%.2f" fill="#ffd100" font-size="22">✓</text>',x+4,y+22))
            end
        elseif o.kind=="FontString" or o.kind=="EditBox" then
            if o.kind=="EditBox" then f:write(string.format('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="#10100f" stroke="#817457"/>',x,y,w,h)) end
            local s=o.fontSize*o:GetEffectiveScale()
            if o.kind=="EditBox" then x=x+8;y=y+(h-s)/2 end
            local anchor=o.justify=="RIGHT" and "end" or o.justify=="CENTER" and "middle" or "start"
            if o.justifyV=="MIDDLE" then y=y+(h-s*1.25)/2 end
            local lines={}
            for line in ((o.text or "").."\n"):gmatch("([^\n]*)\n") do lines[#lines+1]=line end
            if o.wrap and w>0 then
                lines={};local line=""
                for word in (o.text or ""):gmatch("%S+") do
                    if #line>0 and (#line+#word+1)*s*.52>w then lines[#lines+1]=line;line=word
                    else line=line=="" and word or line.." "..word end
                end
                lines[#lines+1]=line
            end
            for li,line in ipairs(lines) do
                f:write(string.format('<text x="%.2f" y="%.2f" font-family="Georgia" font-size="%.2f" fill="%s" text-anchor="%s">%s</text>',o.justify=="RIGHT" and x+w or o.justify=="CENTER" and x+w/2 or x,y+s+(li-1)*s*1.2,s,color(c),anchor,xml(line)))
            end
        elseif o.parent and o.parent.checkedTexture==o then
            -- Native check art is represented by a glyph in this offline fixture.
        elseif o.parent and o.parent.Arrow==o then
            f:write(string.format('<path d="M %f %f l 8 0 l -4 5 Z" fill="#d5b74c"/>',x+5,y+h/2-2))
        elseif o.texture and o.texture:find("infinity.tga",1,true) then
            -- Render the actual alpha mask instead of substituting a font glyph.
            local file=assert(io.open('XPIsland/media/infinity.tga','rb'))
            local data=file:read('*a');file:close()
            local tw=data:byte(13)+data:byte(14)*256
            local th=data:byte(15)+data:byte(16)*256
            for py=0,th-1 do for px=0,tw-1 do
                local a=data:byte(22+(py*tw+px)*4)/255
                if a>0 then
                    f:write(string.format('<rect x="%f" y="%f" width="%f" height="%f" fill="%s" fill-opacity="%f"/>',x+px*w/tw,y+py*h/th,w/tw,h/th,color(c),a*(c[4] or 1)))
                end
            end end
        elseif o.texture and o.texture:find("cap.tga",1,true) then
            local co=o.coords
            f:write(string.format('<defs><clipPath id="cap%d"><rect x="%f" y="%f" width="%f" height="%f"/></clipPath></defs><circle cx="%f" cy="%f" r="%f" fill="%s" clip-path="url(#cap%d)"/>',i,x,y,w,h,x+h*(.5-co[1]),y+h/2,h/2,color(c),i))
        elseif o.texture and o.coords then
            local co=o.coords
            local corner=co[1]==0 and (co[3]==0 and "tl" or "bl") or (co[3]==0 and "tr" or "br")
            local d
            if corner=="tl" then d=string.format("M %f %f Q %f %f %f %f L %f %f Z",x,y+h,x,y,x+w,y,x+w,y+h)
            elseif corner=="tr" then d=string.format("M %f %f Q %f %f %f %f L %f %f Z",x,y,x+w,y,x+w,y+h,x,y+h)
            elseif corner=="bl" then d=string.format("M %f %f Q %f %f %f %f L %f %f Z",x,y,x,y+h,x+w,y+h,x+w,y)
            else d=string.format("M %f %f Q %f %f %f %f L %f %f Z",x+w,y,x+w,y+h,x,y+h,x,y) end
            f:write(string.format('<path d="%s" fill="%s" opacity="%f"/>',d,color(c),c[4]))
        else f:write(string.format('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="%s" opacity="%.2f"/>',x,y,w,h,color(c),c[4])) end
        f:write("</g>")
    end
    f:write('<text x="24" y="1056" font-family="Arial" font-size="14" fill="#aaa">OFFLINE LAYOUT FIXTURE — substitute font and native-control outlines; not an in-game screenshot</text></svg>');f:close()
end
return W
