-- Moonrise • standalone Studio preview. Place in StarterGui as a LocalScript.
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local AS = game:GetService("AssetService")
local V, U, RGB = Vector2.new, UDim2.fromOffset, Color3.fromRGB
local ink, muted, mint, dark, panel, line = RGB(233,245,250),RGB(150,175,192),RGB(128,242,206),RGB(9,18,30),RGB(17,30,43),RGB(40,59,73)
local accent, motion, textSize = mint,true,14
local function make(class,parent,props)
 local o=Instance.new(class)
 for k,v in props do o[k]=v end
 o.Parent=parent
 return o
end
local function tween(o,props,t)
 if not motion then for k,v in props do o[k]=v end return end
 TS:Create(o,TweenInfo.new(t or .18,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),props):Play()
end
local function round(o,r)
 make("UICorner",o,{CornerRadius=UDim.new(0,r)})
end
local function outline(o,color)
 return make("UIStroke",o,{Color=color or line,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
end
local function box(p,name,x,y,w,h,c,r)
 local f=make("Frame",p,{Name=name,Position=U(x,y),Size=U(w,h),BorderSizePixel=0,BackgroundColor3=c or dark,BackgroundTransparency=c and 0 or 1})
 if r then round(f,r) end
 return f
end
local function label(p,s,x,y,w,h,size,c,bold)
 return make("TextLabel",p,{Name="Label",Text=s,TextSize=size or 14,TextColor3=c or ink,Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,TextXAlignment=Enum.TextXAlignment.Left,BackgroundTransparency=1,Position=U(x,y),Size=U(w,h),TextTruncate=Enum.TextTruncate.AtEnd})
end
local function button(p,s,x,y,w,h,fn,bg,fg)
 local b=make("TextButton",p,{Name=s,Text=s,TextSize=13,TextColor3=fg or ink,Font=Enum.Font.GothamMedium,Position=U(x,y),Size=U(w,h),BackgroundColor3=bg or RGB(27,43,58),AutoButtonColor=false})
 round(b,9)
 if s=="" then b.Activated:Connect(fn) return b end
 local scale=make("UIScale",b,{Scale=1})
 b.MouseEnter:Connect(function() tween(scale,{Scale=1.025},.11) end)
 b.MouseLeave:Connect(function() tween(scale,{Scale=1},.11) end)
 b.InputBegan:Connect(function(i)
  if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then tween(scale,{Scale=.96},.07) end
 end)
 b.InputEnded:Connect(function() tween(scale,{Scale=1},.11) end)
 b.Activated:Connect(fn)
 return b
end
local function field(p,hint,x,y,w,h)
 local t=make("TextBox",p,{Name=hint,Position=U(x,y),Size=U(w,h),Text="",PlaceholderText=hint,PlaceholderColor3=muted,Font=Enum.Font.Gotham,TextSize=14,TextColor3=ink,BackgroundColor3=dark,ClearTextOnFocus=false})
 round(t,9)
 local stroke=outline(t)
 t.Focused:Connect(function() tween(stroke,{Color=accent}) end)
 t.FocusLost:Connect(function() tween(stroke,{Color=line}) end)
 return t
end
local gui=make("ScreenGui",game.Players.LocalPlayer:WaitForChild("PlayerGui"),{Name="Noxen",ResetOnSpawn=false,DisplayOrder=10,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets})
-- Keep the default chat hit area from covering the left navigation.
local starter=game:GetService("StarterGui")
local chat=Enum.CoreGuiType.Chat
local priorChat
local function coverChat()
 priorChat=starter:GetCoreGuiEnabled(chat)
 if priorChat then starter:SetCoreGuiEnabled(chat,false) end
end
local function restoreChat()
 if priorChat then starter:SetCoreGuiEnabled(chat,true) end
 priorChat=nil
end
gui.Destroying:Connect(restoreChat)
coverChat()
local root=box(gui,"SafeArea",0,0,0,0)
root.Size=UDim2.fromScale(1,1)
local window=box(root,"Moonrise",0,0,960,560,panel,19)
window.AnchorPoint=V(.5,.5)
window.Position=UDim2.fromScale(.5,.5)
window.ClipsDescendants=true
outline(window,RGB(60,89,101))
local scale=make("UIScale",window,{Scale=1})
local launch=button(root,"",0,0,60,60,function() end,dark)
launch.Name="Launcher"
launch.Visible=false
launch.AnchorPoint=V(.5,.5)
launch.UICorner.CornerRadius=UDim.new(1,0)
local rim=outline(launch,mint)
local ring=box(launch,"Orbit",5,5,50,50,nil,25)
outline(ring,RGB(55,109,108))
box(launch,"Star",43,47,5,5,ink,3)
-- The asset folder may be under this script or beside it in StarterGui.
local assets=script:FindFirstChild("MoonriseAssets") or script.Parent:WaitForChild("MoonriseAssets")
local encoding=game:GetService("EncodingService")
local function decode(s)
 return encoding:Base64Decode(buffer.fromstring(s))
end
local function texture(spec,lower)
 local w,h=spec[1],spec[2]
 local height=lower and h*2 or h
 local img=AS:CreateEditableImage({Size=V(w,height)})
 local pixels=buffer.create(w*height*4)
 local palette=spec[3]~="" and decode(spec[3])
 local data=decode(spec[4]..(lower and lower[4] or ""))
 for i=0,w*height-1 do
  local a=buffer.readu8(data,i)
  buffer.writeu32(pixels,i*4,palette and buffer.readu32(palette,a*4) or 0xffffff+a*0x1000000)
 end
 img:WritePixelsBuffer(V(0,0),V(w,height),pixels)
 return img
end
local symbols={}
local scene,sky,portrait,landscape
local ok,reason=pcall(function()
 for key,spec in require(assets.Symbols) do symbols[key]=texture(spec) end
 scene=texture(require(assets.LakeA),require(assets.LakeB))
 portrait=texture(require(assets.PortraitA),require(assets.PortraitB))
 landscape=texture(require(assets.ShortA),require(assets.ShortB))
 sky=texture(require(assets.Sky))
end)
if not ok then warn("Moonrise artwork: "..tostring(reason)) end
local function art(p,img,x,y,w,h,color)
 if not img then return end
 return make("ImageLabel",p,{Name="Artwork",BackgroundTransparency=1,Position=U(x,y),Size=U(w,h),ImageContent=Content.fromObject(img),ImageColor3=color or Color3.new(1,1,1)})
end
local backdrop=art(gui,sky,0,0,1,1,RGB(106,112,116))
if backdrop then
 backdrop.ZIndex=0
 backdrop.Size=UDim2.new(1,200,1,200)
 backdrop.Position=U(-100,-100)
 backdrop.ScaleType=Enum.ScaleType.Crop
end
local function mark(p,x,y)
 local m=art(p,symbols.Logo,x,y,39,37,accent) or label(p,"N",x,y,38,35,29,accent,true)
 -- The north star is white in every accent theme.
 local white=art(p,symbols.Logo,x,y,39,37)
 if white then
  white.ImageRectOffset=V(57,0)
  white.ImageRectSize=V(39,29)
  white.Position=U(x+23,y)
  white.Size=U(16,12)
 end
 return m
end
local icon=mark(launch,11,11)
local launchScale=make("UIScale",launch,{Scale=1})
launch.MouseEnter:Connect(function() tween(launchScale,{Scale=1.07}) end)
launch.MouseLeave:Connect(function() tween(launchScale,{Scale=1}) end)
local function symbolButton(parent,title,key,x,y,w,h,callback,bg,fg,caption)
 local b=button(parent,"",x,y,w,h,callback,bg or panel)
 local factor=make("UIScale",b,{Scale=1})
 b.MouseButton1Down:Connect(function() tween(factor,{Scale=.96},.07) end)
 b.MouseButton1Up:Connect(function() tween(factor,{Scale=1},.13) end)
 b.MouseLeave:Connect(function() tween(factor,{Scale=1},.13) end)
 b.Name=title
 if not bg then b.BackgroundTransparency=1 else outline(b,line) end
 local left=caption and 12 or (w-18)/2
 local img=art(b,symbols[key.."Btn"],left,(h-18)/2,18,18,fg or muted)
 local txt
 if caption or not img then
  txt=label(b,title,img and 37 or 0,0,img and w-38 or w,h,13,fg or muted,true)
  if not img then txt.TextXAlignment=Enum.TextXAlignment.Center end
 end
 local function hover(enter)
  if img then tween(img,{Rotation=enter and key=="settings" and 35 or 0,Position=U(left,(h-18)/2-(enter and 1 or 0))},.13) end
  if bg then tween(b,{BackgroundColor3=enter and bg:Lerp(ink,.09) or bg}) end
 end
 b.MouseEnter:Connect(function() hover(true) end)
 b.MouseLeave:Connect(function() hover(false) end)
 return b,txt,img
end
local tabs={{name="welcome.lua",code=[=[-- Welcome to noxen
-- A quiet place to write Luau.

local scene = "Moonrise"
local stars = 128

local function greet(name)
    return "Hello, " .. name .. "!"
end

print("Welcome to noxen")
print(greet(scene))]=]}}
local active,serial,page=1,1,"Editor"
local files,logs={},{"●  Local session ready","Preview console • No scripts are executed."}
local query,category="",1
local options={["Auto-exec"]=false,["Anti-AFK"]=false}
local W,H,small,bar,ratio,compact,short
local content,header,modal,drag,grip
local customSize
local render,layout
local function scroll(p,x,y,w,h)
 local s=make("ScrollingFrame",p,{Name="Scroll",Position=U(x,y),Size=U(w,h),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=4,ScrollBarImageColor3=muted,CanvasSize=U(0,0),AutomaticCanvasSize=Enum.AutomaticSize.Y})
 return s
end
local function dialog(title)
 if modal then modal:Destroy() end
 modal=button(window,"",0,0,W,H,function() end,Color3.new())
 modal.BackgroundTransparency=.36
 modal.Name="Modal"
 modal.ZIndex=8
 modal.Active=true
 local card=box(modal,"Dialog",(W-324)/2,(H-194)/2+10,324,194,panel,15)
 tween(card,{Position=U((W-324)/2,(H-194)/2)},.22)
 outline(card)
 label(card,title,18,12,290,36,19,ink,true)
 button(card,"Cancel",18,140,104,36,function() modal:Destroy() modal=nil end)
 return card
end
local function newTab()
 serial+=1
 table.insert(tabs,{name="untitled-"..serial..".lua",code=""})
 active=#tabs
 render("Editor")
end
local function save()
 local tab=tabs[active]
 local card=dialog("Save file")
 local name=field(card,"File name",18,54,288,40)
 name.Text=tab.name
 local note=label(card,"Available during this play session",18,98,288,30,12,muted)
 button(card,"Save",194,140,112,36,function()
  local key=name.Text:match("^%s*(.-)%s*$")
  if key=="" then note.Text="Enter a name" return end
  if not key:match("%.luau?$") then key..=".lua" end
  if files[key] and tab.saved~=key then note.Text="That name is already in use" return end
  files[key]=tab.code
  tab.name,tab.saved=key,key
  table.insert(logs,"Saved  ·  "..key)
  render("Files")
 end,accent,dark)
end
local function buildEditor(p,h)
 local tab=tabs[active]
 local th=short and 39 or 44
 local fh=short and 44 or (compact and 62 or 73)
 local status=short and 24 or 34
 local gutter=small and 33 or (compact and 46 or 65)
 local left=gutter+(small and 10 or compact and 14 or 24)
 local top=root.AbsoluteSize.Y<=570 and 10 or 22
 local fontSize=small and math.min(textSize,12) or textSize
 local spacing=root.AbsoluteSize.Y<=570 and 20 or 25
 local strip=scroll(p,0,0,W,th)
 strip.AutomaticCanvasSize=Enum.AutomaticSize.X
 strip.ScrollBarThickness=1
 strip.BackgroundTransparency=0
 strip.BackgroundColor3=RGB(14,23,34)
 local tw=small and 145 or 177
 for i,t in tabs do
  local x=(i-1)*tw
  local item=box(strip,"Tab",x,0,tw-1,th,i==active and RGB(14,30,38) or RGB(14,23,34))
  local b=button(item,t.name,34,0,tw-65,th,function() active=i render("Editor") end,nil,i==active and ink or muted)
  b.TextTruncate=Enum.TextTruncate.AtEnd
  b.BackgroundTransparency=1
  local circle=box(item,"Lua",small and 12 or 22,th/2-6,12,12,nil,8)
  outline(circle,accent)
  box(circle,"Dot",5,2,4,4,accent,3)
  box(circle,"Satellite",10,-4,5,5,accent,3)
  local close=button(item,"×",tw-39,0,30,th,function()
   if #tabs==1 then return end
   table.remove(tabs,i)
   active=math.clamp(active-(i<active and 1 or 0),1,#tabs)
   render("Editor")
  end,panel,muted)
  close.BackgroundTransparency=1
  if i==active then
   local stripe=box(item,"Underline",0,0,1,2,accent)
   tween(stripe,{Size=U(tw-1,2)})
  end
 end
 local add=button(strip,"+",#tabs*tw,0,50,th,newTab,panel,muted)
 add.BackgroundTransparency=1 add.TextSize=18
 strip.CanvasPosition=V(math.max(0,active*tw-W+50),0)
 local ch=h-th-status-fh
 local code=box(p,"Code",0,th,W,ch,dark)
 code.ClipsDescendants=true
 local bg=art(code,small and portrait or short and landscape or scene,0,0,W,ch)
 if bg then

  -- Preserve the moon's aspect ratio on unusually wide phone screens.
  if not small then
   local natural=W*(short and 252 or 288)/800
   if ch<natural-4 then
    bg.Size=U(W,natural)
    bg.Position=U(0,(ch-natural)*.315)
   elseif ch>natural+4 then
    local width=W*ch/natural
    bg.Size=U(width,ch)
    bg.Position=U((W-width)*.819,0)
   end
  end
  make("UIGradient",bg,{Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,1),NumberSequenceKeypoint.new(.41,.8),NumberSequenceKeypoint.new(.75,small and .58 or 0),NumberSequenceKeypoint.new(1,small and .33 or 0)})})
 end
 box(code,"GutterRule",gutter-1,0,1,ch,RGB(21,33,45))
 local s=scroll(code,0,0,W,ch)
 s.AutomaticCanvasSize=Enum.AutomaticSize.None
 s.ScrollBarThickness=0
 local currentLine=box(s,"CurrentLine",0,top,gutter-1,spacing,RGB(17,34,44))
 box(currentLine,"Marker",0,0,2,spacing,accent)
 local numbers=label(s,"",0,top,gutter-10,ch,fontSize,muted)
 numbers.TextTruncate=Enum.TextTruncate.None
 local function style(o)
  o.Font=Enum.Font.Code
  o.TextYAlignment=Enum.TextYAlignment.Top
  o.TextXAlignment=Enum.TextXAlignment.Left
  o.TextSize=fontSize
  o.LineHeight=spacing/fontSize
 end
 style(numbers)
 numbers.TextXAlignment=Enum.TextXAlignment.Right
 local color=label(s,"",left,top,W-left,ch,fontSize)
 style(color)
 color.RichText=true
 color.TextTruncate=Enum.TextTruncate.None
 local input=make("TextBox",s,{Name="Source",Text=tab.code,Position=U(left,top),BackgroundTransparency=1,MultiLine=true,ClearTextOnFocus=false,TextColor3=ink,TextTransparency=1})
 style(input)
 local function paint()
  tab.code=input.Text
  local lines=string.split(tab.code,"\n")
  local nums,rich,width={},{},0
  for i,str in lines do
   nums[i]=tostring(i)
   width=math.max(width,#str)
   local escaped=str:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")
   if str:match("^%s*%-%-") then escaped='<i><font color="#92aebe">'..escaped..'</font></i>'
   else
    escaped=escaped:gsub("(%a+)",function(word)
     if word=="local" or word=="function" or word=="return" or word=="end" then return '<font color="#cbaaff">'..word..'</font>' end
     if word=="print" or word=="greet" then return '<font color="#87ceff">'..word..'</font>' end
    end)
    if not escaped:find("<font",1,true) or str:find('"',1,true) then
     -- Color string literals before rendering the line in RichText.
     escaped=escaped:gsub('("[^"]*")',function(q)
      if q:sub(2,2)=="#" then return q end
      return '<font color="#94eac7">'..q..'</font>'
     end)
    end
    escaped=escaped:gsub("(%s)(%d+)$",'%1<font color="#ffc797">%2</font>')
   end
   rich[i]=escaped
  end
  numbers.Text=table.concat(nums,"\n")
  color.Text=table.concat(rich,"\n")
  local height=math.max(ch,#lines*spacing+top*2)
  local wide=math.max(W,width*fontSize*.62+left+12)
  s.CanvasSize=U(wide,height)
  numbers.Size=U(gutter-(small and 7 or compact and 12 or 19),height)
  input.Size=U(wide-left-4,height)
  color.Size=input.Size
  if bg then bg.ImageTransparency=width>44 and .8 or 0 end
 end
 paint()
 input:GetPropertyChangedSignal("Text"):Connect(paint)
 input.Focused:Connect(function() color.Visible=false input.TextTransparency=0 end)
 input.FocusLost:Connect(function() color.Visible=true input.TextTransparency=1 end)
 local st=box(p,"Status",0,h-fh-status,W,status,RGB(12,22,33))
 local pad=compact and 12 or 24
 if not small then
  box(st,"Ready",pad,status/2-3,6,6,accent,4)
  label(st,"Local session",pad+15,0,135,status,12,muted)
 end
 local cx=W-(small and 180 or 250)
 local cursor=label(st,"Ln 1, Col 1",cx,0,95,status,12,muted)
 label(st,"Luau    UTF-8",cx+90,0,92,status,12,muted)
 if not small then label(st,DateTime.now():FormatLocalTime("LT","en-us"),W-76,0,75,status,12,muted) end
 input:GetPropertyChangedSignal("CursorPosition"):Connect(function()
  if input.CursorPosition<1 then return end
  local prefix=input.Text:sub(1,input.CursorPosition-1)
  local _,n=prefix:gsub("\n","")
  cursor.Text="Ln "..(n+1)..", Col "..(#prefix:match("[^\n]*$")+1)
  tween(currentLine,{Position=U(0,top+n*spacing)},.08)
 end)
 local bh=short and 32 or 39
 local y=h-fh+(fh-bh)/2
 local x=short and 12 or compact and 10 or 22
 local function action(name,key,w,callback,bg,fg,caption)
  local b=symbolButton(p,name,key,x,y,w,bh,callback,bg or RGB(22,34,46),fg or ink,caption)
  x+=w+(compact and 6 or 10)
  return b
 end
 local function preview()
  table.insert(logs,"Preview  ·  "..tab.name.."  ·  "..#tab.code.." bytes")
  render("Console")
 end
 input.InputBegan:Connect(function(i)
  if i.KeyCode==Enum.KeyCode.Return and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
   task.defer(preview)
  end
 end)
 local function manualPaste()
  input:CaptureFocus()
  input.CursorPosition=#input.Text+1
  cursor.Text="Use Paste"
 end
 action("Save","save",small and 70 or 87,save,nil,accent,true)
 local run=action("Execute","run",compact and 97 or 159,preview,accent,dark,true)
 if not compact then
  local key=box(run,"Shortcut",102,5,47,bh-10,RGB(111,221,192),5)
  label(key,"Ctrl",6,0,30,bh-10,11,dark)
  box(key,"Return",30,(bh-10)/2,10,1,dark)
  box(key,"Stem",39,(bh-10)/2-5,1,6,dark)
 end
 action("Paste","paste",small and 36 or 91,manualPaste,nil,nil,not small)
 action("Clear","clear",small and 36 or 88,function() input.Text="" end,nil,nil,not small)
 local cw=small and 38 or 165
 x=W-cw-(short and 12 or compact and 10 or 22)
 action("Execute clipboard","runClip",cw,function()
  local card=dialog("Clipboard preview")
  local paste=field(card,"Paste text here",18,59,288,45)
  button(card,"Preview",190,140,115,36,function()
   table.insert(logs,"Clipboard preview  ·  "..#paste.Text.." bytes")
   render("Console")
  end,accent,dark)
 end,RGB(19,40,46),accent,not small)
end
local samples={
 {"Aurora lighting","Northpoint","World","A shifting sky over a mountain lake."},
 {"Compass HUD","Summit Trail","Interface","A compass with waypoint markers."},
 {"Forest ambience","Pine Hollow","Audio","Wind and distant birds."},
 {"Quest journal","Summit Trail","Interface","Objectives and completed quests."},
 {"Day & night","Northpoint","World","A transition from dawn to dusk."},
 {"Lake soundscape","Pine Hollow","Audio","Rain on the shore."}
}
local categories={"All","World","Interface","Audio"}
local thumbnails={}
local function cloud(p,h)
 if not thumbnails[1] and scene then
  for _,module in {assets.CardsA,assets.CardsB} do
   for _,spec in require(module) do table.insert(thumbnails,texture(spec)) end
  end
 end
 local pad=math.clamp(.03*W,15,36)
 local view=scroll(p,0,0,W,h)
 label(view,"Cloud",pad,pad,165,30,23,ink,true)
 label(view,"ScriptBlox preview · Sample results only",pad,pad+34,W-pad*2,20,13,muted)
 local count=label(view,"",W-pad-50,pad+10,50,30,13,muted)
 local search=field(view,"Search by title or game",pad,pad+76,W-pad*2-110,43)
 search.TextXAlignment=Enum.TextXAlignment.Left
 make("UIPadding",search,{PaddingLeft=UDim.new(0,12)})
 search.Text=query
 button(view,categories[category].."   v",W-pad-102,pad+76,102,43,function()
  category=category%4+1 render("Cloud")
 end,line,accent)
 local grid=box(view,"Results",pad,pad+137,W-pad*2,0)
 local cols=math.max(1,math.floor((W-2*pad-4)/252))
 local width=math.floor((W-2*pad+14)/cols)-14
 local function refresh()
  grid:ClearAllChildren()
  view.CanvasPosition=V(0,0)
  query=search.Text
  local n=0
  for i,item in samples do
   if (category==1 or categories[category]==item[3]) and (item[1].." "..item[2]):lower():find(query:lower(),1,true) then
    local x,y=n%cols*(width+14),math.floor(n/cols)*193
    local b=button(grid,"",x,y+8,width,179,function()
     local card=dialog(item[1])
     label(card,item[2].."   /   "..item[3],18,51,290,25,13,accent)
     label(card,item[4],18,84,290,30,13,muted)
    end)
    b.Name=item[1]
    b.UICorner.CornerRadius=UDim.new(0,14)
    local edge=outline(b)
    b.MouseEnter:Connect(function() tween(edge,{Color=accent}) end)
    b.MouseLeave:Connect(function() tween(edge,{Color=line}) end)
    b.BackgroundColor3=RGB(19,33,47)
    local img=art(b,thumbnails[i] or scene,0,0,width,108)
    if img then img.ScaleType=Enum.ScaleType.Crop round(img,10) end
    label(b,item[1],15,117,width-30,25,15,ink,true)
    label(b,item[2].."  ·  "..item[3],15,143,width-30,20,12,muted)
    tween(b,{Position=U(x,y)},.16+n*.025)
    n+=1
   end
  end
  count.Text=n.." of "..#samples
  grid.Size=U(W-pad*2,math.max(1,math.ceil(n/cols))*193)
  if n==0 then label(grid,"No matching samples",6,0,260,40,14,muted) end
 end
 search:GetPropertyChangedSignal("Text"):Connect(refresh)
 refresh()
end
local function settings(p,h)
 local s=scroll(p,0,0,W,h)
 local pad=math.clamp(W*.03,15,36)
 label(s,"Settings",pad,pad,W-60,30,23,ink,true)
 label(s,"Customize your workspace",pad,pad+34,W-60,20,13,muted)
 local w=small and W-2*pad or (W-2*pad-14)/2
 local y=pad+76
 local function group(title,x,top)
  local g=box(s,title,x,top+8,w,214,RGB(19,33,47),14)
  outline(g)
  label(g,title,18,13,w-32,32,14,accent,true)
  tween(g,{Position=U(x,top)},.24)
  return g
 end
 local look=group("Appearance",pad,y)
 local auto=group("Automation",small and pad or pad+w+14,small and y+228 or y)
 local function row(g,title,n)
  local r=box(g,title,18,49+(n-1)*49,w-36,49)
  if n>1 then box(r,"Rule",0,0,w-36,1,line) end
  label(r,title,0,0,w-170,49,13)
  return r
 end
 local palette=row(look,"Accent",1)
 for i,c in {mint,RGB(134,204,255),RGB(194,170,255),RGB(255,213,136)} do
  local sw=button(palette,"",w-168+i*29,13,22,22,function() accent=c render("Settings") end,c)
  sw.UICorner.CornerRadius=UDim.new(1,0)
  if accent==c then outline(sw,ink).Thickness=2 end
 end
 local size=row(look,"Font size",2)
 local track=button(size,"",w-148,8,110,32,function() end)
 track.BackgroundTransparency=1
 box(track,"Track",0,13,110,6,muted,4)
 local fill=box(track,"Fill",0,13,(textSize-12)*27.5,6,accent,4)
 local knob=box(track,"Thumb",(textSize-12)*27.5-7,9,14,14,accent,7)
 local adjusting
 local function update(i)
  textSize=12+math.clamp(math.round((i.Position.X-track.AbsolutePosition.X)*4/track.AbsoluteSize.X),0,4)
  tween(fill,{Size=U((textSize-12)*27.5,6)},.08)
  tween(knob,{Position=U((textSize-12)*27.5-7,9)},.08)
 end
 track.InputBegan:Connect(function(i)
  if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then adjusting=i update(i) end
 end)
 track.InputChanged:Connect(function(i)
  if adjusting and (i==adjusting or i.UserInputType==Enum.UserInputType.MouseMovement) then update(i) end
 end)
 track.InputEnded:Connect(function(i) if i==adjusting then adjusting=nil end end)
 for i,title in {"Animations","Auto-exec","Anti-AFK"} do
  local r=row(i==1 and look or auto,title,i==1 and 3 or i-1)
  local on=if i==1 then motion else options[title]
  local toggle,thumb
  local function paintSwitch()
   tween(toggle,{BackgroundColor3=on and panel:Lerp(accent,.35) or RGB(42,42,54)})
   tween(thumb,{Position=U(on and 17 or 3,3),BackgroundColor3=on and accent or muted})
  end
  toggle=button(r,"",w-70,15,34,20,function()
   on=not on
   if i==1 then motion=on else options[title]=on end
   paintSwitch()
  end,line)
  thumb=box(toggle,"Thumb",3,3,14,14,muted,7)
  paintSwitch()
 end
 local desc=label(auto,"Preview only. These switches have no effect on gameplay or scripts.",18,148,w-36,52,13,muted)
 desc.TextWrapped=true
end
local nav={"Editor","Console","Cloud","Files","Settings"}
local buttons,highlight,brand={}
local function dragStart(o,i)
 if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
  drag={target=o,input=i,start=i.Position,pos=o.AbsolutePosition+o.AbsoluteSize/2-root.AbsolutePosition,moved=false}
 end
end
local function headerUI()
 if header then header:Destroy() end
 if grip then grip:Destroy() end
 header=box(window,"Navigation",0,0,W,bar)
 local showBrand=W>365
 if showBrand then
  brand=mark(header,small and 6 or compact and 12 or 24,(bar-37)/2)
  if W>740 then label(header,"noxen",73,0,107,bar,23,ink,true) end
 else brand=nil end
 local navW=small and 145 or compact and 326 or 370
 local start=math.floor((W-navW)/2)-(small and 8 or 10)
 local railH=short and 34 or 44
 box(header,"Rail",start,(bar-railH)/2,navW,railH,dark,12)
 local step=(navW-8)/4
 highlight=box(header,"Selection",start+4,(bar-railH)/2+3,step-2,railH-6,RGB(23,46,50),9)
 outline(highlight,RGB(39,76,77))
 for i,key in {"scripts","console","cloud","files"} do
  local title=nav[i]
  local b,txt,img=symbolButton(header,title,key,start+4+(i-1)*step,(bar-railH)/2+3,step-2,railH-6,function() render(title) end,nil,muted,not small)
  if txt and compact then txt.TextSize=12 txt.Position=U(27,0) txt.Size=U(step-27,railH-6) end
  if img and compact and not small then img.Position=U(5,(railH-24)/2) end
  buttons[i]=b
 end
 local gap=small and 34 or 41
 local right=W-(small and 2 or 20)
 if W>740 then
  symbolButton(header,"Home","home",right-gap*3-14,(bar-34)/2,36,34,function() render("Editor") end)
  box(header,"Divider",right-51,bar/2-10,1,20,line)
 end
 buttons[5]=symbolButton(header,"Settings","settings",right-gap*2-(small and 0 or 14),(bar-34)/2,34,34,function() render("Settings") end)
 symbolButton(header,"Minimize","close",right-gap,(bar-34)/2,34,34,function()
  restoreChat()
  launch.Visible=true
  if backdrop then tween(backdrop,{ImageTransparency=1}) end
  tween(window,{Position=launch.Position},.2)
  tween(scale,{Scale=.04},.2)
  task.delay(motion and .21 or 0,function() if launch.Visible then window.Visible=false end end)
 end)
 if not short and not small then
  grip=box(window,"Resize",W-21,H-21,21,21)
  grip.ZIndex=7
  for i=0,1 do
   local l=box(grip,"Line",3+i*4,11+i*3,13-i*4,1,muted)
   l.Rotation=-45
  end
  grip.Active=true
  grip.InputBegan:Connect(function(i)
   if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
    drag={target="resize",input=i,start=i.Position,origin=window.AbsolutePosition-root.AbsolutePosition,size=window.AbsoluteSize}
   end
  end)
 end
 header.InputBegan:Connect(function(i) dragStart(window,i) end)
end
render=function(key)
 local old=table.find(nav,page)
 page=key
 if modal then modal:Destroy() modal=nil end
 if content then content:Destroy() end
 local idx=table.find(nav,key)
 highlight.Visible=idx~=5
 buttons[5].BackgroundTransparency=idx==5 and 0 or 1
 buttons[5].BackgroundColor3=dark:Lerp(accent,.13)
 if idx~=5 then tween(highlight,{Position=buttons[idx].Position,BackgroundColor3=dark:Lerp(accent,.13)}) end
 for i,b in buttons do
  local c=i==idx and accent or muted
  if b:FindFirstChild("Label") then tween(b.Label,{TextColor3=c}) end
  if b:FindFirstChild("Artwork") then tween(b.Artwork,{ImageColor3=c}) end
 end
 if brand and brand:IsA("ImageLabel") then brand.ImageColor3=accent end
 if icon:IsA("ImageLabel") then icon.ImageColor3=accent end
 rim.Color=accent
 local h=H-bar
 content=box(window,key,math.sign(idx-old)*12,bar+5,W,h)
 tween(content,{Position=U(0,bar)})
 if key=="Editor" then buildEditor(content,h) return end
 make("UIGradient",content,{Color=ColorSequence.new(RGB(16,30,44),dark),Rotation=55})
 content.BackgroundColor3=Color3.new(1,1,1)
 content.BackgroundTransparency=0
 round(content,14)
 if key=="Console" then label(content,key,22,6,135,48,22,ink,true) end
 if key=="Settings" then settings(content,h)
 elseif key=="Cloud" then

  cloud(content,h)
 elseif key=="Console" then
  button(content,"Clear log",W-115,6,95,35,function() table.clear(logs) render(page) end)
  local s=scroll(content,16,55,W-32,h-67)
  s.BackgroundColor3=dark s.BackgroundTransparency=0
  for i,msg in logs do
   local l=label(s,msg,14,10+(i-1)*29,W-65,29,14,i==1 and accent or muted)
   l.Font=Enum.Font.Code
  end
  s.CanvasPosition=V(0,math.max(0,#logs*29+12-h+67))
 else
  local pad=math.clamp(W*.03,15,36)
  label(content,"Files",pad,pad,130,30,23,ink,true)
  label(content,"Saved for this session",pad,pad+34,W-2*pad,20,13,muted)
  button(content,"+ New file",W-pad-109,pad+4,109,39,newTab,accent,dark)
  local s=scroll(content,pad,pad+76,W-2*pad,h-pad-80)
  local names={}
  for name in files do table.insert(names,name) end
  table.sort(names)
  if #names==0 then label(s,"Use Save in the editor to add a file.",0,0,W-pad*2,30,14) end
  for i,name in names do
   local b=button(s,"",0,8+(i-1)*59,W-pad*2-7,50,function()
    for j,t in tabs do if t.saved==name then active=j render("Editor") return end end
    table.insert(tabs,{name=name,saved=name,code=files[name]})
    active=#tabs render("Editor")
   end,RGB(19,33,47))
   b.Name=name
   outline(b)
   local dot=box(b,"Lua",18,18,13,13,nil,7)
   outline(dot,accent)
   box(dot,"Dot",5,2,4,4,accent,2)
   label(b,name,45,0,W-pad*2-142,50,14,ink,true)
   label(b,"Open  →",W-pad*2-86,0,73,50,13,accent,true)
   tween(b,{Position=U(0,2+(i-1)*59)})
  end
 end
end
local function clamp(pos,half)
 local v=root.AbsoluteSize
 return U(math.clamp(pos.X,half.X,math.max(half.X,v.X-half.X)),math.clamp(pos.Y,half.Y,math.max(half.Y,v.Y-half.Y)))
end
launch.InputBegan:Connect(function(i) dragStart(launch,i) end)
UIS.InputChanged:Connect(function(i)
 if not drag or not (i==drag.input or (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and i.UserInputType==Enum.UserInputType.MouseMovement)) then return end
 local delta=i.Position-drag.start
 if drag.target=="resize" then
  local available=root.AbsoluteSize-drag.origin-V(7,7)
  customSize=V(math.min(available.X,math.max(360,drag.size.X+delta.X)),math.min(available.Y,math.max(300,drag.size.Y+delta.Y)))
  window.Size=U(customSize.X,customSize.Y)
  window.Position=U(drag.origin.X+customSize.X/2,drag.origin.Y+customSize.Y/2)
  return
 end
 if delta.Magnitude<6 then return end
 drag.moved=true
 drag.target.Position=clamp(drag.pos+V(delta.X,delta.Y),drag.target.AbsoluteSize/2)
end)
UIS.InputEnded:Connect(function(i)
 if not drag or i~=drag.input then return end
 if drag.target=="resize" then layout() end
 if drag.target==launch and not drag.moved then
  coverChat()
  if backdrop then tween(backdrop,{ImageTransparency=0}) end
  launch.Visible=false window.Visible=true
  tween(window,{Position=UDim2.fromScale(.5,.5)},.25)
  tween(scale,{Scale=ratio},.25)
 end
 drag=nil
end)
UIS.InputBegan:Connect(function(i)
 if window.Visible and not modal and page=="Editor" and i.KeyCode==Enum.KeyCode.S and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then save() end
end)
layout=function()
 local v=root.AbsoluteSize
 if v.X<1 or v.Y<1 then return end
 local margin=(v.Y<=480 or v.X<=640) and 14 or 34
 ratio=math.min(1,(v.X-margin)/345,(v.Y-margin)/290)
 W=math.floor(math.min(math.clamp(v.X*.79,960,1240),v.X-margin)/ratio)
 H=math.floor(math.min(math.clamp(v.Y*.79,590,790),v.Y-margin)/ratio)
 if customSize then W,H=customSize.X,customSize.Y end
 small=W<=620
 compact=W<=780
 short=v.Y<=480
 bar=short and 39 or compact and 57 or 70
 window.Size=U(W,H)
 if not customSize then window.Position=UDim2.fromScale(.5,.5) end
 scale.Scale=ratio
 launch.Position=U(v.X-48,v.Y-48)
 headerUI()
 render(page)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() customSize=nil layout() end)
layout()
