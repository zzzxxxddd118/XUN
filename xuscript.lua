--[[
================================================================
  徐脚本 · 缝合版   作者: 徐轩轩
  版本号见下方 VER 常量，别在这里写死
  手机版纯GUI · WindUI 界面 · 永不停更
  功能缝合自多个公开脚本思路，统一重写，请勿倒卖
================================================================
]]

local Players          = game:GetService("Players")
local UIS              = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local Lighting         = game:GetService("Lighting")
local Workspace        = game:GetService("Workspace")
local StarterGui       = game:GetService("StarterGui")
local VirtualUser      = game:GetService("VirtualUser")
local TeleportService  = game:GetService("TeleportService")
local TweenService     = game:GetService("TweenService")
local SoundService     = game:GetService("SoundService")
local Teams            = game:GetService("Teams")
local CoreGui          = game:GetService("CoreGui")
local Debris           = game:GetService("Debris")

local lp    = Players.LocalPlayer
local cam   = Workspace.CurrentCamera
local mouse = lp:GetMouse()
local tick_ = tick
local round = math.floor
local fmt   = string.format
local find  = string.find
local sub   = string.sub
local rep   = string.rep
local insert = table.insert
local remove = table.remove

local AUTHOR, HUB, VER = "徐轩轩", "徐脚本", "v9.3"

-- 启动门控：欢迎弹窗点“确定”前，脚本不修改角色/世界，保证零副作用
local started = false

----------------------------------------------------------------
-- 基础工具
----------------------------------------------------------------
local function notify(t, s, d) pcall(function() StarterGui:SetCore("SendNotification",{Title=t,Text=s,Duration=d or 2}) end) end
local function char() return lp.Character or lp.CharacterAdded:Wait() end
local function root() local c=char(); return c and c:FindFirstChild("HumanoidRootPart") end
local function hum()  local c=char(); return c and c:FindFirstChildOfClass("Humanoid") end
local function head() local c=char(); return c and c:FindFirstChild("Head") end
local function backpack() return lp:FindFirstChildOfClass("Backpack") end

local function clip(t) if setclipboard then pcall(setclipboard,tostring(t)); notify("复制",tostring(t),2) else notify("复制","执行器不支持") end end
local function load(url)
    local ok,err = pcall(function()
        local s = game:HttpGet(url); if not s or s=="" then error("空响应") end
        local f = loadstring(s); if not f then error("解析失败") end; f()
    end)
    if not ok then notify("加载失败",tostring(err):sub(1,80),3) end
end
local function new(class, props, parent)
    local o = Instance.new(class)
    if props then for k,v in pairs(props) do pcall(function() o[k]=v end) end end
    if parent then o.Parent = parent end
    return o
end

-- 防挂机
lp.Idled:Connect(function()
    if not S.antiAFK then return end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:Button2Down(Vector2.new(0,0),cam.CFrame); task.wait(1)
        VirtualUser:Button2Up(Vector2.new(0,0),cam.CFrame)
    end)
end)

----------------------------------------------------------------
-- 状态表
----------------------------------------------------------------
local S = {
    -- 移动
    fly=false, flyMode="普通", noclip=false, infJump=false, lowGrav=false, anchored=false, antiAFK=true,
    antiFall=false, tpWalk=false, airWalk=false, ballMode=false,
    moveMod=false, walkSpeed=16, flySpeed=60, jumpPower=50, gravity=1, hipHeight=0,
    flyUp=false, flyDown=false, flyForward=false, flyBack=false, flyLeft=false, flyRight=false,
    -- 视觉 / ESP / 自瞄
    esp=false, espName=true, espDist=true, espHealth=true, espWeapon=false, espBox=false,
    espTeam=false, espChams=false, espTracers=false, espSnap=false,
    nightVision=false, fullBright=false, watermark=true, fov=70, camDist=128,
    aimbot=false, aimFOV=120, aimSmooth=0.35, aimPart="头部", aimTeam=false, aimWall=true, aimSnap=false,
    aimMode="最近", aimPrediction=0,
    -- 玩家
    invis=false, god=false, ragdoll=false, hitbox=false, antiFling=false, spin=false,
    bodyScale=1, maxHp=100, freeCam=false, freeMove=false,
    target="无", pull=false, loopTp=false, loopBring=false,
    -- 恶搞
    fakeLag=false, chatSpam=false, spamText="徐脚本永不停更", animId="",
    -- 功能
    autoInteract=false, fastInteract=false, fastPickup=false, autoRespawn=false, antiAFK=true,
    noIdle=false, clickTp=false,
    autoWalk=false, autoJump=false, autoSpin=false, globalMute=false,
    rainbow=false, aura=false, autoCollect=false,
    -- 扩展：移动
    superProtect=false, antiVoid=false, doubleJump=false, bridge=false, noSlow=false,
    spider=false, autoClimb=false, parachute=false, jetpack=false,
    -- 扩展：视觉
    xray=false, chamsNeon=false, espSkeleton=false, espHeadCircle=false, espHealthBar=false,
    noFog=false, removeWater=false, hlItems=false, espMaxDist=2000,
    radar=false, hud=false, screenFx="无",
    -- 扩展：世界/建造
    gravGun=false, deleteTouch=false, anchorTouch=false,
    autoDoor=false,
    -- 扩展：战斗
    autoClick=false, clickRate=8, reach=false, reachDist=12, fastAttack=false,
    -- 扩展：恶搞
    bigHead=false, noHead=false, fireBody=false, disco=false, adBoard=false, adText="徐脚本永不停更",
    -- 扩展：服务器
    autoRejoin=false,
}

local oldLight = {Ambient=Lighting.Ambient,Brightness=Lighting.Brightness,ClockTime=Lighting.ClockTime,FogEnd=Lighting.FogEnd,FogColor=Lighting.FogColor,OutdoorAmbient=Lighting.OutdoorAmbient}
local bg,bv,flySeat,spinAV,ball,ragdolls = nil,nil,nil,nil,nil,{}
local flygui   -- 飞行触屏 GUI（欢迎弹窗后构建，前向声明供预设函数引用）
local oldCam, fcCenter, fcYaw, fcPitch, fcDist
local drawings = {}
local aimConn

----------------------------------------------------------------
-- 玩家工具
----------------------------------------------------------------
local function players(skipSelf)
    local t = {}
    for _,p in ipairs(Players:GetPlayers()) do if not (skipSelf and p==lp) then t[#t+1]=p end end
    return t
end
local function pr(p) return p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function ph(p) return p and p.Character and p.Character:FindFirstChildOfClass("Humanoid") end
local function phead(p) return p and p.Character and p.Character:FindFirstChild("Head") end
local function getTarget() if S.target=="无" or S.target=="" then return nil end return Players:FindFirstChild(S.target) end
local function weaponOf(p)
    local w
    pcall(function() local c=p.Character if c then for _,t in ipairs(c:GetChildren()) do if t:IsA("Tool") then w=t.Name break end end end end)
    return w
end
local function teamColor(p)
    local ok,c = pcall(function()
        local t=p.Team; if t then return t.TeamColor.Color end
        local h=ph(p); if h and h.Health>0 then return Color3.fromRGB(80,255,120) end
        return Color3.fromRGB(255,70,70)
    end)
    return ok and c or Color3.fromRGB(255,70,70)
end
local function sameTeam(p)
    if not S.aimTeam then return false end
    local ok,r = pcall(function() return lp.Team and p.Team and lp.Team==p.Team end)
    return ok and r
end

----------------------------------------------------------------
-- Drawing（执行器绘图 API，方框/射线/FOV圈）
----------------------------------------------------------------
local function hasDrawing() return type(Drawing)=="table" or type(Drawing)=="userdata" end
local function dnew(kind, props)
    local ok,o = pcall(function() return Drawing.new(kind) end)
    if not ok or not o then return nil end
    for k,v in pairs(props or {}) do pcall(function() o[k]=v end) end
    drawings[#drawings+1]=o
    return o
end
local function clearDrawings() for _,d in ipairs(drawings) do pcall(function() d:Remove() end) end drawings={} end

local function worldToViewport(pos)
    local v, on = cam:WorldToViewportPoint(pos)
    return Vector2.new(v.X,v.Y), on, v.Z
end

----------------------------------------------------------------
-- 移动：飞行（触屏方向）
----------------------------------------------------------------
local flyAttach, flyAO, flyLV = nil, nil, nil
local function stopFly()
    if flyAttach then flyAttach:Destroy();flyAttach=nil end
    if flyAO then flyAO:Destroy();flyAO=nil end
    if flyLV then flyLV:Destroy();flyLV=nil end
    if flySeat then pcall(function() local h=hum() if h then h.Sit=false end end); flySeat:Destroy();flySeat=nil end
    local h=hum(); if h then h.PlatformStand=false end
    S.flyUp,S.flyDown,S.flyForward,S.flyBack,S.flyLeft,S.flyRight=false,false,false,false,false,false
end

local function flyStep()
    local r,h = root(),hum() if not r or not h then return end
    if S.flyMode=="座椅" then
        local look = cam.CFrame.LookVector
        local flat = Vector3.new(look.X,0,look.Z); flat = flat.Magnitude>0.01 and flat.Unit or Vector3.new(0,0,-1)
        local vel = Vector3.zero
        if S.flyForward then vel=vel+flat*S.flySpeed end
        if S.flyBack    then vel=vel-flat*S.flySpeed end
        if S.flyUp      then vel=vel+Vector3.new(0,S.flySpeed,0) end
        if S.flyDown    then vel=vel-Vector3.new(0,S.flySpeed,0) end
        if not flySeat or not flySeat.Parent then
            flySeat=new("VehicleSeat",{Name="XuSeat",Transparency=1,CanCollide=false,Anchored=false,CFrame=r.CFrame},Workspace)
            task.wait(0.1); pcall(function() h:Sit(flySeat) end)
        end
        if flySeat then flySeat.Velocity=vel; flySeat.CFrame=CFrame.new(flySeat.Position,flySeat.Position+flat) end
    else
        -- 摇杆飞行：推移动方向盘就飞，松就悬停，方向跟随相机
        if not flyAttach then
            flyAttach=new("Attachment",{Name="XuFlyAttach"},r)
            flyAO=new("AlignOrientation",{Mode=Enum.OrientationAlignmentMode.OneAttachment,RigidityEnabled=true,MaxTorque=Vector3.new(9e9,9e9,9e9),Attachment0=flyAttach},r)
            flyLV=new("LinearVelocity",{MaxForce=9e9,Attachment0=flyAttach},r)
        end
        local moveDir = h.MoveDirection
        if moveDir.Magnitude > 0.1 then
            local worldDir = cam.CFrame:VectorToWorldSpace(moveDir)
            flyLV.VectorVelocity = worldDir * S.flySpeed
            flyAO.CFrame = CFrame.new(r.Position, r.Position + worldDir)
        else
            flyLV.VectorVelocity = Vector3.zero
        end
    end
end

----------------------------------------------------------------
-- 移动：踏空（脚下持续生成短暂平台）
----------------------------------------------------------------
local airParts = {}
local function airWalkStep()
    local r=root() if not r then return end
    local p = new("Part",{
        Size=Vector3.new(6,1,6),Material=Enum.Material.ForceField,Transparency=0.5,
        Color=Color3.fromRGB(120,170,255),Anchored=true,CanCollide=true,CFrame=CFrame.new(r.Position-Vector3.new(0,3,0))
    },Workspace)
    airParts[#airParts+1]=p
    Debris:AddItem(p,0.6)
end

----------------------------------------------------------------
-- 移动：滚球
----------------------------------------------------------------
local function setBall(on)
    local r=root() if not r then return end
    if on then
        if ball then return end
        ball=new("Part",{Shape=Enum.PartType.Ball,Size=Vector3.new(8,8,8),Material=Enum.Material.SmoothPlastic,
            Color=Color3.fromRGB(90,150,255),CanCollide=true},Workspace)
        local w = Instance.new("WeldConstraint"); w.Part0=ball; w.Part1=r; w.Parent=ball; ball.Massless=true
        r.CanCollide=false
    else
        if ball then ball:Destroy();ball=nil end
        r.CanCollide=true
    end
end

----------------------------------------------------------------
-- 视觉：ESP
----------------------------------------------------------------
local function espFor(p)
    if not p or not p.Character then return end
    local c=p.Character; local hd=c:FindFirstChild("Head"); local h=c:FindFirstChildOfClass("Humanoid")
    if S.esp then
        local hl=c:FindFirstChild("XuHL")
        if S.espChams then
            if not hl then pcall(function()
                hl=new("Highlight",{Name="XuHL",FillColor3=teamColor(p),OutlineColor3=Color3.new(1,1,1),
                    FillTransparency=0.55,OutlineTransparency=0,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop},c)
            end) end
        elseif hl then hl:Destroy() end
        if hd then
            local bb=hd:FindFirstChild("XuBB")
            if not bb then
                bb=new("BillboardGui",{Name="XuBB",Size=UDim2.new(0,180,0,64),StudsOffset=Vector3.new(0,2.8,0),
                    AlwaysOnTop=true,MaxDistance=2000},hd)
                local function mk(n,y,col,sz,bold) new("TextLabel",{Name=n,Size=UDim2.new(1,0,0,y==0 and 15 or 13),
                    Position=UDim2.new(0,0,0,y),BackgroundTransparency=1,TextColor3=col,TextSize=sz,
                    Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,TextStrokeTransparency=0.3,Text=""},bb) end
                mk("N",0,Color3.new(1,1,1),14,true); mk("D",15,Color3.fromRGB(120,255,140),12)
                mk("H",28,Color3.fromRGB(255,120,120),12); mk("W",41,Color3.fromRGB(255,220,110),12)
            end
            bb.N.Visible=S.espName; bb.D.Visible=S.espDist; bb.H.Visible=S.espHealth; bb.W.Visible=S.espWeapon
            local mr=root()
            if S.espName then bb.N.Text=p.DisplayName~="" and p.DisplayName or p.Name end
            if S.espDist and mr then bb.D.Text=round((hd.Position-mr.Position).Magnitude).."m" end
            if S.espHealth and h then bb.H.Text="HP "..round(h.Health).."/"..round(h.MaxHealth) end
            if S.espWeapon then local w=weaponOf(p); bb.W.Text=w and (" "..w) or "" end
        end
    else
        local hl=c:FindFirstChild("XuHL"); if hl then hl:Destroy() end
        if hd then local bb=hd:FindFirstChild("XuBB"); if bb then bb:Destroy() end end
    end
end

local function clearAllEsp()
    for _,p in ipairs(Players:GetPlayers()) do
        if p.Character then
            local hl=p.Character:FindFirstChild("XuHL"); if hl then hl:Destroy() end
            local hd=p.Character:FindFirstChild("Head"); if hd then local bb=hd:FindFirstChild("XuBB"); if bb then bb:Destroy() end end
        end
    end
    clearDrawings()
end

-- 方框/射线 ESP（Drawing）
local boxCache = {}
local function boxEsp()
    if not (S.esp and (S.espBox or S.espTracers)) then
        if next(boxCache) then for _,v in pairs(boxCache) do pcall(function() v.b:Remove();v.t:Remove() end) end boxCache={} end
        return
    end
    if not hasDrawing() then return end
    local seen={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=lp and p.Character then
            local r=pr(p); local h=ph(p)
            if r and h and h.Health>0 and not sameTeam(p) then
                seen[p]=true
                local c=teamColor(p)
                if not boxCache[p] then
                    local b=dnew("Square",{Thickness=1.4,Filled=false,Color=c,Transparency=1,Visible=false})
                    local t=dnew("Line",{Thickness=1,Color=c,Transparency=1,Visible=false})
                    boxCache[p]={b=b,t=t}
                end
                local o=boxCache[p]
                local top,on = worldToViewportPoint(r.Position+Vector3.new(0,3,0))
                local bot    = worldToViewportPoint(r.Position-Vector3.new(0,3,0))
                if on then
                    local hgt=math.abs(top.Y-bot.Y); local wid=hgt*0.55
                    if S.espBox and o.b then o.b.Size=Vector2.new(wid,hgt); o.b.Position=Vector2.new(top.X-wid/2,top.Y); o.b.Color=c; o.b.Transparency=0; o.b.Visible=true
                    elseif o.b then o.b.Visible=false end
                    if S.espTracers and o.t then
                        o.t.From=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y)
                        o.t.To=Vector2.new(top.X,bot.Y); o.t.Color=c; o.t.Transparency=0.15; o.t.Visible=true
                    elseif o.t then o.t.Visible=false end
                else
                    if o.b then o.b.Visible=false end; if o.t then o.t.Visible=false end
                end
            end
        end
    end
    for p,o in pairs(boxCache) do if not seen[p] then pcall(function() o.b:Remove();o.t:Remove() end) boxCache[p]=nil end end
end

----------------------------------------------------------------
-- 自瞄
----------------------------------------------------------------
local function aimPart(p)
    local c=p.Character
    if S.aimPart=="头部" then return c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart") end
    if S.aimPart=="躯干" then local u= c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso"); return u or c:FindFirstChild("HumanoidRootPart") end
    return c:FindFirstChild("HumanoidRootPart")
end

local X = {}   -- 扩展功能模块表（避免主函数 local 超 200 上限）
local function closestInFov()
    local best, bestAng
    local center=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=lp then
            local h=ph(p); local r=pr(p)
            if h and r and h.Health>0 and not sameTeam(p) then
                if S.aimWall or (function() local rp=raycast(center) return true end) then
                    local score = X.aimScore and X.aimScore(p,center) or math.huge
                    if score<math.huge then
                        local hp=aimPart(p)
                        local sp,on=worldToViewportPoint(hp.Position)
                        if on and score<=S.aimFOV and (not bestAng or score<bestAng) then bestAng=score; best=p end
                    end
                end
            end
        end
    end
    return best
end

local fovCircle
local function drawFovCircle()
    if S.aimbot and hasDrawing() then
        if not fovCircle then fovCircle=dnew("Circle",{Thickness=1.2,NumSides=48,Color=Color3.fromRGB(255,80,80),Transparency=0.4,Filled=false}) end
        fovCircle.Radius=S.aimFOV; fovCircle.Center=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2); fovCircle.Visible=true
    elseif fovCircle then fovCircle.Visible=false end
end

local function aimbotStep()
    if not S.aimbot then return end
    local target = closestInFov()
    if not target then return end
    local hp=aimPart(target); if not hp then return end
    local aimAt = (X.predictPos and X.predictPos(target,hp)) or hp.Position
    local cf = CFrame.new(cam.CFrame.Position, aimAt)
    if S.aimSnap then
        cam.CFrame=cf
    else
        cam.CFrame=cam.CFrame:Lerp(cf, math.clamp(S.aimSmooth,0.05,1))
    end
end

----------------------------------------------------------------
-- 视觉：光影 / 天空 / 材质
----------------------------------------------------------------
local function setFullBright(on)
    if on then
        Lighting.Ambient=Color3.new(1,1,1); Lighting.OutdoorAmbient=Color3.new(1,1,1)
        Lighting.Brightness=2; Lighting.ClockTime=14; Lighting.FogEnd=100000
    else
        Lighting.Ambient=oldLight.Ambient; Lighting.OutdoorAmbient=oldLight.OutdoorAmbient
        Lighting.Brightness=oldLight.Brightness; Lighting.ClockTime=oldLight.ClockTime; Lighting.FogEnd=oldLight.FogEnd
    end
end

local function setSky(id)
    local old=Lighting:FindFirstChildOfClass("Sky"); if old then old:Destroy() end
    if not id or id=="" then return end
    local sky=new("Sky",{SunAngularSize=11,MoonAngularSize=11},Lighting)
    for _,f in ipairs({"SkyboxBk","SkyboxDn","SkyboxFt","SkyboxLf","SkyboxRt","SkyboxUp"}) do
        pcall(function() sky[f]="rbxassetid://"..id end)
    end
end

local function paintAll(mat)
    local n=0
    for _,o in ipairs(Workspace:GetDescendants()) do
        if o:IsA("BasePart") and not o:IsDescendantOf(char()) then pcall(function() o.Material=mat end); n=n+1 end
    end
    notify("材质","已替换 "..n.." 个零件",2)
end

local function paintTexture(id)
    local n=0
    for _,o in ipairs(Workspace:GetDescendants()) do
        if (o:IsA("Texture") or o:IsA("Decal")) and not o:IsDescendantOf(char()) then pcall(function() o.Texture="rbxassetid://"..id end); n=n+1 end
    end
    notify("贴图","已替换 "..n.." 张贴图",2)
end

local function removeTextures()
    local n=0
    for _,o in ipairs(Workspace:GetDescendants()) do
        if (o:IsA("Texture") or o:IsA("Decal")) and not o:IsDescendantOf(char()) then o:Destroy(); n=n+1 end
    end
    notify("贴图","已移除 "..n.." 张贴图",2)
end

----------------------------------------------------------------
-- 玩家：布娃娃
----------------------------------------------------------------
local function setRagdoll(on)
    local c,h=char(),hum() if not c or not h then return end
    if on then
        h:ChangeState(Enum.HumanoidStateType.Physics); h.AutoRotate=false
        ragdolls={}
        for _,j in ipairs(c:GetDescendants()) do
            if j:IsA("Motor6D") then
                local a1,a2=new("Attachment",{CFrame=j.C0},j.Part0),new("Attachment",{CFrame=j.C1},j.Part1)
                local s=new("BallSocketConstraint",{Attachment0=a1,Attachment1=a2,LimitsEnabled=true,TwistLimitsEnabled=true},j.Parent)
                ragdolls[j:GetFullName()]={p0=j.Part0,p1=j.Part1,c0=j.C0,c1=j.C1,par=j.Parent}
                j:Destroy()
            end
        end
        local r=root(); if r then r.Velocity=Vector3.new(0,15,0) end
    else
        for _,d in pairs(ragdolls) do new("Motor6D",{Part0=d.p0,Part1=d.p1,C0=d.c0,C1=d.c1},d.par) end
        ragdolls={}
        h:ChangeState(Enum.HumanoidStateType.GettingUp); h.AutoRotate=true
        for _,x in ipairs(c:GetDescendants()) do if x:IsA("BallSocketConstraint") then x:Destroy() end end
    end
end

----------------------------------------------------------------
-- 玩家：传送 / 吸取 / 甩飞 / 核弹
----------------------------------------------------------------
local function tpTo(p, off)
    local tr,r=pr(p),root(); if not tr or not r then return false end
    pcall(function() r.CFrame=tr.CFrame*CFrame.new(off or Vector3.new(0,2,5)); r.AssemblyLinearVelocity=Vector3.zero end)
    return true
end
local function bring(p)
    local tr,r=pr(p),root(); if not tr or not r then return false end
    return pcall(function() tr.CFrame=r.CFrame*CFrame.new(0,2,-5) end)
end
local function fling(p, power, up)
    local tr=pr(p); if not tr then return end
    pcall(function() tr.AssemblyLinearVelocity=Vector3.new(math.random(-power,power),up or 300,math.random(-power,power)) end)
end
local function flingAll(power,up)
    local n=0
    for _,p in ipairs(Players:GetPlayers()) do if p~=lp and pr(p) then fling(p,power or 200,up or 300); n=n+1 end end
    return n
end
local function nuke()
    local r=root(); if not r then return end
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=lp then local tr=pr(p) if tr then pcall(function()
            local dir=(tr.Position-r.Position); dir=Vector3.new(dir.X,math.max(dir.Y,20),dir.Z).Unit
            tr.AssemblyLinearVelocity=dir*400+Vector3.new(0,250,0)
        end) end end
    end
    pcall(function()
        local e=Workspace:FindFirstChildOfClass("Explosion")
        local ex=new("Explosion",{BlastPressure=0,BlastRadius=8,Position=r.Position},Workspace)
        Debris:AddItem(ex,2)
    end)
    notify("核弹","已引爆（FE游戏仅本地特效）",3)
end

----------------------------------------------------------------
-- 玩家：身体部位 / 体型
----------------------------------------------------------------
local function scaleBody(v)
    local h=hum() if not h then return end
    if not h:FindFirstChild("BodyDepthScale") then notify("体型","R6不支持，需要R15",3); return end
    pcall(function()
        h.BodyDepthScale.Value=v
        local w=h:FindFirstChild("BodyWidthScale"); if w then w.Value=v end
        local hh=h:FindFirstChild("BodyHeightScale"); if hh then hh.Value=v end
        local hd=h:FindFirstChild("HeadScale"); if hd then hd.Value=v end
    end)
end
local function resizePart(partName, size)
    local c=char()
    local map={["头部"]="Head",["躯干"]="UpperTorso",["左手"]="LeftHand",["右手"]="RightHand",
        ["左脚"]="LeftFoot",["右脚"]="RightFoot",["左上臂"]="LeftUpperArm",["左下臂"]="LeftLowerArm",
        ["右上臂"]="RightUpperArm",["右下臂"]="RightLowerArm",["左大腿"]="LeftUpperLeg",
        ["左小腿"]="LeftLowerLeg",["右大腿"]="RightUpperLeg",["右小腿"]="RightLowerLeg"}
    local p=c:FindFirstChild(map[partName] or partName)
    if p then pcall(function() p.Size=size end); notify("部位",partName.." 已调整") else notify("部位",partName.." 不存在(R6/R15差异)") end
end

----------------------------------------------------------------
-- 恶搞：动画
----------------------------------------------------------------
local function playAnim(animId, speed)
    local h=hum() if not h then return end
    local an=new("Animator",nil,h)
    local a=new("Animation",{AnimationId="rbxassetid://"..animId})
    pcall(function()
        local track=h.Animator:LoadAnimation(a)
        track.Looped=true; track:Play(); track:AdjustSpeed(speed or 1)
        return track
    end)
end

local function chat(msg)
    pcall(function()
        if syn and syn.chat then syn.chat(msg)
        elseif Slingshot and Slingshot.chat then Slingshot.chat(msg)
        else game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(msg,"All") end
    end)
end

local function fakeLagStep()
    local r=root() if not r then return end
    pcall(function()
        local back=r.CFrame
        r.CFrame=back*CFrame.new((math.random()-0.5)*6,0,(math.random()-0.5)*6)
        task.wait(0.05); r.CFrame=back
    end)
end

----------------------------------------------------------------
-- 功能：建筑工具 / 交互
----------------------------------------------------------------
local function giveBins()
    local bp=backpack() if not bp then notify("建筑","背包未加载"); return end
    local defs={["锤子"]=4,["克隆"]=3,["抓取"]=2}
    for n,t in pairs(defs) do if not bp:FindFirstChild(n) then new("HopperBin",{Name=n,BinType=t},bp) end end
    notify("建筑工具","已发放 锤子/克隆/抓取")
end

local function interactStep()
    if S.autoInteract then pcall(function() for _,o in ipairs(Workspace:GetDescendants()) do if o:IsA("ProximityPrompt") then fireproximityprompt(o) end end end) end
    if S.fastPickup then pcall(function() for _,o in ipairs(Workspace:GetDescendants()) do if o:IsA("ProximityPrompt") then local a=o.ActionText or ""; if find(a,"拾取") or find(a,"拿") or find(a,"pick") or find(a,"Pick") then fireproximityprompt(o) end end end end) end
    if S.fastInteract then pcall(function() for _,o in ipairs(Workspace:GetDescendants()) do
        if o:IsA("ProximityPrompt") then o.HoldDuration=0; o.MaxActivationDistance=20
        elseif o:IsA("ClickDetector") then pcall(function() fireclickdetector(o) end) end
    end end) end
end

----------------------------------------------------------------
-- 扩展功能库 1：高级防护 / 传送点 / 世界工具
----------------------------------------------------------------
-- 超级防甩：速度钳制（吃掉异常 fling 高速，保留正常走路/跳跃，不会定身）
function X.superProtectStep(r)
    if not S.superProtect or not r then return end
    pcall(function()
        local v=r.AssemblyLinearVelocity
        local maxH=S.walkSpeed*1.8+45
        local hv=Vector3.new(v.X,0,v.Z)
        if hv.Magnitude>maxH then
            local cl=hv.Unit*maxH
            r.AssemblyLinearVelocity=Vector3.new(cl.X, math.clamp(v.Y,-140,140), cl.Z)
        end
    end)
end

-- 反虚空：掉出地图自动回到最后安全位置
function X.antiVoidStep(r)
    if not r then return end
    if S.antiVoid then
        if r.Position.Y > -50 then X.safePos=CFrame.new(r.Position) end
        if r.Position.Y < -200 and X.safePos then
            r.CFrame=X.safePos*CFrame.new(0,3,0)
            r.AssemblyLinearVelocity=Vector3.zero
            notify("反虚空","已把你拉回安全位置",3)
        end
    elseif not X.safePos then X.safePos=CFrame.new(r.Position) end
end

-- 相机中心射线（手机也能用，对准哪里打哪里）
function X.mouseRay(dist)
    dist = dist or 200
    local camPos = cam.CFrame.Position
    local dir = cam.CFrame.LookVector * dist
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances = {char(), cam}
    local res = Workspace:Raycast(camPos, dir, rp)
    return res
end

-- 传送点系统（本地保存）
X.waypoints = {}
function X.saveWaypoint(name)
    local r = root(); if not r then return end
    X.waypoints[name or ("位置"..(#X.waypoints+1))] = {cf=r.CFrame, place=game.PlaceId}
    notify("传送点","已保存 "..tostring(name))
end
function X.gotoWaypoint(name)
    local w = X.waypoints[name]; local r = root()
    if not w then notify("传送点","没有该位置"); return end
    if w.place ~= game.PlaceId then notify("传送点","该位置在别的游戏"); return end
    if r then r.CFrame = w.cf; notify("传送点","已传送到 "..name) end
end
function X.listWaypoints()
    local t = {}
    for k in pairs(X.waypoints) do t[#t+1]=k end
    return #t>0 and table.concat(t,"、") or "暂无"
end
function X.teleportToCoords(x,y,z)
    local r = root(); if not r then return end
    r.CFrame = CFrame.new(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0)
    notify("坐标传送",string.format(" %.0f,%.0f,%.0f",x,y,z))
end

-- 桥梁：脚下持续生成平台
X.bridgeParts = {}
function X.bridgeStep()
    local r = root(); if not r then return end
    local below = r.Position - Vector3.new(0,4,0)
    local rp = RaycastParams.new(); rp.FilterType=Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances={char()}
    local hit = Workspace:Raycast(r.Position, Vector3.new(0,-6,0), rp)
    if not hit then
        local p = new("Part",{Size=Vector3.new(6,1,6),CFrame=CFrame.new(below),Anchored=true,
            Material=Enum.Material.Neon,Color=Color3.fromRGB(90,140,255),Transparency=0.3},Workspace)
        X.bridgeParts[#X.bridgeParts+1]=p
        Debris:AddItem(p,8)
    end
end
function X.clearBridge()
    for _,p in ipairs(X.bridgeParts) do pcall(function() p:Destroy() end) end
    X.bridgeParts={}
end

-- 重力枪：把对准的零件吸到面前
function X.gravGunStep()
    local res = X.mouseRay(300); local r = root()
    if res and res.Instance and not res.Instance:IsDescendantOf(char()) then
        local p = res.Instance
        if p:IsA("BasePart") and not p.Anchored then
            pcall(function()
                p.AssemblyLinearVelocity = (r.Position + cam.CFrame.LookVector*6 - p.Position).Unit * 80
            end)
        end
    end
end

-- 射线操作面前零件
function X.deleteAimedPart()
    local res = X.mouseRay(200)
    if res and res.Instance then local n=res.Instance.Name; res.Instance:Destroy(); notify("建造","已删除 "..n)
    else notify("建造","没有对准零件") end
end
function X.anchorAimedPart(v)
    local res = X.mouseRay(200)
    if res and res.Instance and res.Instance:IsA("BasePart") then res.Instance.Anchored=v; notify("建造",v and "已锚定" or "已取消锚定") end
end

-- 冲刺
function X.dash()
    local r = root(); if not r then return end
    pcall(function() r.AssemblyLinearVelocity = cam.CFrame.LookVector * (S.walkSpeed + 50) + Vector3.new(0,10,0) end)
end

-- 二段跳
do
    local jumped = false
    local function hook(h)
        if not h then return end
        h.StateChanged:Connect(function(_, new)
            if not S.doubleJump then return end
            if new == Enum.HumanoidStateType.Landed then jumped=false end
            if new == Enum.HumanoidStateType.Jumping then task.wait(0.12); jumped=true end
        end)
    end
    UIS.JumpRequest:Connect(function()
        if S.doubleJump then
            local h = hum()
            if h and h:GetState()==Enum.HumanoidStateType.Freefall and jumped then
                local r=root(); if r then r.AssemblyLinearVelocity=Vector3.new(r.AssemblyLinearVelocity.X,S.jumpPower+15,r.AssemblyLinearVelocity.Z); jumped=false end
            end
        end
    end)
    lp.CharacterAdded:Connect(function() task.wait(0.5); hook(hum()) end)
    hook(hum())
end

----------------------------------------------------------------
-- 扩展功能库 2：高级视觉（骨骼 / 血条 / 头部圈 / Xray / 环境）
----------------------------------------------------------------
X.skelCache = {}
X.BONES = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
    -- R6 兼容
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
}
function X.skelFor(p)
    if not hasDrawing() then return end
    local c=p.Character; local r=pr(p); local h=ph(p)
    if not c or not r or not h or h.Health<=0 or sameTeam(p) then return end
    if not X.skelCache[p] then
        local set={lines={},head=nil,barBg=nil,bar=nil}
        for _ in X.BONES do set.lines[#set.lines+1]=dnew("Line",{Thickness=1.4,Color=teamColor(p),Transparency=1}) end
        set.head=dnew("Circle",{Thickness=1.4,NumSides=20,Color=Color3.fromRGB(255,235,120),Transparency=1,Filled=false})
        set.barBg=dnew("Line",{Thickness=4,Color=Color3.fromRGB(20,20,20),Transparency=1})
        set.bar=dnew("Line",{Thickness=2.4,Color=Color3.fromRGB(80,255,120),Transparency=1})
        X.skelCache[p]=set
    end
    local o=X.skelCache[p]
    local function proj(part) if not part then return nil end local v,on=worldToViewportPoint(part.Position); return v,on end
    if S.espSkeleton then
        for i,pair in ipairs(X.BONES) do
            local ln=o.lines[i]
            local a=c:FindFirstChild(pair[1]); local b=c:FindFirstChild(pair[2])
            local va,oa=proj(a); local vb,ob=proj(b)
            if va and vb and oa and ob then ln.From=va; ln.To=vb; ln.Color=teamColor(p); ln.Transparency=0.1; ln.Visible=true
            else ln.Visible=false end
        end
    else for _,ln in ipairs(o.lines) do ln.Visible=false end end
    local hd=c:FindFirstChild("Head")
    if hd and S.espHeadCircle then
        local v,on=worldToViewportPoint(hd.Position)
        if on then local sc=math.clamp(1400/((hd.Position-cam.CFrame.Position).Magnitude),12,40)
            o.head.Center=v; o.head.Radius=sc; o.head.Visible=true else o.head.Visible=false end
    else o.head.Visible=false end
    -- 血条（方框右侧竖条）
    if hd and S.espHealthBar then
        local top,on=worldToViewportPoint(r.Position+Vector3.new(0,3,0))
        local bot=worldToViewportPoint(r.Position-Vector3.new(0,3,0))
        if on then
            local hgt=math.abs(top.Y-bot.Y); local x=top.X+hgt*0.30
            local ratio=math.clamp(h.Health/h.MaxHealth,0,1)
            o.barBg.From=Vector2.new(x,top.Y); o.barBg.To=Vector2.new(x,bot.Y); o.barBg.Transparency=0.2; o.barBg.Visible=true
            o.bar.From=Vector2.new(x,bot.Y); o.bar.To=Vector2.new(x,bot.Y-hgt*ratio)
            o.bar.Color=Color3.fromRGB(math.floor(255-255*ratio),math.floor(255*ratio),60); o.bar.Transparency=0; o.bar.Visible=true
        else o.barBg.Visible=false; o.bar.Visible=false end
    else o.barBg.Visible=false; o.bar.Visible=false end
end
function X.clearSkel()
    for p,o in pairs(X.skelCache) do
        for _,ln in ipairs(o.lines) do pcall(function() ln:Remove() end) end
        pcall(function() o.head:Remove();o.barBg:Remove();o.bar:Remove() end)
        X.skelCache[p]=nil
    end
end
function X.skeletonEsp()
    if not (S.esp and hasDrawing() and (S.espSkeleton or S.espHeadCircle or S.espHealthBar)) then X.clearSkel(); return end
    for _,p in ipairs(Players:GetPlayers()) do if p~=lp then X.skelFor(p) end end
    for p in pairs(X.skelCache) do if not p.Parent or not p.Character then X.clearSkel() end end
end

-- Xray：强制其他玩家角色本地可见（穿墙）
function X.xrayStep()
    if not S.xray then return end
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=lp and p.Character then
            for _,pt in ipairs(p.Character:GetDescendants()) do
                if pt:IsA("BasePart") and pt.LocalTransparencyModifier~=nil then pt.LocalTransparencyModifier=math.min(pt.LocalTransparencyModifier,0.5) end
            end
        end
    end
end

-- 环境：去雾 / 透明水 / 高亮物品
function X.envStep()
    if S.noFog then pcall(function() Lighting.FogEnd=1e7; Lighting.FogStart=1e7
        local atmo=Lighting:FindFirstChildOfClass("Atmosphere"); if atmo then atmo.Density=0; atmo.Haze=0 end end) end
    if S.removeWater then pcall(function() Workspace.Terrain.WaterTransparency=1 end) end
end
X.itemHL = {}
function X.highlightItems(on)
    for _,h in ipairs(X.itemHL) do pcall(function() h:Destroy() end) end; X.itemHL={}
    if on then
        local n=0
        for _,o in ipairs(Workspace:GetDescendants()) do
            if n>=40 then break end
            if (o:IsA("Tool")) or (o:IsA("BasePart") and o.Name:lower():find("pickup")) then
                local m=o:IsA("Tool") and o or o.Parent
                if not m:FindFirstChild("XuItemHL") then
                    local h=new("Highlight",{Name="XuItemHL",FillColor3=Color3.fromRGB(255,220,80),
                        OutlineColor3=Color3.fromRGB(255,255,120),FillTransparency=0.6,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop},m)
                    X.itemHL[#X.itemHL+1]=h; n=n+1
                end
            end
        end
    end
end

----------------------------------------------------------------
-- 扩展功能库 3：恶搞物理（大头 / 火焰 / 迪斯科 / 广告牌）
----------------------------------------------------------------
function X.setBigHead(on)
    local hd=head(); if not hd then return end
    if on then pcall(function() hd.Size=Vector3.new(3.2,3.2,3.2); hd.Massless=true
        local n=hd:FindFirstChild("XuNeck"); local neck=(char():FindFirstChild("Torso") and char().Torso:FindFirstChild("Neck"))
        if neck then neck.C0=CFrame.new(0,0.6,0)*CFrame.Angles(0,0,0) end end)
    else pcall(function() hd.Size=Vector3.new(2,1,1) end) end
end
function X.setNoHead(on)
    local hd=head(); if not hd then return end
    hd.Transparency=on and 1 or 0
    local face=hd:FindFirstChildOfClass("Decal"); if face then face.Transparency=on and 1 or 0 end
    for _,acc in ipairs(char():GetChildren()) do if acc:IsA("Accessory") then local h=acc:FindFirstChild("Handle"); if h and h:IsDescendantOf(char()) then local m=h:FindFirstChild("XuHat"); if on then h.Transparency=1 end end end end
end
X.fireList={}
function X.setFireBody(on)
    for _,f in ipairs(X.fireList) do pcall(function() f:Destroy() end) end; X.fireList={}
    if on then local c=char() for _,pt in ipairs(c:GetChildren()) do if pt:IsA("BasePart") then
        X.fireList[#X.fireList+1]=new("Fire",{Heat=9,Size=6,Color=Color3.fromRGB(255,140,40)},pt) end end end
end
function X.discoStep()
    if not S.disco then return end
    pcall(function()
        Lighting.Ambient=Color3.fromHSV((tick_()%3)/3,0.5,0.7)
        local i=0
        for _,pt in ipairs(char():GetDescendants()) do
            if pt:IsA("BasePart") then i=i+1; pt.Color=Color3.fromHSV((tick_()*0.25+i*0.04)%1,1,1) end
        end
    end)
end
function X.setAdBoard(on)
    if X.adGui then X.adGui:Destroy(); X.adGui=nil end
    local hd=head()
    if on and hd then
        X.adGui=new("BillboardGui",{Name="XuAd",Size=UDim2.new(0,200,0,44),StudsOffset=Vector3.new(0,3.2,0),
            AlwaysOnTop=true,MaxDistance=120},hd)
        local f=new("Frame",{BackgroundColor3=Color3.fromRGB(20,20,30),BackgroundTransparency=0.25},X.adGui)
        new("UICorner",{CornerRadius=UDim.new(0,8)},f)
        new("UIStroke",{Color=Color3.fromRGB(110,160,255),Thickness=1.5},f)
        new("TextLabel",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text=S.adText,
            Font=Enum.Font.GothamBlack,TextColor3=Color3.fromRGB(120,180,255),TextScaled=true},f)
    end
end

----------------------------------------------------------------
-- 扩展功能库 4：战斗（自动连点 / 攻击距离，FE可能无效）
----------------------------------------------------------------
X.autoClicking=false
function X.setAutoClick(on)
    X.autoClicking=on
    if on then
        spawn(function()
            local VU=game:GetService("VirtualUser")
            local center=Vector2.new(cam.ViewportSize.X/2,cam.ViewportSize.Y/2)
            while X.autoClicking do
                pcall(function()
                    VU:Button1Down(center,workspace.CurrentCamera)
                    task.wait(0.02); VU:Button1Up(center)
                end)
                task.wait(math.clamp(1/S.clickRate,0.03,1))
            end
        end)
    end
end
function X.setReach(on)
    local c=char()
    for _,tool in ipairs(c:GetChildren()) do if tool:IsA("Tool") then local h=tool:FindFirstChild("Handle")
        if h then if on then h:SetAttribute("XuReach",h.Size.X); h.Size=h.Size+Vector3.new(S.reachDist,S.reachDist,S.reachDist); h.Transparency=1
            else local ox=h:GetAttribute("XuReach"); if ox then h.Size=Vector3.new(ox,ox,ox); h.Transparency=0 end end end end end
    for _,tool in ipairs(backpack():GetChildren()) do if tool:IsA("Tool") then local h=tool:FindFirstChild("Handle")
        if h then if on then h.Size=h.Size+Vector3.new(S.reachDist,S.reachDist,S.reachDist); h.Transparency=1
            else h.Transparency=0 end end end end
end

----------------------------------------------------------------
-- 扩展功能库 5：高级自瞄（预判 + 智能选敌）
----------------------------------------------------------------
function X.aimScore(p, center)
    local hp=aimPart(p); if not hp then return math.huge, nil end
    local sp,on=worldToViewportPoint(hp.Position)
    if not on then return math.huge, nil end
    local d=(sp-center).Magnitude
    local h=ph(p)
    if S.aimMode=="血量最低" then return d*0.4 + (h.Health/h.MaxHealth)*300, hp
    elseif S.aimMode=="血量最高" then return d*0.4 + (1-h.Health/h.MaxHealth)*300, hp
    else return d, hp end
end
function X.predictPos(p, hp)
    if S.aimPrediction<=0 then return hp.Position end
    local v=hp.AssemblyLinearVelocity or Vector3.zero
    local mr=root()
    local dist=mr and (hp.Position-mr.Position).Magnitude or 100
    local t=dist/400
    return hp.Position + v*t*S.aimPrediction
end

----------------------------------------------------------------
-- 扩展功能库 6：材质系统
----------------------------------------------------------------
X.MAT_MAP = {
    ["塑料"]=Enum.Material.Plastic,["霓虹"]=Enum.Material.Neon,["金属"]=Enum.Material.Metal,
    ["钻石玻璃"]=Enum.Material.Glass,["草地"]=Enum.Material.Grass,["砖块"]=Enum.Material.Brick,
    ["花岗岩"]=Enum.Material.Granite,["石板"]=Enum.Material.Slate,["木纹"]=Enum.Material.WoodPlanks,
    ["混凝土"]=Enum.Material.Concrete,["锈金属"]=Enum.Material.CorrodedMetal,["冰"]=Enum.Material.Ice,
    ["大理石"]=Enum.Material.Marble,["鹅卵石"]=Enum.Material.Pebble,["沙岩"]=Enum.Material.Sandstone,
    ["织物"]=Enum.Material.Fabric,["力场"]=Enum.Material.ForceField,["光滑塑料"]=Enum.Material.SmoothPlastic,
}
function X.setBodyMaterial(name)
    local m=X.MAT_MAP[name] or Enum.Material.Plastic
    local c=char(); if not c then return end
    for _,pt in ipairs(c:GetDescendants()) do
        if pt:IsA("BasePart") and pt.Name~="HumanoidRootPart" then pcall(function() pt.Material=m end) end
    end
    notify("材质","已切换为 "..name)
end
function X.resetMaterial()
    local c=char(); if not c then return end
    for _,pt in ipairs(c:GetDescendants()) do if pt:IsA("BasePart") then pcall(function() pt.Material=Enum.Material.Plastic end) end end
end

----------------------------------------------------------------
-- 扩展功能库 7：R15 部位缩放
----------------------------------------------------------------
X.SCALE_MAP = {
    ["头部"]="HeadScale",["身体宽度"]="BodyWidthScale",["身体高度"]="BodyHeightScale",["身体厚度"]="BodyDepthScale",
}
function X.setBodyScaleValue(name, v)
    local h=hum(); if not h then return end
    local sv=X.SCALE_MAP[name]
    if not sv then return end
    if not h:FindFirstChild("BodyDepthScale") then notify("体型","R6 不支持，请用 R15 角色",3); return end
    local o=h:FindFirstChild(sv); if o then pcall(function() o.Value=v end) end
end

----------------------------------------------------------------
-- 扩展功能库 8：黑洞
----------------------------------------------------------------
function X.setBlackHole(on)
    if X.blackHole then pcall(function() X.blackHole.core:Destroy();X.blackHole.ring:Destroy() end); X.blackHole.loop=false; X.blackHole=nil end
    if not on then return end
    local r=root(); if not r then return end
    local res=X.mouseRay(300)
    local pos=res and res.Position or (r.Position+cam.CFrame.LookVector*40)
    local core=new("Part",{Shape=Enum.PartType.Ball,Size=Vector3.new(8,8,8),Anchored=true,CanCollide=false,
        Material=Enum.Material.Neon,Color=Color3.fromRGB(140,50,220),Transparency=0.15,CFrame=CFrame.new(pos)},Workspace)
    local ring=new("Part",{Shape=Enum.PartType.Ball,Size=Vector3.new(18,18,18),Anchored=true,CanCollide=false,
        Material=Enum.Material.ForceField,Color=Color3.fromRGB(80,0,120),Transparency=0.6,CFrame=CFrame.new(pos)},Workspace)
    local st={core=core,ring=ring,loop=true}; X.blackHole=st
    spawn(function()
        local t0=tick_()
        while st.loop and tick_()-t0<12 do
            pcall(function()
                core.CFrame=CFrame.new(pos)*CFrame.Angles(0,tick_()*4,0)
                local pulse=16+math.sin(tick_()*6)*3; ring.Size=Vector3.new(pulse,pulse,pulse)
                for _,p in ipairs(Players:GetPlayers()) do
                    local tr=pr(p)
                    if tr then local d=pos-tr.Position
                        if d.Magnitude<120 and d.Magnitude>5 then tr.AssemblyLinearVelocity=d.Unit*(150-d.Magnitude)*1.5 end end
                end
                for _,pt in ipairs(Workspace:GetChildren()) do
                    if pt:IsA("BasePart") and not pt.Anchored and not pt:IsDescendantOf(char()) then
                        local d=pos-pt.Position
                        if d.Magnitude<90 and d.Magnitude>3 then pt.AssemblyLinearVelocity=d.Unit*110 end
                    end
                end
            end)
            RunService.Heartbeat:Wait()
        end
        Debris:AddItem(core,1); Debris:AddItem(ring,1); X.blackHole=nil
    end)
    notify("黑洞","已生成，持续12秒（其他玩家FE可能无效）",3)
end

-- 索尼克极速 / 百吨王
function X.sonic(on)
    if on then S.walkSpeed=220; local h=hum(); if h then h.WalkSpeed=220 end
        pcall(function() cam.FieldOfView=105 end); notify("索尼克","极速模式！",3)
    else S.walkSpeed=32; local h=hum(); if h then h.WalkSpeed=32 end
        pcall(function() cam.FieldOfView=70 end) end
end
function X.heavyweight(on)
    local c=char(); if not c then return end
    for _,pt in ipairs(c:GetDescendants()) do
        if pt:IsA("BasePart") then pcall(function()
            pt.CustomPhysicalProperties=on and PhysicalProperties.new(200,0.3,0.5) or PhysicalProperties.new(0.7,0.3,0.5)
        end) end
    end
    notify("百吨王",on and "质量拉满" or "恢复正常")
end

----------------------------------------------------------------
-- 扩展功能库 9：复制形象 / 玩家信息
----------------------------------------------------------------
function X.copyAppearance(target)
    if not target then notify("形象","请选择目标"); return end
    pcall(function()
        local desc=Players:GetHumanoidDescriptionFromUserId(target.UserId)
        local h=hum(); if h then h:ApplyDescription(desc); notify("形象","已复制 "..target.Name.." 的外观") end
    end)
end
function X.playerInfo(target)
    if not target then notify("信息","请选择目标"); return end
    local h=target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    local lines={
        "昵称: "..target.Name,
        "显示名: "..target.DisplayName,
        "UserID: "..target.UserId,
        "账号年龄: "..target.AccountAge.." 天",
        "血量: "..(h and math.floor(h.Health).."/"..math.floor(h.MaxHealth) or "?"),
        "队伍: "..tostring(target.Team and target.Team.Name or "无"),
        "是好友: "..(target:IsFriendsWith(lp.UserId) and "是" or "否"),
    }
    notify(target.Name.." 的信息",table.concat(lines,"\n"),8)
end

----------------------------------------------------------------
-- 扩展功能库 10：画质光影
----------------------------------------------------------------
function X.setGraphics(level)
    pcall(function()
        if level=="极致" then
            Lighting.Brightness=2.5; Lighting.ExposureCompensation=0.4; Lighting.GlobalShadows=true
            Lighting.EnvironmentDiffuseScale=1; Lighting.EnvironmentSpecularScale=1
            pcall(function() Lighting.Technology=Enum.Technology.Future end)
            local atmo=Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere",Lighting)
            atmo.Density=0.35; atmo.Glare=0.2; atmo.Haze=1
            local bl=Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect",Lighting)
            bl.Intensity=0.7; bl.Size=24; bl.Threshold=1.1
            local cc=Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect",Lighting)
            cc.Saturation=0.15; cc.Contrast=0.12; cc.Brightness=0
            local sun=Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect",Lighting)
            sun.Intensity=0.18; sun.Spread=0.6
        elseif level=="流畅" then
            Lighting.Brightness=1.5; Lighting.GlobalShadows=false
            Lighting.EnvironmentDiffuseScale=0; Lighting.EnvironmentSpecularScale=0
            for _,cls in ipairs({"BloomEffect","ColorCorrectionEffect","SunRaysEffect","BlurEffect","DepthOfFieldEffect"}) do
                local e=Lighting:FindFirstChildOfClass(cls); if e then e.Enabled=false end
            end
        end
        notify("画质",level.." 已应用")
    end)
end

----------------------------------------------------------------
-- 扩展功能库 11：相机系统（监视 / 俯视 / 环绕）
----------------------------------------------------------------
X.camMode="默认"
function X.setCamMode(mode)
    X.camMode=mode
    if mode=="默认" then cam.CameraType=Enum.CameraType.Custom; cam.FieldOfView=70; return end
    cam.CameraType=Enum.CameraType.Scriptable
    notify("相机",mode.." 模式")
end
function X.cameraStep()
    if X.camMode=="默认" then return end
    local r=root()
    if X.camMode=="俯视" and r then
        cam.CFrame=CFrame.new(r.Position+Vector3.new(0,60,0.01), r.Position)
        cam.FieldOfView=70
    elseif X.camMode=="监视" then
        local t=getTarget and getTarget()
        local tr=t and pr(t)
        if tr then cam.CFrame=CFrame.new(tr.Position+Vector3.new(0,6,16), tr.Position)
        else cam.CameraType=Enum.CameraType.Custom; X.camMode="默认"; notify("相机","目标丢失，恢复默认") end
    elseif X.camMode=="环绕" and r then
        local ang=tick_()*0.6
        local off=Vector3.new(math.cos(ang)*14,8,math.sin(ang)*14)
        cam.CFrame=CFrame.new(r.Position+off, r.Position)
    end
end

----------------------------------------------------------------
-- 扩展功能库 12：准星 / 降落伞 / 喷气背包
----------------------------------------------------------------
function X.setCrosshair(on)
    if X.crossGui then X.crossGui:Destroy(); X.crossGui=nil end
    if on then
        X.crossGui=new("ScreenGui",{Name="XuCross",ResetOnSpawn=false},lp.PlayerGui)
        local cx,cy=UDim2.new(0.5,-1,0.5,-1),UDim2.new(0.5,1,0.5,1)
        local function bar(sz,pos)
            local f=new("Frame",{Size=sz,Position=pos,BorderSizePixel=0,BackgroundColor3=Color3.new(1,1,1),
                BackgroundTransparency=0.15},X.crossGui)
            new("UICorner",{CornerRadius=UDim.new(1,0)},f)
        end
        bar(UDim2.new(0,3,0,16),UDim2.new(0.5,-1,0.5,-18))
        bar(UDim2.new(0,3,0,16),UDim2.new(0.5,-1,0.5,2))
        bar(UDim2.new(0,16,0,3),UDim2.new(0.5,-18,0.5,-1))
        bar(UDim2.new(0,16,0,3),UDim2.new(0.5,2,0.5,-1))
        local dot=new("Frame",{Size=UDim2.new(0,3,0,3),Position=UDim2.new(0.5,-1,0.5,-1),
            BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(255,80,80)},X.crossGui)
        new("UICorner",{CornerRadius=UDim.new(1,0)},dot)
    end
end
function X.parachuteStep(r,h)
    if not S.parachute or not r then return end
    if h and h:GetState()==Enum.HumanoidStateType.Freefall then
        local v=r.AssemblyLinearVelocity
        if v.Y<-25 then r.AssemblyLinearVelocity=Vector3.new(v.X*0.95,-22,v.Z*0.95) end
    end
end
X.jetpackOn=false
function X.setJetpack(on)
    X.jetpackOn=on
    if on then notify("喷气背包","开启，持续上升，用左侧移动键控制方向",4) end
end
function X.jetpackStep(r)
    if not (X.jetpackOn and r) then return end
    local move=Vector3.zero
    local h=hum()
    if h then
        local m=h.MoveDirection
        move=Vector3.new(m.X,0,m.Z)
    end
    r.AssemblyLinearVelocity=Vector3.new(move.X*S.walkSpeed, 55, move.Z*S.walkSpeed)
end

----------------------------------------------------------------
-- 扩展功能库 13：生成 / 复制零件
----------------------------------------------------------------
function X.spawnPart(shape)
    local res=X.mouseRay(200)
    local r=root()
    local pos=res and (res.Position+res.Normal*2) or (r and r.Position+cam.CFrame.LookVector*8)
    if not pos then return end
    local p
    if shape=="球" then p=new("Part",{Shape=Enum.PartType.Ball,Size=Vector3.new(4,4,4)})
    elseif shape=="板" then p=new("Part",{Size=Vector3.new(12,1,12)})
    elseif shape=="梯" then p=new("Part",{Size=Vector3.new(4,1,10)})
    else p=new("Part",{Size=Vector3.new(4,4,4)}) end
    p.Anchored=true; p.Material=Enum.Material.SmoothPlastic; p.Color=Color3.fromRGB(90,140,255)
    p.CFrame=CFrame.new(pos); p.Parent=Workspace
    notify("建造","已生成"..shape)
end
function X.cloneAimedPart()
    local res=X.mouseRay(200); local r=root()
    if res and res.Instance and res.Instance:IsA("BasePart") then
        local c=res.Instance:Clone()
        c.Anchored=true
        c.CFrame=CFrame.new(r.Position+cam.CFrame.LookVector*8)
        c.Parent=res.Instance.Parent
        notify("建造","已复制零件")
    else notify("建造","没有对准零件") end
end
X.followParts={}
function X.attachFollowPart()
    local res=X.mouseRay(200); local r=root()
    if res and res.Instance and res.Instance:IsA("BasePart") and r then
        local a0=new("Attachment",nil,res.Instance)
        local a1=new("Attachment",{Position=Vector3.new(0,3,-6)},r)
        local vs=new("VectorForce",{Attachment0=a0,Attachment1=a1,
            Force=Vector3.new(0,0,0),RelativeTo=Enum.ActuatorRelativeTo1,ApplyAtCenterOfMass=true},res.Instance)
        X.followParts[#X.followParts+1]={p=res.Instance,vs=vs,a0=a0,a1=a1}
        notify("建造","零件将跟随你")
    end
end
function X.clearFollow()
    for _,f in ipairs(X.followParts) do pcall(function() f.vs:Destroy();f.a0:Destroy(); if f.a1 then f.a1:Destroy() end end) end
    X.followParts={}
end
function X.followStep(r)
    for _,f in ipairs(X.followParts) do
        if f.p.Parent and r then pcall(function()
            f.p.AssemblyLinearVelocity=(r.Position - f.p.Position).Unit*60
        end) end
    end
end

----------------------------------------------------------------
-- 扩展功能库 14：服务器信息 / 跳服
----------------------------------------------------------------
function X.getPing()
    local ok,v=pcall(function() return lp:GetNetworkPing() end)
    if ok and v then return math.floor(v*1000) end
    local s=game:GetService("Stats")
    local ok2,v2=pcall(function() return s.Network.ServerStatsItem.Data.Ping:GetValue() end)
    return ok2 and math.floor(v2) or "?"
end
function X.serverInfo()
    local ps=#Players:GetPlayers()
    local txt=table.concat({
        "游戏: "..game.Name,
        "PlaceId: "..game.PlaceId,
        "JobId: "..(game.JobId~="" and string.sub(game.JobId,1,12).."..." or "单人服"),
        "在线: "..ps.." / "..Players.MaxPlayers,
        "延迟: "..getPing().." ms",
        "服务器时间: "..os.date("%H:%M:%S"),
    },"\n")
    notify("服务器信息",txt,9)
end
function X.rejoinServer()
    pcall(function()
        if game.JobId~="" then TeleportService:TeleportToPlaceInstance(game.PlaceId,game.JobId,lp)
        else TeleportService:Teleport(game.PlaceId,lp) end
    end)
    notify("服务器","正在重新进入...")
end
function X.joinOtherServer()
    pcall(function() TeleportService:Teleport(game.PlaceId,lp) end)
    notify("服务器","正在寻找新服务器...")
end
-- 拉取公开服务器列表（Roblox 官方 API）
function X.fetchServers()
    if X._fetchLock then return X._fetchLock end
    X._fetchLock=task.spawn(function()
        local servers={}
        local ok,body=pcall(function()
            local url="https://games.roblox.com/v1/games/"..game.PlaceId.."/servers/Public?sortOrder=Asc&limit=100"
            return game:HttpGet(url)
        end)
        if ok and body and body~="" then
            local ok2,data=pcall(function() return HttpService:JSONDecode(body) end)
            if ok2 and data and data.data then
                for _,s in ipairs(data.data) do
                    if s.playing and s.maxPlayers and s.playing<s.maxPlayers and s.id and s.id~=game.JobId then
                        servers[#servers+1]={id=s.id,playing=s.playing,max=s.maxPlayers,ping=s.ping or 0}
                    end
                end
            end
        end
        X._servers=servers
        X._fetchLock=nil
    end)
    return X._fetchLock
end
-- 加入玩家最少的服务器（找小服，避开大服卡顿）
function X.joinSmallServer()
    notify("服务器","正在搜索玩家少的服务器...")
    task.spawn(function()
        task.wait(0.1)
        X.fetchServers()
        local tries=0
        while not X._servers and tries<40 do task.wait(0.25); tries=tries+1 end
        local sv=X._servers; X._servers=nil
        if not sv or #sv==0 then notify("服务器","没有找到合适的服务器，已随机换服"); X.joinOtherServer(); return end
        table.sort(sv,function(a,b) return a.playing<b.playing end)
        local target=sv[1]
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId,target.id,lp) end)
        notify("服务器","已跳转到小服("..target.playing.."人)")
    end)
end
-- 加入随机服务器
function X.joinRandomServer()
    task.spawn(function()
        task.wait(0.1)
        X.fetchServers()
        local tries=0
        while not X._servers and tries<40 do task.wait(0.25); tries=tries+1 end
        local sv=X._servers; X._servers=nil
        if not sv or #sv==0 then X.joinOtherServer(); return end
        local target=sv[math.random(1,#sv)]
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId,target.id,lp) end)
        notify("服务器","已跳转到随机服")
    end)
end

----------------------------------------------------------------
-- 扩展功能库 15：本地假名 / FPS提升 / 死亡笔记
----------------------------------------------------------------
function X.setFakeName(name)
    if X.fakeNameGui then X.fakeNameGui:Destroy(); X.fakeNameGui=nil end
    if not name or name=="" then return end
    local hd=head(); if not hd then return end
    X.fakeNameGui=new("BillboardGui",{Name="XuFakeName",Size=UDim2.new(0,200,0,28),StudsOffset=Vector3.new(0,2.4,0),
        AlwaysOnTop=true,MaxDistance=80},hd)
    new("TextLabel",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text=name,
        Font=Enum.Font.GothamBold,TextColor3=Color3.new(1,1,1),TextScaled=true,
        TextStrokeTransparency=0.4},X.fakeNameGui)
end
function X.boostFps()
    pcall(function()
        Lighting.GlobalShadows=false; Lighting.Brightness=1
        Lighting.EnvironmentDiffuseScale=0; Lighting.EnvironmentSpecularScale=0; Lighting.FogEnd=1e7
        for _,cls in ipairs({"BloomEffect","SunRaysEffect","DepthOfFieldEffect","BlurEffect"}) do
            local e=Lighting:FindFirstChildOfClass(cls); if e then e.Enabled=false end
        end
        local n=0
        for _,d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire")
               or d:IsA("Sparkles") or d:IsA("Explosion") then d.Enabled=false; n=n+1 end
        end
        pcall(function() sethiddenproperty(lp,"SimulationRadius",0.1) end)
        collectgarbage("collect")
        notify("FPS提升","已关闭特效 "..n.." 处并清理内存",4)
    end)
end
-- 死亡笔记：尝试对目标触发死亡（FE游戏基本无效，仅少数支持）
function X.deathNote(target)
    if not target then notify("死亡笔记","请选择目标"); return end
    local ok=false
    pcall(function()
        local args={target}
        -- 常见远程事件名探测
        for _,name in ipairs({"Kill","KillPlayer","Damage","Death"}) do
            for _,d in ipairs(Workspace:GetDescendants()) do
                if d:IsA("RemoteEvent") and (d.Name:lower():find(name:lower())) then
                    pcall(function() d:FireServer(target); ok=true end)
                end
            end
        end
    end)
    notify("死亡笔记", ok and ("已对 "..target.Name.." 尝试") or ("未找到可用事件（FE游戏通常无效）"),4)
end

----------------------------------------------------------------
-- 扩展功能库 16：2D 雷达小地图
----------------------------------------------------------------
function X.buildRadar()
    if X.radarGui then return end
    X.radarGui=new("ScreenGui",{Name="XuRadar",ResetOnSpawn=false},lp.PlayerGui)
    local size=132
    local base=new("Frame",{Size=UDim2.new(0,size,0,size),Position=UDim2.new(1,-size-14,1,-size-30),
        BackgroundColor3=Color3.fromRGB(12,14,20),BackgroundTransparency=0.25,BorderSizePixel=0},X.radarGui)
    new("UICorner",{CornerRadius=UDim.new(1,0)},base)
    new("UIStroke",{Color=Color3.fromRGB(90,140,255),Thickness=1.5,Transparency=0.3},base)
    for _,scale in ipairs({0.33,0.66,1}) do
        local ring=new("Frame",{Size=UDim2.new(scale,0,scale,0),Position=UDim2.new((1-scale)/2,0,(1-scale)/2,0),
            BackgroundTransparency=1,BorderSizePixel=0},base)
        new("UICorner",{CornerRadius=UDim.new(1,0)},ring)
        local st=new("UIStroke",{Color=Color3.fromRGB(90,140,255),Thickness=0.8,Transparency=0.6},ring)
    end
    local centerDot=new("Frame",{Size=UDim2.new(0,6,0,6),Position=UDim2.new(0.5,-3,0.5,-3),
        BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0},base)
    new("UICorner",{CornerRadius=UDim.new(1,0)},centerDot)
    local sweep=new("Frame",{Name="Sweep",Size=UDim2.new(0.5,1,0,1),Position=UDim2.new(0.5,0,0.5,0),
        BackgroundColor3=Color3.fromRGB(90,140,255),BackgroundTransparency=0.85,BorderSizePixel=0,
        AnchorPoint=Vector2.new(0,0.5)},base)
    X.radarDots={base=base}
end
function X.radarStep()
    if not S.radar then if X.radarGui then X.radarGui.Enabled=false end return end
    X.buildRadar(); X.radarGui.Enabled=true
    local r=root(); if not r then return end
    local old=X.radarDots.dots or {}
    X.radarDots.dots={}
    local i=0
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=lp then local tr=pr(p)
            if tr then
                i=i+1
                local d=tr.Position-r.Position
                local flat=Vector3.new(d.X,0,d.Z)
                local dist=flat.Magnitude
                if dist<200 then
                    -- 相对相机朝向旋转
                    local camVec=cam.CFrame.LookVector
                    local camAngle=math.atan2(camVec.X,camVec.Z)
                    local pAngle=math.atan2(flat.X,flat.Z)-camAngle
                    local radarR=math.min(dist/200,1)*58
                    local px=math.sin(pAngle)*radarR
                    local pz=math.cos(pAngle)*radarR
                    local dot=old[p]
                    if not dot then
                        dot=new("Frame",{Size=UDim2.new(0,6,0,6),BackgroundColor3=teamColor(p),BorderSizePixel=0},X.radarGui.base)
                        new("UICorner",{CornerRadius=UDim.new(1,0)},dot)
                    end
                    dot.Position=UDim2.new(0.5,px-3,0.5,pz-3); dot.Visible=true
                    X.radarDots.dots[p]=dot
                end
            end
        end
    end
    for p,dot in pairs(old) do if not X.radarDots.dots[p] then dot:Destroy() end end
end

----------------------------------------------------------------
-- 扩展功能库 17：点击传送（手机触摸）
----------------------------------------------------------------
UIS.TouchStarted:Connect(function(touch, gp)
    if not S.clickTp then return end
    -- 忽略点在 UI 上
    if gp then return end
    local ray=cam:ViewportPointToRay(touch.Position.X, touch.Position.Y)
    local rp=RaycastParams.new(); rp.FilterType=Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances={char()}
    local hit=Workspace:Raycast(ray.Origin, ray.Direction*1000, rp)
    local r=root()
    if hit and r then r.CFrame=CFrame.new(hit.Position+Vector3.new(0,3,0)); end
end)

----------------------------------------------------------------
-- 扩展功能库 18：HUD 坐标 / 速度
----------------------------------------------------------------
function X.buildHud()
    if X.hudGui then return end
    X.hudGui=new("ScreenGui",{Name="XuHud",ResetOnSpawn=false},lp.PlayerGui)
    X.hudLabel=new("TextLabel",{Size=UDim2.new(0,220,0,64),Position=UDim2.new(0,8,1,-78),
        BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Bottom,
        Font=Enum.Font.GothamMedium,TextSize=12,TextColor3=Color3.fromRGB(180,220,255),
        TextStrokeTransparency=0.5,Text=""},X.hudGui)
end
function X.hudStep()
    if not S.hud then if X.hudGui then X.hudGui.Enabled=false end return end
    X.buildHud(); X.hudGui.Enabled=true
    local r=root()
    if r then
        local v=r.AssemblyLinearVelocity
        local lv=cam.CFrame.LookVector
        local yaw=math.deg(math.atan2(lv.X,lv.Z))
        X.hudLabel.Text=string.format("坐标: %.0f, %.0f, %.0f\n速度: %.0f studs/s\n朝向: %.0f°  FPS: %.0f",
            r.Position.X,r.Position.Y,r.Position.Z,
            Vector3.new(v.X,0,v.Z).Magnitude, yaw, X.fps or 60)
    end
end

----------------------------------------------------------------
-- 扩展功能库 19：表情 / 动画预设
----------------------------------------------------------------
X.EMOTES = {
    ["挥手"]="507770239",["跳舞1"]="507771019",["跳舞2"]="507772104",
    ["欢呼"]="507770053",["躺下"]="507768375",["坐下"]="2506281723",
    ["大笑"]="507770818",["生气"]="507771516",["点头"]="507780674",
    ["僵尸走"]="180435569",["机器人"]="180435792",["街舞"]="507772104",
    ["敬礼"]="507770239",["哭泣"]="507768959",["走路耍帅"]="507776043",
}
function X.playEmote(name)
    local id=X.EMOTES[name]; if not id then return end
    pcall(function()
        local h=hum()
        if X.currentAnimTrack then pcall(function() X.currentAnimTrack:Stop() end) end
        local a=new("Animation",{AnimationId="rbxassetid://"..id})
        X.currentAnimTrack=h.Animator:LoadAnimation(a)
        X.currentAnimTrack.Looped=false; X.currentAnimTrack:Play()
    end)
end
function X.stopEmote() if X.currentAnimTrack then pcall(function() X.currentAnimTrack:Stop() end); X.currentAnimTrack=nil end end

----------------------------------------------------------------
-- 扩展功能库 20：屏幕特效 / 整蛊（纯本地）
----------------------------------------------------------------
function X.screenEffect(kind)
    local old=Lighting:FindFirstChild("XuFx")
    if old then old:Destroy() end
    if kind=="无" then return end
    if kind=="模糊" then local e=new("BlurEffect",{Name="XuFx",Size=18},Lighting)
    elseif kind=="黑白" then local e=new("ColorCorrectionEffect",{Name="XuFx",Saturation=-1,Contrast=0.1},Lighting)
    elseif kind=="中毒" then local e=new("ColorCorrectionEffect",{Name="XuFx",TintColor=Color3.fromRGB(120,255,120),Contrast=0.15},Lighting)
    elseif kind=="血腥" then local e=new("ColorCorrectionEffect",{Name="XuFx",TintColor=Color3.fromRGB(255,120,120),Contrast=0.2,Brightness=-0.05},Lighting)
    elseif kind=="阳光" then local e=new("ColorCorrectionEffect",{Name="XuFx",Brightness=0.1,Saturation=0.3,Contrast=0.1},Lighting)
    elseif kind=="暗角" then local e=new("BloomEffect",{Name="XuFx",Intensity=1.2,Size=30,Threshold=0.6},Lighting) end
end
function X.screenShake(t)
    t=t or 1
    spawn(function()
        local t0=tick_()
        local oldType=cam.CameraType
        while tick_()-t0<t do
            pcall(function()
                local mag=(t-(tick_()-t0))*1.2
                cam.CFrame=cam.CFrame*CFrame.new((math.random()-0.5)*mag*0.3,(math.random()-0.5)*mag*0.3,0)
                    *CFrame.Angles(0,0,math.rad((math.random()-0.5)*3*mag))
            end)
            RunService.RenderStepped:Wait()
        end
    end)
end
function X.fakeBlueScreen(on)
    if X.fakeGui then X.fakeGui:Destroy(); X.fakeGui=nil end
    if not on then return end
    X.fakeGui=new("ScreenGui",{Name="XuFake",IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=999},lp.PlayerGui)
    local f=new("Frame",{Size=UDim2.new(1,0,1,0),BackgroundColor3=Color3.fromRGB(0,80,180),BorderSizePixel=0},X.fakeGui)
    new("TextLabel",{Size=UDim2.new(1,-40,1,0),Position=UDim2.new(0,30,0,40),BackgroundTransparency=1,
        Text=":( 你的设备出现问题，需要重启。\n\n停止代码: XU-SCRIPT-JOKE\n\n（这是徐脚本的整蛊，点屏幕任意处关闭）",
        Font=Enum.Font.Code,TextColor3=Color3.new(1,1,1),TextSize=22,TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},f)
    local btn=new("TextButton",{Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,Text=""},f)
    btn.MouseButton1Click:Connect(function() X.fakeGui:Destroy(); X.fakeGui=nil end)
end

----------------------------------------------------------------
-- 扩展功能库 21：自动开门 / 一键满配 / 传送最近
----------------------------------------------------------------
function X.autoDoorStep()
    if not S.autoDoor then return end
    pcall(function()
        local r=root()
        for _,d in ipairs(Workspace:GetDescendants()) do
            if d:IsA("BasePart") and d.CanTouch then
                local n=d.Name:lower()
                if n:find("door") or n:find("门") or n:find("gate") then
                    local prox=d:FindFirstChildWhichIsA("ProximityPrompt")
                    if prox then fireproximityprompt(prox) end
                end
            end
        end
    end)
end
function X.presetAll()
    S.esp=true; S.espChams=true; S.espName=true; S.espDist=true; S.espHealth=true
    S.espBox=true; S.espTracers=true; S.antiAFK=true; S.fullBright=true; setFullBright(true)
    S.watermark=true; S.hud=true; S.radar=true; S.parachute=true; S.superProtect=true; S.antiVoid=true
    S.antiFall=true; S.walkSpeed=40
    notify("一键满配","已开启常用功能（透视/防护/HUD/雷达）",4)
end
function X.tpNearest()
    local r=root(); if not r then return end
    local best,bd
    for _,p in ipairs(Players:GetPlayers()) do if p~=lp then local tr=pr(p)
        if tr then local d=(tr.Position-r.Position).Magnitude
            if not bd or d<bd then bd=d; best=p end end end end
    if best then tpTo(best); notify("传送","已到最近玩家 "..best.Name) else notify("传送","没有其他玩家") end
end

-- 集中清理：把所有扩展功能复位（重置按钮调用）
function X.resetAll()
    -- 物理 / 移动
    pcall(function() X.setBlackHole(false) end)
    pcall(function() X.clearFollow() end)
    pcall(function() X.setJetpack(false) end)
    pcall(function() X.setAutoClick(false) end)
    pcall(function() X.setCrosshair(false) end)
    pcall(function() X.setCamMode("默认") end)
    pcall(function() X.stopEmote() end)
    pcall(function() X.fakeBlueScreen(false) end)
    pcall(function() X.screenEffect("无") end)
    pcall(function() X.setFakeName("") end)
    pcall(function() X.setAdBoard(false) end)
    pcall(function() X.setFireBody(false) end)
    pcall(function() X.resetMaterial() end)
    pcall(function() X.highlightItems(false) end)
    -- 光效 / 全体视觉
    pcall(function() X.resetAllVisual() end)
    pcall(function() X.setGlobalMute(false) end)
    pcall(function() X.setWeather(false) end)
    pcall(function() X.setAutoSpin(false) end)
    pcall(function() X.setAura(false) end)
    if X.timeThread then pcall(function() task.cancel(X.timeThread) end); X.timeThread=nil end
    if X.spinCam then pcall(function() task.cancel(X.spinCam) end); X.spinCam=nil end
    -- 体型恢复
    for _,sv in pairs({"头部","身体宽度","身体高度","身体厚度"}) do pcall(function() X.setBodyScaleValue(sv,1) end) end
    -- 桥梁零件
    if X.bridgeParts then for _,p in ipairs(X.bridgeParts) do pcall(function() p:Destroy() end) end X.bridgeParts={} end
    -- 物理属性恢复（索尼克/百吨王）
    local r=root()
    if r then pcall(function() r.CustomPhysicalProperties=nil end) end
    -- 环境恢复
    pcall(function()
        Lighting.FogEnd=100000; Lighting.FogStart=0
        local t=Workspace:FindFirstChildOfClass("Terrain"); if t then t.WaterTransparency=0 end
    end)
    -- 屏幕特效节点
    local fx=Lighting:FindFirstChild("XuFx"); if fx then fx:Destroy() end
    -- 额外 GUI 隐藏（假名 BillboardGui 在角色上，已由 setFakeName("") 清理）
    for _,gn in ipairs({"XuCross","XuRadar","XuHud","XuAd","XuFake"}) do
        local g=lp.PlayerGui:FindFirstChild(gn); if g then g:Destroy() end
    end
    X.crossGui=nil; X.radarGui=nil; X.hudGui=nil; X.fakeNameGui=nil; X.adGui=nil; X.fakeGui=nil
    pcall(function() cam.FieldOfView=70; cam.CameraType=Enum.CameraType.Custom end)
end

----------------------------------------------------------------
-- 扩展功能库 22：世界环境（时间 / 亮度 / 雾 / 天气，纯本地视觉）
----------------------------------------------------------------
local timeThread
function X.setTime(kind)
    if timeThread then pcall(function() task.cancel(timeThread) end); timeThread=nil end
    local function apply()
        if kind=="白天" then Lighting.ClockTime=14; Lighting.Brightness=2
        elseif kind=="夜晚" then Lighting.ClockTime=0; Lighting.Brightness=1
        elseif kind=="黄昏" then Lighting.ClockTime=17.5; Lighting.Brightness=1.5
        elseif kind=="午夜" then Lighting.ClockTime=23; Lighting.Brightness=0.5
        elseif kind=="流逝" then
            timeThread=task.spawn(function()
                local t=0
                while true do t=t+0.05; if t>24 then t=0 end
                    Lighting.ClockTime=t; RunService.Heartbeat:Wait()
                end
            end)
        end
    end
    pcall(apply)
    if kind~="流逝" then notify("环境","时间："..kind) end
end
function X.setWeather(clear)
    pcall(function()
        for _,d in ipairs(Lighting:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Clouds") or d:IsA("Atmosphere") then
                if clear then d.Enabled=false else d.Enabled=true end
            end
        end
        local ter=Workspace:FindFirstChildOfClass("Terrain")
        if ter and clear then local c=ter:FindFirstChildOfClass("Clouds"); if c then c.Enabled=false end end
    end)
end

----------------------------------------------------------------
-- 扩展功能库 23：声音控制（不依赖具体ID）
----------------------------------------------------------------
function X.setGlobalMute(mute)
    pcall(function()
        local groups={}
        for _,d in ipairs(SoundService:GetDescendants()) do if d:IsA("SoundGroup") then groups[d]=true end end
        local function apply(inst)
            for _,d in ipairs(inst:GetDescendants()) do
                if d:IsA("Sound") then if mute then d.oldVol=d.Volume; d.Volume=0 elseif d.oldVol then d.Volume=d.oldVol end end
            end
        end
        apply(Workspace); apply(Lighting); apply(SoundService)
    end)
end
function X.stopAllSounds()
    pcall(function()
        for _,d in ipairs(Workspace:GetDescendants()) do if d:IsA("Sound") and d.IsPlaying then d:Stop() end end
    end)
    X.musicSound=nil
    notify("声音","已停止所有声音")
end

----------------------------------------------------------------
-- 扩展功能库 24：光效装饰 / 全体视觉（本地）
----------------------------------------------------------------
local function forEachCharPart(fn)
    for _,p in ipairs(Players:GetPlayers()) do
        local c=p.Character
        if c then for _,d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then fn(p,d) end end end
    end
end
function X.setTrail(on)
    local r=pr(lp)
    if not r then return end
    for _,nm in ipairs({"XuTrail","XuTrailA0","XuTrailA1"}) do
        local ex=r:FindFirstChild(nm); if ex then ex:Destroy() end
    end
    if not on then return end
    local a0=new("Attachment",{Name="XuTrailA0",Position=Vector3.new(0,1.2,0)},r)
    local a1=new("Attachment",{Name="XuTrailA1",Position=Vector3.new(0,-1.2,0)},r)
    new("Trail",{Name="XuTrail",Attachment0=a0,Attachment1=a1,Lifetime=0.6,
        WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(1,0)}),
        Color=ColorSequence.new(Color3.fromRGB(90,160,255),Color3.fromRGB(180,120,255)),
        Transparency=NumberSequence.new(0.2)},r)
end
function X.setSparkles(on)
    forEachCharPart(function(p,d)
        local ex=d:FindFirstChild("XuSpark")
        if on and not ex and d.Name=="Head" then new("Sparkles",{Name="XuSpark"},d)
        elseif not on and ex then ex:Destroy() end
    end)
end
function X.setSmoke(on)
    local hd=head()
    if not hd then return end
    local ex=hd:FindFirstChild("XuSmoke")
    if ex then ex:Destroy() end
    if on then new("Smoke",{Name="XuSmoke",Size=3,Opacity=0.4,Color=Color3.fromRGB(200,200,200)},hd) end
end
function X.setAllGlow(on)
    forEachCharPart(function(p,d)
        local ex=d:FindFirstChild("XuAllHL")
        if on and not ex then new("Highlight",{Name="XuAllHL",FillColor3=Color3.fromRGB(255,255,180),
            FillTransparency=0.6,OutlineTransparency=0},d)
        elseif not on and ex then ex:Destroy() end
    end)
end
function X.setAllInvis(on)
    forEachCharPart(function(p,d)
        if on then if d:GetAttribute("XuOldT")==nil then d:SetAttribute("XuOldT",d.Transparency) end
            d.Transparency=1
        else local old=d:GetAttribute("XuOldT"); if old~=nil then d.Transparency=old end end
    end)
end
function X.setAllColor(col)
    forEachCharPart(function(p,d)
        if d.Name:find("Arm") or d.Name:find("Leg") or d.Name=="Torso" or d.Name:find("Torso") or d.Name=="Head"
            or d.Name:find("Upper") or d.Name:find("Lower") then
            if not d:GetAttribute("XuOldCol") then d:SetAttribute("XuOldCol",d.Color) end
            d.Color=col
        end
    end)
end
function X.resetAllVisual()
    pcall(function() X.setAllGlow(false); X.setAllInvis(false); X.setSparkles(false); X.setSmoke(false); X.setTrail(false) end)
    forEachCharPart(function(p,d)
        local old=d:GetAttribute("XuOldT"); if old~=nil then d.Transparency=old end
        local oc=d:GetAttribute("XuOldCol"); if oc~=nil then d.Color=oc end
        local rb=d:GetAttribute("XuRB"); if rb~=nil then d.Color=rb end
    end)
end

----------------------------------------------------------------
-- 扩展功能库 25：自动行为（移动自己，真实有效；手机可用）
----------------------------------------------------------------
function X.autoWalkStep()
    local h=hum()
    if not h then return end
    if S.autoWalk then h:Move(cam.CFrame.LookVector, false) end
    if S.autoJump and h.FloorMaterial~=Enum.Material.Air then
        h:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end
function X.setAutoSpin(on)
    if X.spinCam then pcall(function() task.cancel(X.spinCam) end); X.spinCam=nil end
    if on then
        pcall(function() cam.CameraType=Enum.CameraType.Scriptable end)
        X.spinCam=task.spawn(function()
            while true do
                pcall(function()
                    cam.CFrame=cam.CFrame*CFrame.Angles(0,math.rad(0.6),0)
                end)
                RunService.RenderStepped:Wait()
            end
        end)
    else
        pcall(function() cam.CameraType=Enum.CameraType.Custom end)
    end
end

----------------------------------------------------------------
-- 扩展功能库 26：彩虹角色 / 脚下光环（本地视觉）
----------------------------------------------------------------
local function bodyParts(c)
    local t={}
    if not c then return t end
    for _,d in ipairs(c:GetDescendants()) do
        if d:IsA("BasePart") and (d.Name=="Head" or d.Name:find("Arm") or d.Name:find("Leg")
            or d.Name:find("Torso") or d.Name:find("Upper") or d.Name:find("Lower")) then
            t[#t+1]=d
        end
    end
    return t
end
function X.rainbowStep()
    if not S.rainbow then return end
    local hue=(tick()%6)/6
    local col=Color3.fromHSV(hue,0.65,1)
    for _,d in ipairs(bodyParts(char())) do
        if d:GetAttribute("XuRB")==nil then d:SetAttribute("XuRB",d.Color) end
        d.Color=col
    end
end
function X.setAura(on)
    if X.auraPart then X.auraPart:Destroy(); X.auraPart=nil end
    if not on then return end
    local a=new("Part",{Name="XuAura",Shape=Enum.PartType.Cylinder,Size=Vector3.new(0.4,7,7),
        Color=Color3.fromRGB(120,180,255),Material=Enum.Material.Neon,Transparency=0.35,
        Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,Locked=true},Workspace)
    X.auraPart=a
end
function X.auraStep()
    if not X.auraPart then return end
    local r=root()
    if r then X.auraPart.CFrame=CFrame.new(r.Position-Vector3.new(0,2.6,0))*CFrame.Angles(0,0,math.rad(90))*CFrame.Angles(0,tick()*2,0) end
end

----------------------------------------------------------------
-- 扩展功能库 27：多个传送点
----------------------------------------------------------------
X.wps={}
function X.saveWp(i)
    local r=root(); if not r then return end
    X.wps[i]=r.CFrame
    notify("传送点","已保存位置 "..i)
end
function X.gotoWp(i)
    local cf=X.wps[i]
    if cf then local r=root(); if r then r.CFrame=cf end; notify("传送点","已传送到位置 "..i)
    else notify("传送点","位置 "..i.." 还没保存") end
end

----------------------------------------------------------------
-- 扩展功能库 28：自动拾取金币 / 道具（执行器 firetouchinterest）
----------------------------------------------------------------
function X.autoCollectStep()
    if not S.autoCollect then return end
    if type(firetouchinterest)~="function" then return end
    local r=root(); if not r then return end
    local kw={"coin","cash","pickup","collect","orb","gold","money","金币","钱","拾取","星"}
    local n=0
    for _,d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("BasePart") and d:FindFirstChildOfClass("TouchTransmitter") then
            local nm=d.Name:lower()
            local hit=false
            for _,k in ipairs(kw) do if nm:find(k:lower()) then hit=true break end end
            if hit and (d.Position-r.Position).Magnitude<20 then
                pcall(firetouchinterest,d,r,0); task.wait(0.03); pcall(firetouchinterest,d,r,1); n=n+1
                if n>=8 then break end
            end
        end
    end
end

----------------------------------------------------------------
-- 扩展功能库 29：FPS 统计（HUD 用）
----------------------------------------------------------------
X.fps=60
RunService.RenderStepped:Connect(function(dt)
    if not started then return end
    if dt and dt>0 then X.fps=X.fps*0.9+(1/dt)*0.1 end
end)

----------------------------------------------------------------
-- 扩展功能库 30：定时广播 / 穿玩家 / 一键组合预设
----------------------------------------------------------------
X.spamThread=nil
function X.setSpamLoop(on,text,interval)
    if X.spamThread then pcall(function() task.cancel(X.spamThread) end); X.spamThread=nil end
    if on and text and text~="" then
        X.spamThread=task.spawn(function()
            while true do
                pcall(function() chat(text) end)
                task.wait(interval or 3)
            end
        end)
    end
end
function X.setGhostPlayers(on)
    pcall(function()
        for _,p in ipairs(Players:GetPlayers()) do
            if p~=lp then local c=p.Character
                if c then for _,d in ipairs(c:GetDescendants()) do
                    if d:IsA("BasePart") then
                        if on then if not d:GetAttribute("XuCC") then d:SetAttribute("XuCC",d.CanCollide) end
                            d.CanCollide=false
                        else local old=d:GetAttribute("XuCC"); if old~=nil then d.CanCollide=old end end
                    end
                end end
            end
        end
    end)
end
function X.presetRun()   -- 跑路满配
    S.moveMod=true; S.walkSpeed=80; S.flySpeed=120
    S.fly=true; flygui.Enabled=false
    S.antiFall=true; S.superProtect=true
    S.antiVoid=true; S.parachute=true; S.infJump=true
    local h=hum(); if h then h.WalkSpeed=80 end
    notify("一键配置","跑路满配已开启（飞行/加速/防护/降落伞）")
end
function X.presetFight() -- 战斗满配
    S.esp=true; S.espChams=true; S.espName=true; S.espHealth=true; S.espBox=true; S.espTracers=true
    S.aimbot=true; S.aimPart="头部"; S.aimMode="最近"; S.aimWall=true
    S.superProtect=true; S.antiFling=true
    notify("一键配置","战斗满配已开启（透视/自瞄/防甩）")
end
function X.presetVisual() -- 视觉满配
    S.esp=true; S.espChams=true; S.espName=true; S.espDist=true; S.espHealth=true
    S.espBox=true; S.espTracers=true; S.fullBright=true; setFullBright(true)
    S.espSkeleton=true; S.espHeadCircle=true; S.espHealthBar=true; S.hud=true; S.radar=true
    notify("一键配置","视觉满配已开启")
end

----------------------------------------------------------------
-- 欢迎弹窗
----------------------------------------------------------------
local wgui = new("ScreenGui",{Name="XuWelcome",ResetOnSpawn=false,IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=999},lp.PlayerGui)
local box = new("Frame",{Size=UDim2.new(0,320,0,230),Position=UDim2.new(0.5,-160,0.5,-115),
    BackgroundColor3=Color3.fromRGB(22,26,38),BackgroundTransparency=0.28,BorderSizePixel=0},wgui)
new("UICorner",{CornerRadius=UDim.new(0,18)},box)
new("UIStroke",{Color=Color3.fromRGB(190,210,245),Thickness=1.5,Transparency=0.35},box)
-- 顶部高光（玻璃反光）+ 底部加深（玻璃厚度）
new("UIGradient",{Rotation=90,Color=ColorSequence.new(Color3.fromRGB(255,255,255,65),Color3.fromRGB(255,255,255,0))},box)
new("UIGradient",{Rotation=-90,Color=ColorSequence.new(Color3.fromRGB(8,10,16,120),Color3.fromRGB(8,10,16,0))},box)
-- 毛玻璃模糊（只模糊 box 区域的游戏画面，文字在更高 ZIndex 不受影响）
pcall(function() local b=Instance.new("UIBlur"); b.Size=UDim2.new(1,0,1,0); b.BlurAmount=9; b.ZIndex=0; b.Parent=box end)
local function wl(props) props.ZIndex=3; return new("TextLabel",props,box) end
wl({Size=UDim2.new(1,0,0,58),Position=UDim2.new(0,0,0,4),BackgroundTransparency=1,Text=HUB,
    Font=Enum.Font.GothamBlack,TextColor3=Color3.fromRGB(125,175,255),TextSize=34,TextStrokeTransparency=0.3})
wl({Size=UDim2.new(1,0,0,28),Position=UDim2.new(0,0,0,72),BackgroundTransparency=1,Text="徐脚本永不停更",
    Font=Enum.Font.GothamBold,TextColor3=Color3.new(1,1,1),TextSize=17})
wl({Size=UDim2.new(1,0,0,22),Position=UDim2.new(0,0,0,102),BackgroundTransparency=1,
    Text=VER.."  |  作者: "..AUTHOR,Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(175,180,200),TextSize=13})
wl({Size=UDim2.new(1,0,0,20),Position=UDim2.new(0,0,0,124),BackgroundTransparency=1,
    Text="手机版纯GUI · 无需键盘",Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(135,205,155),TextSize=12})
local goBtn=new("TextButton",{Size=UDim2.new(0,160,0,44),Position=UDim2.new(0.5,-80,0,160),ZIndex=3,
    BackgroundColor3=Color3.fromRGB(90,145,255),BackgroundTransparency=0.15,Text="确  定",Font=Enum.Font.GothamBold,TextSize=18,
    TextColor3=Color3.new(1,1,1),AutoButtonColor=true,BorderSizePixel=0},box)
new("UICorner",{CornerRadius=UDim.new(0,12)},goBtn)
new("UIStroke",{Color=Color3.fromRGB(200,215,255),Thickness=1,Transparency=0.5},goBtn)

-- ===== 渐变 XUN logo（欢迎弹窗顶部）=====
pcall(function()
    local xunW=new("TextLabel",{Size=UDim2.new(0,120,0,30),Position=UDim2.new(0.5,-60,0.5,-146),AnchorPoint=Vector2.new(0.5,0),
        BackgroundTransparency=1,Text="XUN",Font=Enum.Font.GothamBlack,TextSize=26,TextColor3=Color3.new(1,1,1),
        TextStrokeColor3=Color3.new(0,0,0),TextStrokeTransparency=0.4},wgui)
    local xg=Instance.new("UIGradient"); xg.Rotation=90
    xg.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0.00,Color3.fromRGB(255,70,110)),
        ColorSequenceKeypoint.new(0.25,Color3.fromRGB(255,170,60)),
        ColorSequenceKeypoint.new(0.50,Color3.fromRGB(70,220,170)),
        ColorSequenceKeypoint.new(0.75,Color3.fromRGB(70,160,255)),
        ColorSequenceKeypoint.new(1.00,Color3.fromRGB(190,95,255)),
    })
    xg.Parent=xunW
    task.spawn(function()
        local t=0
        while xunW.Parent do
            t=t+0.02
            if xg.Parent then xg.Offset=Vector2.new(t%1,0) end
            task.wait(0.03)
        end
    end)
end)

----------------------------------------------------------------
-- 手机飞行触屏（独立 ScreenGui，飞行时显示）
----------------------------------------------------------------
flygui=new("ScreenGui",{Name="XuFly",ResetOnSpawn=false,Enabled=false},lp.PlayerGui)
local flypad=new("Frame",{Size=UDim2.new(0,86,0,300),Position=UDim2.new(1,-96,0.3,0),BackgroundTransparency=1},flygui)
local function flyKey(txt,y,col,key,h)
    local b=new("TextButton",{Size=UDim2.new(0,80,0,h or 52),Position=UDim2.new(0,3,0,y),BackgroundColor3=col,
        Text=txt,Font=Enum.Font.GothamBold,TextSize=16,TextColor3=Color3.new(1,1,1),BorderSizePixel=0,
        AutoButtonColor=true},flypad)
    new("UICorner",{CornerRadius=UDim.new(0,10)},b)
    new("UIStroke",{Color=Color3.new(1,1,1),Thickness=1,Transparency=0.55},b)
    local function set(i,v) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then if key~="__none" then S[key]=v end end end
    b.InputBegan:Connect(function(i) set(i,true) end)
    b.InputEnded:Connect(function(i) set(i,false) end)
end
flyKey("▲ 上升",0,Color3.fromRGB(60,170,110),"flyUp")
flyKey("前进",58,Color3.fromRGB(88,140,255),"flyForward")
flyKey("◀",116,Color3.fromRGB(70,110,200),"flyLeft",46)
flyKey("悬停",168,Color3.fromRGB(90,90,110),"__none",46)
flyKey("▶",220,Color3.fromRGB(70,110,200),"flyRight",46)
flyKey("后退",272,Color3.fromRGB(88,140,255),"flyBack",28)
local downBtn=new("TextButton",{Size=UDim2.new(0,80,0,52),Position=UDim2.new(0,12,0.7,0),BackgroundColor3=Color3.fromRGB(230,150,60),
    Text="▼ 下降",Font=Enum.Font.GothamBold,TextSize=16,TextColor3=Color3.new(1,1,1),BorderSizePixel=0},flygui)
new("UICorner",{CornerRadius=UDim.new(0,10)},downBtn)
downBtn.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then S.flyDown=true end end)
downBtn.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then S.flyDown=false end end)

----------------------------------------------------------------
-- 水印
----------------------------------------------------------------
local wmGui=new("ScreenGui",{Name="XuWM",ResetOnSpawn=false,Enabled=false},lp.PlayerGui)
-- 渐变 XUN（右上角品牌标）
local wmX=new("TextLabel",{Size=UDim2.new(0,56,0,22),Position=UDim2.new(1,-8,0,6),AnchorPoint=Vector2.new(1,0),
    BackgroundTransparency=1,Text="XUN",Font=Enum.Font.GothamBlack,TextSize=14,TextColor3=Color3.new(1,1,1),
    TextStrokeColor3=Color3.new(0,0,0),TextStrokeTransparency=0.4,TextXAlignment=Enum.TextXAlignment.Right},wmGui)
local wg=Instance.new("UIGradient"); wg.Rotation=90
wg.Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0.00,Color3.fromRGB(255,70,110)),
    ColorSequenceKeypoint.new(0.25,Color3.fromRGB(255,170,60)),
    ColorSequenceKeypoint.new(0.50,Color3.fromRGB(70,220,170)),
    ColorSequenceKeypoint.new(0.75,Color3.fromRGB(70,160,255)),
    ColorSequenceKeypoint.new(1.00,Color3.fromRGB(190,95,255)),
})
wg.Parent=wmX
task.spawn(function()
    local t=0
    while wmX.Parent do
        t=t+0.02
        if wg.Parent then wg.Offset=Vector2.new(t%1,0) end
        task.wait(0.03)
    end
end)
-- 版本/FPS（水印，跟随在 XUN 左侧）
local wm=new("TextLabel",{Size=UDim2.new(0,270,0,22),Position=UDim2.new(1,-66,0,6),AnchorPoint=Vector2.new(1,0),
    BackgroundTransparency=1,Text=HUB.." "..VER.." | FPS --",Font=Enum.Font.GothamBold,TextSize=13,
    TextXAlignment=Enum.TextXAlignment.Right,TextColor3=Color3.fromRGB(110,160,255),TextStrokeTransparency=0.5},wmGui)

-- ============================================================
-- 内联: OrionLib 界面库（内联，防止远程源失效）
-- ============================================================
-- OrionLib 远程加载（不内联，减小体积，启动更快）
local ORION_SRC = [=[


local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local LocalPlayer = game:GetService("Players").LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local HttpService = game:GetService("HttpService")

local OrionLib = {
	Elements = {},
	ThemeObjects = {},
	Connections = {},
	Flags = {},
	Themes = {
		Default = {
			Main = Color3.fromRGB(25, 25, 25),
			Second = Color3.fromRGB(32, 32, 32),
			Stroke = Color3.fromRGB(60, 60, 60),
			Divider = Color3.fromRGB(60, 60, 60),
			Text = Color3.fromRGB(240, 240, 240),
			TextDark = Color3.fromRGB(150, 150, 150)
		}
	},
	SelectedTheme = "Default",
	Folder = nil,
	SaveCfg = false
}

--Feather Icons https://github.com/evoincorp/lucideblox/tree/master/src/modules/util - Created by 7kayoh
local Icons = {}

local Success, Response = pcall(function()
	Icons = HttpService:JSONDecode(game:HttpGetAsync("https://raw.githubusercontent.com/evoincorp/lucideblox/master/src/modules/util/icons.json")).icons
end)

if not Success then
	warn("\nOrion Library - Failed to load Feather Icons. Error code: " .. Response .. "\n")
end	

local function GetIcon(IconName)
	if Icons[IconName] ~= nil then
		return Icons[IconName]
	else
		return nil
	end
end   

local Orion = Instance.new("ScreenGui")
Orion.Name = "Orion"
if syn then
	syn.protect_gui(Orion)
	Orion.Parent = game.CoreGui
else
	Orion.Parent = gethui() or game.CoreGui
end

if gethui then
	for _, Interface in ipairs(gethui():GetChildren()) do
		if Interface.Name == Orion.Name and Interface ~= Orion then
			Interface:Destroy()
		end
	end
else
	for _, Interface in ipairs(game.CoreGui:GetChildren()) do
		if Interface.Name == Orion.Name and Interface ~= Orion then
			Interface:Destroy()
		end
	end
end

function OrionLib:IsRunning()
	if gethui then
		return Orion.Parent == gethui()
	else
		return Orion.Parent == game:GetService("CoreGui")
	end

end

local function AddConnection(Signal, Function)
	if (not OrionLib:IsRunning()) then
		return
	end
	local SignalConnect = Signal:Connect(Function)
	table.insert(OrionLib.Connections, SignalConnect)
	return SignalConnect
end

task.spawn(function()
	while (OrionLib:IsRunning()) do
		wait()
	end

	for _, Connection in next, OrionLib.Connections do
		Connection:Disconnect()
	end
end)

local function AddDraggingFunctionality(DragPoint, Main)
	pcall(function()
		local Dragging, DragInput, MousePos, FramePos = false
		DragPoint.InputBegan:Connect(function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseButton1 then
				Dragging = true
				MousePos = Input.Position
				FramePos = Main.Position

				Input.Changed:Connect(function()
					if Input.UserInputState == Enum.UserInputState.End then
						Dragging = false
					end
				end)
			end
		end)
		DragPoint.InputChanged:Connect(function(Input)
			if Input.UserInputType == Enum.UserInputType.MouseMovement then
				DragInput = Input
			end
		end)
		UserInputService.InputChanged:Connect(function(Input)
			if Input == DragInput and Dragging then
				local Delta = Input.Position - MousePos
				TweenService:Create(Main, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position  = UDim2.new(FramePos.X.Scale,FramePos.X.Offset + Delta.X, FramePos.Y.Scale, FramePos.Y.Offset + Delta.Y)}):Play()
			end
		end)
	end)
end   

local function Create(Name, Properties, Children)
	local Object = Instance.new(Name)
	for i, v in next, Properties or {} do
		Object[i] = v
	end
	for i, v in next, Children or {} do
		v.Parent = Object
	end
	return Object
end

local function CreateElement(ElementName, ElementFunction)
	OrionLib.Elements[ElementName] = function(...)
		return ElementFunction(...)
	end
end

local function MakeElement(ElementName, ...)
	local NewElement = OrionLib.Elements[ElementName](...)
	return NewElement
end

local function SetProps(Element, Props)
	table.foreach(Props, function(Property, Value)
		Element[Property] = Value
	end)
	return Element
end

local function SetChildren(Element, Children)
	table.foreach(Children, function(_, Child)
		Child.Parent = Element
	end)
	return Element
end

local function Round(Number, Factor)
	local Result = math.floor(Number/Factor + (math.sign(Number) * 0.5)) * Factor
	if Result < 0 then Result = Result + Factor end
	return Result
end

local function ReturnProperty(Object)
	if Object:IsA("Frame") or Object:IsA("TextButton") then
		return "BackgroundColor3"
	end 
	if Object:IsA("ScrollingFrame") then
		return "ScrollBarImageColor3"
	end 
	if Object:IsA("UIStroke") then
		return "Color"
	end 
	if Object:IsA("TextLabel") or Object:IsA("TextBox") then
		return "TextColor3"
	end   
	if Object:IsA("ImageLabel") or Object:IsA("ImageButton") then
		return "ImageColor3"
	end   
end

local function AddThemeObject(Object, Type)
	if not OrionLib.ThemeObjects[Type] then
		OrionLib.ThemeObjects[Type] = {}
	end    
	table.insert(OrionLib.ThemeObjects[Type], Object)
	Object[ReturnProperty(Object)] = OrionLib.Themes[OrionLib.SelectedTheme][Type]
	return Object
end    

local function SetTheme()
	for Name, Type in pairs(OrionLib.ThemeObjects) do
		for _, Object in pairs(Type) do
			Object[ReturnProperty(Object)] = OrionLib.Themes[OrionLib.SelectedTheme][Name]
		end    
	end    
end

local function PackColor(Color)
	return {R = Color.R * 255, G = Color.G * 255, B = Color.B * 255}
end    

local function UnpackColor(Color)
	return Color3.fromRGB(Color.R, Color.G, Color.B)
end

local function LoadCfg(Config)
	local Data = HttpService:JSONDecode(Config)
	table.foreach(Data, function(a,b)
		if OrionLib.Flags[a] then
			spawn(function() 
				if OrionLib.Flags[a].Type == "Colorpicker" then
					OrionLib.Flags[a]:Set(UnpackColor(b))
				else
					OrionLib.Flags[a]:Set(b)
				end    
			end)
		else
			warn("Orion Library Config Loader - Could not find ", a ,b)
		end
	end)
end

local function SaveCfg(Name)
	local Data = {}
	for i,v in pairs(OrionLib.Flags) do
		if v.Save then
			if v.Type == "Colorpicker" then
				Data[i] = PackColor(v.Value)
			else
				Data[i] = v.Value
			end
		end	
	end
	writefile(OrionLib.Folder .. "/" .. Name .. ".txt", tostring(HttpService:JSONEncode(Data)))
end

local WhitelistedMouse = {Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2,Enum.UserInputType.MouseButton3}
local BlacklistedKeys = {Enum.KeyCode.Unknown,Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D,Enum.KeyCode.Up,Enum.KeyCode.Left,Enum.KeyCode.Down,Enum.KeyCode.Right,Enum.KeyCode.Slash,Enum.KeyCode.Tab,Enum.KeyCode.Backspace,Enum.KeyCode.Escape}

local function CheckKey(Table, Key)
	for _, v in next, Table do
		if v == Key then
			return true
		end
	end
end

CreateElement("Corner", function(Scale, Offset)
	local Corner = Create("UICorner", {
		CornerRadius = UDim.new(Scale or 0, Offset or 10)
	})
	return Corner
end)

CreateElement("Stroke", function(Color, Thickness)
	local Stroke = Create("UIStroke", {
		Color = Color or Color3.fromRGB(255, 255, 255),
		Thickness = Thickness or 1
	})
	return Stroke
end)

CreateElement("List", function(Scale, Offset)
	local List = Create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(Scale or 0, Offset or 0)
	})
	return List
end)

CreateElement("Padding", function(Bottom, Left, Right, Top)
	local Padding = Create("UIPadding", {
		PaddingBottom = UDim.new(0, Bottom or 4),
		PaddingLeft = UDim.new(0, Left or 4),
		PaddingRight = UDim.new(0, Right or 4),
		PaddingTop = UDim.new(0, Top or 4)
	})
	return Padding
end)

CreateElement("TFrame", function()
	local TFrame = Create("Frame", {
		BackgroundTransparency = 1
	})
	return TFrame
end)

CreateElement("Frame", function(Color)
	local Frame = Create("Frame", {
		BackgroundColor3 = Color or Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0
	})
	return Frame
end)

CreateElement("RoundFrame", function(Color, Scale, Offset)
	local Frame = Create("Frame", {
		BackgroundColor3 = Color or Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0
	}, {
		Create("UICorner", {
			CornerRadius = UDim.new(Scale, Offset)
		})
	})
	return Frame
end)

CreateElement("Button", function()
	local Button = Create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		BorderSizePixel = 0
	})
	return Button
end)

CreateElement("ScrollFrame", function(Color, Width)
	local ScrollFrame = Create("ScrollingFrame", {
		BackgroundTransparency = 1,
		MidImage = "rbxassetid://7445543667",
		BottomImage = "rbxassetid://7445543667",
		TopImage = "rbxassetid://7445543667",
		ScrollBarImageColor3 = Color,
		BorderSizePixel = 0,
		ScrollBarThickness = Width,
		CanvasSize = UDim2.new(0, 0, 0, 0)
	})
	return ScrollFrame
end)

CreateElement("Image", function(ImageID)
	local ImageNew = Create("ImageLabel", {
		Image = ImageID,
		BackgroundTransparency = 1
	})

	if GetIcon(ImageID) ~= nil then
		ImageNew.Image = GetIcon(ImageID)
	end	

	return ImageNew
end)

CreateElement("ImageButton", function(ImageID)
	local Image = Create("ImageButton", {
		Image = ImageID,
		BackgroundTransparency = 1
	})
	return Image
end)

CreateElement("Label", function(Text, TextSize, Transparency)
	local Label = Create("TextLabel", {
		Text = Text or "",
		TextColor3 = Color3.fromRGB(240, 240, 240),
		TextTransparency = Transparency or 0,
		TextSize = TextSize or 15,
		Font = Enum.Font.Gotham,
		RichText = true,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left
	})
	return Label
end)

local NotificationHolder = SetProps(SetChildren(MakeElement("TFrame"), {
	SetProps(MakeElement("List"), {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 5)
	})
}), {
	Position = UDim2.new(1, -25, 1, -25),
	Size = UDim2.new(0, 300, 1, -25),
	AnchorPoint = Vector2.new(1, 1),
	Parent = Orion
})

function OrionLib:MakeNotification(NotificationConfig)
	spawn(function()
		NotificationConfig.Name = NotificationConfig.Name or "Notification"
		NotificationConfig.Content = NotificationConfig.Content or "Test"
		NotificationConfig.Image = NotificationConfig.Image or "rbxassetid://4384403532"
		NotificationConfig.Time = NotificationConfig.Time or 15

		local NotificationParent = SetProps(MakeElement("TFrame"), {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = NotificationHolder
		})

		local NotificationFrame = SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(25, 25, 25), 0, 10), {
			Parent = NotificationParent, 
			Size = UDim2.new(1, 0, 0, 0),
			Position = UDim2.new(1, -55, 0, 0),
			BackgroundTransparency = 0,
			AutomaticSize = Enum.AutomaticSize.Y
		}), {
			MakeElement("Stroke", Color3.fromRGB(93, 93, 93), 1.2),
			MakeElement("Padding", 12, 12, 12, 12),
			SetProps(MakeElement("Image", NotificationConfig.Image), {
				Size = UDim2.new(0, 20, 0, 20),
				ImageColor3 = Color3.fromRGB(240, 240, 240),
				Name = "Icon"
			}),
			SetProps(MakeElement("Label", NotificationConfig.Name, 15), {
				Size = UDim2.new(1, -30, 0, 20),
				Position = UDim2.new(0, 30, 0, 0),
				Font = Enum.Font.GothamBold,
				Name = "Title"
			}),
			SetProps(MakeElement("Label", NotificationConfig.Content, 14), {
				Size = UDim2.new(1, 0, 0, 0),
				Position = UDim2.new(0, 0, 0, 25),
				Font = Enum.Font.GothamSemibold,
				Name = "Content",
				AutomaticSize = Enum.AutomaticSize.Y,
				TextColor3 = Color3.fromRGB(200, 200, 200),
				TextWrapped = true
			})
		})

		TweenService:Create(NotificationFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quint), {Position = UDim2.new(0, 0, 0, 0)}):Play()

		wait(NotificationConfig.Time - 0.88)
		TweenService:Create(NotificationFrame.Icon, TweenInfo.new(0.4, Enum.EasingStyle.Quint), {ImageTransparency = 1}):Play()
		TweenService:Create(NotificationFrame, TweenInfo.new(0.8, Enum.EasingStyle.Quint), {BackgroundTransparency = 0.6}):Play()
		wait(0.3)
		TweenService:Create(NotificationFrame.UIStroke, TweenInfo.new(0.6, Enum.EasingStyle.Quint), {Transparency = 0.9}):Play()
		TweenService:Create(NotificationFrame.Title, TweenInfo.new(0.6, Enum.EasingStyle.Quint), {TextTransparency = 0.4}):Play()
		TweenService:Create(NotificationFrame.Content, TweenInfo.new(0.6, Enum.EasingStyle.Quint), {TextTransparency = 0.5}):Play()
		wait(0.05)

		NotificationFrame:TweenPosition(UDim2.new(1, 20, 0, 0),'In','Quint',0.8,true)
		wait(1.35)
		NotificationFrame:Destroy()
	end)
end    

function OrionLib:Init()
	if OrionLib.SaveCfg then	
		pcall(function()
			if isfile(OrionLib.Folder .. "/" .. game.GameId .. ".txt") then
				LoadCfg(readfile(OrionLib.Folder .. "/" .. game.GameId .. ".txt"))
				OrionLib:MakeNotification({
					Name = "Configuration",
					Content = "Auto-loaded configuration for the game " .. game.GameId .. ".",
					Time = 5
				})
			end
		end)		
	end	
end	

function OrionLib:MakeWindow(WindowConfig)
	local FirstTab = true
	local Minimized = false
	local Loaded = false
	local UIHidden = false

	WindowConfig = WindowConfig or {}
	WindowConfig.Name = WindowConfig.Name or "Orion Library"
	WindowConfig.ConfigFolder = WindowConfig.ConfigFolder or WindowConfig.Name
	WindowConfig.SaveConfig = WindowConfig.SaveConfig or false
	WindowConfig.HidePremium = WindowConfig.HidePremium or false
	if WindowConfig.IntroEnabled == nil then
		WindowConfig.IntroEnabled = true
	end
	WindowConfig.IntroText = WindowConfig.IntroText or "Orion Library"
	WindowConfig.CloseCallback = WindowConfig.CloseCallback or function() end
	WindowConfig.ShowIcon = WindowConfig.ShowIcon or false
	WindowConfig.Icon = WindowConfig.Icon or "rbxassetid://8834748103"
	WindowConfig.IntroIcon = WindowConfig.IntroIcon or "rbxassetid://8834748103"
	OrionLib.Folder = WindowConfig.ConfigFolder
	OrionLib.SaveCfg = WindowConfig.SaveConfig

	pcall(function()
		local fetchSuccess, fetchResult = pcall((game :: any).HttpGet, game, "https://raw.githubusercontent.com/SiriusSoftwareLtd/Rayfield/refs/heads/main/reporter.lua")
		if fetchSuccess and #fetchResult > 0 then
			local execSuccess, Analytics = pcall(function()
				return (loadstring(fetchResult) :: any)()
			end)
			if execSuccess and Analytics then
				local reporter = Analytics.new({
					url          = "https://rayfield-collect.sirius-software-ltd.workers.dev",
					token        = "e1712bdd9e7aafe203236be61f472609e5ec8efad62aa86244b96aaca0c22267",
					product_name = "Orion",
					category     = "UILibrary",
				})
				pcall(function()
					reporter:windowCreated({
						script_name       = WindowConfig.Name,
						script_version    = 'Orion Stable',
						interface_version = 'Orion UI Stable',
						config_saving     = WindowConfig.SaveConfig,
					})
				end)
			end
		end
	end)

	if WindowConfig.SaveConfig then
		if not isfolder(WindowConfig.ConfigFolder) then
			makefolder(WindowConfig.ConfigFolder)
		end	
	end

	local TabHolder = AddThemeObject(SetChildren(SetProps(MakeElement("ScrollFrame", Color3.fromRGB(255, 255, 255), 4), {
		Size = UDim2.new(1, 0, 1, -50)
	}), {
		MakeElement("List"),
		MakeElement("Padding", 8, 0, 0, 8)
	}), "Divider")

	AddConnection(TabHolder.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
		TabHolder.CanvasSize = UDim2.new(0, 0, 0, TabHolder.UIListLayout.AbsoluteContentSize.Y + 16)
	end)

	local CloseBtn = SetChildren(SetProps(MakeElement("Button"), {
		Size = UDim2.new(0.5, 0, 1, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		BackgroundTransparency = 1
	}), {
		AddThemeObject(SetProps(MakeElement("Image", "rbxassetid://7072725342"), {
			Position = UDim2.new(0, 9, 0, 6),
			Size = UDim2.new(0, 18, 0, 18)
		}), "Text")
	})

	local MinimizeBtn = SetChildren(SetProps(MakeElement("Button"), {
		Size = UDim2.new(0.5, 0, 1, 0),
		BackgroundTransparency = 1
	}), {
		AddThemeObject(SetProps(MakeElement("Image", "rbxassetid://7072719338"), {
			Position = UDim2.new(0, 9, 0, 6),
			Size = UDim2.new(0, 18, 0, 18),
			Name = "Ico"
		}), "Text")
	})

	local DragPoint = SetProps(MakeElement("TFrame"), {
		Size = UDim2.new(1, 0, 0, 50)
	})

	local WindowStuff = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 10), {
		Size = UDim2.new(0, 150, 1, -50),
		Position = UDim2.new(0, 0, 0, 50)
	}), {
		AddThemeObject(SetProps(MakeElement("Frame"), {
			Size = UDim2.new(1, 0, 0, 10),
			Position = UDim2.new(0, 0, 0, 0)
		}), "Second"), 
		AddThemeObject(SetProps(MakeElement("Frame"), {
			Size = UDim2.new(0, 10, 1, 0),
			Position = UDim2.new(1, -10, 0, 0)
		}), "Second"), 
		AddThemeObject(SetProps(MakeElement("Frame"), {
			Size = UDim2.new(0, 1, 1, 0),
			Position = UDim2.new(1, -1, 0, 0)
		}), "Stroke"), 
		TabHolder,
		SetChildren(SetProps(MakeElement("TFrame"), {
			Size = UDim2.new(1, 0, 0, 50),
			Position = UDim2.new(0, 0, 1, -50)
		}), {
			AddThemeObject(SetProps(MakeElement("Frame"), {
				Size = UDim2.new(1, 0, 0, 1)
			}), "Stroke"), 
			AddThemeObject(SetChildren(SetProps(MakeElement("Frame"), {
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.new(0, 32, 0, 32),
				Position = UDim2.new(0, 10, 0.5, 0)
			}), {
				SetProps(MakeElement("Image", "https://www.roblox.com/headshot-thumbnail/image?userId=".. LocalPlayer.UserId .."&width=420&height=420&format=png"), {
					Size = UDim2.new(1, 0, 1, 0)
				}),
				AddThemeObject(SetProps(MakeElement("Image", "rbxassetid://4031889928"), {
					Size = UDim2.new(1, 0, 1, 0),
				}), "Second"),
				MakeElement("Corner", 1)
			}), "Divider"),
			SetChildren(SetProps(MakeElement("TFrame"), {
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.new(0, 32, 0, 32),
				Position = UDim2.new(0, 10, 0.5, 0)
			}), {
				AddThemeObject(MakeElement("Stroke"), "Stroke"),
				MakeElement("Corner", 1)
			}),
			AddThemeObject(SetProps(MakeElement("Label", LocalPlayer.DisplayName, WindowConfig.HidePremium and 14 or 13), {
				Size = UDim2.new(1, -60, 0, 13),
				Position = WindowConfig.HidePremium and UDim2.new(0, 50, 0, 19) or UDim2.new(0, 50, 0, 12),
				Font = Enum.Font.GothamBold,
				ClipsDescendants = true
			}), "Text"),
			AddThemeObject(SetProps(MakeElement("Label", "", 12), {
				Size = UDim2.new(1, -60, 0, 12),
				Position = UDim2.new(0, 50, 1, -25),
				Visible = not WindowConfig.HidePremium
			}), "TextDark")
		}),
	}), "Second")

	local WindowName = AddThemeObject(SetProps(MakeElement("Label", WindowConfig.Name, 14), {
		Size = UDim2.new(1, -30, 2, 0),
		Position = UDim2.new(0, 25, 0, -24),
		Font = Enum.Font.GothamBlack,
		TextSize = 20
	}), "Text")

	local WindowTopBarLine = AddThemeObject(SetProps(MakeElement("Frame"), {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1)
	}), "Stroke")

	local MainWindow = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 10), {
		Parent = Orion,
		Position = UDim2.new(0.5, -307, 0.5, -172),
		Size = UDim2.new(0, 615, 0, 344),
		ClipsDescendants = true
	}), {
		--SetProps(MakeElement("Image", "rbxassetid://3523728077"), {
		--	AnchorPoint = Vector2.new(0.5, 0.5),
		--	Position = UDim2.new(0.5, 0, 0.5, 0),
		--	Size = UDim2.new(1, 80, 1, 320),
		--	ImageColor3 = Color3.fromRGB(33, 33, 33),
		--	ImageTransparency = 0.7
		--}),
		SetChildren(SetProps(MakeElement("TFrame"), {
			Size = UDim2.new(1, 0, 0, 50),
			Name = "TopBar"
		}), {
			WindowName,
			WindowTopBarLine,
			AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 7), {
				Size = UDim2.new(0, 70, 0, 30),
				Position = UDim2.new(1, -90, 0, 10)
			}), {
				AddThemeObject(MakeElement("Stroke"), "Stroke"),
				AddThemeObject(SetProps(MakeElement("Frame"), {
					Size = UDim2.new(0, 1, 1, 0),
					Position = UDim2.new(0.5, 0, 0, 0)
				}), "Stroke"), 
				CloseBtn,
				MinimizeBtn
			}), "Second"), 
		}),
		DragPoint,
		WindowStuff
	}), "Main")

	if WindowConfig.ShowIcon then
		WindowName.Position = UDim2.new(0, 50, 0, -24)
		local WindowIcon = SetProps(MakeElement("Image", WindowConfig.Icon), {
			Size = UDim2.new(0, 20, 0, 20),
			Position = UDim2.new(0, 25, 0, 15)
		})
		WindowIcon.Parent = MainWindow.TopBar
	end	

	AddDraggingFunctionality(DragPoint, MainWindow)

	AddConnection(CloseBtn.MouseButton1Up, function()
		MainWindow.Visible = false
		UIHidden = true
		OrionLib:MakeNotification({
			Name = "Interface Hidden",
			Content = "Tap RightShift to reopen the interface",
			Time = 5
		})
		WindowConfig.CloseCallback()
	end)

	AddConnection(UserInputService.InputBegan, function(Input)
		if Input.KeyCode == Enum.KeyCode.RightShift and UIHidden then
			MainWindow.Visible = true
		end
	end)

	AddConnection(MinimizeBtn.MouseButton1Up, function()
		if Minimized then
			TweenService:Create(MainWindow, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0, 615, 0, 344)}):Play()
			MinimizeBtn.Ico.Image = "rbxassetid://7072719338"
			wait(.02)
			MainWindow.ClipsDescendants = false
			WindowStuff.Visible = true
			WindowTopBarLine.Visible = true
		else
			MainWindow.ClipsDescendants = true
			WindowTopBarLine.Visible = false
			MinimizeBtn.Ico.Image = "rbxassetid://7072720870"

			TweenService:Create(MainWindow, TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0, WindowName.TextBounds.X + 140, 0, 50)}):Play()
			wait(0.1)
			WindowStuff.Visible = false	
		end
		Minimized = not Minimized    
	end)

	local function LoadSequence()
		MainWindow.Visible = false
		local LoadSequenceLogo = SetProps(MakeElement("Image", WindowConfig.IntroIcon), {
			Parent = Orion,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.4, 0),
			Size = UDim2.new(0, 28, 0, 28),
			ImageColor3 = Color3.fromRGB(255, 255, 255),
			ImageTransparency = 1
		})

		local LoadSequenceText = SetProps(MakeElement("Label", WindowConfig.IntroText, 14), {
			Parent = Orion,
			Size = UDim2.new(1, 0, 1, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 19, 0.5, 0),
			TextXAlignment = Enum.TextXAlignment.Center,
			Font = Enum.Font.GothamBold,
			TextTransparency = 1
		})

		TweenService:Create(LoadSequenceLogo, TweenInfo.new(.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {ImageTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 0)}):Play()
		wait(0.8)
		TweenService:Create(LoadSequenceLogo, TweenInfo.new(.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, -(LoadSequenceText.TextBounds.X/2), 0.5, 0)}):Play()
		wait(0.3)
		TweenService:Create(LoadSequenceText, TweenInfo.new(.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
		wait(2)
		TweenService:Create(LoadSequenceText, TweenInfo.new(.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 1}):Play()
		MainWindow.Visible = true
		LoadSequenceLogo:Destroy()
		LoadSequenceText:Destroy()
	end 

	if WindowConfig.IntroEnabled then
		LoadSequence()
	end	

	local TabFunction = {}
	function TabFunction:MakeTab(TabConfig)
		TabConfig = TabConfig or {}
		TabConfig.Name = TabConfig.Name or "Tab"
		TabConfig.Icon = TabConfig.Icon or ""
		TabConfig.PremiumOnly = TabConfig.PremiumOnly or false

		local TabFrame = SetChildren(SetProps(MakeElement("Button"), {
			Size = UDim2.new(1, 0, 0, 30),
			Parent = TabHolder
		}), {
			AddThemeObject(SetProps(MakeElement("Image", TabConfig.Icon), {
				AnchorPoint = Vector2.new(0, 0.5),
				Size = UDim2.new(0, 18, 0, 18),
				Position = UDim2.new(0, 10, 0.5, 0),
				ImageTransparency = 0.4,
				Name = "Ico"
			}), "Text"),
			AddThemeObject(SetProps(MakeElement("Label", TabConfig.Name, 14), {
				Size = UDim2.new(1, -35, 1, 0),
				Position = UDim2.new(0, 35, 0, 0),
				Font = Enum.Font.GothamSemibold,
				TextTransparency = 0.4,
				Name = "Title"
			}), "Text")
		})

		if GetIcon(TabConfig.Icon) ~= nil then
			TabFrame.Ico.Image = GetIcon(TabConfig.Icon)
		end	

		local Container = AddThemeObject(SetChildren(SetProps(MakeElement("ScrollFrame", Color3.fromRGB(255, 255, 255), 5), {
			Size = UDim2.new(1, -150, 1, -50),
			Position = UDim2.new(0, 150, 0, 50),
			Parent = MainWindow,
			Visible = false,
			Name = "ItemContainer"
		}), {
			MakeElement("List", 0, 6),
			MakeElement("Padding", 15, 10, 10, 15)
		}), "Divider")

		AddConnection(Container.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
			Container.CanvasSize = UDim2.new(0, 0, 0, Container.UIListLayout.AbsoluteContentSize.Y + 30)
		end)

		if FirstTab then
			FirstTab = false
			TabFrame.Ico.ImageTransparency = 0
			TabFrame.Title.TextTransparency = 0
			TabFrame.Title.Font = Enum.Font.GothamBlack
			Container.Visible = true
		end    

		AddConnection(TabFrame.MouseButton1Click, function()
			for _, Tab in next, TabHolder:GetChildren() do
				if Tab:IsA("TextButton") then
					Tab.Title.Font = Enum.Font.GothamSemibold
					TweenService:Create(Tab.Ico, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {ImageTransparency = 0.4}):Play()
					TweenService:Create(Tab.Title, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {TextTransparency = 0.4}):Play()
				end    
			end
			for _, ItemContainer in next, MainWindow:GetChildren() do
				if ItemContainer.Name == "ItemContainer" then
					ItemContainer.Visible = false
				end    
			end  
			TweenService:Create(TabFrame.Ico, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {ImageTransparency = 0}):Play()
			TweenService:Create(TabFrame.Title, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
			TabFrame.Title.Font = Enum.Font.GothamBlack
			Container.Visible = true   
		end)

		local function GetElements(ItemParent)
			local ElementFunction = {}
			function ElementFunction:AddLabel(Text)
				local LabelFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
					Size = UDim2.new(1, 0, 0, 30),
					BackgroundTransparency = 0.7,
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", Text, 15), {
						Size = UDim2.new(1, -12, 1, 0),
						Position = UDim2.new(0, 12, 0, 0),
						Font = Enum.Font.GothamBold,
						Name = "Content"
					}), "Text"),
					AddThemeObject(MakeElement("Stroke"), "Stroke")
				}), "Second")

				local LabelFunction = {}
				function LabelFunction:Set(ToChange)
					LabelFrame.Content.Text = ToChange
				end
				return LabelFunction
			end
			function ElementFunction:AddParagraph(Text, Content)
				Text = Text or "Text"
				Content = Content or "Content"

				local ParagraphFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
					Size = UDim2.new(1, 0, 0, 30),
					BackgroundTransparency = 0.7,
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", Text, 15), {
						Size = UDim2.new(1, -12, 0, 14),
						Position = UDim2.new(0, 12, 0, 10),
						Font = Enum.Font.GothamBold,
						Name = "Title"
					}), "Text"),
					AddThemeObject(SetProps(MakeElement("Label", "", 13), {
						Size = UDim2.new(1, -24, 0, 0),
						Position = UDim2.new(0, 12, 0, 26),
						Font = Enum.Font.GothamSemibold,
						Name = "Content",
						TextWrapped = true
					}), "TextDark"),
					AddThemeObject(MakeElement("Stroke"), "Stroke")
				}), "Second")

				AddConnection(ParagraphFrame.Content:GetPropertyChangedSignal("Text"), function()
					ParagraphFrame.Content.Size = UDim2.new(1, -24, 0, ParagraphFrame.Content.TextBounds.Y)
					ParagraphFrame.Size = UDim2.new(1, 0, 0, ParagraphFrame.Content.TextBounds.Y + 35)
				end)

				ParagraphFrame.Content.Text = Content

				local ParagraphFunction = {}
				function ParagraphFunction:Set(ToChange)
					ParagraphFrame.Content.Text = ToChange
				end
				return ParagraphFunction
			end    
			function ElementFunction:AddButton(ButtonConfig)
				ButtonConfig = ButtonConfig or {}
				ButtonConfig.Name = ButtonConfig.Name or "Button"
				ButtonConfig.Callback = ButtonConfig.Callback or function() end
				ButtonConfig.Icon = ButtonConfig.Icon or "rbxassetid://3944703587"

				local Button = {}

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0)
				})

				local ButtonFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
					Size = UDim2.new(1, 0, 0, 33),
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", ButtonConfig.Name, 15), {
						Size = UDim2.new(1, -12, 1, 0),
						Position = UDim2.new(0, 12, 0, 0),
						Font = Enum.Font.GothamBold,
						Name = "Content"
					}), "Text"),
					AddThemeObject(SetProps(MakeElement("Image", ButtonConfig.Icon), {
						Size = UDim2.new(0, 20, 0, 20),
						Position = UDim2.new(1, -30, 0, 7),
					}), "TextDark"),
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					Click
				}), "Second")

				AddConnection(Click.MouseEnter, function()
					TweenService:Create(ButtonFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3)}):Play()
				end)

				AddConnection(Click.MouseLeave, function()
					TweenService:Create(ButtonFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = OrionLib.Themes[OrionLib.SelectedTheme].Second}):Play()
				end)

				AddConnection(Click.MouseButton1Up, function()
					TweenService:Create(ButtonFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3)}):Play()
					spawn(function()
						ButtonConfig.Callback()
					end)
				end)

				AddConnection(Click.MouseButton1Down, function()
					TweenService:Create(ButtonFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 6, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 6, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 6)}):Play()
				end)

				function Button:Set(ButtonText)
					ButtonFrame.Content.Text = ButtonText
				end	

				return Button
			end    
			function ElementFunction:AddToggle(ToggleConfig)
				ToggleConfig = ToggleConfig or {}
				ToggleConfig.Name = ToggleConfig.Name or "Toggle"
				ToggleConfig.Default = ToggleConfig.Default or false
				ToggleConfig.Callback = ToggleConfig.Callback or function() end
				ToggleConfig.Color = ToggleConfig.Color or Color3.fromRGB(9, 99, 195)
				ToggleConfig.Flag = ToggleConfig.Flag or nil
				ToggleConfig.Save = ToggleConfig.Save or false

				local Toggle = {Value = ToggleConfig.Default, Save = ToggleConfig.Save}

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0)
				})

				local ToggleBox = SetChildren(SetProps(MakeElement("RoundFrame", ToggleConfig.Color, 0, 4), {
					Size = UDim2.new(0, 24, 0, 24),
					Position = UDim2.new(1, -24, 0.5, 0),
					AnchorPoint = Vector2.new(0.5, 0.5)
				}), {
					SetProps(MakeElement("Stroke"), {
						Color = ToggleConfig.Color,
						Name = "Stroke",
						Transparency = 0.5
					}),
					SetProps(MakeElement("Image", "rbxassetid://3944680095"), {
						Size = UDim2.new(0, 20, 0, 20),
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(0.5, 0, 0.5, 0),
						ImageColor3 = Color3.fromRGB(255, 255, 255),
						Name = "Ico"
					}),
				})

				local ToggleFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
					Size = UDim2.new(1, 0, 0, 38),
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", ToggleConfig.Name, 15), {
						Size = UDim2.new(1, -12, 1, 0),
						Position = UDim2.new(0, 12, 0, 0),
						Font = Enum.Font.GothamBold,
						Name = "Content"
					}), "Text"),
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					ToggleBox,
					Click
				}), "Second")

				function Toggle:Set(Value)
					Toggle.Value = Value
					TweenService:Create(ToggleBox, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Toggle.Value and ToggleConfig.Color or OrionLib.Themes.Default.Divider}):Play()
					TweenService:Create(ToggleBox.Stroke, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Color = Toggle.Value and ToggleConfig.Color or OrionLib.Themes.Default.Stroke}):Play()
					TweenService:Create(ToggleBox.Ico, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {ImageTransparency = Toggle.Value and 0 or 1, Size = Toggle.Value and UDim2.new(0, 20, 0, 20) or UDim2.new(0, 8, 0, 8)}):Play()
					ToggleConfig.Callback(Toggle.Value)
				end    

				Toggle:Set(Toggle.Value)

				AddConnection(Click.MouseEnter, function()
					TweenService:Create(ToggleFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3)}):Play()
				end)

				AddConnection(Click.MouseLeave, function()
					TweenService:Create(ToggleFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = OrionLib.Themes[OrionLib.SelectedTheme].Second}):Play()
				end)

				AddConnection(Click.MouseButton1Up, function()
					TweenService:Create(ToggleFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3)}):Play()
					SaveCfg(game.GameId)
					Toggle:Set(not Toggle.Value)
				end)

				AddConnection(Click.MouseButton1Down, function()
					TweenService:Create(ToggleFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 6, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 6, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 6)}):Play()
				end)

				if ToggleConfig.Flag then
					OrionLib.Flags[ToggleConfig.Flag] = Toggle
				end	
				return Toggle
			end  
			function ElementFunction:AddSlider(SliderConfig)
				SliderConfig = SliderConfig or {}
				SliderConfig.Name = SliderConfig.Name or "Slider"
				SliderConfig.Min = SliderConfig.Min or 0
				SliderConfig.Max = SliderConfig.Max or 100
				SliderConfig.Increment = SliderConfig.Increment or 1
				SliderConfig.Default = SliderConfig.Default or 50
				SliderConfig.Callback = SliderConfig.Callback or function() end
				SliderConfig.ValueName = SliderConfig.ValueName or ""
				SliderConfig.Color = SliderConfig.Color or Color3.fromRGB(9, 149, 98)
				SliderConfig.Flag = SliderConfig.Flag or nil
				SliderConfig.Save = SliderConfig.Save or false

				local Slider = {Value = SliderConfig.Default, Save = SliderConfig.Save}
				local Dragging = false

				local SliderDrag = SetChildren(SetProps(MakeElement("RoundFrame", SliderConfig.Color, 0, 5), {
					Size = UDim2.new(0, 0, 1, 0),
					BackgroundTransparency = 0.3,
					ClipsDescendants = true
				}), {
					AddThemeObject(SetProps(MakeElement("Label", "value", 13), {
						Size = UDim2.new(1, -12, 0, 14),
						Position = UDim2.new(0, 12, 0, 6),
						Font = Enum.Font.GothamBold,
						Name = "Value",
						TextTransparency = 0
					}), "Text")
				})

				local SliderBar = SetChildren(SetProps(MakeElement("RoundFrame", SliderConfig.Color, 0, 5), {
					Size = UDim2.new(1, -24, 0, 26),
					Position = UDim2.new(0, 12, 0, 30),
					BackgroundTransparency = 0.9
				}), {
					SetProps(MakeElement("Stroke"), {
						Color = SliderConfig.Color
					}),
					AddThemeObject(SetProps(MakeElement("Label", "value", 13), {
						Size = UDim2.new(1, -12, 0, 14),
						Position = UDim2.new(0, 12, 0, 6),
						Font = Enum.Font.GothamBold,
						Name = "Value",
						TextTransparency = 0.8
					}), "Text"),
					SliderDrag
				})

				local SliderFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 4), {
					Size = UDim2.new(1, 0, 0, 65),
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", SliderConfig.Name, 15), {
						Size = UDim2.new(1, -12, 0, 14),
						Position = UDim2.new(0, 12, 0, 10),
						Font = Enum.Font.GothamBold,
						Name = "Content"
					}), "Text"),
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					SliderBar
				}), "Second")

				SliderBar.InputBegan:Connect(function(Input)
					if Input.UserInputType == Enum.UserInputType.MouseButton1 then 
						Dragging = true 
					end 
				end)
				SliderBar.InputEnded:Connect(function(Input) 
					if Input.UserInputType == Enum.UserInputType.MouseButton1 then 
						Dragging = false 
					end 
				end)

				UserInputService.InputChanged:Connect(function(Input)
					if Dragging and Input.UserInputType == Enum.UserInputType.MouseMovement then 
						local SizeScale = math.clamp((Input.Position.X - SliderBar.AbsolutePosition.X) / SliderBar.AbsoluteSize.X, 0, 1)
						Slider:Set(SliderConfig.Min + ((SliderConfig.Max - SliderConfig.Min) * SizeScale)) 
						SaveCfg(game.GameId)
					end
				end)

				function Slider:Set(Value)
					self.Value = math.clamp(Round(Value, SliderConfig.Increment), SliderConfig.Min, SliderConfig.Max)
					TweenService:Create(SliderDrag,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{Size = UDim2.fromScale((self.Value - SliderConfig.Min) / (SliderConfig.Max - SliderConfig.Min), 1)}):Play()
					SliderBar.Value.Text = tostring(self.Value) .. " " .. SliderConfig.ValueName
					SliderDrag.Value.Text = tostring(self.Value) .. " " .. SliderConfig.ValueName
					SliderConfig.Callback(self.Value)
				end      

				Slider:Set(Slider.Value)
				if SliderConfig.Flag then				
					OrionLib.Flags[SliderConfig.Flag] = Slider
				end
				return Slider
			end  
			function ElementFunction:AddDropdown(DropdownConfig)
				DropdownConfig = DropdownConfig or {}
				DropdownConfig.Name = DropdownConfig.Name or "Dropdown"
				DropdownConfig.Options = DropdownConfig.Options or {}
				DropdownConfig.Default = DropdownConfig.Default or ""
				DropdownConfig.Callback = DropdownConfig.Callback or function() end
				DropdownConfig.Flag = DropdownConfig.Flag or nil
				DropdownConfig.Save = DropdownConfig.Save or false

				local Dropdown = {Value = DropdownConfig.Default, Options = DropdownConfig.Options, Buttons = {}, Toggled = false, Type = "Dropdown", Save = DropdownConfig.Save}
				local MaxElements = 5

				if not table.find(Dropdown.Options, Dropdown.Value) then
					Dropdown.Value = "..."
				end

				local DropdownList = MakeElement("List")

				local DropdownContainer = AddThemeObject(SetProps(SetChildren(MakeElement("ScrollFrame", Color3.fromRGB(40, 40, 40), 4), {
					DropdownList
				}), {
					Parent = ItemParent,
					Position = UDim2.new(0, 0, 0, 38),
					Size = UDim2.new(1, 0, 1, -38),
					ClipsDescendants = true
				}), "Divider")

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0)
				})

				local DropdownFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
					Size = UDim2.new(1, 0, 0, 38),
					Parent = ItemParent,
					ClipsDescendants = true
				}), {
					DropdownContainer,
					SetProps(SetChildren(MakeElement("TFrame"), {
						AddThemeObject(SetProps(MakeElement("Label", DropdownConfig.Name, 15), {
							Size = UDim2.new(1, -12, 1, 0),
							Position = UDim2.new(0, 12, 0, 0),
							Font = Enum.Font.GothamBold,
							Name = "Content"
						}), "Text"),
						AddThemeObject(SetProps(MakeElement("Image", "rbxassetid://7072706796"), {
							Size = UDim2.new(0, 20, 0, 20),
							AnchorPoint = Vector2.new(0, 0.5),
							Position = UDim2.new(1, -30, 0.5, 0),
							ImageColor3 = Color3.fromRGB(240, 240, 240),
							Name = "Ico"
						}), "TextDark"),
						AddThemeObject(SetProps(MakeElement("Label", "Selected", 13), {
							Size = UDim2.new(1, -40, 1, 0),
							Font = Enum.Font.Gotham,
							Name = "Selected",
							TextXAlignment = Enum.TextXAlignment.Right
						}), "TextDark"),
						AddThemeObject(SetProps(MakeElement("Frame"), {
							Size = UDim2.new(1, 0, 0, 1),
							Position = UDim2.new(0, 0, 1, -1),
							Name = "Line",
							Visible = false
						}), "Stroke"), 
						Click
					}), {
						Size = UDim2.new(1, 0, 0, 38),
						ClipsDescendants = true,
						Name = "F"
					}),
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					MakeElement("Corner")
				}), "Second")

				AddConnection(DropdownList:GetPropertyChangedSignal("AbsoluteContentSize"), function()
					DropdownContainer.CanvasSize = UDim2.new(0, 0, 0, DropdownList.AbsoluteContentSize.Y)
				end)  

				local function AddOptions(Options)
					for _, Option in pairs(Options) do
						local OptionBtn = AddThemeObject(SetProps(SetChildren(MakeElement("Button", Color3.fromRGB(40, 40, 40)), {
							MakeElement("Corner", 0, 6),
							AddThemeObject(SetProps(MakeElement("Label", Option, 13, 0.4), {
								Position = UDim2.new(0, 8, 0, 0),
								Size = UDim2.new(1, -8, 1, 0),
								Name = "Title"
							}), "Text")
						}), {
							Parent = DropdownContainer,
							Size = UDim2.new(1, 0, 0, 28),
							BackgroundTransparency = 1,
							ClipsDescendants = true
						}), "Divider")

						AddConnection(OptionBtn.MouseButton1Click, function()
							Dropdown:Set(Option)
							SaveCfg(game.GameId)
						end)

						Dropdown.Buttons[Option] = OptionBtn
					end
				end	

				function Dropdown:Refresh(Options, Delete)
					if Delete then
						for _,v in pairs(Dropdown.Buttons) do
							v:Destroy()
						end    
						table.clear(Dropdown.Options)
						table.clear(Dropdown.Buttons)
					end
					Dropdown.Options = Options
					AddOptions(Dropdown.Options)
				end  

				function Dropdown:Set(Value)
					if not table.find(Dropdown.Options, Value) then
						Dropdown.Value = "..."
						DropdownFrame.F.Selected.Text = Dropdown.Value
						for _, v in pairs(Dropdown.Buttons) do
							TweenService:Create(v,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{BackgroundTransparency = 1}):Play()
							TweenService:Create(v.Title,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{TextTransparency = 0.4}):Play()
						end	
						return
					end

					Dropdown.Value = Value
					DropdownFrame.F.Selected.Text = Dropdown.Value

					for _, v in pairs(Dropdown.Buttons) do
						TweenService:Create(v,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{BackgroundTransparency = 1}):Play()
						TweenService:Create(v.Title,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{TextTransparency = 0.4}):Play()
					end	
					TweenService:Create(Dropdown.Buttons[Value],TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{BackgroundTransparency = 0}):Play()
					TweenService:Create(Dropdown.Buttons[Value].Title,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{TextTransparency = 0}):Play()
					return DropdownConfig.Callback(Dropdown.Value)
				end

				AddConnection(Click.MouseButton1Click, function()
					Dropdown.Toggled = not Dropdown.Toggled
					DropdownFrame.F.Line.Visible = Dropdown.Toggled
					TweenService:Create(DropdownFrame.F.Ico,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{Rotation = Dropdown.Toggled and 180 or 0}):Play()
					if #Dropdown.Options > MaxElements then
						TweenService:Create(DropdownFrame,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{Size = Dropdown.Toggled and UDim2.new(1, 0, 0, 38 + (MaxElements * 28)) or UDim2.new(1, 0, 0, 38)}):Play()
					else
						TweenService:Create(DropdownFrame,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{Size = Dropdown.Toggled and UDim2.new(1, 0, 0, DropdownList.AbsoluteContentSize.Y + 38) or UDim2.new(1, 0, 0, 38)}):Play()
					end
				end)

				Dropdown:Refresh(Dropdown.Options, false)
				Dropdown:Set(Dropdown.Value)
				if DropdownConfig.Flag then				
					OrionLib.Flags[DropdownConfig.Flag] = Dropdown
				end
				return Dropdown
			end
			function ElementFunction:AddBind(BindConfig)
				BindConfig.Name = BindConfig.Name or "Bind"
				BindConfig.Default = BindConfig.Default or Enum.KeyCode.Unknown
				BindConfig.Hold = BindConfig.Hold or false
				BindConfig.Callback = BindConfig.Callback or function() end
				BindConfig.Flag = BindConfig.Flag or nil
				BindConfig.Save = BindConfig.Save or false

				local Bind = {Value, Binding = false, Type = "Bind", Save = BindConfig.Save}
				local Holding = false

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0)
				})

				local BindBox = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 4), {
					Size = UDim2.new(0, 24, 0, 24),
					Position = UDim2.new(1, -12, 0.5, 0),
					AnchorPoint = Vector2.new(1, 0.5)
				}), {
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					AddThemeObject(SetProps(MakeElement("Label", BindConfig.Name, 14), {
						Size = UDim2.new(1, 0, 1, 0),
						Font = Enum.Font.GothamBold,
						TextXAlignment = Enum.TextXAlignment.Center,
						Name = "Value"
					}), "Text")
				}), "Main")

				local BindFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
					Size = UDim2.new(1, 0, 0, 38),
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", BindConfig.Name, 15), {
						Size = UDim2.new(1, -12, 1, 0),
						Position = UDim2.new(0, 12, 0, 0),
						Font = Enum.Font.GothamBold,
						Name = "Content"
					}), "Text"),
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					BindBox,
					Click
				}), "Second")

				AddConnection(BindBox.Value:GetPropertyChangedSignal("Text"), function()
					--BindBox.Size = UDim2.new(0, BindBox.Value.TextBounds.X + 16, 0, 24)
					TweenService:Create(BindBox, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0, BindBox.Value.TextBounds.X + 16, 0, 24)}):Play()
				end)

				AddConnection(Click.InputEnded, function(Input)
					if Input.UserInputType == Enum.UserInputType.MouseButton1 then
						if Bind.Binding then return end
						Bind.Binding = true
						BindBox.Value.Text = ""
					end
				end)

				AddConnection(UserInputService.InputBegan, function(Input)
					if UserInputService:GetFocusedTextBox() then return end
					if (Input.KeyCode.Name == Bind.Value or Input.UserInputType.Name == Bind.Value) and not Bind.Binding then
						if BindConfig.Hold then
							Holding = true
							BindConfig.Callback(Holding)
						else
							BindConfig.Callback()
						end
					elseif Bind.Binding then
						local Key
						pcall(function()
							if not CheckKey(BlacklistedKeys, Input.KeyCode) then
								Key = Input.KeyCode
							end
						end)
						pcall(function()
							if CheckKey(WhitelistedMouse, Input.UserInputType) and not Key then
								Key = Input.UserInputType
							end
						end)
						Key = Key or Bind.Value
						Bind:Set(Key)
						SaveCfg(game.GameId)
					end
				end)

				AddConnection(UserInputService.InputEnded, function(Input)
					if Input.KeyCode.Name == Bind.Value or Input.UserInputType.Name == Bind.Value then
						if BindConfig.Hold and Holding then
							Holding = false
							BindConfig.Callback(Holding)
						end
					end
				end)

				AddConnection(Click.MouseEnter, function()
					TweenService:Create(BindFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3)}):Play()
				end)

				AddConnection(Click.MouseLeave, function()
					TweenService:Create(BindFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = OrionLib.Themes[OrionLib.SelectedTheme].Second}):Play()
				end)

				AddConnection(Click.MouseButton1Up, function()
					TweenService:Create(BindFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3)}):Play()
				end)

				AddConnection(Click.MouseButton1Down, function()
					TweenService:Create(BindFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 6, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 6, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 6)}):Play()
				end)

				function Bind:Set(Key)
					Bind.Binding = false
					Bind.Value = Key or Bind.Value
					Bind.Value = Bind.Value.Name or Bind.Value
					BindBox.Value.Text = Bind.Value
				end

				Bind:Set(BindConfig.Default)
				if BindConfig.Flag then				
					OrionLib.Flags[BindConfig.Flag] = Bind
				end
				return Bind
			end  
			function ElementFunction:AddTextbox(TextboxConfig)
				TextboxConfig = TextboxConfig or {}
				TextboxConfig.Name = TextboxConfig.Name or "Textbox"
				TextboxConfig.Default = TextboxConfig.Default or ""
				TextboxConfig.TextDisappear = TextboxConfig.TextDisappear or false
				TextboxConfig.Callback = TextboxConfig.Callback or function() end

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0)
				})

				local TextboxActual = AddThemeObject(Create("TextBox", {
					Size = UDim2.new(1, 0, 1, 0),
					BackgroundTransparency = 1,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					PlaceholderColor3 = Color3.fromRGB(210,210,210),
					PlaceholderText = "Input",
					Font = Enum.Font.GothamSemibold,
					TextXAlignment = Enum.TextXAlignment.Center,
					TextSize = 14,
					ClearTextOnFocus = false
				}), "Text")

				local TextContainer = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 4), {
					Size = UDim2.new(0, 24, 0, 24),
					Position = UDim2.new(1, -12, 0.5, 0),
					AnchorPoint = Vector2.new(1, 0.5)
				}), {
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					TextboxActual
				}), "Main")


				local TextboxFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
					Size = UDim2.new(1, 0, 0, 38),
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", TextboxConfig.Name, 15), {
						Size = UDim2.new(1, -12, 1, 0),
						Position = UDim2.new(0, 12, 0, 0),
						Font = Enum.Font.GothamBold,
						Name = "Content"
					}), "Text"),
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					TextContainer,
					Click
				}), "Second")

				AddConnection(TextboxActual:GetPropertyChangedSignal("Text"), function()
					--TextContainer.Size = UDim2.new(0, TextboxActual.TextBounds.X + 16, 0, 24)
					TweenService:Create(TextContainer, TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Size = UDim2.new(0, TextboxActual.TextBounds.X + 16, 0, 24)}):Play()
				end)

				AddConnection(TextboxActual.FocusLost, function()
					TextboxConfig.Callback(TextboxActual.Text)
					if TextboxConfig.TextDisappear then
						TextboxActual.Text = ""
					end	
				end)

				TextboxActual.Text = TextboxConfig.Default

				AddConnection(Click.MouseEnter, function()
					TweenService:Create(TextboxFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3)}):Play()
				end)

				AddConnection(Click.MouseLeave, function()
					TweenService:Create(TextboxFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = OrionLib.Themes[OrionLib.SelectedTheme].Second}):Play()
				end)

				AddConnection(Click.MouseButton1Up, function()
					TweenService:Create(TextboxFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 3, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 3)}):Play()
					TextboxActual:CaptureFocus()
				end)

				AddConnection(Click.MouseButton1Down, function()
					TweenService:Create(TextboxFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundColor3 = Color3.fromRGB(OrionLib.Themes[OrionLib.SelectedTheme].Second.R * 255 + 6, OrionLib.Themes[OrionLib.SelectedTheme].Second.G * 255 + 6, OrionLib.Themes[OrionLib.SelectedTheme].Second.B * 255 + 6)}):Play()
				end)
			end 
			function ElementFunction:AddColorpicker(ColorpickerConfig)
				ColorpickerConfig = ColorpickerConfig or {}
				ColorpickerConfig.Name = ColorpickerConfig.Name or "Colorpicker"
				ColorpickerConfig.Default = ColorpickerConfig.Default or Color3.fromRGB(255,255,255)
				ColorpickerConfig.Callback = ColorpickerConfig.Callback or function() end
				ColorpickerConfig.Flag = ColorpickerConfig.Flag or nil
				ColorpickerConfig.Save = ColorpickerConfig.Save or false

				local ColorH, ColorS, ColorV = 1, 1, 1
				local Colorpicker = {Value = ColorpickerConfig.Default, Toggled = false, Type = "Colorpicker", Save = ColorpickerConfig.Save}

				local ColorSelection = Create("ImageLabel", {
					Size = UDim2.new(0, 18, 0, 18),
					Position = UDim2.new(select(3, Color3.toHSV(Colorpicker.Value))),
					ScaleType = Enum.ScaleType.Fit,
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Image = "http://www.roblox.com/asset/?id=4805639000"
				})

				local HueSelection = Create("ImageLabel", {
					Size = UDim2.new(0, 18, 0, 18),
					Position = UDim2.new(0.5, 0, 1 - select(1, Color3.toHSV(Colorpicker.Value))),
					ScaleType = Enum.ScaleType.Fit,
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Image = "http://www.roblox.com/asset/?id=4805639000"
				})

				local Color = Create("ImageLabel", {
					Size = UDim2.new(1, -25, 1, 0),
					Visible = false,
					Image = "rbxassetid://4155801252"
				}, {
					Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
					ColorSelection
				})

				local Hue = Create("Frame", {
					Size = UDim2.new(0, 20, 1, 0),
					Position = UDim2.new(1, -20, 0, 0),
					Visible = false
				}, {
					Create("UIGradient", {Rotation = 270, Color = ColorSequence.new{ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 4)), ColorSequenceKeypoint.new(0.20, Color3.fromRGB(234, 255, 0)), ColorSequenceKeypoint.new(0.40, Color3.fromRGB(21, 255, 0)), ColorSequenceKeypoint.new(0.60, Color3.fromRGB(0, 255, 255)), ColorSequenceKeypoint.new(0.80, Color3.fromRGB(0, 17, 255)), ColorSequenceKeypoint.new(0.90, Color3.fromRGB(255, 0, 251)), ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 4))},}),
					Create("UICorner", {CornerRadius = UDim.new(0, 5)}),
					HueSelection
				})

				local ColorpickerContainer = Create("Frame", {
					Position = UDim2.new(0, 0, 0, 32),
					Size = UDim2.new(1, 0, 1, -32),
					BackgroundTransparency = 1,
					ClipsDescendants = true
				}, {
					Hue,
					Color,
					Create("UIPadding", {
						PaddingLeft = UDim.new(0, 35),
						PaddingRight = UDim.new(0, 35),
						PaddingBottom = UDim.new(0, 10),
						PaddingTop = UDim.new(0, 17)
					})
				})

				local Click = SetProps(MakeElement("Button"), {
					Size = UDim2.new(1, 0, 1, 0)
				})

				local ColorpickerBox = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 4), {
					Size = UDim2.new(0, 24, 0, 24),
					Position = UDim2.new(1, -12, 0.5, 0),
					AnchorPoint = Vector2.new(1, 0.5)
				}), {
					AddThemeObject(MakeElement("Stroke"), "Stroke")
				}), "Main")

				local ColorpickerFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", Color3.fromRGB(255, 255, 255), 0, 5), {
					Size = UDim2.new(1, 0, 0, 38),
					Parent = ItemParent
				}), {
					SetProps(SetChildren(MakeElement("TFrame"), {
						AddThemeObject(SetProps(MakeElement("Label", ColorpickerConfig.Name, 15), {
							Size = UDim2.new(1, -12, 1, 0),
							Position = UDim2.new(0, 12, 0, 0),
							Font = Enum.Font.GothamBold,
							Name = "Content"
						}), "Text"),
						ColorpickerBox,
						Click,
						AddThemeObject(SetProps(MakeElement("Frame"), {
							Size = UDim2.new(1, 0, 0, 1),
							Position = UDim2.new(0, 0, 1, -1),
							Name = "Line",
							Visible = false
						}), "Stroke"), 
					}), {
						Size = UDim2.new(1, 0, 0, 38),
						ClipsDescendants = true,
						Name = "F"
					}),
					ColorpickerContainer,
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
				}), "Second")

				AddConnection(Click.MouseButton1Click, function()
					Colorpicker.Toggled = not Colorpicker.Toggled
					TweenService:Create(ColorpickerFrame,TweenInfo.new(.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{Size = Colorpicker.Toggled and UDim2.new(1, 0, 0, 148) or UDim2.new(1, 0, 0, 38)}):Play()
					Color.Visible = Colorpicker.Toggled
					Hue.Visible = Colorpicker.Toggled
					ColorpickerFrame.F.Line.Visible = Colorpicker.Toggled
				end)

				local function UpdateColorPicker()
					ColorpickerBox.BackgroundColor3 = Color3.fromHSV(ColorH, ColorS, ColorV)
					Color.BackgroundColor3 = Color3.fromHSV(ColorH, 1, 1)
					Colorpicker:Set(ColorpickerBox.BackgroundColor3)
					ColorpickerConfig.Callback(ColorpickerBox.BackgroundColor3)
					SaveCfg(game.GameId)
				end

				ColorH = 1 - (math.clamp(HueSelection.AbsolutePosition.Y - Hue.AbsolutePosition.Y, 0, Hue.AbsoluteSize.Y) / Hue.AbsoluteSize.Y)
				ColorS = (math.clamp(ColorSelection.AbsolutePosition.X - Color.AbsolutePosition.X, 0, Color.AbsoluteSize.X) / Color.AbsoluteSize.X)
				ColorV = 1 - (math.clamp(ColorSelection.AbsolutePosition.Y - Color.AbsolutePosition.Y, 0, Color.AbsoluteSize.Y) / Color.AbsoluteSize.Y)

				AddConnection(Color.InputBegan, function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						if ColorInput then
							ColorInput:Disconnect()
						end
						ColorInput = AddConnection(RunService.RenderStepped, function()
							local ColorX = (math.clamp(Mouse.X - Color.AbsolutePosition.X, 0, Color.AbsoluteSize.X) / Color.AbsoluteSize.X)
							local ColorY = (math.clamp(Mouse.Y - Color.AbsolutePosition.Y, 0, Color.AbsoluteSize.Y) / Color.AbsoluteSize.Y)
							ColorSelection.Position = UDim2.new(ColorX, 0, ColorY, 0)
							ColorS = ColorX
							ColorV = 1 - ColorY
							UpdateColorPicker()
						end)
					end
				end)

				AddConnection(Color.InputEnded, function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						if ColorInput then
							ColorInput:Disconnect()
						end
					end
				end)

				AddConnection(Hue.InputBegan, function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						if HueInput then
							HueInput:Disconnect()
						end;

						HueInput = AddConnection(RunService.RenderStepped, function()
							local HueY = (math.clamp(Mouse.Y - Hue.AbsolutePosition.Y, 0, Hue.AbsoluteSize.Y) / Hue.AbsoluteSize.Y)

							HueSelection.Position = UDim2.new(0.5, 0, HueY, 0)
							ColorH = 1 - HueY

							UpdateColorPicker()
						end)
					end
				end)

				AddConnection(Hue.InputEnded, function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						if HueInput then
							HueInput:Disconnect()
						end
					end
				end)

				function Colorpicker:Set(Value)
					Colorpicker.Value = Value
					ColorpickerBox.BackgroundColor3 = Colorpicker.Value
					ColorpickerConfig.Callback(Colorpicker.Value)
				end

				Colorpicker:Set(Colorpicker.Value)
				if ColorpickerConfig.Flag then				
					OrionLib.Flags[ColorpickerConfig.Flag] = Colorpicker
				end
				return Colorpicker
			end  
			return ElementFunction   
		end	

		local ElementFunction = {}

		function ElementFunction:AddSection(SectionConfig)
			SectionConfig.Name = SectionConfig.Name or "Section"

			local SectionFrame = SetChildren(SetProps(MakeElement("TFrame"), {
				Size = UDim2.new(1, 0, 0, 26),
				Parent = Container
			}), {
				AddThemeObject(SetProps(MakeElement("Label", SectionConfig.Name, 14), {
					Size = UDim2.new(1, -12, 0, 16),
					Position = UDim2.new(0, 0, 0, 3),
					Font = Enum.Font.GothamSemibold
				}), "TextDark"),
				SetChildren(SetProps(MakeElement("TFrame"), {
					AnchorPoint = Vector2.new(0, 0),
					Size = UDim2.new(1, 0, 1, -24),
					Position = UDim2.new(0, 0, 0, 23),
					Name = "Holder"
				}), {
					MakeElement("List", 0, 6)
				}),
			})

			AddConnection(SectionFrame.Holder.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
				SectionFrame.Size = UDim2.new(1, 0, 0, SectionFrame.Holder.UIListLayout.AbsoluteContentSize.Y + 31)
				SectionFrame.Holder.Size = UDim2.new(1, 0, 0, SectionFrame.Holder.UIListLayout.AbsoluteContentSize.Y)
			end)

			local SectionFunction = {}
			for i, v in next, GetElements(SectionFrame.Holder) do
				SectionFunction[i] = v 
			end
			return SectionFunction
		end	

		for i, v in next, GetElements(Container) do
			ElementFunction[i] = v 
		end

		if TabConfig.PremiumOnly then
			for i, v in next, ElementFunction do
				ElementFunction[i] = function() end
			end    
			Container:FindFirstChild("UIListLayout"):Destroy()
			Container:FindFirstChild("UIPadding"):Destroy()
			SetChildren(SetProps(MakeElement("TFrame"), {
				Size = UDim2.new(1, 0, 1, 0),
				Parent = ItemParent
			}), {
				AddThemeObject(SetProps(MakeElement("Image", "rbxassetid://3610239960"), {
					Size = UDim2.new(0, 18, 0, 18),
					Position = UDim2.new(0, 15, 0, 15),
					ImageTransparency = 0.4
				}), "Text"),
				AddThemeObject(SetProps(MakeElement("Label", "Unauthorised Access", 14), {
					Size = UDim2.new(1, -38, 0, 14),
					Position = UDim2.new(0, 38, 0, 18),
					TextTransparency = 0.4
				}), "Text"),
				AddThemeObject(SetProps(MakeElement("Image", "rbxassetid://4483345875"), {
					Size = UDim2.new(0, 56, 0, 56),
					Position = UDim2.new(0, 84, 0, 110),
				}), "Text"),
				AddThemeObject(SetProps(MakeElement("Label", "Premium Features", 14), {
					Size = UDim2.new(1, -150, 0, 14),
					Position = UDim2.new(0, 150, 0, 112),
					Font = Enum.Font.GothamBold
				}), "Text"),
				AddThemeObject(SetProps(MakeElement("Label", "This part of the script is locked to Sirius Premium users. Purchase Premium in the Discord server (sirius.menu/discord)", 12), {
					Size = UDim2.new(1, -200, 0, 14),
					Position = UDim2.new(0, 150, 0, 138),
					TextWrapped = true,
					TextTransparency = 0.4
				}), "Text")
			})
		end
		return ElementFunction   
	end  
	
	OrionLib:MakeNotification({
		Name = "UI Library Upgrade",
		Content = "New UI Library Available at sirius.menu/discord and sirius.menu/rayfield",
		Time = 5
	})
	

	
	return TabFunction
end   

function OrionLib:Destroy()
	Orion:Destroy()
end

return OrionLib
]=]
local function loadOrionLib()
    local ok,lib = pcall(function()
        return (loadstring or load)(ORION_SRC)()
    end)
    if ok and lib then return lib end
    error("OrionLib 加载失败: "..tostring(lib))
end

-- ============================================================
-- 内联: F3X 建造工具（内置）
-- ============================================================
local function runF3X()
	local AnimationChanger = Instance.new("ScreenGui")
	local Main = Instance.new("Frame")
	local TopBar = Instance.new("Frame")
	local Close = Instance.new("TextButton")
	local TextLabel = Instance.new("TextLabel")
	local TextLabel_2 = Instance.new("TextLabel")
	local NormalTab = Instance.new("Frame")
	local A_Astronaut = Instance.new("TextButton")
	local A_Bubbly = Instance.new("TextButton")
	local A_Cartoony = Instance.new("TextButton")
	local A_Elder = Instance.new("TextButton")
	local A_Knight = Instance.new("TextButton")
	local A_Levitation = Instance.new("TextButton")
	local A_Mage = Instance.new("TextButton")
	local A_Ninja = Instance.new("TextButton")
	local A_Pirate = Instance.new("TextButton")
	local A_Robot = Instance.new("TextButton")
	local A_Stylish = Instance.new("TextButton")
	local A_SuperHero = Instance.new("TextButton")
	local A_Toy = Instance.new("TextButton")
	local A_Vampire = Instance.new("TextButton")
	local A_Werewolf = Instance.new("TextButton")
	local A_Zombie = Instance.new("TextButton")
	local Category = Instance.new("TextLabel")
	local SpecialTab = Instance.new("Frame")
	local A_Patrol = Instance.new("TextButton")
	local A_Confident = Instance.new("TextButton")
	local A_Popstar = Instance.new("TextButton")
	local A_Cowboy = Instance.new("TextButton")
	local A_Ghost = Instance.new("TextButton")
	local A_Sneaky = Instance.new("TextButton")
	local A_Princess = Instance.new("TextButton")
	local Category_2 = Instance.new("TextLabel")
	local OtherTab = Instance.new("Frame")
	local Category_3 = Instance.new("TextLabel")
	local A_None = Instance.new("TextButton")
	local A_Anthro = Instance.new("TextButton")
	local Animate = game.Players.LocalPlayer.Character.Animate

	AnimationChanger.Name = "AnimationChanger"
	AnimationChanger.Parent = game:WaitForChild("CoreGui")
	AnimationChanger.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	Main.Name = "Main"
	Main.Parent = AnimationChanger
	Main.BackgroundColor3 = Color3.new(0.278431, 0.278431, 0.278431)
	Main.BorderSizePixel = 0
	Main.Position = UDim2.new(0.421999991, 0, -1, 0)
	Main.Size = UDim2.new(0, 300, 0, 250)
	Main.Active = true
	Main.Draggable = true

	TopBar.Name = "TopBar"
	TopBar.Parent = Main
	TopBar.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	TopBar.BorderSizePixel = 0
	TopBar.Size = UDim2.new(0, 300, 0, 30)

	Close.Name = "Close"
	Close.Parent = TopBar
	Close.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	Close.BorderSizePixel = 0
	Close.Position = UDim2.new(0.899999976, 0, 0, 0)
	Close.Size = UDim2.new(0, 30, 0, 30)
	Close.Font = Enum.Font.SciFi
	Close.Text = "x"
	Close.TextColor3 = Color3.new(1, 0, 0.0156863)
	Close.TextSize = 20
	Close.MouseButton1Click:Connect(function()
	    wait(0.3)
	    Main:TweenPosition(UDim2.new(0.421999991, 0, -1.28400004, 0))
	    wait(3)
	    AnimationChanger:Destroy()
	end)

	TextLabel.Parent = TopBar
	TextLabel.BackgroundColor3 = Color3.new(1, 1, 1)
	TextLabel.BackgroundTransparency = 1
	TextLabel.BorderSizePixel = 0
	TextLabel.Position = UDim2.new(0, 0, 0.600000024, 0)
	TextLabel.Size = UDim2.new(0, 270, 0, 10)
	TextLabel.Font = Enum.Font.SourceSans
	TextLabel.Text = "盛蓝制作给爷点赞"
	TextLabel.TextColor3 = Color3.new(1, 1, 1)
	TextLabel.TextSize = 15

	TextLabel_2.Parent = TopBar
	TextLabel_2.BackgroundColor3 = Color3.new(1, 1, 1)
	TextLabel_2.BackgroundTransparency = 1
	TextLabel_2.BorderSizePixel = 0
	TextLabel_2.Position = UDim2.new(0, 0, -0.0266667679, 0)
	TextLabel_2.Size = UDim2.new(0, 270, 0, 20)
	TextLabel_2.Font = Enum.Font.SourceSans
	TextLabel_2.Text = "玩家动作"
	TextLabel_2.TextColor3 = Color3.new(1, 1, 1)
	TextLabel_2.TextSize = 20

	NormalTab.Name = "NormalTab"
	NormalTab.Parent = Main
	NormalTab.BackgroundColor3 = Color3.new(0.278431, 0.278431, 0.278431)
	NormalTab.BackgroundTransparency = 1
	NormalTab.BorderSizePixel = 0
	NormalTab.Position = UDim2.new(0.5, 0, 0.119999997, 0)
	NormalTab.Size = UDim2.new(0, 150, 0, 500)

	A_Astronaut.Name = "宇航员"
	A_Astronaut.Parent = NormalTab
	A_Astronaut.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Astronaut.BorderSizePixel = 0
	A_Astronaut.Position = UDim2.new(0, 0, 0.815764725, 0)
	A_Astronaut.Size = UDim2.new(0, 150, 0, 30)
	A_Astronaut.Font = Enum.Font.SciFi
	A_Astronaut.Text = "Astronaut"
	A_Astronaut.TextColor3 = Color3.new(1, 1, 1)
	A_Astronaut.TextSize = 20
	A_Astronaut.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=891621366"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=891633237"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=891667138"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=891636393"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=891627522"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=891609353"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=891617961"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Bubbly.Name = "泡状"
	A_Bubbly.Parent = NormalTab
	A_Bubbly.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Bubbly.BorderSizePixel = 0
	A_Bubbly.Position = UDim2.new(0, 0, 0.349019617, 0)
	A_Bubbly.Size = UDim2.new(0, 150, 0, 30)
	A_Bubbly.Font = Enum.Font.SciFi
	A_Bubbly.Text = "泡状"
	A_Bubbly.TextColor3 = Color3.new(1, 1, 1)
	A_Bubbly.TextSize = 20
	A_Bubbly.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=910004836"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=910009958"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=910034870"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=910025107"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=910016857"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=910001910"
	Animate.swimidle.SwimIdle.AnimationId = "http://www.roblox.com/asset/?id=910030921"
	Animate.swim.Swim.AnimationId = "http://www.roblox.com/asset/?id=910028158"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Cartoony.Name = "卡通"
	A_Cartoony.Parent = NormalTab
	A_Cartoony.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Cartoony.BorderSizePixel = 0
	A_Cartoony.Position = UDim2.new(0, 0, 0.407272667, 0)
	A_Cartoony.Size = UDim2.new(0, 150, 0, 30)
	A_Cartoony.Font = Enum.Font.SciFi
	A_Cartoony.Text = "卡通"
	A_Cartoony.TextColor3 = Color3.new(1, 1, 1)
	A_Cartoony.TextSize = 20
	A_Cartoony.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=742637544"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=742638445"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=742640026"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=742638842"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=742637942"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=742636889"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=742637151"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Elder.Name = "老人"
	A_Elder.Parent = NormalTab
	A_Elder.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Elder.BorderSizePixel = 0
	A_Elder.Position = UDim2.new(6.51925802e-09, 0, 0.636310041, 0)
	A_Elder.Size = UDim2.new(0, 150, 0, 30)
	A_Elder.Font = Enum.Font.SciFi
	A_Elder.Text = "老人"
	A_Elder.TextColor3 = Color3.new(1, 1, 1)
	A_Elder.TextSize = 20
	A_Elder.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=845397899"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=845400520"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=845403856"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=845386501"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=845398858"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=845392038"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=845396048"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Knight.Name = "骑士"
	A_Knight.Parent = NormalTab
	A_Knight.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Knight.BorderSizePixel = 0
	A_Knight.Position = UDim2.new(0, 0, 0.52352941, 0)
	A_Knight.Size = UDim2.new(0, 150, 0, 30)
	A_Knight.Font = Enum.Font.SciFi
	A_Knight.Text = "骑士"
	A_Knight.TextColor3 = Color3.new(1, 1, 1)
	A_Knight.TextSize = 20
	A_Knight.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=657595757"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=657568135"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=657552124"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=657564596"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=658409194"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=658360781"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=657600338"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Levitation.Name = "悬浮"
	A_Levitation.Parent = NormalTab
	A_Levitation.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Levitation.BorderSizePixel = 0
	A_Levitation.Position = UDim2.new(0, 0, 0.115472436, 0)
	A_Levitation.Size = UDim2.new(0, 150, 0, 30)
	A_Levitation.Font = Enum.Font.SciFi
	A_Levitation.Text = "悬浮"
	A_Levitation.TextColor3 = Color3.new(1, 1, 1)
	A_Levitation.TextSize = 20
	A_Levitation.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=616006778"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=616008087"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=616013216"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=616010382"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=616008936"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=616003713"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=616005863"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Mage.Name = "法师"
	A_Mage.Parent = NormalTab
	A_Mage.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Mage.BorderSizePixel = 0
	A_Mage.Position = UDim2.new(0, 0, 0.696203232, 0)
	A_Mage.Size = UDim2.new(0, 150, 0, 30)
	A_Mage.Font = Enum.Font.SciFi
	A_Mage.Text = "法师"
	A_Mage.TextColor3 = Color3.new(1, 1, 1)
	A_Mage.TextSize = 20
	A_Mage.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=707742142"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=707855907"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=707897309"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=707861613"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=707853694"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=707826056"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=707829716"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Ninja.Name = "忍者"
	A_Ninja.Parent = NormalTab
	A_Ninja.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Ninja.BorderSizePixel = 0
	A_Ninja.Position = UDim2.new(0, 0, 0.0597896464, 0)
	A_Ninja.Size = UDim2.new(0, 150, 0, 30)
	A_Ninja.Font = Enum.Font.SciFi
	A_Ninja.Text = "忍者"
	A_Ninja.TextColor3 = Color3.new(1, 1, 1)
	A_Ninja.TextSize = 20
	A_Ninja.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=656117400"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=656118341"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=656121766"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=656118852"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=656117878"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=656114359"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=656115606"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Pirate.Name = "海盗"
	A_Pirate.Parent = NormalTab
	A_Pirate.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Pirate.BorderSizePixel = 0
	A_Pirate.Position = UDim2.new(-0.000333309174, 0, 0.874588311, 0)
	A_Pirate.Size = UDim2.new(0, 150, 0, 30)
	A_Pirate.Font = Enum.Font.SciFi
	A_Pirate.Text = "海盗"
	A_Pirate.TextColor3 = Color3.new(1, 1, 1)
	A_Pirate.TextSize = 20
	A_Pirate.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=750781874"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=750782770"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=750785693"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=750783738"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=750782230"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=750779899"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=750780242"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Robot.Name = "机器人"
	A_Robot.Parent = NormalTab
	A_Robot.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Robot.BorderSizePixel = 0
	A_Robot.Position = UDim2.new(0, 0, 0.291479498, 0)
	A_Robot.Size = UDim2.new(0, 150, 0, 30)
	A_Robot.Font = Enum.Font.SciFi
	A_Robot.Text = "机器人"
	A_Robot.TextColor3 = Color3.new(1, 1, 1)
	A_Robot.TextSize = 20
	A_Robot.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=616088211"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=616089559"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=616095330"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=616091570"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=616090535"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=616086039"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=616087089"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Stylish.Name = "时尚"
	A_Stylish.Parent = NormalTab
	A_Stylish.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Stylish.BorderSizePixel = 0
	A_Stylish.Position = UDim2.new(0, 0, 0.232816339, 0)
	A_Stylish.Size = UDim2.new(0, 150, 0, 30)
	A_Stylish.Font = Enum.Font.SciFi
	A_Stylish.Text = "时间"
	A_Stylish.TextColor3 = Color3.new(1, 1, 1)
	A_Stylish.TextSize = 20
	A_Stylish.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=616136790"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=616138447"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=616146177"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=616140816"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=616139451"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=616133594"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=616134815"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_SuperHero.Name = "超级英雄"
	A_SuperHero.Parent = NormalTab
	A_SuperHero.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_SuperHero.BorderSizePixel = 0
	A_SuperHero.Position = UDim2.new(0, 0, 0.464919746, 0)
	A_SuperHero.Size = UDim2.new(0, 150, 0, 30)
	A_SuperHero.Font = Enum.Font.SciFi
	A_SuperHero.Text = "超级英雄"
	A_SuperHero.TextColor3 = Color3.new(1, 1, 1)
	A_SuperHero.TextSize = 20
	A_SuperHero.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=616111295"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=616113536"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=616122287"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=616117076"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=616115533"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=616104706"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=616108001"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Toy.Name = "玩具"
	A_Toy.Parent = NormalTab
	A_Toy.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Toy.BorderSizePixel = 0
	A_Toy.Position = UDim2.new(6.51925802e-09, 0, 0.756028414, 0)
	A_Toy.Size = UDim2.new(0, 150, 0, 30)
	A_Toy.Font = Enum.Font.SciFi
	A_Toy.Text = "玩具"
	A_Toy.TextColor3 = Color3.new(1, 1, 1)
	A_Toy.TextSize = 20
	A_Toy.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=782841498"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=782845736"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=782843345"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=782842708"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=782847020"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=782843869"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=782846423"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Vampire.Name = "吸血鬼"
	A_Vampire.Parent = NormalTab
	A_Vampire.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Vampire.BorderSizePixel = 0
	A_Vampire.Position = UDim2.new(0, 0, 0.934021354, 0)
	A_Vampire.Size = UDim2.new(0, 150, 0, 30)
	A_Vampire.Font = Enum.Font.SciFi
	A_Vampire.Text = "吸血鬼"
	A_Vampire.TextColor3 = Color3.new(1, 1, 1)
	A_Vampire.TextSize = 20
	A_Vampire.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=1083445855"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=1083450166"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=1083473930"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=1083462077"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=1083455352"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=1083439238"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=1083443587"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Werewolf.Name = "狼人"
	A_Werewolf.Parent = NormalTab
	A_Werewolf.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Werewolf.BorderSizePixel = 0
	A_Werewolf.Position = UDim2.new(-0.000333368778, 0, 0.174509808, 0)
	A_Werewolf.Size = UDim2.new(0, 150, 0, 30)
	A_Werewolf.Font = Enum.Font.SciFi
	A_Werewolf.Text = "狼人"
	A_Werewolf.TextColor3 = Color3.new(1, 1, 1)
	A_Werewolf.TextSize = 20
	A_Werewolf.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=1083195517"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=1083214717"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=1083178339"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=1083216690"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=1083218792"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=1083182000"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=1083189019"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Zombie.Name = "僵尸"
	A_Zombie.Parent = NormalTab
	A_Zombie.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Zombie.BorderSizePixel = 0
	A_Zombie.Position = UDim2.new(-1.1920929e-07, 0, 0.582352936, 0)
	A_Zombie.Size = UDim2.new(0, 150, 0, 30)
	A_Zombie.Font = Enum.Font.SciFi
	A_Zombie.Text = "僵尸"
	A_Zombie.TextColor3 = Color3.new(1, 1, 1)
	A_Zombie.TextSize = 20
	A_Zombie.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=616158929"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=616160636"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=616168032"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=616163682"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=616161997"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=616156119"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=616157476"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	Category.Name = "类别"
	Category.Parent = NormalTab
	Category.BackgroundColor3 = Color3.new(0.156863, 0.156863, 0.156863)
	Category.BorderSizePixel = 0
	Category.Size = UDim2.new(0, 150, 0, 30)
	Category.Text = "普通"
	Category.TextColor3 = Color3.new(0, 0.835294, 1)
	Category.TextSize = 14

	SpecialTab.Name = "SpecialTab"
	SpecialTab.Parent = Main
	SpecialTab.BackgroundColor3 = Color3.new(0.278431, 0.278431, 0.278431)
	SpecialTab.BackgroundTransparency = 1
	SpecialTab.BorderSizePixel = 0
	SpecialTab.Position = UDim2.new(0, 0, 0.119999997, 0)
	SpecialTab.Size = UDim2.new(0, 150, 0, 230)

	A_Patrol.Name = "特别"
	A_Patrol.Parent = SpecialTab
	A_Patrol.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Patrol.BorderSizePixel = 0
	A_Patrol.Position = UDim2.new(0, 0, 0.259960413, 0)
	A_Patrol.Size = UDim2.new(0, 150, 0, 30)
	A_Patrol.Font = Enum.Font.SciFi
	A_Patrol.Text = "巡逻"
	A_Patrol.TextColor3 = Color3.new(1, 1, 1)
	A_Patrol.TextSize = 20
	A_Patrol.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=1149612882"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=1150842221"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=1151231493"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=1150967949"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=1148811837"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=1148811837"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=1148863382"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Confident.Name = "自信"
	A_Confident.Parent = SpecialTab
	A_Confident.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Confident.BorderSizePixel = 0
	A_Confident.Position = UDim2.new(0, 0, 0.389248967, 0)
	A_Confident.Size = UDim2.new(0, 150, 0, 30)
	A_Confident.Font = Enum.Font.SciFi
	A_Confident.Text = "自信"
	A_Confident.TextColor3 = Color3.new(1, 1, 1)
	A_Confident.TextSize = 20
	A_Confident.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=1069977950"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=1069987858"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=1070017263"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=1070001516"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=1069984524"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=1069946257"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=1069973677"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Popstar.Name = "明星"
	A_Popstar.Parent = SpecialTab
	A_Popstar.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Popstar.BorderSizePixel = 0
	A_Popstar.Position = UDim2.new(0, 0, 0.130671918, 0)
	A_Popstar.Size = UDim2.new(0, 150, 0, 30)
	A_Popstar.Font = Enum.Font.SciFi
	A_Popstar.Text = "明星"
	A_Popstar.TextColor3 = Color3.new(1, 1, 1)
	A_Popstar.TextSize = 20
	A_Popstar.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=1212900985"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=1150842221"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=1212980338"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=1212980348"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=1212954642"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=1213044953"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=1212900995"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Cowboy.Name = "牛仔"
	A_Cowboy.Parent = SpecialTab
	A_Cowboy.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Cowboy.BorderSizePixel = 0
	A_Cowboy.Position = UDim2.new(0, 0, 0.772964239, 0)
	A_Cowboy.Size = UDim2.new(0, 150, 0, 30)
	A_Cowboy.Font = Enum.Font.SciFi
	A_Cowboy.Text = "牛仔"
	A_Cowboy.TextColor3 = Color3.new(1, 1, 1)
	A_Cowboy.TextSize = 20
	A_Cowboy.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=1014390418"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=1014398616"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=1014421541"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=1014401683"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=1014394726"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=1014380606"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=1014384571"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Ghost.Name = "鬼"
	A_Ghost.Parent = SpecialTab
	A_Ghost.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Ghost.BorderSizePixel = 0
	A_Ghost.Position = UDim2.new(0, 0, 0.900632322, 0)
	A_Ghost.Size = UDim2.new(0, 150, 0, 30)
	A_Ghost.Font = Enum.Font.SciFi
	A_Ghost.Text = "鬼"
	A_Ghost.TextColor3 = Color3.new(1, 1, 1)
	A_Ghost.TextSize = 20
	A_Ghost.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=616006778"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=616008087"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=616013216"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=616013216"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=616008936"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=616005863"
	Animate.swimidle.SwimIdle.AnimationId = "http://www.roblox.com/asset/?id=616012453"
	Animate.swim.Swim.AnimationId = "http://www.roblox.com/asset/?id=616011509"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Sneaky.Name = "小偷"
	A_Sneaky.Parent = SpecialTab
	A_Sneaky.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Sneaky.BorderSizePixel = 0
	A_Sneaky.Position = UDim2.new(0, 0, 0.517628431, 0)
	A_Sneaky.Size = UDim2.new(0, 150, 0, 30)
	A_Sneaky.Font = Enum.Font.SciFi
	A_Sneaky.Text = "小偷"
	A_Sneaky.TextColor3 = Color3.new(1, 1, 1)
	A_Sneaky.TextSize = 20
	A_Sneaky.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=1132473842"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=1132477671"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=1132510133"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=1132494274"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=1132489853"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=1132461372"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=1132469004"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Princess.Name = "公主"
	A_Princess.Parent = SpecialTab
	A_Princess.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Princess.BorderSizePixel = 0
	A_Princess.Position = UDim2.new(0, 0, 0.645296335, 0)
	A_Princess.Size = UDim2.new(0, 150, 0, 30)
	A_Princess.Font = Enum.Font.SciFi
	A_Princess.Text = "公主"
	A_Princess.TextColor3 = Color3.new(1, 1, 1)
	A_Princess.TextSize = 20
	A_Princess.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=941003647"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=941013098"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=941028902"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=941015281"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=941008832"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=940996062"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=941000007"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	Category_2.Name = "类别"
	Category_2.Parent = SpecialTab
	Category_2.BackgroundColor3 = Color3.new(0.156863, 0.156863, 0.156863)
	Category_2.BorderSizePixel = 0
	Category_2.Size = UDim2.new(0, 150, 0, 30)
	Category_2.Text = "特别"
	Category_2.TextColor3 = Color3.new(0, 0.835294, 1)
	Category_2.TextSize = 14

	OtherTab.Name = "其他"
	OtherTab.Parent = Main
	OtherTab.BackgroundColor3 = Color3.new(0.278431, 0.278431, 0.278431)
	OtherTab.BackgroundTransparency = 1
	OtherTab.BorderSizePixel = 0
	OtherTab.Position = UDim2.new(0, 0, 1.06800008, 0)
	OtherTab.Size = UDim2.new(0, 150, 0, 220)

	Category_3.Name = "其他"
	Category_3.Parent = OtherTab
	Category_3.BackgroundColor3 = Color3.new(0.156863, 0.156863, 0.156863)
	Category_3.BorderSizePixel = 0
	Category_3.Size = UDim2.new(0, 150, 0, 30)
	Category_3.Text = "其他"
	Category_3.TextColor3 = Color3.new(0, 0.835294, 1)
	Category_3.TextSize = 14

	A_None.Name = "没有"
	A_None.Parent = OtherTab
	A_None.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_None.BorderSizePixel = 0
	A_None.Position = UDim2.new(0, 0, 0.134545445, 0)
	A_None.Size = UDim2.new(0, 150, 0, 30)
	A_None.Font = Enum.Font.SciFi
	A_None.Text = "没有"
	A_None.TextColor3 = Color3.new(1, 1, 1)
	A_None.TextSize = 20
	A_None.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=0"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=0"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=0"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=0"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=0"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=0"
	Animate.swimidle.SwimIdle.AnimationId = "http://www.roblox.com/asset/?id=0"
	Animate.swim.Swim.AnimationId = "http://www.roblox.com/asset/?id=0"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	A_Anthro.Name = "人类"
	A_Anthro.Parent = OtherTab
	A_Anthro.BackgroundColor3 = Color3.new(0.196078, 0.196078, 0.196078)
	A_Anthro.BorderSizePixel = 0
	A_Anthro.Position = UDim2.new(0, 0, 0.269090891, 0)
	A_Anthro.Size = UDim2.new(0, 150, 0, 30)
	A_Anthro.Font = Enum.Font.SciFi
	A_Anthro.Text = "人类 (预设)"
	A_Anthro.TextColor3 = Color3.new(1, 1, 1)
	A_Anthro.TextSize = 20
	A_Anthro.MouseButton1Click:Connect(function()
	Animate.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=2510196951"
	Animate.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=2510197257"
	Animate.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=2510202577"
	Animate.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=2510198475"
	Animate.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=2510197830"
	Animate.climb.ClimbAnim.AnimationId = "http://www.roblox.com/asset/?id=2510192778"
	Animate.fall.FallAnim.AnimationId = "http://www.roblox.com/asset/?id=2510195892"
	game.Players.LocalPlayer.Character.Humanoid.Jump = true
	end)

	wait(1)
	Main:TweenPosition(UDim2.new(0.421999991, 0, 0.28400004, 0))
end

-- ============================================================
-- 内联: FE 抓取工具（内置）
-- ============================================================
local function runFEGrab()
	---credits to https://www.youtube.com/channel/UCxNvCRWwg44MlvOlmDPo9SQ (crispy riley)

	local ScreenGui = Instance.new("ScreenGui")
	local main = Instance.new("Frame")
	local label = Instance.new("TextLabel")
	local walkspeed50 = Instance.new("TextButton")
	local walkspeed100 = Instance.new("TextButton")
	local walkspeed200 = Instance.new("TextButton")
	local walkspeed500 = Instance.new("TextButton")
	local walkspeed1000 = Instance.new("TextButton")
	local walkspeed250 = Instance.new("TextButton")

	--Properties:

	ScreenGui.Parent = game.CoreGui
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	main.Name = "main"
	main.Parent = ScreenGui
	main.BackgroundColor3 = Color3.fromRGB(16, 16, 16)
	main.Position = UDim2.new(0.502050519, 0, 0.416614413, 0)
	main.Size = UDim2.new(0, 385, 0, 196)
	main.Active = true
	main.Draggable =true

	label.Name = "label"
	label.Parent = main
	label.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	label.BackgroundTransparency = 1.000
	label.BorderColor3 = Color3.fromRGB(0, 0, 0)
	label.Position = UDim2.new(-0.00259740255, 0, 0, 0)
	label.Size = UDim2.new(0, 384, 0, 50)
	label.Font = Enum.Font.SourceSans
	label.Text = "速度 GUI 作者是 CRISPY RILEY (油管账号) 翻译者:男人脸老板 禁止传播"
	label.TextColor3 = Color3.fromRGB(0, 255, 255)
	label.TextSize = 14.000
	label.TextStrokeColor3 = Color3.fromRGB(3, 255, 247)

	walkspeed50.Name = "walk speed 50"
	walkspeed50.Parent = main
	walkspeed50.BackgroundColor3 = Color3.fromRGB(85, 85, 255)
	walkspeed50.BorderSizePixel = 0
	walkspeed50.Position = UDim2.new(0, 0, 0.270531386, 0)
	walkspeed50.Size = UDim2.new(0, 200, 0, 50)
	walkspeed50.Font = Enum.Font.SourceSans
	walkspeed50.Text = "初始速度"
	walkspeed50.TextColor3 = Color3.fromRGB(0, 0, 0)
	walkspeed50.TextSize = 14.000
	walkspeed50.MouseButton1Down:connect(function()
		local plr = game.Players.LocalPlayer
		local char = plr.Character

		char.Humanoid.WalkSpeed =16
	end)
	walkspeed100.Name = "walk speed 100"
	walkspeed100.Parent = main
	walkspeed100.BackgroundColor3 = Color3.fromRGB(85, 85, 255)
	walkspeed100.Position = UDim2.new(0.519480526, 0, 0.270531386, 0)
	walkspeed100.Size = UDim2.new(0, 185, 0, 50)
	walkspeed100.Font = Enum.Font.SourceSans
	walkspeed100.Text = "速度50"
	walkspeed100.TextColor3 = Color3.fromRGB(0, 0, 0)
	walkspeed100.TextSize = 14.000
	walkspeed100.MouseButton1Down:connect(function()
		local plr = game.Players.LocalPlayer
		local char = plr.Character

		char.Humanoid.WalkSpeed =50
	end)
	walkspeed200.Name = "walk speed 200"
	walkspeed200.Parent = main
	walkspeed200.BackgroundColor3 = Color3.fromRGB(85, 85, 255)
	walkspeed200.Position = UDim2.new(0, 0, 0.512077272, 0)
	walkspeed200.Size = UDim2.new(0, 200, 0, 50)
	walkspeed200.Font = Enum.Font.SourceSans
	walkspeed200.Text = "速度100"
	walkspeed200.TextColor3 = Color3.fromRGB(0, 0, 0)
	walkspeed200.TextSize = 14.000
	walkspeed200.MouseButton1Down:connect(function()
		local plr = game.Players.LocalPlayer
		local char = plr.Character

		char.Humanoid.WalkSpeed =100
	end)

	walkspeed500.Name = "walk speed 500"
	walkspeed500.Parent = main
	walkspeed500.BackgroundColor3 = Color3.fromRGB(85, 85, 255)
	walkspeed500.Position = UDim2.new(-0.00259740255, 0, 0.758454084, 0)
	walkspeed500.Size = UDim2.new(0, 201, 0, 50)
	walkspeed500.Font = Enum.Font.SourceSans
	walkspeed500.Text = "速度150"
	walkspeed500.TextColor3 = Color3.fromRGB(0, 0, 0)
	walkspeed500.TextSize = 14.000
	walkspeed500.MouseButton1Down:connect(function()
		local plr = game.Players.LocalPlayer
		local char = plr.Character

		char.Humanoid.WalkSpeed =150
	end)

	walkspeed1000.Name = "walk speed 1000"
	walkspeed1000.Parent = main
	walkspeed1000.BackgroundColor3 = Color3.fromRGB(85, 85, 255)
	walkspeed1000.Position = UDim2.new(0.519480526, 0, 0.753623188, 0)
	walkspeed1000.Size = UDim2.new(0, 184, 0, 50)
	walkspeed1000.Font = Enum.Font.SourceSans
	walkspeed1000.Text = "速度200"
	walkspeed1000.TextColor3 = Color3.fromRGB(0, 0, 0)
	walkspeed1000.TextSize = 14.000
	walkspeed1000.MouseButton1Down:connect(function()
		local plr = game.Players.LocalPlayer
		local char = plr.Character

		char.Humanoid.WalkSpeed =200
	end)
	walkspeed250.Name = "walk speed 250"
	walkspeed250.Parent = main
	walkspeed250.BackgroundColor3 = Color3.fromRGB(85, 85, 255)
	walkspeed250.BorderColor3 = Color3.fromRGB(85, 85, 255)
	walkspeed250.Position = UDim2.new(0.519480526, 0, 0.512077272, 0)
	walkspeed250.Size = UDim2.new(0, 184, 0, 50)
	walkspeed250.Font = Enum.Font.SourceSans
	walkspeed250.Text = "速度250"
	walkspeed250.TextColor3 = Color3.fromRGB(0, 0, 0)
	walkspeed250.TextSize = 14.000
	walkspeed250.MouseButton1Down:connect(function()
		local plr = game.Players.LocalPlayer
		local char = plr.Character

		char.Humanoid.WalkSpeed =250
	end)
end

-- ============================================================
-- 内联: 万能工具挂 / 画质（内置）
-- ============================================================
local function runToolHang()
	-- Roblox Graphics Enhancher
	local light = game.Lighting
	for i, v in pairs(light:GetChildren()) do
		v:Destroy()
	end

	local ter = workspace.Terrain
	local color = Instance.new("ColorCorrectionEffect")
	local bloom = Instance.new("BloomEffect")
	local sun = Instance.new("SunRaysEffect")
	local blur = Instance.new("BlurEffect")

	color.Parent = light
	bloom.Parent = light
	sun.Parent = light
	blur.Parent = light

	-- enable or disable shit

	local config = {

		Terrain = true;
		ColorCorrection = true;
		Sun = true;
		Lighting = true;
		BloomEffect = true;

	}

	-- settings {

	color.Enabled = false
	color.Contrast = 0.15
	color.Brightness = 0.1
	color.Saturation = 0.25
	color.TintColor = Color3.fromRGB(255, 222, 211)

	bloom.Enabled = false
	bloom.Intensity = 0.1

	sun.Enabled = false
	sun.Intensity = 0.2
	sun.Spread = 1

	bloom.Enabled = false
	bloom.Intensity = 0.05
	bloom.Size = 32
	bloom.Threshold = 1

	blur.Enabled = false
	blur.Size = 6

	-- settings }


	if config.ColorCorrection then
		color.Enabled = true
	end


	if config.Sun then
		sun.Enabled = true
	end


	if config.Terrain then
		-- settings {
		ter.WaterWaveSize = 0.1
		ter.WaterWaveSpeed = 22
		ter.WaterTransparency = 0.9
		ter.WaterReflectance = 0.05
		-- settings }
	end
	if config.Lighting then
		-- settings {
		light.Ambient = Color3.fromRGB(0, 0, 0)
		light.Brightness = 4
		light.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
		light.ColorShift_Top = Color3.fromRGB(0, 0, 0)
		light.ExposureCompensation = 0
		light.FogColor = Color3.fromRGB(132, 132, 132)
		light.GlobalShadows = true
		light.OutdoorAmbient = Color3.fromRGB(112, 117, 128)
		light.Outlines = false
		-- settings }
	end
	local a = game.Lighting
	a.Ambient = Color3.fromRGB(33, 33, 33)
	a.Brightness = 5.69
	a.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
	a.ColorShift_Top = Color3.fromRGB(255, 247, 237)
	a.EnvironmentDiffuseScale = 0.105
	a.EnvironmentSpecularScale = 0.522
	a.GlobalShadows = true
	a.OutdoorAmbient = Color3.fromRGB(51, 54, 67)
	a.ShadowSoftness = 0.18
	a.GeographicLatitude = -15.525
	a.ExposureCompensation = 0.75
	b.Enabled = true
	b.Intensity = 0.99
	b.Size = 9999 
	b.Threshold = 0
	local c = Instance.new("ColorCorrectionEffect", a)
	c.Brightness = 0.015
	c.Contrast = 0.25
	c.Enabled = true
	c.Saturation = 0.2
	c.TintColor = Color3.fromRGB(217, 145, 57)
	if getgenv().mode == "Summer" then
	   c.TintColor = Color3.fromRGB(255, 220, 148)
	elseif getgenv().mode == "Autumn" then
	   c.TintColor = Color3.fromRGB(217, 145, 57)
	else
	   warn("No mode selected!")
	   print("Please select a mode")
	   b:Destroy()
	   c:Destroy()
	end
	local d = Instance.new("DepthOfFieldEffect", a)
	d.Enabled = true
	d.FarIntensity = 0.077
	d.FocusDistance = 21.54
	d.InFocusRadius = 20.77
	d.NearIntensity = 0.277
	local e = Instance.new("ColorCorrectionEffect", a)
	e.Brightness = 0
	e.Contrast = -0.07
	e.Saturation = 0
	e.Enabled = true
	e.TintColor = Color3.fromRGB(255, 247, 239)
	local e2 = Instance.new("ColorCorrectionEffect", a)
	e2.Brightness = 0.2
	e2.Contrast = 0.45
	e2.Saturation = -0.1
	e2.Enabled = true
	e2.TintColor = Color3.fromRGB(255, 255, 255)
	local s = Instance.new("SunRaysEffect", a)
	s.Enabled = true
	s.Intensity = 0.01
	s.Spread = 0.146

	print("RTX Graphics loaded! Created by BrickoIcko")
end

-- ============================================================
-- 内联: 吸取全部玩家（内置）
-- ============================================================
local function runAbsorb()
	repeat wait()
	   until game:service'Players'.LocalPlayer and game:service'Players'.LocalPlayer.Character and game:service'Players'.LocalPlayer.Character:findFirstChild("HumanoidRootPart") and game:service'Players'.LocalPlayer.Character:findFirstChild("Humanoid")
	local mouse = game:service'Players'.LocalPlayer:GetMouse()
	repeat wait() until mouse
	local plr = game:service'Players'.LocalPlayer
	local HumanoidRootPart = plr.Character.HumanoidRootPart
	local flying = true
	local deb = true
	local ctrl = {f = 0, b = 0, l = 0, r = 0}
	local lastctrl = {f = 0, b = 0, l = 0, r = 0}
	local maxspeed = 50
	local speed = 0

	function Fly()
	local bg = Instance.new("BodyGyro", HumanoidRootPart)
	bg.P = 9e4
	bg.maxTorque = Vector3.new(9e9, 9e9, 9e9)
	bg.cframe = HumanoidRootPart.CFrame
	local bv = Instance.new("BodyVelocity", HumanoidRootPart)
	bv.velocity = Vector3.new(0,0.1,0)
	bv.maxForce = Vector3.new(9e9, 9e9, 9e9)
	repeat wait()
	plr.Character.Humanoid.PlatformStand = true
	if ctrl.l + ctrl.r ~= 0 or ctrl.f + ctrl.b ~= 0 then
	speed = speed+.5+(speed/maxspeed)
	if speed > maxspeed then
	speed = maxspeed
	end
	elseif not (ctrl.l + ctrl.r ~= 0 or ctrl.f + ctrl.b ~= 0) and speed ~= 0 then
	speed = speed-1
	if speed < 0 then
	speed = 0
	end
	end
	if (ctrl.l + ctrl.r) ~= 0 or (ctrl.f + ctrl.b) ~= 0 then
	bv.velocity = ((workspace.CurrentCamera.CoordinateFrame.lookVector * (ctrl.f+ctrl.b)) + ((workspace.CurrentCamera.CoordinateFrame * CFrame.new(ctrl.l+ctrl.r,(ctrl.f+ctrl.b)*.2,0).p) - workspace.CurrentCamera.CoordinateFrame.p))*speed
	lastctrl = {f = ctrl.f, b = ctrl.b, l = ctrl.l, r = ctrl.r}
	elseif (ctrl.l + ctrl.r) == 0 and (ctrl.f + ctrl.b) == 0 and speed ~= 0 then
	bv.velocity = ((workspace.CurrentCamera.CoordinateFrame.lookVector * (lastctrl.f+lastctrl.b)) + ((workspace.CurrentCamera.CoordinateFrame * CFrame.new(lastctrl.l+lastctrl.r,(lastctrl.f+lastctrl.b)*.2,0).p) - workspace.CurrentCamera.CoordinateFrame.p))*speed
	else
	bv.velocity = Vector3.new(0,0.1,0)
	end
	bg.cframe = workspace.CurrentCamera.CoordinateFrame * CFrame.Angles(-math.rad((ctrl.f+ctrl.b)*50*speed/maxspeed),0,0)
	until not flying
	ctrl = {f = 0, b = 0, l = 0, r = 0}
	lastctrl = {f = 0, b = 0, l = 0, r = 0}
	speed = 0
	bg:Destroy()
	bv:Destroy()
	plr.Character.Humanoid.PlatformStand = false
	end
	mouse.KeyDown:connect(function(key)
	if key:lower() == "e" then
	if flying then flying = false
	else
	flying = true
	Fly()
	end
	elseif key:lower() == "w" then
	ctrl.f = 1
	elseif key:lower() == "s" then
	ctrl.b = -1
	elseif key:lower() == "a" then
	ctrl.l = -1
	elseif key:lower() == "d" then
	ctrl.r = 1
	end
	end)
	mouse.KeyUp:connect(function(key)
	if key:lower() == "w" then
	ctrl.f = 0
	elseif key:lower() == "s" then
	ctrl.b = 0
	elseif key:lower() == "a" then
	ctrl.l = 0
	elseif key:lower() == "d" then
	ctrl.r = 0
	end
	end)
	Fly()
end

-- ============================================================
-- 内联: 通用合集（内置）
-- ============================================================
local function runMisc()
	local Targets = {"All"} -- "All", "Target Name", "arian_was_here"

	local Players = game:GetService("Players")
	local Player = Players.LocalPlayer

	local AllBool = false

	local GetPlayer = function(Name)
	    Name = Name:lower()
	    if Name == "all" or Name == "others" then
	        AllBool = true
	        return
	    elseif Name == "random" then
	        local GetPlayers = Players:GetPlayers()
	        if table.find(GetPlayers,Player) then table.remove(GetPlayers,table.find(GetPlayers,Player)) end
	        return GetPlayers[math.random(#GetPlayers)]
	    elseif Name ~= "random" and Name ~= "all" and Name ~= "others" then
	        for _,x in next, Players:GetPlayers() do
	            if x ~= Player then
	                if x.Name:lower():match("^"..Name) then
	                    return x;
	                elseif x.DisplayName:lower():match("^"..Name) then
	                    return x;
	                end
	            end
	        end
	    else
	        return
	    end
	end

	local Message = function(_Title, _Text, Time)
	    game:GetService("StarterGui"):SetCore("SendNotification", {Title = _Title, Text = _Text, Duration = Time})
	end

	local SkidFling = function(TargetPlayer)
	    local Character = Player.Character
	    local Humanoid = Character and Character:FindFirstChildOfClass("Humanoid")
	    local RootPart = Humanoid and Humanoid.RootPart

	    local TCharacter = TargetPlayer.Character
	    local THumanoid
	    local TRootPart
	    local THead
	    local Accessory
	    local Handle

	    if TCharacter:FindFirstChildOfClass("Humanoid") then
	        THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
	    end
	    if THumanoid and THumanoid.RootPart then
	        TRootPart = THumanoid.RootPart
	    end
	    if TCharacter:FindFirstChild("Head") then
	        THead = TCharacter.Head
	    end
	    if TCharacter:FindFirstChildOfClass("Accessory") then
	        Accessory = TCharacter:FindFirstChildOfClass("Accessory")
	    end
	    if Accessoy and Accessory:FindFirstChild("Handle") then
	        Handle = Accessory.Handle
	    end

	    if Character and Humanoid and RootPart then
	        if RootPart.Velocity.Magnitude < 50 then
	            getgenv().OldPos = RootPart.CFrame
	        end
	        if THumanoid and THumanoid.Sit and not AllBool then
	            return Message("Error Occurred", "Targeting is sitting", 5) -- u can remove dis part if u want lol
	        end
	        if THead then
	            workspace.CurrentCamera.CameraSubject = THead
	        elseif not THead and Handle then
	            workspace.CurrentCamera.CameraSubject = Handle
	        elseif THumanoid and TRootPart then
	            workspace.CurrentCamera.CameraSubject = THumanoid
	        end
	        if not TCharacter:FindFirstChildWhichIsA("BasePart") then
	            return
	        end

	        local FPos = function(BasePart, Pos, Ang)
	            RootPart.CFrame = CFrame.new(BasePart.Position) * Pos * Ang
	            Character:SetPrimaryPartCFrame(CFrame.new(BasePart.Position) * Pos * Ang)
	            RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
	            RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
	        end

	        local SFBasePart = function(BasePart)
	            local TimeToWait = 2
	            local Time = tick()
	            local Angle = 0

	            repeat
	                if RootPart and THumanoid then
	                    if BasePart.Velocity.Magnitude < 50 then
	                        Angle = Angle + 100

	                        FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle),0 ,0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(2.25, 1.5, -2.25) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(-2.25, -1.5, 2.25) + THumanoid.MoveDirection * BasePart.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection,CFrame.Angles(math.rad(Angle), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection,CFrame.Angles(math.rad(Angle), 0, 0))
	                        task.wait()
	                    else
	                        FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, -1.5, -THumanoid.WalkSpeed), CFrame.Angles(0, 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, 1.5, TRootPart.Velocity.Magnitude / 1.25), CFrame.Angles(math.rad(90), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, -1.5, -TRootPart.Velocity.Magnitude / 1.25), CFrame.Angles(0, 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, 1.5, TRootPart.Velocity.Magnitude / 1.25), CFrame.Angles(math.rad(90), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, -1.5 ,0), CFrame.Angles(math.rad(-90), 0, 0))
	                        task.wait()

	                        FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
	                        task.wait()
	                    end
	                else
	                    break
	                end
	            until BasePart.Velocity.Magnitude > 500 or BasePart.Parent ~= TargetPlayer.Character or TargetPlayer.Parent ~= Players or not TargetPlayer.Character == TCharacter or THumanoid.Sit or Humanoid.Health <= 0 or tick() > Time + TimeToWait
	        end

	        workspace.FallenPartsDestroyHeight = 0/0

	        local BV = Instance.new("BodyVelocity")
	        BV.Name = "EpixVel"
	        BV.Parent = RootPart
	        BV.Velocity = Vector3.new(9e8, 9e8, 9e8)
	        BV.MaxForce = Vector3.new(1/0, 1/0, 1/0)

	        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

	        if TRootPart and THead then
	            if (TRootPart.CFrame.p - THead.CFrame.p).Magnitude > 5 then
	                SFBasePart(THead)
	            else
	                SFBasePart(TRootPart)
	            end
	        elseif TRootPart and not THead then
	            SFBasePart(TRootPart)
	        elseif not TRootPart and THead then
	            SFBasePart(THead)
	        elseif not TRootPart and not THead and Accessory and Handle then
	            SFBasePart(Handle)
	        else
	            return Message("Error Occurred", "Target is missing everything", 5)
	        end

	        BV:Destroy()
	        Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
	        workspace.CurrentCamera.CameraSubject = Humanoid

	        repeat
	            RootPart.CFrame = getgenv().OldPos * CFrame.new(0, .5, 0)
	            Character:SetPrimaryPartCFrame(getgenv().OldPos * CFrame.new(0, .5, 0))
	            Humanoid:ChangeState("GettingUp")
	            table.foreach(Character:GetChildren(), function(_, x)
	                if x:IsA("BasePart") then
	                    x.Velocity, x.RotVelocity = Vector3.new(), Vector3.new()
	                end
	            end)
	            task.wait()
	        until (RootPart.Position - getgenv().OldPos.p).Magnitude < 25
	        workspace.FallenPartsDestroyHeight = getgenv().FPDH
	    else
	        return Message("Error Occurred", "Random error", 5)
	    end
	end

	if not Welcome then Message("Script by AnthonyIsntHere", "Enjoy!", 5) end
	getgenv().Welcome = true
	if Targets[1] then for _,x in next, Targets do GetPlayer(x) end else return end

	if AllBool then
	    for _,x in next, Players:GetPlayers() do
	        SkidFling(x)
	    end
	end

	for _,x in next, Targets do
	    if GetPlayer(x) and GetPlayer(x) ~= Player then
	        if GetPlayer(x).UserId ~= 1414978355 then
	            local TPlayer = GetPlayer(x)
	            if TPlayer then
	                SkidFling(TPlayer)
	            end
	        else
	            Message("Error Occurred", "This user is whitelisted! (Owner)", 5)
	        end
	    elseif not GetPlayer(x) and not AllBool then
	        Message("Error Occurred", "Username Invalid", 5)
	    end
	end
end

----------------------------------------------------------------
-- WindUI 皮肤层（v9.3）
-- 业务代码照旧按 OrionLib 的写法调用，这里翻译成 WindUI 控件。
-- 单个控件失败只降级那一行；WindUI 整体失败自动回退内置 OrionLib。
----------------------------------------------------------------
-- 界面库多源：官方源最快，jsDelivr 做兜底（国内直连 GitHub 偶尔会抽）
local WIND_SOURCES = {
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
    "https://cdn.jsdelivr.net/gh/Footagesus/WindUI@main/dist/main.lua",
}

local TAB_ICONS = {
    ["公告"] = "megaphone",
    ["移动"] = "move",
    ["视觉/自瞄"] = "eye",
    ["玩家"] = "users",
    ["战斗"] = "swords",
    ["恶搞"] = "ghost",
    ["世界/建造"] = "blocks",
    ["脚本中心"] = "file-text",
    ["本地脚本库"] = "folder",
    ["外部合集"] = "package",
    ["功能"] = "sparkles",
    ["游戏专属"] = "gamepad-2",
    ["音乐"] = "music",
    ["管理"] = "settings",
    ["帮助"] = "circle-help",
}

local function loadWindUI()
    local fn = loadstring or load
    if not fn then return nil end
    for _, url in ipairs(WIND_SOURCES) do
        local ok, res = pcall(function()
            local src = game:HttpGet(url)
            -- 小于 100KB 基本是错误页或截断，直接当失败
            if type(src) ~= "string" or #src < 100000 then error("界面库内容不完整") end
            return fn(src)()
        end)
        if ok and type(res) == "table" and type(res.CreateWindow) == "function" then
            return res
        end
    end
    return nil
end

local function makeWindShim(W)
    local M = {ThemeObjects = {}, _mode = "wind", _win = nil}
    local dead = {}
    dead.Set = function() end
    dead.Refresh = function() end

    -- 自定义渐变主题
    -- WindUI 自带主题的 Accent 都是单一纯色，只有 AddTheme + Gradient 才能拿到真正的双色渐变。
    -- 字段名严格按 WindUI 主题表来（写错名字不会报错，只会被忽略然后退回 Dark 兜底）。
    local CUSTOM_THEMES = {
        {key = "深空蓝", name = "XuDeepBlue",
         bg = Color3.fromRGB(16, 19, 28),  panel = Color3.fromRGB(22, 27, 40),  panelT = 0.15,
         el = Color3.fromRGB(30, 36, 51),  btn = Color3.fromRGB(44, 53, 80),
         text = Color3.fromRGB(230,236,248), sub = Color3.fromRGB(140, 152, 180),
         line = Color3.fromRGB(42, 51, 72),  a1 = Color3.fromRGB(122, 162, 255), a2 = Color3.fromRGB(79, 214, 255)},

        {key = "樱花粉", name = "XuSakura",
         bg = Color3.fromRGB(26, 16, 20),  panel = Color3.fromRGB(36, 20, 25),  panelT = 0.15,
         el = Color3.fromRGB(46, 26, 33),  btn = Color3.fromRGB(67, 37, 46),
         text = Color3.fromRGB(251,233,239), sub = Color3.fromRGB(192, 138, 156),
         line = Color3.fromRGB(58, 32, 40),  a1 = Color3.fromRGB(255, 138, 184), a2 = Color3.fromRGB(255, 192, 216)},

        {key = "薄荷绿", name = "XuMint",
         bg = Color3.fromRGB(12, 26, 22),  panel = Color3.fromRGB(16, 36, 32),  panelT = 0.15,
         el = Color3.fromRGB(22, 46, 39),  btn = Color3.fromRGB(31, 68, 56),
         text = Color3.fromRGB(221,246,236), sub = Color3.fromRGB(127, 178, 162),
         line = Color3.fromRGB(29, 58, 50),  a1 = Color3.fromRGB(123, 232, 184), a2 = Color3.fromRGB(79, 217, 217)},

        {key = "紫罗兰", name = "XuViolet",
         bg = Color3.fromRGB(20, 15, 29),  panel = Color3.fromRGB(28, 21, 41),  panelT = 0.15,
         el = Color3.fromRGB(37, 28, 54),  btn = Color3.fromRGB(52, 38, 72),
         text = Color3.fromRGB(238,229,252), sub = Color3.fromRGB(161, 140, 194),
         line = Color3.fromRGB(44, 33, 64),  a1 = Color3.fromRGB(178, 148, 255), a2 = Color3.fromRGB(214, 124, 255)},

        {key = "暗夜金", name = "XuGold",
         bg = Color3.fromRGB(20, 16, 10),  panel = Color3.fromRGB(28, 23, 16),  panelT = 0.15,
         el = Color3.fromRGB(38, 32, 23),  btn = Color3.fromRGB(54, 41, 26),
         text = Color3.fromRGB(246,235,211), sub = Color3.fromRGB(186, 164, 124),
         line = Color3.fromRGB(58, 46, 30),  a1 = Color3.fromRGB(242, 203, 114), a2 = Color3.fromRGB(255, 169, 77)},
    }

    -- key(中文主题名) -> 实际注册成功的 WindUI 主题名；注册失败的不会写进来
    local themeOK = {}
    for _, t in ipairs(CUSTOM_THEMES) do
        local ok = pcall(function()
            W:AddTheme({
                Name = t.name,
                Accent = W:Gradient({
                    ["0"]   = {Color = t.a1, Transparency = 0},
                    ["100"] = {Color = t.a2, Transparency = 0},
                }),
                Background = t.bg,
                PanelBackground = t.panel,
                PanelBackgroundTransparency = t.panelT,
                ElementBackground = t.el,
                ElementBackgroundTransparency = 0,
                LabelBackground = t.panel,
                LabelBackgroundTransparency = 0.55,
                Button = t.btn,
                Text = t.text,
                Placeholder = t.sub,
                Icon = t.sub,
                Outline = t.line,
                Dialog = t.el,
                Slider = t.a1,
                Checkbox = t.a1,
                Primary = t.a1,
                SliderIcon = t.sub,
                Toggle = Color3.fromRGB(51, 199, 89),
                TabBackground = t.panel,
                TabBackgroundHover = t.btn,
                TabBackgroundHoverTransparency = 0.5,
                TabBackgroundActive = t.el,
                TabBackgroundActiveTransparency = 0,
                DropdownBackground = t.el,
                DropdownTabBackground = t.panel,
            })
        end)
        if ok then themeOK[t.key] = t.name end
    end

    local function wrapEl(el)
        local o = {_el = el}
        function o:Set(v) pcall(function() el:Set(v) end) end
        function o:Refresh(list) pcall(function() el:Refresh(list) end) end
        return o
    end

    local Tab = {}
    Tab.__index = Tab
    function Tab.new(tb) return setmetatable({tb = tb}, Tab) end

    local function degraded(self, name, why)
        if self.tb then
            pcall(function()
                self.tb:Paragraph({Title = "· " .. tostring(name or ""), Desc = tostring(why or "控件创建失败")})
            end)
        end
        return dead
    end

    function Tab:AddButton(c)
        c = c or {}
        if not self.tb then return dead end
        local ok, el = pcall(function()
            return self.tb:Button({
                Title = tostring(c.Name or "按钮"),
                Callback = function() if c.Callback then pcall(c.Callback) end end,
            })
        end)
        if ok and el then return wrapEl(el) end
        return degraded(self, c.Name, "按钮创建失败")
    end

    function Tab:AddToggle(c)
        c = c or {}
        local dv = c.Default and true or false
        if not self.tb then return dead end
        local ok, el = pcall(function()
            return self.tb:Toggle({
                Title = tostring(c.Name or "开关"),
                Value = dv,
                Callback = function(v) if c.Callback then pcall(c.Callback, v) end end,
            })
        end)
        -- WindUI 的 Toggle 在构造末尾会自己回调一次默认值（内部 ai:Set），这里不能再补，否则双触发
        if ok and el then return wrapEl(el) end
        return degraded(self, c.Name, "开关创建失败")
    end

    function Tab:AddSlider(c)
        c = c or {}
        local mn = tonumber(c.Min) or 0
        local mx = tonumber(c.Max) or 100
        local dv = tonumber(c.Default) or mn
        local st = tonumber(c.Increment) or 1
        if st <= 0 then st = 1 end
        if not self.tb then return dead end
        local ok, el = pcall(function()
            return self.tb:Slider({
                Title = tostring(c.Name or "滑块"),
                Step = st,
                Value = {Min = mn, Max = mx, Default = dv},
                Callback = function(v) if c.Callback then pcall(c.Callback, v) end end,
            })
        end)
        if c.Callback then pcall(c.Callback, dv) end
        if ok and el then return wrapEl(el) end
        return degraded(self, c.Name, "滑块创建失败")
    end

    function Tab:AddDropdown(c)
        c = c or {}
        if not self.tb then return dead end
        local opts = c.Options or {}
        local idx
        if c.Default ~= nil then
            for i = 1, #opts do
                if opts[i] == c.Default then idx = i break end
            end
        end
        if not idx and #opts > 0 then idx = 1 end
        -- 正在刷新时 WindUI 会在 Refresh 末尾自己回调一次，这属于被动刷新，
        -- 不能当成用户选择抛给业务，否则每 3 秒会把目标重置一次
        local quiet = false
        local el
        local ok = pcall(function()
            el = self.tb:Dropdown({
                Title = tostring(c.Name or "下拉"),
                Values = opts,
                Value = idx,
                Callback = function(v)
                    if quiet then return end
                    if c.Callback then pcall(c.Callback, v) end
                end,
            })
        end)
        -- 回调要传实际选中的那一项，Default 不在列表里时以列表第一项为准
        local pick = (idx and opts[idx]) or c.Default
        if pick ~= nil and c.Callback then pcall(c.Callback, pick) end
        if ok and el then
            local o = {_el = el, _last = nil}
            function o:Set(v) pcall(function() el:Set(v) end) end
            function o:Refresh(list)
                list = list or {}
                -- WindUI 的 Refresh 会摧毁重建整个菜单，业务每 3 秒调一次，
                -- 列表没变化就直接跳过，省掉无谓的重建
                local parts = {}
                for i = 1, #list do parts[i] = tostring(list[i]) end
                local sig = table.concat(parts, "\1")
                if sig == o._last then return end
                o._last = sig
                quiet = true
                local ok2 = pcall(function() el:Refresh(list) end)
                if not ok2 then pcall(function() el:Refresh(list, true) end) end
                quiet = false
            end
            return o
        end
        return degraded(self, c.Name, "下拉创建失败")
    end

    function Tab:AddTextbox(c)
        c = c or {}
        if not self.tb then return dead end
        local ok, el = pcall(function()
            return self.tb:Input({
                Title = tostring(c.Name or "输入"),
                Value = tostring(c.Default or ""),
                Placeholder = tostring(c.Placeholder or ""),
                Callback = function(v) if c.Callback then pcall(c.Callback, v) end end,
            })
        end)
        if ok and el then return wrapEl(el) end
        return degraded(self, c.Name, "输入框创建失败")
    end

    function Tab:AddLabel(text)
        if self.tb then
            pcall(function()
                self.tb:Paragraph({Title = tostring(text or ""), Desc = "", TextSize = 13})
            end)
        end
        return dead
    end

    function Tab:AddParagraph(a, b)
        if self.tb then
            pcall(function()
                self.tb:Paragraph({Title = tostring(a or ""), Desc = tostring(b or "")})
            end)
        end
        return dead
    end

    function Tab:AddSection(name)
        if self.tb then
            pcall(function() self.tb:Section({Title = tostring(name or "")}) end)
        end
        return dead
    end

    function Tab:AddColorpicker(c)
        c = c or {}
        if not self.tb then return dead end
        local ok, el = pcall(function()
            return self.tb:Colorpicker({
                Title = tostring(c.Name or "颜色"),
                Default = c.Default or Color3.fromRGB(255, 255, 255),
                Callback = function(v) if c.Callback then pcall(c.Callback, v) end end,
            })
        end)
        if c.Callback and c.Default then pcall(c.Callback, c.Default) end
        if ok and el then return wrapEl(el) end
        return degraded(self, c.Name, "取色器创建失败")
    end

    function Tab:AddKeybind(c)
        c = c or {}
        if not self.tb then return dead end
        local ok, el = pcall(function()
            return self.tb:Keybind({
                Title = tostring(c.Name or "快捷键"),
                Value = c.Default,
                Callback = function(v) if c.Callback then pcall(c.Callback, v) end end,
            })
        end)
        if ok and el then return wrapEl(el) end
        return degraded(self, c.Name, "快捷键创建失败")
    end

    function Tab:AddDivider()
        if self.tb then pcall(function() self.tb:Divider() end) end
        return dead
    end

    local Win = {}
    Win.__index = Win

    function M:MakeWindow(cfg)
        cfg = cfg or {}
        local ok, w = pcall(function()
            return W:CreateWindow({
                Title = tostring(cfg.Name or (HUB .. " " .. VER)),
                Folder = tostring(cfg.ConfigFolder or "XuScript"),
                Theme = M._defaultTheme or "Dark",
                NewElements = true,
                HideSearchBar = true,
                Size = UDim2.fromOffset(600, 440),
                SideBarWidth = 132,
                ScrollBarEnabled = true,
                Topbar = {Height = 44, ButtonsType = "Mac"},
                -- 悬浮球下面自己画（常驻、可拖、点一下开关），这里关掉 WindUI 自带的，
                -- 否则两个球会叠在一起，而且自带的只在关窗时才出现，不能用来关窗
                OpenButton = { Enabled = false },
            })
        end)
        if not ok or not w then
            notify(HUB, "WindUI 窗口创建失败，回退内置界面", 5)
            return nil
        end
        M._win = w
        return setmetatable({}, Win)
    end

    function Win:MakeTab(t)
        t = t or {}
        local name = tostring(t.Name or "标签"):gsub("^%s*(.-)%s*$", "%1")
        local icon = TAB_ICONS[name]
        local tb
        local ok = pcall(function() tb = M._win:Tab({Title = name, Icon = icon, Border = true}) end)
        if not ok or not tb then
            ok = pcall(function() tb = M._win:Tab({Title = name, Border = true}) end)
        end
        if not ok or not tb then
            notify(HUB, "标签「" .. name .. "」创建失败", 4)
            return Tab.new(nil)
        end
        return Tab.new(tb)
    end

    function Win:Init() end

    -- 悬浮球用：切换窗口开关，返回切换后的状态（true = 现在开着）
    function Win:IsOpen()
        local w = M._win
        if not w then return false end
        if type(w.Closed) == "boolean" then return not w.Closed end
        return M._state ~= false
    end

    function Win:Toggle()
        local w = M._win
        if not w then return false end
        -- 库自己有 Closed 字段就以它为准；没有就靠 M._state 记住上次状态
        local wasOpen
        if type(w.Closed) == "boolean" then wasOpen = not w.Closed else wasOpen = M._state ~= false end
        pcall(function()
            if w.Toggle then w:Toggle()
            elseif wasOpen then w:Close()
            else w:Open() end
        end)
        M._state = not wasOpen
        return not wasOpen
    end

    function Win:Destroy()
        pcall(function()
            if M._win and M._win.Destroy then M._win:Destroy() end
        end)
        M._win = nil
    end

    function Win:MakeNotification(cfg)
        cfg = cfg or {}
        pcall(function()
            W:Notify({
                Title = tostring(cfg.Title or HUB),
                Content = tostring(cfg.Text or ""),
                Duration = tonumber(cfg.Duration) or 3,
            })
        end)
    end

    -- 主题切换：优先用上面注册成功的自定义渐变主题；
    -- 注册失败的话退回 WindUI 自带的近似主题，保证点了一定有反应
    local THEME_FALLBACK = {
        ["深空蓝"] = "Dark", ["樱花粉"] = "Rose", ["薄荷绿"] = "Emerald",
        ["紫罗兰"] = "Violet", ["暗夜金"] = "Amber",
    }

    function Win:SetTheme(name)
        local target = themeOK[name] or THEME_FALLBACK[name]
        if not target then return end  -- 未知主题名不动，避免把当前主题意外重置
        pcall(function() W:SetTheme(target) end)
    end

    -- 开窗时用哪个主题：自定义的深空蓝优先
    M._defaultTheme = themeOK["深空蓝"] or "Dark"

    return M
end

----------------------------------------------------------------
-- 界面（WindUI 优先，失败回退 OrionLib）
----------------------------------------------------------------
local Window
local ORION_MODE = "orion"
local function buildUI()
    local Orion
    -- 拉界面库是同步阻塞的，先提示一声，免得用户以为脚本卡死
    notify(HUB .. " " .. VER, "正在加载界面…", 4)
    local W = loadWindUI()
    if W then
        local okShim, shim = pcall(makeWindShim, W)
        if okShim and shim then
            local okWin, win = pcall(function()
                return shim:MakeWindow({Name = HUB .. " " .. VER .. " | " .. AUTHOR, HidePremium = false, IntroEnabled = false, SaveConfig = false, ConfigFolder = "XuScript"})
            end)
            if okWin and win then
                Orion = win
                ORION_MODE = "wind"
            end
        end
    end
    if not Orion then
        local ok, lerr = pcall(function() Orion = loadOrionLib() end)
        if not ok or not Orion then wgui:Destroy(); notify(HUB, "界面库启动失败: " .. tostring(lerr), 8); return end
        ORION_MODE = "orion"
    end

    if ORION_MODE == "orion" then
        -- 回退模式：Orion 是库对象，窗口要由库创建
        Window = Orion:MakeWindow({Name = HUB .. " " .. VER .. " | " .. AUTHOR, HidePremium = false, IntroEnabled = false, SaveConfig = false, ConfigFolder = "XuScript"})
    else
        -- WindUI 模式：MakeWindow 已经建好窗口，Orion 本身就是窗口外壳
        Window = Orion
    end
    local function tab(n) return Window:MakeTab({Name=n,Icon="rbxassetid://10527577695",PremiumOnly=false}) end
    local function names()
        local t={} for _,p in ipairs(Players:GetPlayers()) do if p~=lp then t[#t+1]=p.Name end end
        if #t==0 then t={"无"} end; return t
    end

    -- ========== 公告 ==========
    local a=tab(" 公告")
    -- ===== 渐变品牌横幅：XUN + 尊贵称号（流动渐变）=====
    pcall(function()
        local gf=new("Frame",{Size=UDim2.new(1,0,0,88),BackgroundColor3=Color3.fromRGB(20,24,36),BackgroundTransparency=0.45,BorderSizePixel=0},a.TabHolder)
        new("UICorner",{CornerRadius=UDim.new(0,14)},gf)
        new("UIStroke",{Color=Color3.fromRGB(255,255,255),Transparency=0.55,Thickness=1},gf)
        local xun=new("TextLabel",{Size=UDim2.new(1,0,0,48),Position=UDim2.new(0,0,0,6),BackgroundTransparency=1,
            Text="XUN",Font=Enum.Font.GothamBlack,TextSize=38,TextColor3=Color3.new(1,1,1),
            TextStrokeColor3=Color3.new(0,0,0),TextStrokeTransparency=0.4},gf)
        local g1=Instance.new("UIGradient"); g1.Rotation=90
        g1.Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0.00,Color3.fromRGB(255,70,110)),
            ColorSequenceKeypoint.new(0.25,Color3.fromRGB(255,170,60)),
            ColorSequenceKeypoint.new(0.50,Color3.fromRGB(70,220,170)),
            ColorSequenceKeypoint.new(0.75,Color3.fromRGB(70,160,255)),
            ColorSequenceKeypoint.new(1.00,Color3.fromRGB(190,95,255)),
        })
        g1.Parent=xun
        local nob=new("TextLabel",{Size=UDim2.new(1,0,0,22),Position=UDim2.new(0,0,0,58),BackgroundTransparency=1,
            Text="尊贵徐脚本用户",Font=Enum.Font.GothamBold,TextSize=14,TextColor3=Color3.new(1,1,1)},gf)
        local g2=Instance.new("UIGradient"); g2.Rotation=90
        g2.Color=ColorSequence.new(Color3.fromRGB(255,214,110),Color3.fromRGB(255,120,50))
        g2.Parent=nob
        task.spawn(function()
            local t=0
            while gf.Parent do
                t=t+0.02
                if g1.Parent then g1.Offset=Vector2.new(t%1,0) end
                task.wait(0.03)
            end
        end)
    end)
    a:AddParagraph(HUB.." "..VER,"作者: "..AUTHOR)
    a:AddLabel("此脚本完全免费 · 永不停更 · 禁止倒卖")
    a:AddLabel("手机版纯GUI，无需键盘，右侧飞行键控制方向")
    a:AddLabel("注入器: "..(identifyexecutor and identifyexecutor() or "未知"))
    a:AddLabel("用户名: "..lp.Name.."   账号年龄: "..lp.AccountAge.." 天")
    a:AddLabel("游戏: "..game.Name)
    a:AddButton({Name="复制作者署名",Callback=function() clip(AUTHOR) end})
    a:AddButton({Name="重新加入服务器",Callback=function() pcall(function() TeleportService:Teleport(game.PlaceId,lp) end) end})

    -- ========== 移动 ==========
    local m=tab(" 移动")
    m:AddParagraph("飞行","推荐用成熟的 FlyGuiV3（手机触屏上下/调速），内置飞行可离线备用")
    m:AddButton({Name="飞行 FlyGuiV3（推荐，外用）",Callback=function()
        load("https://raw.githubusercontent.com/XNEOFF/FlyGuiV3/main/FlyGuiV3.txt")
    end})
    m:AddToggle({Name="内置飞行（摇杆控制·推方向盘就飞）",Default=false,Callback=function(v)
        S.fly=v; flygui.Enabled=false
        if not v then stopFly() end
    end})
    m:AddDropdown({Name="内置飞行模式",Options={"普通","座椅"},Default="普通",Callback=function(v)
        S.flyMode=v
        if S.fly then S.fly=false; stopFly(); task.wait(0.15); S.fly=true; flygui.Enabled=false end
    end})
    m:AddToggle({Name="穿墙 Noclip",Default=false,Callback=function(v) S.noclip=v end})
    m:AddToggle({Name="无限跳（点跳跃键连跳）",Default=false,Callback=function(v) S.infJump=v end})
    m:AddToggle({Name="低重力",Default=false,Callback=function(v) S.lowGrav=v end})
    m:AddToggle({Name="锚定（原地定住）",Default=false,Callback=function(v)
        S.anchored=v; local c=char(); if c then for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Anchored=v end end end
    end})
    m:AddToggle({Name="防摔落 / 防布娃娃",Default=false,Callback=function(v) S.antiFall=v end})
    m:AddToggle({Name="漂移加速 TP Walk",Default=false,Callback=function(v) S.tpWalk=v end})
    m:AddToggle({Name="踏空（脚下生成平台）",Default=false,Callback=function(v) S.airWalk=v end})
    m:AddToggle({Name="滚球模式",Default=false,Callback=function(v) S.ballMode=v; setBall(v) end})
    m:AddToggle({Name="自定义移速/跳跃/重力（开启后滑块才生效）",Default=false,Callback=function(v)
        S.moveMod=v
        if not v then local h=hum(); if h then pcall(function() h.WalkSpeed=16;h.JumpPower=50;h.UseJumpPower=true;h.GravityScale=1 end) end end
    end})
    m:AddSlider({Name="移速",Min=16,Max=600,Default=16,Increment=1,Callback=function(v) S.walkSpeed=v end})
    m:AddSlider({Name="飞速",Min=20,Max=600,Default=60,Increment=1,Callback=function(v) S.flySpeed=v end})
    m:AddSlider({Name="跳跃力",Min=50,Max=600,Default=50,Increment=1,Callback=function(v) S.jumpPower=v end})
    m:AddSlider({Name="重力（越小越飘）",Min=0.1,Max=3,Default=1,Increment=0.1,Callback=function(v) S.gravity=v end})
    m:AddSlider({Name="相机视距",Min=20,Max=1000,Default=math.clamp(lp.CameraMaxZoomDistance or 128,20,1000),Increment=4,Callback=function(v) S.camDist=v; pcall(function() lp.CameraMaxZoomDistance=v end) end})
    m:AddParagraph("自动行为","")
    m:AddToggle({Name="自动前进（朝镜头方向）",Default=false,Callback=function(v) S.autoWalk=v end})
    m:AddToggle({Name="自动跳跃",Default=false,Callback=function(v) S.autoJump=v end})
    m:AddToggle({Name="自动旋转视角",Default=false,Callback=function(v) S.autoSpin=v; X.setAutoSpin(v) end})
    m:AddButton({Name="恢复默认移动",Callback=function()
        S.moveMod=false
        S.walkSpeed,S.flySpeed,S.jumpPower,S.gravity=16,60,50,1
        local h=hum(); if h then pcall(function() h.WalkSpeed=16;h.JumpPower=50;h.UseJumpPower=true;h.GravityScale=1 end) end
        notify("移动","已恢复默认")
    end})

    -- ========== 视觉 / ESP / 自瞄 ==========
    local vis=tab(" 视觉/自瞄")
    vis:AddParagraph("通用推荐（外用成熟，兼容性更好）","")
    vis:AddButton({Name="透视（外用）",Callback=function() load("https://pastefy.app/LE2hzECZ/raw") end})
    vis:AddButton({Name="圈圈自瞄（外用可调）",Callback=function() load("https://pastefy.app/YnfF3sje/raw") end})
    vis:AddButton({Name="高级静默自瞄（夜脚本同款·FOV环+追踪线+头顶信息+命中音效）",Callback=function() load("https://raw.githubusercontent.com/Pixeluted/adoniscries/main/Source.lua") end})
    vis:AddButton({Name="玩家列表+血量条（外用）",Callback=function() load("https://pastebin.com/raw/G2zb992X") end})
    vis:AddParagraph("内置 ESP（离线可用，本地视觉必生效）","")
    vis:AddToggle({Name="开启 ESP",Default=false,Callback=function(v) S.esp=v; if not v then clearAllEsp() end end})
    vis:AddToggle({Name="发光描边 Chams",Default=false,Callback=function(v) S.espChams=v end})
    vis:AddToggle({Name="方框 ESP（2D Box）",Default=false,Callback=function(v) S.espBox=v end})
    vis:AddToggle({Name="射线 Tracers",Default=false,Callback=function(v) S.espTracers=v end})
    vis:AddToggle({Name="显示名字",Default=true,Callback=function(v) S.espName=v end})
    vis:AddToggle({Name="显示距离",Default=true,Callback=function(v) S.espDist=v end})
    vis:AddToggle({Name="显示血量",Default=true,Callback=function(v) S.espHealth=v end})
    vis:AddToggle({Name="显示武器",Default=false,Callback=function(v) S.espWeapon=v end})
    vis:AddToggle({Name="忽略队友（需同队）",Default=false,Callback=function(v) S.aimTeam=v end})
    vis:AddParagraph("自瞄 Aimbot","按 FOV 自动锁定最近敌人")
    vis:AddToggle({Name="开启自瞄",Default=false,Callback=function(v) S.aimbot=v end})
    vis:AddToggle({Name="自瞄穿墙",Default=true,Callback=function(v) S.aimWall=v end})
    vis:AddToggle({Name="自瞄瞬锁（关=平滑）",Default=false,Callback=function(v) S.aimSnap=v end})
    vis:AddDropdown({Name="瞄准部位",Options={"头部","躯干","身体中心"},Default="头部",Callback=function(v) S.aimPart=v end})
    vis:AddSlider({Name="自瞄 FOV 范围",Min=20,Max=600,Default=120,Increment=10,Callback=function(v) S.aimFOV=v end})
    vis:AddSlider({Name="自瞄强度（越大越快）",Min=5,Max=100,Default=35,Increment=5,Callback=function(v) S.aimSmooth=v/100 end})
    vis:AddDropdown({Name="选敌模式",Options={"最近","血量最低","血量最高"},Default="最近",Callback=function(v) S.aimMode=v end})
    vis:AddSlider({Name="预判系数（打移动目标）",Min=0,Max=30,Default=0,Increment=1,Callback=function(v) S.aimPrediction=v/10 end})
    vis:AddParagraph("画面","")
    vis:AddToggle({Name="夜视",Default=false,Callback=function(v) S.nightVision=v; if v then Lighting.Ambient=Color3.new(1,1,1);Lighting.Brightness=2;Lighting.ClockTime=14;Lighting.FogEnd=1e5 else Lighting.Ambient=oldLight.Ambient;Lighting.Brightness=oldLight.Brightness;Lighting.ClockTime=oldLight.ClockTime;Lighting.FogEnd=oldLight.FogEnd end end})
    vis:AddToggle({Name="全亮 FullBright",Default=false,Callback=function(v) S.fullBright=v; setFullBright(v) end})
    vis:AddToggle({Name="水印 FPS",Default=true,Callback=function(v) S.watermark=v; wmGui.Enabled=v end})
    vis:AddButton({Name="正午",Callback=function() Lighting.ClockTime=14 end})
    vis:AddButton({Name="午夜",Callback=function() Lighting.ClockTime=0 end})
    vis:AddButton({Name="极致画质光影",Callback=function() X.setGraphics("极致") end})
    vis:AddButton({Name="流畅画质（提帧）",Callback=function() X.setGraphics("流畅") end})
    vis:AddTextbox({Name="天空盒贴图ID",Default="",TextDisappear=true,Callback=function(v) local n=tostring(v):gsub("%D",""); if n~="" then setSky(n) end end})
    vis:AddButton({Name="恢复默认天空",Callback=function() local s=Lighting:FindFirstChildOfClass("Sky"); if s then s:Destroy() end end})
    vis:AddTextbox({Name="全图替换贴图ID（材质包）",Default="",TextDisappear=true,Callback=function(v) local n=tostring(v):gsub("%D",""); if n~="" then paintTexture(n) end end})
    vis:AddButton({Name="移除全图贴图",Callback=function() removeTextures() end})
    vis:AddParagraph("高级 ESP","")
    vis:AddToggle({Name="骨骼透视（骨架线）",Default=false,Callback=function(v) S.espSkeleton=v; if not v then X.clearSkel() end end})
    vis:AddToggle({Name="头部圆圈",Default=false,Callback=function(v) S.espHeadCircle=v; if not v then X.clearSkel() end end})
    vis:AddToggle({Name="血条（方框侧）",Default=false,Callback=function(v) S.espHealthBar=v; if not v then X.clearSkel() end end})
    vis:AddToggle({Name="Xray 强制可见",Default=false,Callback=function(v) S.xray=v end})
    vis:AddToggle({Name="描边霓虹色",Default=false,Callback=function(v) S.chamsNeon=v end})
    vis:AddSlider({Name="ESP 显示距离",Min=100,Max=5000,Default=2000,Increment=100,Callback=function(v) S.espMaxDist=v end})
    vis:AddParagraph("环境","")
    vis:AddToggle({Name="去除迷雾",Default=false,Callback=function(v) S.noFog=v; if not v then Lighting.FogEnd=oldLight.FogEnd;Lighting.FogStart=oldLight.FogStart or 0 end end})
    vis:AddToggle({Name="透明水（看清水底）",Default=false,Callback=function(v) S.removeWater=v; if not v then Workspace.Terrain.WaterTransparency=0 end end})
    vis:AddToggle({Name="高亮可拾取物品",Default=false,Callback=function(v) S.hlItems=v; X.highlightItems(v) end})
    vis:AddSlider({Name="视野 FOV",Min=30,Max=120,Default=70,Increment=1,Callback=function(v) pcall(function() cam.FieldOfView=v end) end})
    vis:AddToggle({Name="全屏准星",Default=false,Callback=function(v) X.setCrosshair(v) end})
    vis:AddDropdown({Name="相机模式",Options={"默认","俯视","监视目标","环绕"},Default="默认",Callback=function(v)
        if v=="默认" then X.setCamMode("默认")
        elseif v=="俯视" then X.setCamMode("俯视")
        elseif v=="监视目标" then X.setCamMode("监视")
        elseif v=="环绕" then X.setCamMode("环绕") end
    end})
    vis:AddToggle({Name="雷达小地图",Default=false,Callback=function(v) S.radar=v end})
    vis:AddToggle({Name="坐标/速度 HUD",Default=false,Callback=function(v) S.hud=v end})
    vis:AddDropdown({Name="屏幕特效",Options={"无","模糊","黑白","中毒","血腥","阳光","暗角"},Default="无",Callback=function(v) X.screenEffect(v) end})

    -- ========== 世界 / 建造 ==========
    local wd=tab(" 世界/建造")
    wd:AddParagraph("移动走位","")
    wd:AddButton({Name="冲刺（向前猛冲）",Callback=function() X.dash() end})
    wd:AddToggle({Name="二段跳",Default=false,Callback=function(v) S.doubleJump=v end})
    wd:AddToggle({Name="空中桥梁（脚下生成）",Default=false,Callback=function(v) S.bridge=v; if not v then X.clearBridge() end end})
    wd:AddParagraph("传送点","")
    wd:AddButton({Name="保存当前位置",Callback=function() X.saveWaypoint("家") end})
    wd:AddButton({Name="回到保存位置",Callback=function() X.gotoWaypoint("家") end})
    wd:AddButton({Name="查看已存位置",Callback=function() notify("传送点",X.listWaypoints(),4) end})
    wd:AddButton({Name="保存位置1",Callback=function() X.saveWp(1) end})
    wd:AddButton({Name="传送到位置1",Callback=function() X.gotoWp(1) end})
    wd:AddButton({Name="保存位置2",Callback=function() X.saveWp(2) end})
    wd:AddButton({Name="传送到位置2",Callback=function() X.gotoWp(2) end})
    wd:AddButton({Name="保存位置3",Callback=function() X.saveWp(3) end})
    wd:AddButton({Name="传送到位置3",Callback=function() X.gotoWp(3) end})
    wd:AddTextbox({Name="传送到坐标 x,y,z",Default="0,50,0",TextDisappear=false,Callback=function(v)
        local x,y,z=tostring(v):match("(-?[%d%.]+)%s*,%s*(-?[%d%.]+)%s*,%s*(-?[%d%.]+)")
        if x then X.teleportToCoords(x,y,z) else notify("坐标","格式：x,y,z") end
    end})
    wd:AddParagraph("建造 / 零件（准星对准）","")
    wd:AddToggle({Name="重力枪（吸走对准零件）",Default=false,Callback=function(v) S.gravGun=v end})
    wd:AddButton({Name="删除对准的零件",Callback=function() X.deleteAimedPart() end})
    wd:AddButton({Name="锚定对准零件",Callback=function() X.anchorAimedPart(true) end})
    wd:AddButton({Name="解除锚定",Callback=function() X.anchorAimedPart(false) end})
    wd:AddButton({Name="建筑工具（锤/克隆/抓）",Callback=function() giveBins() end})
    wd:AddToggle({Name="降落伞（下落减速）",Default=false,Callback=function(v) S.parachute=v end})
    wd:AddToggle({Name="喷气背包（持续上升）",Default=false,Callback=function(v) S.jetpack=v; X.setJetpack(v) end})
    wd:AddParagraph("生成 / 复制（准星位置）","")
    wd:AddButton({Name="生成方块",Callback=function() X.spawnPart("方块") end})
    wd:AddButton({Name="生成球",Callback=function() X.spawnPart("球") end})
    wd:AddButton({Name="生成大板",Callback=function() X.spawnPart("板") end})
    wd:AddButton({Name="生成台阶",Callback=function() X.spawnPart("梯") end})
    wd:AddButton({Name="复制对准零件",Callback=function() X.cloneAimedPart() end})
    wd:AddButton({Name="零件跟随自己",Callback=function() X.attachFollowPart() end})
    wd:AddButton({Name="取消跟随",Callback=function() X.clearFollow() end})
    wd:AddParagraph("环境 / 时间（本地视觉）","")
    wd:AddButton({Name="白天",Callback=function() X.setTime("白天") end})
    wd:AddButton({Name="夜晚",Callback=function() X.setTime("夜晚") end})
    wd:AddButton({Name="黄昏",Callback=function() X.setTime("黄昏") end})
    wd:AddButton({Name="午夜",Callback=function() X.setTime("午夜") end})
    wd:AddButton({Name="⏱ 时间快速流逝",Callback=function() X.setTime("流逝") end})
    wd:AddToggle({Name="清除雨雾/云层",Default=false,Callback=function(v) X.setWeather(v) end})

    -- ========== 战斗 ==========
    local cb=tab(" 战斗")
    cb:AddParagraph("以下为 FE 游戏，多数仅本地/部分有效","")
    cb:AddToggle({Name="自动连点（准星处）",Default=false,Callback=function(v) S.autoClick=v; X.setAutoClick(v) end})
    cb:AddSlider({Name="连点速度（次/秒）",Min=2,Max=30,Default=8,Increment=1,Callback=function(v) S.clickRate=v end})
    cb:AddToggle({Name="攻击距离扩大（本地）",Default=false,Callback=function(v) S.reach=v; X.setReach(v) end})
    cb:AddSlider({Name="攻击距离",Min=2,Max=30,Default=12,Increment=1,Callback=function(v) S.reachDist=v end})

    -- ========== 玩家 ==========
    local pl=tab(" 玩家")
    local ddTarget=pl:AddDropdown({Name="选择目标玩家",Options=names(),Default="无",Callback=function(v) S.target=v end})
    pl:AddButton({Name="刷新玩家列表",Callback=function() ddTarget:Refresh(names(),true); notify("玩家","列表已刷新") end})
    pl:AddButton({Name="查看目标详细信息",Callback=function() local t=getTarget(); X.playerInfo(t) end})
    pl:AddButton({Name="复制目标外观形象",Callback=function() local t=getTarget(); if t then X.copyAppearance(t) else notify("形象","请选择目标") end end})
    pl:AddParagraph("传送（移动自己通常有效）","")
    pl:AddButton({Name="传送到目标",Callback=function() local t=getTarget(); if t and tpTo(t) then notify("传送","已到 "..t.Name) else notify("传送","请选择有效目标") end end})
    pl:AddButton({Name="循环传送（跟随）",Default=false,Callback=function() S.loopTp=not S.loopTp; notify("跟随",S.loopTp and "开启" or "关闭") end})
    pl:AddButton({Name="把目标传过来(FE可能无效)",Callback=function() local t=getTarget(); if t then local ok=bring(t); notify("传送",ok and "已尝试拉取" or "该游戏不支持(FE)") end end})
    pl:AddButton({Name="循环把玩家传过来(FE)",Callback=function() S.loopBring=not S.loopBring; notify("循环拉人",S.loopBring and "开启" or "关闭") end})
    pl:AddButton({Name="吸取目标(FE可能无效)",Callback=function()
        local t=getTarget(); if not t then notify("吸取","请选择目标"); return end
        S.pull=not S.pull
        if S.pull then notify("吸取","开始吸取 "..t.Name)
            spawn(function() while S.pull and t.Character do local mr,tr=root(),pr(t); if mr and tr then pcall(function() tr.AssemblyLinearVelocity=(mr.Position-tr.Position).Unit*120 end) end task.wait(0.08) end end)
        end
    end})
    pl:AddParagraph("自身状态","")
    pl:AddToggle({Name="隐身",Default=false,Callback=function(v) S.invis=v; local c=char() for _,x in ipairs(c:GetChildren()) do if x:IsA("BasePart") then x.Transparency=v and 1 or 0 elseif x:IsA("Accessory") then local h=x:FindFirstChild("Handle"); if h then h.Transparency=v and 1 or 0 end end end end})
    pl:AddToggle({Name="无敌",Default=false,Callback=function(v) S.god=v; local h=hum(); if h then h.MaxHealth=v and math.huge or S.maxHp; h.Health=h.MaxHealth end end})
    pl:AddSlider({Name="最大生命值",Min=100,Max=100000,Default=100,Increment=100,Callback=function(v) S.maxHp=v; local h=hum(); if h and not S.god then h.MaxHealth=v end end})
    pl:AddToggle({Name="假死（布娃娃）",Default=false,Callback=function(v) S.ragdoll=v end})
    pl:AddToggle({Name="Hitbox 扩大",Default=false,Callback=function(v)
        S.hitbox=v; local r=root(); if not r then return end
        if v then r:SetAttribute("XuHB",true); r.Size=Vector3.new(8,8,8); r.Transparency=0.7; r.CanCollide=false
        else r:SetAttribute("XuHB",false); r.Size=Vector3.new(2,2,1); r.Transparency=0; r.CanCollide=true end
    end})
    pl:AddToggle({Name="防甩飞",Default=false,Callback=function(v) S.antiFling=v end})
    pl:AddToggle({Name="超级防甩（限速不卡移动）",Default=false,Callback=function(v) S.superProtect=v end})
    pl:AddToggle({Name="反虚空（掉出地图拉回）",Default=false,Callback=function(v) S.antiVoid=v; if v then local r=root(); if r then X.safePos=CFrame.new(r.Position) end end end})
    pl:AddToggle({Name="人物旋转",Default=false,Callback=function(v) S.spin=v end})
    pl:AddSlider({Name="体型缩放（仅R15）",Min=0.3,Max=5,Default=1,Increment=0.1,Callback=function(v) S.bodyScale=v; scaleBody(v) end})
    pl:AddToggle({Name="自由视角（单指拖动）",Default=false,Callback=function(v)
        S.freeCam=v
        if not v and oldCam then cam.CameraType=oldCam; oldCam=nil end
    end})
    pl:AddParagraph("甩飞 / 对全体玩家","")
    pl:AddButton({Name="甩飞（推荐·皮甩飞，外用成熟版）",Callback=function()
        load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/%E7%9A%AE%E7%94%A9%E9%A3%9E.lua")
    end})
    pl:AddButton({Name="简易甩飞全部（FE可能无效）",Callback=function() local n=flingAll(220,320); notify("甩飞","已尝试 "..n.." 人") end})
    pl:AddButton({Name="简易旋转甩飞（FE可能无效）",Callback=function() for _,p in ipairs(Players:GetPlayers()) do if p~=lp then local tr=pr(p) if tr then pcall(function() tr.AssemblyAngularVelocity=Vector3.new(0,40,0); tr.AssemblyLinearVelocity=Vector3.new(0,260,0) end) end end end end})
    pl:AddButton({Name="核弹（炸飞+特效）",Callback=function() nuke() end})
    pl:AddButton({Name="自己飞天",Callback=function() local r=root(); if r then spawn(function() for _=1,20 do if r.Parent then r.AssemblyLinearVelocity=Vector3.new(r.AssemblyLinearVelocity.X,230,r.AssemblyLinearVelocity.Z) end task.wait(0.05) end end) end end})
    pl:AddButton({Name="自己螺旋上天",Callback=function() local r=root(); if r then local av=new("BodyAngularVelocity",{MaxTorque=Vector3.new(1e5,1e5,1e5),AngularVelocity=Vector3.new(0,30,0)},r) spawn(function() for _=1,40 do if r.Parent then r.AssemblyLinearVelocity=Vector3.new(0,130,0) end task.wait(0.1) end av:Destroy() end) end end})
    pl:AddButton({Name="自杀",Callback=function() local h=hum(); if h then h.Health=0 end end})
    pl:AddButton({Name="死亡笔记（对目标，FE多数无效）",Callback=function() local t=getTarget(); X.deathNote(t) end})
    pl:AddButton({Name="立即重生",Callback=function() pcall(function() lp:LoadCharacter() end) end})
    pl:AddParagraph("光效装饰（本地视觉）","")
    pl:AddToggle({Name="自身拖尾",Default=false,Callback=function(v) X.setTrail(v) end})
    pl:AddToggle({Name="自身彩虹变色",Default=false,Callback=function(v) S.rainbow=v; if not v then X.resetAllVisual() end end})
    pl:AddToggle({Name="脚下光环",Default=false,Callback=function(v) S.aura=v; X.setAura(v) end})
    pl:AddToggle({Name="全体头顶火花",Default=false,Callback=function(v) X.setSparkles(v) end})
    pl:AddToggle({Name="自身冒烟",Default=false,Callback=function(v) X.setSmoke(v) end})
    pl:AddToggle({Name="全体发光",Default=false,Callback=function(v) X.setAllGlow(v) end})
    pl:AddToggle({Name="全体透明（仅自己可见）",Default=false,Callback=function(v) X.setAllInvis(v) end})
    pl:AddButton({Name="全体染成红色",Callback=function() X.setAllColor(Color3.fromRGB(255,60,60)) end})
    pl:AddButton({Name="全体染成蓝色",Callback=function() X.setAllColor(Color3.fromRGB(60,120,255)) end})
    pl:AddButton({Name="恢复全体外观",Callback=function() X.resetAllVisual() end})

    -- ========== 恶搞 ==========
    local fn=tab(" 恶搞")
    fn:AddParagraph("动画恶搞（输入动画ID播放）","")
    fn:AddTextbox({Name="动画ID（数字）",Default="",TextDisappear=false,Callback=function(v) S.animId=tostring(v):gsub("%D","") end})
    fn:AddButton({Name="▶ 播放输入的动画",Callback=function() if S.animId~="" then playAnim(S.animId,1); notify("动画","已播放") else notify("动画","请先输入ID") end end})
    fn:AddButton({Name="⏩ 动画加速2倍",Callback=function() if S.animId~="" then playAnim(S.animId,2) end end})
    fn:AddButton({Name="动画慢放0.5倍",Callback=function() if S.animId~="" then playAnim(S.animId,0.5) end end})
    fn:AddParagraph("聊天","")
    fn:AddTextbox({Name="聊天内容",Default="徐脚本永不停更",TextDisappear=false,Callback=function(v) S.spamText=tostring(v) end})
    fn:AddButton({Name="发送一条",Callback=function() chat(S.spamText) end})
    fn:AddToggle({Name="聊天刷屏（谨慎）",Default=false,Callback=function(v)
        S.chatSpam=v
        if v then spawn(function() while S.chatSpam do chat(S.spamText); task.wait(2) end end) end
    end})
    fn:AddParagraph("假延迟 / 恶搞物理","")
    fn:AddToggle({Name="假延迟（卡顿假象）",Default=false,Callback=function(v) S.fakeLag=v end})
    fn:AddButton({Name="前后空翻",Callback=function() local r=root(); if r then local av=new("BodyAngularVelocity",{MaxTorque=Vector3.new(1e5,1e5,1e5),AngularVelocity=Vector3.new(25,0,0)},r) task.delay(1.2,function() av:Destroy() end) end end})
    fn:AddButton({Name="巨人（体型x3 R15）",Callback=function() scaleBody(3) end})
    fn:AddButton({Name="迷你（体型x0.4 R15）",Callback=function() scaleBody(0.4) end})
    fn:AddButton({Name="恢复正常体型",Callback=function() scaleBody(1) end})
    fn:AddParagraph("本地特效（仅自己可见）","")
    fn:AddButton({Name="头顶光球",Callback=function() local hd=head(); if hd then local e=new("PointLight",{Brightness=4,Range=24,Color=Color3.fromRGB(150,200,255)},hd); task.delay(5,function() e:Destroy() end) end end})
    fn:AddButton({Name="脚下烟花",Callback=function() local r=root(); if r then for _=1,6 do local ex=new("Explosion",{BlastPressure=0,BlastRadius=6,Position=r.Position+Vector3.new(math.random(-8,8),2,math.random(-8,8))},Workspace) Debris:AddItem(ex,1.5) task.wait(0.18) end end end})
    fn:AddButton({Name="彩虹角色（循环变色）",Callback=function() spawn(function() for _=1,30 do local c=char() for _,p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.Color=Color3.fromHSV((tick_()%3)/3,1,1) end end task.wait(0.1) end end) end})
    fn:AddToggle({Name="死亡声音（融合自羽脚本）",Default=false,Callback=function(v)
        S.deathSnd=v
        local c=char(); local hd=c and c:FindFirstChildOfClass("Humanoid")
        if hd then hd.Died.SoundId = v and "rbxassetid://8491769438" or "" end
    end})
    fn:AddParagraph("身体恶搞","")
    fn:AddToggle({Name="大头",Default=false,Callback=function(v) S.bigHead=v; X.setBigHead(v) end})
    fn:AddToggle({Name="无头（隐身头部）",Default=false,Callback=function(v) S.noHead=v; X.setNoHead(v) end})
    fn:AddToggle({Name="全身着火",Default=false,Callback=function(v) S.fireBody=v; X.setFireBody(v) end})
    fn:AddToggle({Name="迪斯科（循环变色）",Default=false,Callback=function(v) S.disco=v end})
    fn:AddToggle({Name="头顶广告牌",Default=false,Callback=function(v) S.adBoard=v; X.setAdBoard(v) end})
    fn:AddTextbox({Name="广告牌文字",Default="徐脚本永不停更",TextDisappear=false,Callback=function(v) S.adText=tostring(v); if S.adBoard then X.setAdBoard(true) end end})
    fn:AddTextbox({Name="本地假名（头顶显示）",Default="",TextDisappear=true,Callback=function(v) X.setFakeName(tostring(v)) end})
    fn:AddButton({Name="取消假名",Callback=function() X.setFakeName("") end})
    fn:AddParagraph("大招 / 形态","")
    fn:AddButton({Name="黑洞（吸取周围，12秒）",Callback=function() X.setBlackHole(true) end})
    fn:AddToggle({Name="索尼克极速",Default=false,Callback=function(v) X.sonic(v) end})
    fn:AddToggle({Name="百吨王（超重）",Default=false,Callback=function(v) X.heavyweight(v) end})
    fn:AddDropdown({Name="身体材质",Options={"塑料","霓虹","金属","钻石玻璃","草地","砖块","花岗岩","石板","木纹","混凝土","锈金属","冰","大理石","鹅卵石","沙岩","织物","力场","光滑塑料"},Default="塑料",Callback=function(v) X.setBodyMaterial(v) end})
    fn:AddButton({Name="恢复默认材质",Callback=function() X.resetMaterial() end})
    fn:AddParagraph("R15 形态（R6无效）","")
    fn:AddButton({Name="超大头",Callback=function() X.setBodyScaleValue("头部",3) end})
    fn:AddButton({Name="矮胖",Callback=function() X.setBodyScaleValue("身体宽度",2);X.setBodyScaleValue("身体厚度",2);X.setBodyScaleValue("身体高度",0.6) end})
    fn:AddButton({Name="瘦高",Callback=function() X.setBodyScaleValue("身体宽度",0.6);X.setBodyScaleValue("身体厚度",0.6);X.setBodyScaleValue("身体高度",2.2) end})
    fn:AddButton({Name="恢复正常形态",Callback=function() for _,sv in pairs({"头部","身体宽度","身体高度","身体厚度"}) do X.setBodyScaleValue(sv,1) end end})
    fn:AddParagraph("表情动作","")
    fn:AddDropdown({Name="表情/动作",Options={"挥手","跳舞1","跳舞2","欢呼","躺下","坐下","大笑","生气","点头","僵尸走","机器人","街舞","敬礼","哭泣","走路耍帅"},Default="挥手",Callback=function(v) X.playEmote(v) end})
    fn:AddButton({Name="停止表情",Callback=function() X.stopEmote() end})
    fn:AddParagraph("整蛊 / 特效（本地）","")
    fn:AddButton({Name="屏幕震动1秒",Callback=function() X.screenShake(1) end})
    fn:AddButton({Name="假蓝屏整蛊（点屏关闭）",Callback=function() X.fakeBlueScreen(true) end})

    -- ========== 其他功能 ==========
    local ut=tab(" 功能")
    ut:AddToggle({Name="自动互动 ProximityPrompt",Default=false,Callback=function(v) S.autoInteract=v end})
    ut:AddToggle({Name="快速交互（零距离/零等待）",Default=false,Callback=function(v) S.fastInteract=v end})
    ut:AddToggle({Name="快速拾取",Default=false,Callback=function(v) S.fastPickup=v end})
    ut:AddToggle({Name="自动重生（死亡立即复活）",Default=false,Callback=function(v)
        S.autoRespawn=v
        if v then spawn(function() while S.autoRespawn do local h=hum(); if h and h.Health<=0 then pcall(function() lp:LoadCharacter() end) end task.wait(1) end end) end
    end})
    ut:AddToggle({Name="点击传送（点地面传送）",Default=false,Callback=function(v) S.clickTp=v; notify("点击传送",v and "开启：点屏幕地面传送" or "关闭") end})
    ut:AddToggle({Name="自动开门",Default=false,Callback=function(v) S.autoDoor=v end})
    ut:AddToggle({Name="自动拾取金币/道具",Default=false,Callback=function(v) S.autoCollect=v end})
    ut:AddToggle({Name="穿过其他玩家（本地）",Default=false,Callback=function(v) X.setGhostPlayers(v) end})
    ut:AddToggle({Name="实时翻译英文（游戏内文本→中文）",Default=false,Callback=function(v) X.setTranslate(v) end})
    ut:AddDropdown({Name="界面主题",Options={"深空蓝","樱花粉","薄荷绿","紫罗兰","暗夜金"},Default="深空蓝",Callback=function(v) X.applyTheme(v) end})
    ut:AddToggle({Name="定时循环广播（用刷屏文本）",Default=false,Callback=function(v)
        X.setSpamLoop(v, S.spamText~="" and S.spamText or "徐脚本永不停更", S.spamInterval or 3)
    end})
    ut:AddSlider({Name="广播间隔（秒）",Min=1,Max=30,Default=3,Increment=1,Callback=function(v) S.spamInterval=v end})
    ut:AddParagraph("一键配置","")
    ut:AddButton({Name="跑路满配",Callback=function() X.presetRun() end})
    ut:AddButton({Name="战斗满配",Callback=function() X.presetFight() end})
    ut:AddButton({Name="视觉满配",Callback=function() X.presetVisual() end})
    ut:AddButton({Name="一键满配（透视防护HUD）",Callback=function() X.presetAll() end})
    ut:AddButton({Name="传送到最近玩家",Callback=function() X.tpNearest() end})
    ut:AddButton({Name="建筑工具（锤子/克隆/抓取）",Callback=function() giveBins() end})
    ut:AddButton({Name="复制自己用户ID",Callback=function() clip(lp.UserId) end})
    ut:AddButton({Name="复制游戏ID",Callback=function() clip(game.PlaceId) end})
    ut:AddButton({Name="复制游戏链接",Callback=function() clip("https://www.roblox.com/games/"..game.PlaceId) end})
    ut:AddButton({Name="复制目标玩家ID",Callback=function() local t=getTarget(); if t then clip(t.UserId) else notify("复制","请选择目标") end end})
    ut:AddButton({Name="显示背包内容",Callback=function()
        local bp=backpack(); local s={}
        if bp then for _,o in ipairs(bp:GetChildren()) do s[#s+1]=o.Name end end
        notify("背包",#s>0 and table.concat(s,"、") or "空",5)
    end})
    ut:AddParagraph("服务器 / 性能","")
    ut:AddButton({Name="服务器信息",Callback=function() X.serverInfo() end})
    ut:AddButton({Name="重新进入本服",Callback=function() X.rejoinServer() end})
    ut:AddButton({Name="换一个服务器",Callback=function() X.joinOtherServer() end})
    ut:AddButton({Name="找小服（玩家最少·不卡）",Callback=function() X.joinSmallServer() end})
    ut:AddButton({Name="随机服务器",Callback=function() X.joinRandomServer() end})
    ut:AddButton({Name="复制当前坐标",Callback=function()
        local r=root()
        if r then local s=string.format("%.1f, %.1f, %.1f",r.Position.X,r.Position.Y,r.Position.Z)
            if setclipboard then pcall(setclipboard,s) end; notify("坐标",s.." 已复制",4) end
    end})
    ut:AddButton({Name="复制服务器 JobId",Callback=function()
        local j=tostring(game.JobId~="" and game.JobId or "本地/无JobId")
        if setclipboard then pcall(setclipboard,j) end; notify("服务器",j,4)
    end})
    ut:AddButton({Name="复制游戏 PlaceId",Callback=function()
        local s=tostring(game.PlaceId)
        if setclipboard then pcall(setclipboard,s) end; notify("游戏",s,4)
    end})
    ut:AddButton({Name="FPS 提升（关特效清内存）",Callback=function() X.boostFps() end})

    -- ========== 音乐 ==========
    local mu=tab(" 音乐")
    local function music(id)
        for _,x in ipairs(Workspace:GetChildren()) do if x.Name=="XuMusic" then x:Destroy() end end
        local snd=new("Sound",{Name="XuMusic",SoundId="rbxassetid://"..id,Volume=1,Looped=true},Workspace); snd:Play(); notify("音乐","正在播放")
    end
    mu:AddButton({Name="义勇军进行曲",Callback=function() music(1845918434) end})
    mu:AddButton({Name="防空警报",Callback=function() music(792323017) end})
    mu:AddParagraph("融合自羽脚本的独家音效（本地播放）","")
    mu:AddButton({Name="彩虹瀑布",Callback=function() music(1837879082) end})
    mu:AddButton({Name="baller",Callback=function() music(13530438299) end})
    mu:AddButton({Name="疾风行动",Callback=function() music(1842559618) end})
    mu:AddButton({Name="身临其境",Callback=function() music(9048378262) end})
    mu:AddTextbox({Name="自定义音乐ID",Default="",TextDisappear=true,Callback=function(v) local n=tostring(v):gsub("%D",""); if n~="" then music(n) end end})
    mu:AddButton({Name="⏹ 停止音乐",Callback=function() for _,x in ipairs(Workspace:GetChildren()) do if x.Name=="XuMusic" then x:Destroy() end end end})
    mu:AddToggle({Name="全局静音（屏蔽游戏声音）",Default=false,Callback=function(v) S.globalMute=v; X.setGlobalMute(v) end})
    mu:AddButton({Name="停止所有声音",Callback=function() X.stopAllSounds() end})

    -- ===== 延迟加载：本地脚本库赋值 + 次要标签（异步创建，不阻塞启动）=====
    task.defer(function()
-- ===== 本地脚本库（融合自脚本大全·明文可用）=====
    -- 本地脚本库已剥离为远程按需加载（减小主脚本体积，启动更快）
    X.slibUrl = X.slibUrl or "https://api.rubis.app/v2/scrap/f1j0IW9wdqpQXb31/raw" -- 脚本库地址（用户上传脚本库后填）    -- ========== 游戏专属（外部，按游戏） ==========
    local gt=tab(" 游戏专属")
    gt:AddParagraph("以下为对应游戏的专属脚本（外部加载）","请在对应游戏里使用")
    local function gbtn(name,url) gt:AddButton({Name=name,Callback=function() load(url) end}) end
    gbtn(" 速度传奇","https://raw.githubusercontent.com/boyscp/scriscriptsc/main/bbn.lua")
    gbtn(" Evade 躲避","https://raw.githubusercontent.com/Babyhamsta/RBLX_Scripts/main/Evade/main.lua")
    gbtn(" 刀剑战士","https://gist.githubusercontent.com/blox-hub-roblox/021bad62bbc6a0adc4ba4e625f9ad7df/raw/c89af6e1acf587d09e4ce4bc7510e7100e0c0065/swordWarrior.lua")
    gbtn(" JOJO 替身觉醒","https://raw.githubusercontent.com/Bebo-Mods/BeboScripts/main/StandAwekening.lua")
    gbtn(" 彩虹朋友2","https://raw.githubusercontent.com/2dgeneralspam1/scripts-and-stuff/master/scripts/LoadstringUjHI6RQpz2o8")

    -- ========== 外部合集 ==========
    local ex=tab(" 外部合集")
    ex:AddParagraph("通用工具（链接已实测）","")
    local function ebtn(name,arg) ex:AddButton({Name=name,Callback=function()
        if type(arg)=="function" then pcall(arg) elseif type(arg)=="string" then load(arg) end end}) end
    ex:AddParagraph(" 通用神器（外用成熟版，链接已实测）","大部分人外用的主流脚本，比自研通用")
    ebtn(" 飞行 FlyGuiV3","https://raw.githubusercontent.com/XNEOFF/FlyGuiV3/main/FlyGuiV3.txt")
    ebtn(" 皮甩飞（topit）","https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/%E7%9A%AE%E7%94%A9%E9%A3%9E.lua")
    ebtn(" Infinite Yield 万能管理","https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source")
    ebtn(" Dex 资源浏览器","https://raw.githubusercontent.com/renlua/Script-Tutorial/refs/heads/main/dex.lua")
    ebtn(" 透视（外用）","https://pastefy.app/LE2hzECZ/raw")
    ebtn(" 圈圈自瞄（可调）","https://pastefy.app/YnfF3sje/raw")
    ebtn(" 踏空行走 Float","https://raw.githubusercontent.com/GhostPlayer352/Test4/main/Float")
    ebtn(" 动画 Hub","https://raw.githubusercontent.com/GamingScripter/Animation-Hub/main/Animation%20Gui")
    ebtn(" 传送 GUI（传玩家）","https://raw.githubusercontent.com/Infinity2346/Tect-Menu/main/Teleport%20Gui.lua")
    ebtn(" BTools 建造","https://cdn.wearedevs.net/scripts/BTools.txt")
    ebtn(" 玩家列表+血量条","https://pastebin.com/raw/G2zb992X")
    ex:AddParagraph(" 融合自羽脚本（外用，已实测）","")
    ebtn(" 改fps（FPS-X）","https://raw.githubusercontent.com/gclich/FPS-X-GUI/main/FPS_X.lua")
    ebtn(" fps显示","https://pastefy.app/d9j82YJr/raw")
    ebtn(" 解帧 FpsBoost","https://scriptblox.com/raw/Universal-Script-FpsBoost-9260")
    ebtn(" 方向固定图标","https://pastefy.app/6ElVzqf2/raw")
    ebtn(" 小羊点击传送","https://pastefy.app/40msoRYd/raw")
    ebtn(" 撸官 r15","https://pastefy.app/YZoglOyJ/raw")
    ebtn(" 撸官 r6","https://pastefy.app/wa3v2Vgm/raw")
    ebtn(" 分身（FE）","https://raw.githubusercontent.com/0Ben1/fe/main/obf_11l7Y131YqJjZ31QmV5L8pI23V02b3191sEg26E75472Wl78Vi8870jRv5txZyL1.lua.txt")
    ebtn(" 旋转甩飞（FE）","https://raw.githubusercontent.com/dingding123hhh/tt/main/%E6%97%8B%E8%BD%AC.lua")
    ebtn(" 防20分钟踢","https://pastefy.app/6QUXuVkW/raw")
    ex:AddParagraph(" 融合自Fin Hub（外用，已实测）","")
    ebtn(" 无头断腿美化（Headless+korbx）","https://rawscripts.net/raw/Universal-Script-Permanent-Headless-And-korblox-Script-4140")
    ebtn(" 全图甩飞","https://pastebin.com/raw/9fFu43FF")
    ebtn(" 碰到就飞","https://pastebin.com/raw/zqyDSUWX")
    ebtn(" FlingGUI 甩飞","https://raw.githubusercontent.com/0Ben1/fe./main/Fling%20GUI")
    ebtn(" 防挂机V2","https://pastefy.ga/V75mqzaz/raw")
    ex:AddParagraph("其他内置 / 工具","")
    ebtn(" 画质增强","https://raw.githubusercontent.com/MZEEN2424/Graphics/main/Graphics.xml")
    ebtn(" 万能工具挂/画质（内置）",function() pcall(runToolHang) end)
    ebtn("⌨ 手机虚拟键盘","https://raw.githubusercontent.com/advxzivhsjjdhxhsidifvsh/mobkeyboard/main/main.txt")
    ebtn(" 甩飞工具","https://raw.githubusercontent.com/0Ben1/fe/main/obf_rf6iQURzu1fqrytcnLBAvW34C9N55kS9g9G3CKz086rC47M6632sEd4ZZYB0AYgV.lua.txt")
    ebtn(" 吸取全部玩家（内置）",function() pcall(runAbsorb) end)
    ebtn(" 浮空工具","https://raw.githubusercontent.com/GhostPlayer352/Test4/main/Float")
    ebtn(" FE 动作菜单","https://pastebin.com/raw/zXk4Rq2r")
    ebtn(" FE 抓取工具（内置）",function() pcall(runFEGrab) end)
    ebtn(" F3X 建造工具（内置）",function() pcall(runF3X) end)
    ebtn(" 变形工具1","https://pastebin.com/raw/xHxGDp51")
    ebtn(" 变形工具2","https://pastebin.com/raw/u5B1UjGv")
    ebtn(" Zeerox Hub","https://raw.githubusercontent.com/RunDTM/ZeeroxHub/main/Loader.lua")
    ebtn(" 通用合集（内置）",function() pcall(runMisc) end)

    -- ===== 本地脚本库（内嵌明文脚本，点按钮加载）=====
    local slib=tab(" 本地脚本库")
    slib:AddParagraph("11个明文脚本已剥离为远程加载","点下方按钮按需加载，不占用启动时间")
    slib:AddButton({Name="加载本地脚本库（11个脚本）",Callback=function()
        notify("脚本库","正在加载...","")
        local ok,err=pcall(function()
            local src=game:HttpGet(X.slibUrl)
            local fn=loadstring(src)
            if fn then fn() end
        end)
        if ok then notify("脚本库","加载完成") else notify("脚本库","加载失败: "..tostring(err):sub(1,60)) end
    end})
    -- ===== 脚本中心（缝合自 AF Hub 实测脚本表）=====
    local sclib=tab(" 脚本中心")
    sclib:AddLabel("══════ 脚本中心1 · 34个 ══════")
    sclib:AddButton({Name="AFHub脚本（新windui）",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E7%A7%8B%E8%BE%9E%E8%84%9A%E6%9C%AC%E6%9C%80%E6%96%B04.0%E8%84%9A%E6%9C%AC") end})
    sclib:AddButton({Name="秋容脚本复刻版",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E7%A7%8B%E5%AE%B9%E8%84%9A%E6%9C%AC%E5%A4%8D%E5%88%BB%E7%89%88") end})
    sclib:AddButton({Name="叶脚本",Callback=function() load("https://raw.githubusercontent.com/roblox-ye/QQ515966991/refs/heads/main/ROBLOX-CNVIP-XIAOYE.lua") end})
    sclib:AddButton({Name="xk脚本",Callback=function() load("https://github.com/devslopo/DVES/raw/main/XK%20Hub") end})
    sclib:AddButton({Name="皮脚本",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/QQ1002100032-Roblox-Pi-script.lua") end})
    sclib:AddButton({Name="落叶脚本",Callback=function() load("https://raw.githubusercontent.com/krlpl/Deciduous-center-LS/main/%E8%90%BD%E5%8F%B6%E4%B8%AD%E5%BF%83%E6%B7%B7%E6%B7%86.txt") end})
    sclib:AddButton({Name="Rb脚本中心＿汉化中心",Callback=function() load("https://api.luarmor.net/files/v3/loaders/4fe525637e43a1be8cb0cdf902d107c2.lua") end})
    sclib:AddButton({Name="NOL免费版",Callback=function() load("https://raw.githubusercontent.com/Syndromehsh/BETA2/refs/heads/main/NOL") end})
    sclib:AddButton({Name="Rb脚本中心",Callback=function() load("https://raw.githubusercontent.com/Yungengxin/roblox/refs/heads/main/Rb-Hub") end})
    sclib:AddButton({Name="sa脚本",Callback=function() load("https://raw.githubusercontent.com/Bebo-Mods/BeboScripts/main/StandAwekening.lua") end})
    sclib:AddButton({Name="霖溺通用",Callback=function() load("https://raw.githubusercontent.com/ShenJiaoBen/Partial-Server-Ribbon/refs/heads/main/Linni_Universal.txt") end})
    sclib:AddButton({Name="夜脚本",Callback=function() load("https://raw.githubusercontent.com/ylt410/roblox-Script/refs/heads/main/yejiaoben") end})
    sclib:AddButton({Name="黑白脚本",Callback=function() load("https://raw.githubusercontent.com/tfcygvunbind/Apple/main/黑白脚本加载器'))()") end})
    sclib:AddButton({Name="史蒂夫建造脚本",Callback=function() load("https://raw.githubusercontent.com/ian49972/SCRIPTS/refs/heads/main/Steve") end})
    sclib:AddButton({Name="火车头脚本",Callback=function() load("https://raw.githubusercontent.com/giobolqv1/A-Train-by-GioBolqv1-/refs/heads/main/train.lua") end})
    sclib:AddButton({Name="隐身脚本",Callback=function() load("https://rawscripts.net/raw/Universal-Script-Invisible-script-20557") end})
    sclib:AddButton({Name="全能侠脚本脚本",Callback=function() load("https://raw.githubusercontent.com/giobolqvi1/Omni-man-fly-by-GioBolqv1/refs/heads/main/omniman.lua") end})
    sclib:AddButton({Name="通用聊天脚本",Callback=function() load("https://raw.githubusercontent.com/dawwiqingyi/daweiqingyi/refs/heads/main/chat") end})
    sclib:AddButton({Name="99夜脚本可杀队友",Callback=function() load("https://raw.githubusercontent.com/358545698555/roblox-/refs/heads/main/%E5%8F%AF%E6%9D%80%E9%98%9F%E5%8F%8B99%E5%A4%9C") end})
    sclib:AddButton({Name="99夜脚本",Callback=function() load("https://raw.githubusercontent.com/caomod2077/Script/refs/heads/main/FoxnameHub.lua") end})
    sclib:AddButton({Name="99夜脚本2",Callback=function() load("https://pastebin.com/raw/gHQGTNYH") end})
    sclib:AddButton({Name="Fainl99夜",Callback=function() load("https://raw.githubusercontent.com/kyruxv1/final/refs/heads/main/final-99-nitf") end})
    sclib:AddButton({Name="亡命速递英文脚本",Callback=function() load("https://raw.githubusercontent.com/xxdaysheus01/RuneX/refs/heads/main/DeadlyDeliveryScript.lua") end})
    sclib:AddButton({Name="亡命速递",Callback=function() load("https://pandadevelopment.net/virtual/file/c96973c95ae3aaec") end})
    sclib:AddButton({Name="亡命速递（霜溺）",Callback=function() load("https://raw.githubusercontent.com/ShenJiaoBen/ScriptLoader/refs/heads/main/Linni_FreeLoader.lua") end})
    sclib:AddButton({Name="仿红叶脚本汉化",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E4%BB%BF%E7%BA%A2%E5%8F%B6%E8%84%9A%E6%9C%AC%E6%B1%89%E5%8C%96") end})
    sclib:AddButton({Name="红叶脚本",Callback=function() load("https://getnative.cc/script/loader") end})
    sclib:AddButton({Name="速通脚本汉化",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E6%AD%BB%E9%93%81%E8%BD%A8%E6%B1%89%E5%8C%96%E8%84%9A%E6%9C%AC") end})
    sclib:AddButton({Name="死铁轨脚本(好用)",Callback=function() load("https://raw.githubusercontent.com/kiciahook/kiciahook/refs/heads/main/loader.lua") end})
    sclib:AddButton({Name="ringta死铁轨脚本",Callback=function() load("https://raw.githubusercontent.com/erewe23/deadrailsring.github.io/refs/heads/main/ringta.lua") end})
    sclib:AddButton({Name="DM死铁轨脚本",Callback=function() load("https://raw.githubusercontent.com/shenmi9178/Dong-s-script/refs/heads/main/DM%E6%AD%BB%E9%93%81%E8%BD%A8.lua") end})
    sclib:AddButton({Name="死铁轨刷债券脚本",Callback=function() load("https://raw.githubusercontent.com/JsYb666/Item/refs/heads/main/Bond-V6.5") end})
    sclib:AddButton({Name="BHBUO死铁轨刷债券脚本",Callback=function() load("https://raw.githubusercontent.com/jbu7666gvv/BHBUO/refs/heads/main/bondV4.lua") end})
    sclib:AddButton({Name="死铁轨无卡密刷债券脚本",Callback=function() load("https://raw.githubusercontent.com/ArdyBotzz/NatHub/refs/heads/master/NatHub.lua") end})

    sclib:AddLabel("────────── 脚本中心2 ──────────")
    sclib:AddButton({Name="AX-inggame 有芙同享汉化",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/ax%E8%84%9A%E6%9C%AC%E7%A7%8B%E8%BE%9E%E6%B1%89%E5%8C%96") end})
    sclib:AddButton({Name="天使之翼秋辞汉化",Callback=function() load("https://vss.pandauth.com/kv/ee319aed59b889ce") end})
    sclib:AddButton({Name="UWU秋辞汉化",Callback=function() load("https://vss.pandauth.com/kv/d6ae89cb631418cf") end})
    sclib:AddButton({Name="墨水新版Ringta汉化(无卡密)",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/RG%E5%A2%A8%E6%B0%B4%E6%B1%89%E5%8C%96") end})
    sclib:AddButton({Name="HSX墨水游戏脚本汉化",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E9%9C%8D%E5%88%A9%E6%B1%89%E5%8C%96%E5%A2%A8%E6%B0%B4%E6%B8%B8%E6%88%8F") end})
    sclib:AddButton({Name="墨水游戏新版Void虚空脚本",Callback=function() load("https://raw.githubusercontent.com/VapeVoidware/VW-Add/main/inkgame.lua") end})
    sclib:AddButton({Name="doorsDP汉化脚本",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/doors-DP-robot") end})
    sclib:AddButton({Name="doors abysall汉化脚本",Callback=function() load("https://raw.githubusercontent.com/atnew2025/Chinese-scripts/refs/heads/main/Abysallcn-hub") end})
    sclib:AddButton({Name="doors脚本",Callback=function() load("https://raw.githubusercontent.com/bocaj111004/Abysall/refs/heads/main/Loader.luau") end})
    sclib:AddButton({Name="Abysall脚本",Callback=function() load("https://raw.githubusercontent.com/XxwanhexxX/doors-zh/refs/heads/main/Abysall.Hub") end})
    sclib:AddButton({Name="监狱生活汉化",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E7%9B%91%E7%8B%B1%E7%94%9F%E6%B4%BB%E8%84%9A%E6%9C%AC") end})
    sclib:AddButton({Name="战争大亨最强脚本",Callback=function() load("https://raw.githubusercontent.com/MaxPikaa/PureLove/refs/heads/main/520") end})
    sclib:AddButton({Name="战争大亨无卡密高级脚本",Callback=function() load("https://raw.githubusercontent.com/Macintosh1983/ChillHubMain/main/ChillHubOilWarfareTycoon.lua") end})
    sclib:AddButton({Name="被遗弃英文无卡密",Callback=function() load("https://github.com/shenxiuqi974/guesting-but-chinese/releases/download/hushwhw/default.txt") end})
    sclib:AddButton({Name="被遗弃英文无卡密(好用)",Callback=function() load("https://pastebin.com/raw/zH9Extzk") end})
    sclib:AddButton({Name="XA被遗弃脚本(无卡密中文)",Callback=function() load("https://raw.gitcode.com/XiaoYunUwU/XA/raw/main/Loader.lua") end})
    sclib:AddButton({Name="2026最新脚本",Callback=function() load("https://raw.githubusercontent.com/aibabylaugh/catsaken-real-script-not-assets/refs/heads/main/obfuscated-1448974601077002340.lua") end})
    sclib:AddButton({Name="新被遗弃脚本",Callback=function() load("https://api.jnkie.com/api/v1/luascripts/public/d36d2b96db2abcbb0f20b5c556b53cc5260ff74db0f8bfc3bea83eaa1da7947f/download") end})
    sclib:AddButton({Name="NOL被遗弃脚本（英文）",Callback=function() load("https://raw.githubusercontent.com/Syndromehsh/-/refs/heads/ISIS-%E8%A2%AB%E9%81%97%E5%BC%83/%E4%B8%8D%E8%A6%81%E5%91%8A%E8%AF%89%E4%BB%BB%E4%BD%95%E4%BA%BA%E5%93%9F%5B/%E5%B8%8C%E7%9A%AE%E7%AC%91%E8%84%B8%5D") end})
    sclib:AddButton({Name="俄亥俄州KRC脚本",Callback=function() load("https://raw.githubusercontent.com/FakeW0rld/lagct/refs/heads/main/ohio.lua") end})
    sclib:AddButton({Name="俄亥俄州自动捡彩蛋脚本",Callback=function() load("https://pastebin.com/raw/TrPbSbkm") end})
    sclib:AddButton({Name="Rb脚本俄亥俄州",Callback=function() load("https://raw.githubusercontent.com/Yungengxin/roblox/refs/heads/main/RbHub-OHIO") end})
    sclib:AddButton({Name="俄亥俄州脚本",Callback=function() load("https://pastebin.com/raw/GUmp28kq") end})
    sclib:AddButton({Name="通缉",Callback=function() load("https://raw.githubusercontent.com/combatlegnd/combatlegnd/refs/heads/main/NH-Loader") end})
    sclib:AddButton({Name="闪光脚本",Callback=function() load("https://apigetunx.vercel.app/UNX.lua") end})
    sclib:AddButton({Name="闪光脚本(英文)",Callback=function() load("https://raw.githubusercontent.com/Jager-Hub/Scripts/refs/heads/main/loader.lua") end})
    sclib:AddButton({Name="最强战场Phantasm汉化脚本",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/thestongestbattlegrounds-Phantasm-robot") end})
    sclib:AddButton({Name="最坚强的战场脚本2",Callback=function() load("https://raw.githubusercontent.com/ke9460394-dot/ugik/refs/heads/main/phantasm.lua") end})
    sclib:AddButton({Name="最坚强的战场脚本(好用)",Callback=function() load("https://eltonshub-loader.netlify.app/UBG1.lua") end})
    sclib:AddButton({Name="最坚强的战场open脚本",Callback=function() load("https://api.luarmor.net/files/v3/loaders/6f502e252308fb97855295005faa73a0.lua") end})
    sclib:AddButton({Name="偷走脑红KURD汉化脚本",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/Brainrot-KURD-robot") end})
    sclib:AddButton({Name="竞争对手脚本汉化",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/竞争对手汉化脚本") end})
    sclib:AddButton({Name="死亡球Fluxin汉化脚本(要卡密)",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/deathball-Fluxin-robot") end})
    sclib:AddButton({Name="死亡球stark汉化脚本(要卡密)",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/Deathballs-stark-robot") end})

    sclib:AddLabel("────────── 脚本中心3 ──────────")
    sclib:AddButton({Name="监狱人生人机汉化脚本",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/PrisonLife-Serk4rx-robot") end})
    sclib:AddButton({Name="逃脱海啸并带走红Merqur汉化脚本(要卡密)",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/EscapeTsunamiForBrinrots-Merqury-robot") end})
    sclib:AddButton({Name="盲射ToraIsMe汉化脚本",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/blindshot-ToraIsMe-robot") end})
    sclib:AddButton({Name="彩虹朋友二UB汉化脚本(要卡密)",Callback=function() load("https://raw.githubusercontent.com/Clover781/m/refs/heads/main/RainbowFriends-UB-robot") end})
    sclib:AddButton({Name="撕咬之夜",Callback=function() load("https://raw.githubusercontent.com/Youfutongxiang1/Msploit-v2-CN/refs/heads/main/Msploit-v2-CN") end})
    sclib:AddButton({Name="殺脚本撕咬之夜",Callback=function() load("https://raw.githubusercontent.com/FengYu-X/Max/refs/heads/X/BBN.lua") end})
    sclib:AddButton({Name="Ringta撕咬之夜(汉化)",Callback=function() load("https://raw.githubusercontent.com/Youfutongxiang1/RINGTA-BitebyNight-CN/refs/heads/main/RINGTA/Bite%20by%20Night-CN") end})
    sclib:AddButton({Name="撕咬之夜",Callback=function() load("https://raw.githubusercontent.com/YIRDEX/China/refs/heads/main/Cerberus") end})
    sclib:AddButton({Name="死刑脚本(无卡密)",Callback=function() load("https://api.luarmor.net/files/v3/loaders/8c08b8f2252eec7dbb77d253d269bb65.lua") end})
    sclib:AddButton({Name="活了7天刷废料",Callback=function() load("https://raw.githubusercontent.com/rndmq/Serverlist/refs/heads/main/Server87") end})
    sclib:AddButton({Name="活了7天汉化",Callback=function() load("https://raw.githubusercontent.com/ke9460394-dot/ugik/refs/heads/main/%E4%B8%83%E6%97%A5%E7%94%9F%E6%88%90kkk.txt") end})
    sclib:AddButton({Name="活了7天脚本",Callback=function() load("https://rawscripts.net/raw/7-Days-To-Live-Bhfhd-38003") end})
    sclib:AddButton({Name="终极战场脚本",Callback=function() load("https://raw.githubusercontent.com/YQANTGV3/YQANTGV3/refs/heads/main/antitamper.txt") end})
    sclib:AddButton({Name="恐鬼症付费脚本(免费用)",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E6%81%90%E9%AC%BC%E7%97%87") end})
    sclib:AddButton({Name="Yttrium力量传奇付费脚本(免费用)",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E5%8A%9B%E9%87%8F%E4%BC%A0%E5%A5%87%E8%84%9A%E6%9C%AC") end})
    sclib:AddButton({Name="Yttrium通缉付费脚本(免费用)",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E9%80%9A%E7%BC%89%E8%84%9A%E6%9C%AC%E5%85%8D%E8%B4%B9%E7%89%88") end})
    sclib:AddButton({Name="GB汉化脚本(需要解卡和AX一样)",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/AF%20%E7%A7%8B%E5%AE%B9GB") end})
    sclib:AddButton({Name="犯罪脚本付费版(免费用)",Callback=function() load("https://raw.githubusercontent.com/fningna51-stack/-/main/%E7%8A%AF%E7%BD%AA") end})
    sclib:AddButton({Name="神青穷小子打工记",Callback=function() load("https://raw.githubusercontent.com/gycgchgyfytdttr/QQ-9-2-8-9-50173/refs/heads/main/newsqnb.lua") end})
    sclib:AddButton({Name="恶魔学脚本",Callback=function() load("https://raw.githubusercontent.com/NUIke1/Sentinel/refs/heads/main/%E5%93%A8%E5%85%B5-%E6%81%B6%E9%AD%94%E5%AD%A6.lua") end})
    sclib:AddButton({Name="恶魔学脚本",Callback=function() load("https://raw.githubusercontent.com/chillunsk/Demonology_Script/refs/heads/main/Demonology_Script") end})
    sclib:AddButton({Name="动物医院脚本",Callback=function() load("https://raw.githubusercontent.com/caomod2077/Script/main/FN_AnimalHospital.lua") end})
    sclib:AddButton({Name="动物医院脚本",Callback=function() load("https://raw.githubusercontent.com/meobeo8/a/a/a") end})
    sclib:AddButton({Name="祖国人脚本",Callback=function() load("https://raw.githubusercontent.com/giobolqv1/homelander-by-GioBolqv1-/main/homelander.lua") end})
    sclib:AddButton({Name="下一个机器人脚本",Callback=function() load("https://gist.githubusercontent.com/olivernodex/e77feda9ee5cafac0a0a26d63ecbad5e/raw/NicosMenu.lua") end})
    sclib:AddButton({Name="种植花园脚本",Callback=function() load("https://raw.githubusercontent.com/Omgshit/Scripts/main/MainLoader.lua") end})
    sclib:AddButton({Name="新版画我脚本",Callback=function() load("https://raw.githubusercontent.com/losermancracker-byte/scripts/refs/heads/main/draw%20me%20v1%20-%202") end})
    sclib:AddButton({Name="大力士模拟脚本",Callback=function() load("https://raw.githubusercontent.com/colcoclc/Strongman-Simulator-Script-zorvixa./refs/heads/main/strongman.lua") end})
    sclib:AddButton({Name="NOL住宅大逃杀脚本",Callback=function() load("https://api.luarmor.net/files/v4/loaders/9c5f89b2bd136de9f2600002a087c2e8.lua") end})
    sclib:AddButton({Name="无卡密采山峰脚本",Callback=function() load("https://api.jnkie.com/api/v1/luascripts/public/cbe5ca38cd8f3bce26a47585fbeb87456d93f5354f7be8a4d6b3025f3f700414/download") end})
    sclib:AddButton({Name="开采一座山脚本",Callback=function() load("https://raw.githubusercontent.com/ApelsinkaFr/ApelHub/refs/heads/main/ApelHub") end})
    sclib:AddButton({Name="元素力量大亨脚本",Callback=function() load("https://raw.githubusercontent.com/kichetvip/Script/refs/heads/main/Kiethub-EPT") end})
    sclib:AddButton({Name="鸡肉传奇脚本",Callback=function() load("https://raw.githubusercontent.com/toxicity-561/Proton-Hub/refs/heads/main/Muscle-Legends.luau") end})
    sclib:AddButton({Name="破坏者谜团脚本",Callback=function() load("https://pastebin.com/raw/VRwdkSG3") end})

    sclib:AddLabel("────────── 脚本中心4 ──────────")
    sclib:AddLabel("落叶中心收录 · 31 个")
    sclib:AddButton({Name="隐身道具",Callback=function() load("https://gist.githubusercontent.com/skid123skidlol/cd0d2dce51b3f20ad1aac941da06a1a1/raw/f58b98cce7d51e53ade94e7bb460e4f24fb7e0ff/%257BFE%257D%2520Invisible%2520Tool%2520(can%2520hold%2520tools)") end})
    sclib:AddButton({Name="最强透视",Callback=function() load("https://pastebin.com/raw/uw2P2fbY") end})
    sclib:AddButton({Name="飞行v3",Callback=function() load("https://raw.githubusercontent.com/XNEOFF/FlyGuiV3/main/FlyGuiV3.txt") end})
    sclib:AddButton({Name="甩人",Callback=function() load("https://pastebin.com/raw/zqyDSUWX") end})
    sclib:AddButton({Name="反挂机v2",Callback=function() load("https://pastebin.com/raw/9fFu43FF") end})
    sclib:AddButton({Name="铁拳",Callback=function() load("https://raw.githubusercontent.com/0Ben1/fe/main/obf_rf6iQURzu1fqrytcnLBAvW34C9N55kS9g9G3CKz086rC47M6632sEd4ZZYB0AYgV.lua.txt") end})
    sclib:AddButton({Name="键盘",Callback=function() load("https://raw.githubusercontent.com/advxzivhsjjdhxhsidifvsh/mobkeyboard/main/main.txt") end})
    sclib:AddButton({Name="动画中心",Callback=function() load("https://raw.githubusercontent.com/GamingScripter/Animation-Hub/main/Animation%20Gui") end})
    sclib:AddButton({Name="爬墙",Callback=function() load("https://pastebin.com/raw/zXk4Rq2r") end})
    sclib:AddButton({Name="转起来",Callback=function() load("https://pastebin.com/raw/r97d7dS0") end})
    sclib:AddButton({Name="子弹追踪",Callback=function() load("https://pastebin.com/raw/1AJ69eRG") end})
    sclib:AddButton({Name="飞车",Callback=function() load("https://pastebin.com/raw/63T0fkBm") end})
    sclib:AddButton({Name="吸人",Callback=function() load("https://shz.al/~HHAKS") end})
    sclib:AddButton({Name="无限跳跃",Callback=function() load("https://pastebin.com/raw/V5PQy3y0") end})
    sclib:AddButton({Name="死亡笔记",Callback=function() load("https://raw.githubusercontent.com/krlpl/dfhj/main/%E6%AD%BB%E4%BA%A1%E7%AC%94%E8%AE%B0.txt") end})
    sclib:AddButton({Name="伐木大亨2",Callback=function() load("https://raw.githubusercontent.com/frencaliber/LuaWareLoader.lw/main/luawareloader.wtf") end})
    sclib:AddButton({Name="自动杀鲨鱼",Callback=function() load("https://raw.githubusercontent.com/Sw1ndlerScripts/RobloxScripts/main/Misc%20Scripts/sharkbite2.lua") end})
    sclib:AddButton({Name="NBDoors",Callback=function() load("https://github.com/DocYogurt/DOORS/raw/main/Loader.lua") end})
    sclib:AddButton({Name="穿墙(无拉回)",Callback=function() load("https://github.com/DXuwu/OK/raw/main/clip") end})
    sclib:AddButton({Name="rooms自动行走",Callback=function() load("https://raw.githubusercontent.com/DaRealGeo/roblox/master/rooms-autowalk") end})
    sclib:AddButton({Name="十字架",Callback=function() load("https://pastebin.com/raw/FCSyG6Th") end})
    sclib:AddButton({Name="夜视仪",Callback=function() load("https://pastebin.com/raw/4Vsv1Xwn") end})
    sclib:AddButton({Name="神圣炸弹",Callback=function() load("https://pastebin.com/raw/u5B1UjGv") end})
    sclib:AddButton({Name="吸铁石",Callback=function() load("https://pastebin.com/raw/xHxGDp51") end})
    sclib:AddButton({Name="剪刀",Callback=function() load("https://pastebin.com/raw/v2yEJYmu") end})
    sclib:AddButton({Name="自动重生和自动刷等级",Callback=function() load("https://pastebin.com/raw/T9wTL150") end})
    sclib:AddButton({Name="落叶监狱人生",Callback=function() load("https://pastebin.com/raw/uDs9bhc8") end})
    sclib:AddButton({Name="无敌模式",Callback=function() load("https://pastebin.com/raw/LdTVujTA") end})
    sclib:AddButton({Name="杀死所有人",Callback=function() load("https://pastebin.com/raw/kXjfpFPh") end})
    sclib:AddButton({Name="手里剑（秒杀）",Callback=function() load("https://pastebin.com/raw/mSLiAZHk") end})
    sclib:AddButton({Name="变钢铁侠",Callback=function() load("https://pastebin.com/raw/7prijqYH") end})

    sclib:AddLabel("────────── 脚本中心5 ──────────")
    sclib:AddLabel("落叶中心收录 · 31 个")
    sclib:AddButton({Name="变死神",Callback=function() load("https://pastebin.com/ewv9bbRp") end})
    sclib:AddButton({Name="变车模型",Callback=function() load("https://pastebin.com/raw/zLe3e4BS") end})
    sclib:AddButton({Name="弓箭爆头",Callback=function() load("https://pastebin.com/raw/6RQGbFqD") end})
    sclib:AddButton({Name="Evade脚本1",Callback=function() load("https://raw.githubusercontent.com/GamingScripter/Darkrai-X/main/Games/Evade") end})
    sclib:AddButton({Name="Evade脚本2",Callback=function() load("https://raw.githubusercontent.com/9Strew/roblox/main/gamescripts/evade.lua") end})
    sclib:AddButton({Name="自瞄",Callback=function() load("https://pastebin.com/raw/1Gp9c57U") end})
    sclib:AddButton({Name="工具包",Callback=function() load("https://cdn.wearedevs.net/scripts/BTools.txt") end})
    sclib:AddButton({Name="小凌脚本",Callback=function() load("https://raw.githubusercontent.com/flyspeed7/Xiao-Ling-NEO.UI/main/%E2%82%AA%E5%B0%8F%E5%87%8C%E4%B8%AD%E5%BF%83(%E6%96%B0%E7%89%88ui).txt") end})
    sclib:AddButton({Name="云中心",Callback=function() load("https://raw.githubusercontent.com/XiaoYunCN/Cloud-script/main/%E4%BA%91%E4%B8%AD%E5%BF%83CLOUD-HUB.lua") end})
    sclib:AddButton({Name="XSC卡密x",Callback=function() load("https://pastebin.com/raw/PAFzYx0F") end})
    sclib:AddButton({Name="林脚本",Callback=function() load("https://raw.githubusercontent.com/linnblin/lin/main/lin") end})
    sclib:AddButton({Name="k1s脚本",Callback=function() load("https://raw.githubusercontent.com/krlpl/dkdjdj/main/%E6%B7%B7%E6%B7%86.txt") end})
    sclib:AddButton({Name="丁丁脚本",Callback=function() load("https://raw.githubusercontent.com/dingding123hhh/vvbnn/main/%E4%B8%81%E4%B8%81%E8%84%9A%E6%9C%AC%E9%98%89%E5%89%B2.txt") end})
    sclib:AddButton({Name="呱鸡脚本",Callback=function() load("https://pastebin.com/raw/MRgmQkUy") end})
    sclib:AddButton({Name="云脚本",Callback=function() load("https://raw.githubusercontent.com/XiaoYunCN/LOL/main/%E4%BA%91%E8%84%9A%E6%9C%ACCloud%20script.lua") end})
    sclib:AddButton({Name="鲨脚本",Callback=function() load("https://raw.githubusercontent.com/sharksharksharkshark/shark-shark-shark-shark-shark/main/shark-scriptlollol.txt") end})
    sclib:AddButton({Name="冰脚本",Callback=function() load("https://pastebin.com/raw/GR4ChWKv") end})
    sclib:AddButton({Name="青脚本",Callback=function() load("https://rentry.co/cyq78/raw") end})
    sclib:AddButton({Name="光影",Callback=function() load("https://raw.githubusercontent.com/MZEEN2424/Graphics/main/Graphics.xml") end})
    sclib:AddButton({Name="RTX高仿",Callback=function() load("https://pastebin.com/raw/Bkf0BJb3") end})
    sclib:AddButton({Name="超高画质",Callback=function() load("https://pastebin.com/raw/jHBfJYmS") end})
    sclib:AddButton({Name="FE大长腿",Callback=function() load("https://gist.githubusercontent.com/1BlueCat/7291747e9f093555573e027621f08d6e/raw/23b48f2463942befe19d81aa8a06e3222996242c/FE%2520Da%2520Feets") end})
    sclib:AddButton({Name="FE用头",Callback=function() load("https://pastebin.com/raw/BK4Q0DfU") end})
    sclib:AddButton({Name="香蕉枪",Callback=function() load("https://raw.githubusercontent.com/MrNeRD0/Doors-Hack/main/BananaGunByNerd.lua") end})
    sclib:AddButton({Name="超长巴",Callback=function() load("https://pastebin.com/raw/ESWSFND7") end})
    sclib:AddButton({Name="FE变玩家",Callback=function() load("https://pastebin.com/raw/XR4sGcgJ") end})
    sclib:AddButton({Name="FE猫娘R63",Callback=function() load("https://raw.githubusercontent.com/Tescalus/Pendulum-Hubs-Source/main/Pendulum%20Hub%20V5.lua") end})
    sclib:AddButton({Name="FE",Callback=function() load("https://pastefy.ga/a7RTi4un/raw") end})
    sclib:AddButton({Name="syn",Callback=function() load("https://pastebin.com/raw/tWGxhNq0") end})
    sclib:AddButton({Name="syn2",Callback=function() load("https://raw.githubusercontent.com/AZYsGithub/Chillz-s-scripts/main/Synapse-X-Remake.lua") end})
    sclib:AddButton({Name="阿尔宙斯V3",Callback=function() load("https://raw.githubusercontent.com/AZYsGithub/chillz-workshop/main/Arceus%20X%20V3") end})

    -- ===== 脚本中心：皮脚本收录 =====
    sclib:AddLabel("────────── 脚本中心6 ──────────")
    sclib:AddLabel("皮脚本收录 · 40 个")
    sclib:AddButton({Name="透视",Callback=function() load("https://pastefy.app/LE2hzECZ/raw") end})
    sclib:AddButton({Name="隐身道具",Callback=function() load("https://gist.githubusercontent.com/skid123skidlol/cd0d2dce51b3f20ad1aac941da06a1a1/raw/f58b98cce7d51e53ade94e7bb460e4f24fb7e0ff/%257BFE%257D%2520Invisible%2520Tool%2520(can%2520hold%2520tools") end})
    sclib:AddButton({Name="锁定视野",Callback=function() load("https://pastefy.app/nekmtvpA/raw") end})
    sclib:AddButton({Name="查看游戏中的所有玩家（包括血量条）",Callback=function() load("https://pastebin.com/raw/G2zb992X") end})
    sclib:AddButton({Name="老外传送至玩家身边",Callback=function() load("https://raw.githubusercontent.com/Infinity2346/Tect-Menu/main/Teleport%20Gui.lua") end})
    sclib:AddButton({Name="点击传送道具",Callback=function() load("https://pastefy.app/Jf2QXOwa/raw") end})
    sclib:AddButton({Name="Dex",Callback=function() load("https://raw.githubusercontent.com/renlua/Script-Tutorial/refs/heads/main/dex.lua") end})
    sclib:AddButton({Name="皮飞行",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/07cdd3eeaf4d4928.txt_2024-08-09_090317.OTed.lua") end})
    sclib:AddButton({Name="皮飞车",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/Pi-feiche.lua") end})
    sclib:AddButton({Name="皮自瞄",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/3683e49998644fb7.txt_2024-08-09_094310.OTed.lua") end})
    sclib:AddButton({Name="皮甩飞",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/%E7%9A%AE%E7%94%A9%E9%A3%9E.lua") end})
    sclib:AddButton({Name="死亡笔记",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/1_1.txt_2024-08-08_153358.OTed.lua") end})
    sclib:AddButton({Name="踏空行走",Callback=function() load("https://raw.githubusercontent.com/GhostPlayer352/Test4/main/Float") end})
    sclib:AddButton({Name="通用ESP",Callback=function() load("https://raw.githubusercontent.com/Lucasfin000/SpaceHub/main/UESP") end})
    sclib:AddButton({Name="踢人脚本(仅娱乐)",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/c8320f69b6aa4f5d.txt_2024-08-08_214628.OTed.lua") end})
    sclib:AddButton({Name="替身",Callback=function() load("https://raw.githubusercontent.com/SkrillexMe/SkrillexLoader/main/SkrillexLoadMain") end})
    sclib:AddButton({Name="操人脚本",Callback=function() load("https://pastefy.app/BkeffrT5/raw") end})
    sclib:AddButton({Name="圈圈自瞄(可调)",Callback=function() load("https://pastefy.app/YnfF3sje/raw") end})
    sclib:AddButton({Name="iw指令",Callback=function() load("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source") end})
    sclib:AddButton({Name="获取当前道具",Callback=function() load("https://pastefy.app/3FU05Dyt/raw") end})
    sclib:AddButton({Name="装备全部道具",Callback=function() load("https://pastefy.app/uBqVR9JC/raw") end})
    sclib:AddButton({Name="删除道具",Callback=function() load("https://pastefy.app/r4LHK4p0/raw") end})
    sclib:AddButton({Name="删除所有道具",Callback=function() load("https://pastefy.app/8HB71Lbj/raw") end})
    sclib:AddButton({Name="吸人(无法关闭)",Callback=function() load("https://pastefy.app/fF3DMBNF/raw") end})
    sclib:AddButton({Name="人物螺旋上天",Callback=function() load("https://pastefy.app/xV1T3PAi/raw") end})
    sclib:AddButton({Name="无限R币",Callback=function() load("https://pastefy.app/SxhPVOyM/raw") end})
    sclib:AddButton({Name="聊天气泡美化",Callback=function() load("https://pastefy.app/lCEPuiQO/raw") end})
    sclib:AddButton({Name="人物绘制",Callback=function() load("https://pastebin.com/raw/pmgp7mdm") end})
    sclib:AddButton({Name="无后坐快速射击",Callback=function() load("https://pastefy.app/Vbnh3Ycg/raw") end})
    sclib:AddButton({Name="无限子弹",Callback=function() load("https://pastefy.app/bYg3smqm/raw") end})
    sclib:AddButton({Name="弹人(实体)",Callback=function() load("https://pastefy.app/4r9e4F3p/raw") end})
    sclib:AddButton({Name="弹人(半实体)",Callback=function() load("https://pastebin.com/raw/UTWcDtzj") end})
    sclib:AddButton({Name="获得管理员权限",Callback=function() load("https://pastebin.com/raw/sZpgTVas") end})
    sclib:AddButton({Name="重新加入游戏",Callback=function() load("https://pastefy.app/XXabqNiv/raw") end})
    sclib:AddButton({Name="显示FPS",Callback=function() load("https://pastebin.com/raw/g54KFcUU") end})
    sclib:AddButton({Name="显示时间",Callback=function() load("https://pastebin.com/raw/RycMWV3a") end})
    sclib:AddButton({Name="玩家加入与退出提示",Callback=function() load("https://pastefy.app/KexNS25n/raw") end})
    sclib:AddButton({Name="凌晨12点",Callback=function() load("https://pastefy.app/xFX51PIw/raw") end})
    sclib:AddButton({Name="下午4点",Callback=function() load("https://pastefy.app/sIrAGJxJ/raw") end})
    sclib:AddButton({Name="中午11点",Callback=function() load("https://pastefy.app/rccCMBch/raw") end})

    sclib:AddLabel("────────── 脚本中心7 ──────────")
    sclib:AddLabel("皮脚本收录 · 40 个")
    sclib:AddButton({Name="早上6点",Callback=function() load("https://pastefy.app/h9VLRgYR/raw") end})
    sclib:AddButton({Name="范围清空",Callback=function() load("https://pastebin.com/raw/RqrTrPF5") end})
    sclib:AddButton({Name="范围10",Callback=function() load("https://pastebin.com/raw/DT94B37a") end})
    sclib:AddButton({Name="范围20",Callback=function() load("https://pastebin.com/raw/Kyyt1e4g") end})
    sclib:AddButton({Name="范围50",Callback=function() load("https://pastebin.com/raw/pMtKEgWd") end})
    sclib:AddButton({Name="范围100",Callback=function() load("https://pastebin.com/raw/aLBSXPYE") end})
    sclib:AddButton({Name="范围150",Callback=function() load("https://pastebin.com/raw/RWxsQuU9") end})
    sclib:AddButton({Name="范围200",Callback=function() load("https://pastebin.com/raw/hbp3RV2p") end})
    sclib:AddButton({Name="范围300",Callback=function() load("https://pastebin.com/raw/x8cZhegq") end})
    sclib:AddButton({Name="范围400",Callback=function() load("https://pastebin.com/raw/LixK0gG3") end})
    sclib:AddButton({Name="范围500",Callback=function() load("https://pastebin.com/raw/yXWMGLYJ") end})
    sclib:AddButton({Name="旋转清零",Callback=function() load("https://pastefy.app/UOWFy58g/raw") end})
    sclib:AddButton({Name="旋转10",Callback=function() load("https://pastefy.app/pX8CKeHn/raw") end})
    sclib:AddButton({Name="旋转30",Callback=function() load("https://pastefy.app/1Ob0oE2h/raw") end})
    sclib:AddButton({Name="旋转50",Callback=function() load("https://pastefy.app/4UL7XrJU/raw") end})
    sclib:AddButton({Name="旋转100",Callback=function() load("https://pastefy.app/6agZDErY/raw") end})
    sclib:AddButton({Name="旋转150",Callback=function() load("https://pastefy.app/MqAalYjs/raw") end})
    sclib:AddButton({Name="旋转200",Callback=function() load("https://pastefy.app/00mtNBML/raw") end})
    sclib:AddButton({Name="旋转250",Callback=function() load("https://pastefy.app/CR2woYXY/raw") end})
    sclib:AddButton({Name="旋转300",Callback=function() load("https://pastefy.app/5SbEaumY/raw") end})
    sclib:AddButton({Name="旋转400",Callback=function() load("https://pastefy.app/pjkZd07i/raw") end})
    sclib:AddButton({Name="旋转500",Callback=function() load("https://pastefy.app/9emFsJ7N/raw") end})
    sclib:AddButton({Name="EZ-HUB",Callback=function() load("https://raw.githubusercontent.com/debug42O/Ez-Industries-Launcher-Data/master/Launcher.lua") end})
    sclib:AddButton({Name="reen script",Callback=function() load("https://raw.githubusercontent.com/xDepressionx/Free-Script/main/KingLegacy.lua") end})
    sclib:AddButton({Name="Maru_Hub",Callback=function() load("https://raw.githubusercontent.com/raw-scriptpastebin/raw/main/B_Genesis") end})
    sclib:AddButton({Name="Xenon_Hub",Callback=function() load("https://raw.githubusercontent.com/1f0yt/community/master/legacy") end})
    sclib:AddButton({Name="ipper_hub",Callback=function() load("https://raw.githubusercontent.com/hajibeza/RIPPER-HUB/main/King%20Leagacy") end})
    sclib:AddButton({Name="trike_hub",Callback=function() load("https://raw.githubusercontent.com/Strikehubv2z/StormSKz/main/All_in_one") end})
    sclib:AddButton({Name="unfair hub",Callback=function() load("https://raw.githubusercontent.com/rblxscriptsnet/unfair/main/rblxhub.lua") end})
    sclib:AddButton({Name="Shadow Hub V2",Callback=function() load("https://raw.githubusercontent.com/Alexcirer/Alexcirer/main/V%20d") end})
    sclib:AddButton({Name="Zen_Hub",Callback=function() load("https://shz.al/~aboutnnn/Zen_Hub.lua") end})
    sclib:AddButton({Name="PlaybackX Hub",Callback=function() load("https://raw.githubusercontent.com/NeaPchX2/Playback-X-HUB/main/Protected.lua.txt") end})
    sclib:AddButton({Name="Tianhe\\'s script hub",Callback=function() load("https://pastebin.com/raw/xdQVhQdm") end})
    sclib:AddButton({Name="Mango hub",Callback=function() load("https://gitlab.com/L1ZOT/mango-hub/-/raw/main/Mango-Bloxf-Fruits-Beta") end})
    sclib:AddButton({Name="VG hub",Callback=function() load("https://raw.githubusercontent.com/1201for/V.G-Hub/main/V.Ghub") end})
    sclib:AddButton({Name="Owl-Hub",Callback=function() load("https://raw.githubusercontent.com/CriShoux/OwlHub/master/OwlHub.txt") end})
    sclib:AddButton({Name="HOHO_hub",Callback=function() load("https://raw.githubusercontent.com/acsu123/HOHO_H/main/Loading_UI") end})
    sclib:AddButton({Name="FE cmd",Callback=function() load("https://raw.githubusercontent.com/lxte/cmd/main/testing-main.lua") end})
    sclib:AddButton({Name="FE 1x1x1x1",Callback=function() load("https://pastebin.com/raw/JipYNCht") end})
    sclib:AddButton({Name="FE 复仇者",Callback=function() load("https://pastefy.ga/iGyVaTvs/raw") end})

    sclib:AddLabel("────────── 脚本中心8 ──────────")
    sclib:AddLabel("皮脚本收录 · 40 个")
    sclib:AddButton({Name="FE 鼠标",Callback=function() load("https://pastefy.ga/V75mqzaz/raw") end})
    sclib:AddButton({Name="FE 变玩家",Callback=function() load("https://pastebin.com/raw/PvnN4B8R") end})
    sclib:AddButton({Name="FE R6撸管",Callback=function() load("https://pastefy.app/wa3v2Vgm/raw") end})
    sclib:AddButton({Name="FE R15撸管",Callback=function() load("https://pastefy.app/YZoglOyJ/raw") end})
    sclib:AddButton({Name="FE R6远程操蛋",Callback=function() load("https://raw.githubusercontent.com/roblox-ye/QQ515966991/refs/heads/main/YE-R6CB-SCRIPT.lua") end})
    sclib:AddButton({Name="FE R15远程操蛋",Callback=function() load("https://raw.githubusercontent.com/roblox-ye/QQ515966991/refs/heads/main/YE-R15CB-SCRIPT.lua") end})
    sclib:AddButton({Name="FE Tuber93入侵弹窗图显示",Callback=function() load("https://pastefy.app/veGCWoZ6/raw") end})
    sclib:AddButton({Name="FE 修改皮脚本天空",Callback=function() load("https://pastefy.app/HZaYQYHa/raw") end})
    sclib:AddButton({Name="FE 黑客入侵",Callback=function() load("https://pastefy.app/qQOkHeaY/raw") end})
    sclib:AddButton({Name="情云脚本",Callback=function() load("https://raw.githubusercontent.com/krlpl/Qing-YunX/main/%E6%83%85%E4%BA%91%E6%B7%B7%E6%B7%86.lua") end})
    sclib:AddButton({Name="河流脚本",Callback=function() load("https://pastebin.com/raw/M29MuQsP") end})
    sclib:AddButton({Name="地岩脚本",Callback=function() load("https://raw.githubusercontent.com/bbamxbbamxbbamx/codespaces-blank/main/%E7%99%BD") end})
    sclib:AddButton({Name="云脚本",Callback=function() load("https://raw.githubusercontent.com/XiaoYunCN/VIP/main/%E4%BA%91%E8%84%9A%E6%9C%AC/UNIVERSAL%20VERSION.LUA") end})
    sclib:AddButton({Name="小凌中心",Callback=function() load("https://raw.githubusercontent.com/flyspeed7/Xiao-Ling-NEO.UI/main/%E2%82%AA%E5%B0%8F%E5%87%8C%E4%B8%AD%E5%BF%83(%E6%96%B0%E7%89%88ui") end})
    sclib:AddButton({Name="北极鲨脚本",Callback=function() load("https://raw.githubusercontent.com/sharksharksharkshark/potential-rotary-phone/main/bei%20ji%20shark.lua") end})
    sclib:AddButton({Name="皮脚本测试版",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/main/PijiaobenV1.lua") end})
    sclib:AddButton({Name="XK脚本中心",Callback=function() load("https://raw.githubusercontent.com/BINjiaobzx6/BINjiao/main/XK.TXT") end})
    sclib:AddButton({Name="k1s脚本",Callback=function() load("https://raw.githubusercontent.com/krlpl/llkj/main/ljj.txt") end})
    sclib:AddButton({Name="小天脚本",Callback=function() load("https://raw.githubusercontent.com/dkfkfkfjfkfjdj/README.md/main/%E6%B7%B7%E6%B7%86%E6%96%87%E4%BB%B6.lua") end})
    sclib:AddButton({Name="黑洞中心",Callback=function() load("https://pastebin.com/raw/zSbimc3i") end})
    sclib:AddButton({Name="导管中心",Callback=function() load("https://raw.githubusercontent.com/useranewrff/roblox-/main/%E6%9D%A1%E6%AC%BE%E5%8D%8F%E8%AE%AE") end})
    sclib:AddButton({Name="星空脚本",Callback=function() load("https://raw.githubusercontent.com/XiaoYunCN/UWU/main/%E5%85%B6%E4%BB%96%E5%9B%BD%E5%86%85%E8%84%9A%E6%9C%AC/%E6%98%9F%E7%A9%BA%E8%84%9A%E6%9C%AC/MoonSecV3.lua") end})
    sclib:AddButton({Name="水滴注入器",Callback=function() load("https://raw.githubusercontent.com/crceck123/roblox-script/main/hydrogen_skin_for_evon.lua") end})
    sclib:AddButton({Name="念力工具",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/refs/heads/main/Mindpower.lua") end})
    sclib:AddButton({Name="让手上的道具飘起来",Callback=function() load("https://pastebin.com/raw/WmD8MuSx") end})
    sclib:AddButton({Name="皮脚本-骨折模拟器",Callback=function() load("https://pastefy.app/BEvzhV3I/raw") end})
    sclib:AddButton({Name="皮脚本-鱿鱼游戏",Callback=function() load("https://pastefy.app/nQXytkWG/raw") end})
    sclib:AddButton({Name="皮脚本-口渴的吸血鬼",Callback=function() load("https://pastefy.app/w3IgIGwt/raw") end})
    sclib:AddButton({Name="皮脚本-骑车模拟器",Callback=function() load("https://pastefy.app/VK0m90yJ/raw") end})
    sclib:AddButton({Name="皮脚本-非常容易的奥比跑酷",Callback=function() load("https://pastefy.app/TfLTBjMa/raw") end})
    sclib:AddButton({Name="皮脚本-Doors but bad",Callback=function() load("https://pastefy.app/3NeDK8LZ/raw") end})
    sclib:AddButton({Name="皮脚本-超简单障碍跑",Callback=function() load("https://pastefy.app/HAZ1TXPS/raw") end})
    sclib:AddButton({Name="皮脚本-steep steps",Callback=function() load("https://pastefy.app/zQlVSgEZ/raw") end})
    sclib:AddButton({Name="皮脚本-攀登珠穆朗玛峰模拟器",Callback=function() load("https://pastefy.app/1GPELOFv/raw") end})
    sclib:AddButton({Name="皮脚本-战斗勇士",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/Integration-script/refs/heads/main/Pi-Script-Fightingwarrior.lua") end})
    sclib:AddButton({Name="刷气球",Callback=function() load("https://pastefy.app/hu5pTZ76/raw") end})
    sclib:AddButton({Name="「 皮-黑洞脚本 」『推荐使用』『可开关』『中文』",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/refs/heads/main/%F0%9F%98%A1%F0%9F%98%A1%F0%9F%98%A1blackhole.lua") end})
    sclib:AddButton({Name="辅助脚本(可以让黑洞吸力更强)",Callback=function() load("https://glot.io/snippets/") end})
    sclib:AddButton({Name="辅助脚本第2种(可以切换黑洞模式)",Callback=function() load("https://gist.githubusercontent.com/AxolotlBmgo/8888080921c2b426a32dd9ff587baff1/raw/d45e03afed3c1716f36523bbf6dd741d3d2aad00/gistfile1.txt") end})
    sclib:AddButton({Name="黑洞之神(别人应该看不见)",Callback=function() load("https://pastefy.app/WkuiK8ul/raw") end})

    sclib:AddLabel("────────── 脚本中心9 ──────────")
    sclib:AddLabel("皮脚本收录 · 40 个")
    sclib:AddButton({Name="最垃圾黑洞(配合指令“tpua”使用)",Callback=function() load("https://raw.githubusercontent.com/SAZXHUB/Control-update/main/README.md") end})
    sclib:AddButton({Name="普通黑洞(E键控制)",Callback=function() load("https://pastebin.com/raw/Sx6PY4gV") end})
    sclib:AddButton({Name="普通黑洞(第2种)(点击即跟随)",Callback=function() load("https://pastefy.app/BbXuvVkK/raw") end})
    sclib:AddButton({Name="高级黑洞(吸力超强E键控制)",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/refs/heads/main/blackhole.lua") end})
    sclib:AddButton({Name="黑洞脚本(第1种)",Callback=function() load("https://pastefy.app/J21lpKbj/raw") end})
    sclib:AddButton({Name="黑洞脚本(第2种要输入玩家名字)",Callback=function() load("https://raw.githubusercontent.com/dingding123hhh/lililiugg/main/jm114514.lua") end})
    sclib:AddButton({Name="黑洞脚本(第3种)",Callback=function() load("https://pastefy.app/EwpVHMPg/raw") end})
    sclib:AddButton({Name="黑洞脚本(第4种)",Callback=function() load("https://raw.githubusercontent.com/BingusWR/BLACKHOLDSCRIPT/refs/heads/main/BLACK%20HOLD%20SCRIPT") end})
    sclib:AddButton({Name="黑洞脚本(第5种)",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/refs/heads/main/Blackholescript.lua") end})
    sclib:AddButton({Name="黑洞脚本(第6种)(环绕V2)",Callback=function() load("https://raw.githubusercontent.com/BOOSBS/666/refs/heads/main/656") end})
    sclib:AddButton({Name="黑洞脚本(第7种)(传送型黑洞)(别人看不见)",Callback=function() load("https://pastebin.com/raw/U29jR1Cf") end})
    sclib:AddButton({Name="黑洞脚本(第8种)(环绕V3)",Callback=function() load("https://raw.githubusercontent.com/BOOSBS/199/refs/heads/main/V3") end})
    sclib:AddButton({Name="皮脚本-火箭发射模拟器",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/Integration-script/refs/heads/main/Roblox-Pi-Script-rocketlaunching.lua") end})
    sclib:AddButton({Name="自动刷巴掌",Callback=function() load("https://raw.githubusercontent.com/ionlyusegithubformcmods/1-Line-Scripts/main/Slap%20Farm") end})
    sclib:AddButton({Name="范围",Callback=function() load("https://pastefy.app/vC3cCPDp/raw") end})
    sclib:AddButton({Name="一枪秒人",Callback=function() load("https://pastebin.com/raw/6b4XEjQF") end})
    sclib:AddButton({Name="全图杀人(需要火箭筒才能用)",Callback=function() load("https://pastefy.app/hhiDoFSB/raw") end})
    sclib:AddButton({Name="可开关全图杀人①(需要拿着RPG点击)",Callback=function() load("https://pastefy.app/jSgKeb2k/raw") end})
    sclib:AddButton({Name="RPG随机针对杀人(需要拿着RPG点击)",Callback=function() load("https://pastefy.app/ed3h9kTB/raw") end})
    sclib:AddButton({Name="可开关全图杀人②(需要拿着RPG点击)",Callback=function() load("https://pastefy.app/f9dg3svj/raw") end})
    sclib:AddButton({Name="枪改散弹",Callback=function() load("https://pastefy.app/F180SugC/raw") end})
    sclib:AddButton({Name="M17手枪针对打人(需要拿着M17点击)",Callback=function() load("https://pastefy.app/l4vfknE7/raw") end})
    sclib:AddButton({Name="RPG指定锁人杀人(需要拿着RPG点击)",Callback=function() load("https://pastefy.app/utItxDIM/raw") end})
    sclib:AddButton({Name="无限子弹",Callback=function() load("https://pastefy.app/NDzBmK9g/raw") end})
    sclib:AddButton({Name="爆炸狙",Callback=function() load("https://pastefy.app/n8FcGgRh/raw") end})
    sclib:AddButton({Name="直接占领旗帜",Callback=function() load("https://pastefy.app/TlqEOJU7/raw") end})
    sclib:AddButton({Name="自动传送到僵尸上并攻击僵尸(必须装备武器)",Callback=function() load("https://pastefy.app/gNPPoP8x/raw") end})
    sclib:AddButton({Name="皮脚本-造船寻宝",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/Integration-script/refs/heads/main/Roblox-Pi-Script-Shipbuildingandtreasurehunting.lua") end})
    sclib:AddButton({Name="最强战场 ①",Callback=function() load("https://raw.githubusercontent.com/zeuise0002/SSSWWW222/main/README.md") end})
    sclib:AddButton({Name="最强战场 ②",Callback=function() load("https://raw.githubusercontent.com/Nicuse/RobloxScripts/main/SaitamaBattlegrounds.lua") end})
    sclib:AddButton({Name="最强战场 ③",Callback=function() load("https://raw.githubusercontent.com/Scripterbacon/TSBobfuscator/main/Main.Lua") end})
    sclib:AddButton({Name="BF刷级脚本",Callback=function() load("https://raw.githubusercontent.com/Basicallyy/Basicallyy/main/MinGamingV4.lua") end})
    sclib:AddButton({Name="BF ①",Callback=function() load("https://raw.githubusercontent.com/xDepressionx/Free-Script/main/AllScript.lua") end})
    sclib:AddButton({Name="BF ②",Callback=function() load("https://raw.githubusercontent.com/XiaoYunCN/Xiao-Yun-UWU/main/%E6%B5%B7%E8%B4%BC%E7%8E%8Bbf.lua") end})
    sclib:AddButton({Name="BF ③",Callback=function() load("https://raw.githubusercontent.com/REDzHUB/BloxFruits/main/redz9999") end})
    sclib:AddButton({Name="DarkX（白脚本）",Callback=function() load("https://raw.githubusercontent.com/darkxwin/darkxsourcethinkyoutousedarkx/main/darkx") end})
    sclib:AddButton({Name="LuaWare汉 化 版",Callback=function() load("https://raw.githubusercontent.com/XiaoYunCN/UWU/main/LuaWare.lua") end})
    sclib:AddButton({Name="ButterHub",Callback=function() load("https://raw.githubusercontent.com/Butterisgood/butter-hub/main/Butterhub.txt") end})
    sclib:AddButton({Name="皮脚本-Rooms&doors",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/xiaopi77/refs/heads/main/Roblox-Pi-Script-Rooms%26doors.lua") end})
    sclib:AddButton({Name="皮脚本-汽车经销大亨",Callback=function() load("https://raw.githubusercontent.com/xiaopi77/Integration-script/refs/heads/main/Roblox-Pi-Script-Automobiledealertycoon.lua") end})

    -- ========== 重置 ==========
    local rs=tab(" 管理")
    rs:AddButton({Name="清除所有功能",Callback=function()
        for k in pairs(S) do if type(S[k])=="boolean" then S[k]=false end end
        S.walkSpeed,S.flySpeed,S.jumpPower,S.gravity,S.maxHp,S.bodyScale=16,60,50,1,100,1
        S.fov=70; S.camDist=128; S.screenFx="无"; S.aimMode="最近"; S.aimPart="头部"
        stopFly(); flygui.Enabled=false
        if spinAV then spinAV:Destroy();spinAV=nil end; setBall(false)
        local h=hum() if h then pcall(function() h.PlatformStand=false;h.Sit=false;h.GravityScale=1;h.WalkSpeed=16;h.JumpPower=50;h.MaxHealth=100;h.Health=100 end) end
        setFullBright(false); setSky(""); cam.CameraType=Enum.CameraType.Custom
        clearAllEsp()
        pcall(function() X.resetAll() end)
        notify("徐脚本","所有功能已重置")
    end})
    rs:AddToggle({Name="防挂机（默认开）",Default=true,Callback=function(v) S.antiAFK=v end})
    rs:AddButton({Name="销毁界面（脚本停止）",Callback=function() pcall(function() X.resetAll() end); pcall(function() Orion:Destroy() end); clearAllEsp(); flygui:Destroy(); wmGui:Destroy() end})
    rs:AddLabel("作者: "..AUTHOR.." · 徐脚本永不停更")

    -- ========== 帮助 ==========
    local hp=tab(" 帮助")
    hp:AddParagraph(HUB.." "..VER.." · 手机版使用说明","作者："..AUTHOR.." · 口号：徐脚本永不停更")
    hp:AddParagraph("手机操作","全程触屏，无需键盘。飞行推荐用移动标签顶部的「FlyGuiV3」（自带触屏上下/调速，最稳）；内置飞行是离线备用，开启后右侧出现方向键。自由视角单指拖动，点击传送开启后点地面传送。")
    hp:AddParagraph("启动不改角色","脚本注入后只弹欢迎窗，点「确定」前不会改动你的人物；点确定后也不会自动改速度/外观。要改移速请先在移动标签打开「自定义移速/跳跃/重力」开关，否则保持游戏原样。")
    hp:AddParagraph("通用功能优先外用","飞行、甩飞、透视、自瞄、万能管理(IY)、Dex 等通用功能，优先用「外部合集」顶部的成熟外用脚本（大家都在用、兼容性好）；内置功能主打离线可用和本地必生效，作为备用。")
    hp:AddParagraph("哪些功能一定有效","移动自己（内置飞行/穿墙/传送）、本地视觉（ESP/发光/方框/骨骼/雷达/HUD/准星/材质/屏幕特效/时间天气）、界面音效，任何游戏都生效。")
    hp:AddParagraph("哪些可能无效","对其他玩家生效的功能（拉人/简易甩飞/吸取/死亡笔记/全体操控）依赖游戏 FE 网络权限，现代游戏多数只在本地或无效，已标注；这种直接用外部合集里的专门脚本（如皮甩飞）。")
    hp:AddParagraph("脚本中心","脚本中心收录 AF Hub、落叶中心、皮脚本等 300+ 个外部真实脚本，按中心1-9分段排列，按名字加载，需联网，个别链接可能失效。F3X、抓取、画质增强、无限吸附等已内置可离线。")
    hp:AddParagraph("常见问题","界面卡就关部分 ESP；功能异常先到 管理 点「清除所有功能」；界面找不到就按执行器呼出键，主界面点右上角可收起，右下角有可拖动的「徐脚本」悬浮球。")
    hp:AddParagraph("重置与卸载","管理  清除所有功能：关闭全部开关并还原速度/身体/材质/特效；销毁界面：彻底移除脚本。")

    Orion:Init()

    -- ===== 毛玻璃/彩虹皮肤：只在回退到内置 OrionLib 时生效，WindUI 自带质感不重复刷 =====
    if ORION_MODE == "orion" then
    pcall(function()
        local glass=Color3.fromRGB(24,28,42)
        for name,objs in pairs(Orion.ThemeObjects) do
            for _,o in ipairs(objs) do
                pcall(function()
                    if o:IsA("Frame") then
                        local h=o.Size.Y.Offset
                        if h and h>0 and h<=4 then return end -- 跳过细线分隔条
                        o.BackgroundColor3=glass
                        o.BackgroundTransparency=math.min((o.BackgroundTransparency or 0)+0.3,0.55)
                        local w=o.AbsoluteSize.X
                        if w>260 and not o:FindFirstChildOfClass("UIGradient") then
                            local g=Instance.new("UIGradient"); g.Rotation=90
                            g.Color=ColorSequence.new(Color3.fromRGB(255,255,255,55),Color3.fromRGB(255,255,255,0))
                            g.Parent=o
                        end
                    elseif o:IsA("UIStroke") then
                        o.Color=Color3.fromRGB(190,210,240); o.Transparency=0.45
                    end
                end)
            end
        end
    end)

    -- ===== 彩虹渐变外框（模仿高级脚本UI）=====
    task.defer(function()
        local rainbowGrads = {}
        for _=1,10 do
            task.wait(0.3)
            local containers = {game.CoreGui}
            pcall(function() if gethui() then table.insert(containers, gethui()) end end)
            local found = false
            for _,container in ipairs(containers) do
                for _,gui in ipairs(container:GetChildren()) do
                    if gui:IsA("ScreenGui") then
                        for _,d in ipairs(gui:GetDescendants()) do
                            if d:IsA("UIStroke") and not d:FindFirstChild("XuRainbow") then
                                local g=Instance.new("UIGradient")
                                g.Name="XuRainbow"
                                g.Rotation=0
                                g.Color=ColorSequence.new({
                                    ColorSequenceKeypoint.new(0.00,Color3.fromRGB(255,0,60)),
                                    ColorSequenceKeypoint.new(0.20,Color3.fromRGB(255,140,0)),
                                    ColorSequenceKeypoint.new(0.40,Color3.fromRGB(255,230,0)),
                                    ColorSequenceKeypoint.new(0.60,Color3.fromRGB(0,220,100)),
                                    ColorSequenceKeypoint.new(0.80,Color3.fromRGB(0,180,255)),
                                    ColorSequenceKeypoint.new(1.00,Color3.fromRGB(180,0,255)),
                                })
                                g.Parent=d
                                table.insert(rainbowGrads,g)
                                found=true
                            end
                        end
                    end
                end
            end
            if found then break end
        end
        -- 彩虹流动动画：循环旋转渐变颜色
        task.spawn(function()
            local t=0
            while true do
                t=t+0.005
                local offset=t%1
                for _,g in ipairs(rainbowGrads) do
                    if g.Parent then
                        g.Offset=Vector2.new(offset,0)
                    end
                end
                task.wait(0.03)
            end
        end)
    end)
    end
    -- ===== 融合小西：实时翻译（游戏内英文→中文，可开关，带缓存防重复请求）=====
    local translateCache={}
    local translateConn=nil
    local function trIsEnglish(t)
        if not t or t=="" then return false end
        local en,all=0,0
        for i=1,#t do
            local b=t:byte(i)
            if b then
                all=all+1
                if (b>=65 and b<=90) or (b>=97 and b<=122) then en=en+1 end
            end
        end
        return all>0 and (en/all)>0.5
    end
    local function trOne(t)
        if not t or #t<2 then return nil end
        if translateCache[t] then return translateCache[t] end
        local ok,res=pcall(function()
            local url="https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=zh-CN&dt=t&q="..HttpService:UrlEncode(t)
            local d=HttpService:JSONDecode(game:HttpGet(url))
            return d and d[1] and d[1][1] and d[1][1][1] or nil
        end)
        if ok and res then translateCache[t]=res; return res end
        return nil
    end
    local function trDo(o)
        if o and o.Parent and (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) and trIsEnglish(o.Text) then
            local r=trOne(o.Text)
            if r and r~=o.Text then o.Text=r end
        end
    end
    function X.setTranslate(on)
        if on then
            if translateConn then return end
            local pg=lp:WaitForChild("PlayerGui")
            for _,d in ipairs(pg:GetDescendants()) do task.spawn(trDo,d) end
            translateConn=pg.DescendantAdded:Connect(function(d) task.delay(0.1,trDo,d) end)
            notify("翻译","实时英文翻译已开启",3)
        else
            if translateConn then translateConn:Disconnect(); translateConn=nil end
            notify("翻译","实时翻译已关闭",3)
        end
    end

    -- ===== 融合小西：动态主题（多色系，保留毛玻璃半透明）=====
    local THEMES={
        ["深空蓝"]={bg=Color3.fromRGB(24,28,42),accent=Color3.fromRGB(120,170,255)},
        ["樱花粉"]={bg=Color3.fromRGB(44,26,42),accent=Color3.fromRGB(255,130,180)},
        ["薄荷绿"]={bg=Color3.fromRGB(20,40,38),accent=Color3.fromRGB(120,230,180)},
        ["紫罗兰"]={bg=Color3.fromRGB(32,26,48),accent=Color3.fromRGB(175,145,255)},
        ["暗夜金"]={bg=Color3.fromRGB(38,32,22),accent=Color3.fromRGB(240,200,110)},
    }
    function X.applyTheme(name)
        if ORION_MODE == "wind" then
            -- WindUI 有自己的一套主题，直接切库主题，别去刷框架颜色
            pcall(function() Orion:SetTheme(name) end)
            notify("主题","已切换: "..name,2)
            return
        end
        local th=THEMES[name]; if not th then return end
        pcall(function()
            for _,objs in pairs(Orion.ThemeObjects) do
                for _,o in ipairs(objs) do
                    pcall(function()
                        if o:IsA("Frame") then
                            local h=o.Size.Y.Offset
                            if h and h>0 and h<=4 then return end
                            o.BackgroundColor3=th.bg
                            o.BackgroundTransparency=math.min((o.BackgroundTransparency or 0)+0.3,0.55)
                        elseif o:IsA("UIStroke") then
                            o.Color=th.accent; o.Transparency=0.45
                        end
                    end)
                end
            end
        end)
        notify("主题","已切换: "..name,2)
    end
    return Orion
    end)
end

----------------------------------------------------------------
-- 常驻悬浮球：点一下开关界面，可拖着走（手机纯触摸）
----------------------------------------------------------------
local floatGui, floatBtn

-- 备用界面模式下，OrionLib 的窗口容器叫 "Orion"
local function findOrionRoot()
    local hosts = {lp.PlayerGui, CoreGui}
    pcall(function()
        if gethui then
            local h = gethui()
            if h and h ~= CoreGui then table.insert(hosts, h) end
        end
    end)
    for _,host in ipairs(hosts) do
        local ok, kids = pcall(function() return host:GetChildren() end)
        if ok and kids then
            for _,g in ipairs(kids) do
                if g:IsA("ScreenGui") and g.Name == "Orion" then
                    return g
                end
            end
        end
    end
end

local function toggleUI()
    if ORION_MODE == "wind" and Window and type(Window.Toggle) == "function" then
        -- 打开时界面自己会弹出来，不用再提示；收起时提醒一句免得以为脚本没了
        if not Window:Toggle() then notify(HUB, "已收起，点悬浮球再打开", 2) end
        return
    end
    local root = findOrionRoot()
    if root then
        root.Enabled = not root.Enabled
        if not root.Enabled then notify(HUB, "已收起，点悬浮球再打开", 2) end
    else
        notify(HUB, "界面关不掉，只能重开脚本", 3)
    end
end

local function makeFloatBall()
    if floatGui and floatGui.Parent then return end
    local gui = new("ScreenGui", {
        Name = "XuFloatBall",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 99999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, lp.PlayerGui)
    floatGui = gui

    local btn = new("TextButton", {
        Name = "Ball",
        Size = UDim2.fromOffset(90, 36),
        Position = UDim2.new(1, -104, 0.5, -18),
        BackgroundColor3 = Color3.fromHex("00D1FF"),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
    }, gui)
    floatBtn = btn

    -- 胶囊横条：圆角 12，青蓝到粉的横向渐变，白色 2 像素描边
    new("UICorner", {CornerRadius = UDim.new(0, 12)}, btn)
    new("UIStroke", {Color = Color3.new(1, 1, 1), Transparency = 0.2, Thickness = 2}, btn)
    local grad = new("UIGradient", {Rotation = 0}, btn)
    grad.Color = ColorSequence.new(Color3.fromHex("00D1FF"), Color3.fromHex("FF6B9D"))

    -- 左侧地球图标（描边圆 + 赤道 + 经线，纯图形画的，不依赖图片资源）
    local icon = new("Frame", {
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.new(0, 11, 0.5, -7),
        BackgroundTransparency = 1,
    }, btn)
    new("UICorner", {CornerRadius = UDim.new(1, 0)}, icon)
    new("UIStroke", {Color = Color3.new(1, 1, 1), Transparency = 0.1, Thickness = 1.4}, icon)
    new("Frame", {
        Size = UDim2.new(1, 2, 0, 1.2),
        Position = UDim2.new(0, -1, 0.5, -0.6),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, icon)
    new("Frame", {
        Size = UDim2.new(0, 1.2, 1, 2),
        Position = UDim2.new(0.5, -0.6, 0, -1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, icon)

    new("TextLabel", {
        Size = UDim2.new(1, -30, 1, 0),
        Position = UDim2.new(0, 30, 0, 0),
        BackgroundTransparency = 1,
        Text = "打开",
        Font = Enum.Font.GothamMedium,
        TextSize = 14,
        TextColor3 = Color3.new(1, 1, 1),
        TextStrokeTransparency = 0.6,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, btn)

    -- 拖动：手指移动就把球挪过去。松手时只看移动了多少，不到 10 像素才算点击，
    -- 这样不会出现「拖了一下顺手把界面关了」的情况
    local pressing, dragStart, startPos, moved = false, nil, nil, 0

    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            pressing = true
            moved = 0
            dragStart = input.Position
            startPos = btn.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    pressing = false
                end
            end)
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if not pressing or not dragStart then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local d = input.Position - dragStart
            local dist = math.abs(d.X) + math.abs(d.Y)
            if dist > moved then moved = dist end
            if dist > 2 then
                btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)

    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if moved < 10 then pcall(toggleUI) end
            pressing = false
        end
    end)
end

----------------------------------------------------------------
-- 无限跳（手机跳跃键）
----------------------------------------------------------------
UIS.JumpRequest:Connect(function()
    if S.infJump then local h=hum(); if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)

----------------------------------------------------------------
-- 自由视角（单指拖动）
----------------------------------------------------------------
do
    local drag, prev
    UIS.InputBegan:Connect(function(i) if S.freeCam and i.UserInputType==Enum.UserInputType.Touch then drag=true; prev=i.Position end end)
    UIS.InputChanged:Connect(function(i)
        if S.freeCam and i.UserInputType==Enum.UserInputType.Touch and drag and prev then
            local d=i.Position-prev
            fcYaw=(fcYaw or 0)-d.X*0.4
            fcPitch=math.clamp((fcPitch or -20)+d.Y*0.3,-80,80)
            prev=i.Position
        end
    end)
    UIS.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.Touch then drag=false; prev=nil end end)
end

local function freeCamStep()
    if not S.freeCam then if oldCam then cam.CameraType=oldCam; oldCam=nil end return end
    if cam.CameraType~=Enum.CameraType.Scriptable then
        oldCam=cam.CameraType; cam.CameraType=Enum.CameraType.Scriptable
        local hd=head() or root(); fcCenter=hd and hd.Position or Vector3.zero
        fcYaw,fcPitch,fcDist=0,-20,18
    end
    local r=root(); local center=fcCenter or (r and r.Position) or Vector3.zero
    local yr,pr=math.rad(fcYaw or 0),math.rad(math.clamp(fcPitch or -20,-80,80))
    local off=Vector3.new(math.cos(pr)*math.sin(yr),math.sin(pr),math.cos(pr)*math.cos(yr))*(fcDist or 18)
    cam.CFrame=CFrame.new(center+off,center)
end

----------------------------------------------------------------
-- 主循环
----------------------------------------------------------------
local fps,ft=0,0

-- 角色部件缓存
-- char() 内部带 CharacterAdded:Wait()，在主循环里调用等于让渲染帧 yield，
-- 角色死亡那一瞬间会卡帧甚至把主循环打断，所以这里一律只读 lp.Character，绝不等待。
-- 另外 noclip / 锚定 / 防抛尸三处原本每帧各跑一次全角色 GetDescendants，
-- 现在合并成一份缓存，0.4 秒刷新一次，三处共用。
local partCache, partCacheT = {}, 0
local noclipWas = false

local function refreshPartCache(dt)
    partCacheT = partCacheT + (dt or 0.016)
    if partCacheT < 0.4 and #partCache > 0 then return end
    partCacheT = 0
    local n = 0
    local c = lp.Character
    if c then
        for _,p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then n = n + 1; partCache[n] = p end
        end
    end
    for i = n + 1, #partCache do partCache[i] = nil end
end

RunService.RenderStepped:Connect(function(dt)
    if not started then return end
    fps=fps+1; ft=ft+dt
    if ft>=1 then wm.Text=HUB.." "..VER.." | FPS "..fps.." | "..#Players:GetPlayers().."人"; fps=0; ft=0 end
    wmGui.Enabled=S.watermark

    local ch = lp.Character
    if not ch then return end
    local r = ch:FindFirstChild("HumanoidRootPart")
    local h = ch:FindFirstChildOfClass("Humanoid")
    if not r or not h then return end

    refreshPartCache(dt)

    -- 仅在用户主动启用移动修改时才写速度/跳跃/重力，保证默认零副作用
    if S.moveMod then pcall(function()
        h.WalkSpeed=S.walkSpeed; h.JumpPower=S.jumpPower; h.UseJumpPower=true
        h.GravityScale=S.lowGrav and 0.1 or S.gravity
    end) elseif S.lowGrav then pcall(function() h.GravityScale=0.1 end) end
    if S.god then pcall(function() h.Health=h.MaxHealth end) end
    if S.noclip then
        noclipWas = true
        for i = 1, #partCache do
            local p = partCache[i]
            if not p:GetAttribute("XuCC") then p:SetAttribute("XuCC",p.CanCollide) end
            p.CanCollide=false
        end
    elseif noclipWas then
        -- 关闭时做一次全量恢复，不走缓存，保证每个部件都还原
        noclipWas = false
        pcall(function()
            local c = lp.Character
            if not c then return end
            for _,p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") and p:GetAttribute("XuCC") ~= nil then
                    p.CanCollide = p:GetAttribute("XuCC")
                    p:SetAttribute("XuCC", nil)
                end
            end
        end)
    end
    if S.anchored then
        for i = 1, #partCache do
            local p = partCache[i]
            if not p.Anchored then pcall(function() p.Anchored=true end) end
        end
    end
    if S.antiFall then pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false); h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false) end) end
    if S.tpWalk then local d=cam.CFrame.LookVector; r.CFrame=r.CFrame+d*(S.walkSpeed*dt*0.5) end
    if S.airWalk and (S.fly==false) then airWalkStep() end
    if S.bridge and not S.fly then pcall(X.bridgeStep) end
    if S.gravGun then pcall(X.gravGunStep) end

    freeCamStep()

    if S.fly then flyStep() else if bg then bg:Destroy();bg=nil end if bv then bv:Destroy();bv=nil end
        if flySeat then pcall(function() h.Sit=false end); flySeat:Destroy();flySeat=nil end h.PlatformStand=false end

    if S.hitbox then
        if not r:GetAttribute("XuHB") then r:SetAttribute("XuHB",true); r.Size=Vector3.new(8,8,8); r.Transparency=0.7; r.CanCollide=false end
    elseif r:GetAttribute("XuHB") then r:SetAttribute("XuHB",false); r.Size=Vector3.new(2,2,1); r.Transparency=0; r.CanCollide=true end

    if S.antiFling then
        for i = 1, #partCache do
            local p = partCache[i]
            -- 只在真的被甩起来（速度异常）时才归零，静止时不做无用写入
            if p.AssemblyLinearVelocity.Magnitude > 30 then p.AssemblyLinearVelocity = Vector3.zero end
        end
    end
    pcall(X.superProtectStep,r)
    pcall(X.antiVoidStep,r)
    if S.spin then
        if not spinAV then spinAV=new("BodyAngularVelocity",{MaxTorque=Vector3.new(1e5,1e5,1e5),P=1000,AngularVelocity=Vector3.new(0,14,0)},r) end
    elseif spinAV then spinAV:Destroy();spinAV=nil end

    -- 高频实时（每帧）
    pcall(aimbotStep)
    pcall(drawFovCircle)
    pcall(X.cameraStep)
    pcall(X.parachuteStep,r,h)
    pcall(function() if S.jetpack then X.jetpackStep(r) end end)
    pcall(function() X.followStep(r) end)
    pcall(X.autoWalkStep)
end)

-- 低频视觉轮询（0.2秒，省CPU）
spawn(function()
    while true do
        if started then
            pcall(boxEsp)
            pcall(X.skeletonEsp)
            pcall(X.xrayStep)
            pcall(X.envStep)
            pcall(X.discoStep)
            pcall(X.radarStep)
            pcall(X.hudStep)
            pcall(X.rainbowStep)
            pcall(X.auraStep)
        end
        task.wait(0.2)
    end
end)

----------------------------------------------------------------
-- 后台轮询
----------------------------------------------------------------
spawn(function() while true do for _,p in ipairs(Players:GetPlayers()) do if p~=lp then pcall(function() espFor(p) end) end end task.wait(0.4) end end)
spawn(function() while true do pcall(interactStep); task.wait(S.fastInteract and 0.5 or 1) end end)
spawn(function() while true do pcall(X.autoDoorStep); task.wait(0.8) end end)
spawn(function() while true do pcall(X.autoCollectStep); task.wait(0.6) end end)
do
    local last=false
    spawn(function() while true do if S.ragdoll~=last then last=S.ragdoll; pcall(function() setRagdoll(S.ragdoll) end) end task.wait(0.2) end end)
end
spawn(function()
    while true do
        if S.fakeLag then pcall(fakeLagStep) end
        if S.loopTp then local t=getTarget(); if t then pcall(function() tpTo(t) end) end end
        if S.loopBring then local t=getTarget(); if t then pcall(function() bring(t) end) end end
        task.wait(0.15)
    end
end)
-- 玩家进出自动刷新下拉
spawn(function()
    while true do
        task.wait(3)
        if Window and ddTarget then pcall(function()
            local cur=S.target
            local list=names()
            ddTarget:Refresh(list,false)
        end) end
    end
end)

----------------------------------------------------------------
-- 重生恢复
----------------------------------------------------------------
lp.CharacterAdded:Connect(function()
    -- 物理对象清理（不关开关，重生后自动重建）
    if flyAttach then flyAttach:Destroy();flyAttach=nil end; if flyAO then flyAO:Destroy();flyAO=nil end; if flyLV then flyLV:Destroy();flyLV=nil end
    if flySeat then flySeat:Destroy();flySeat=nil end; if spinAV then spinAV:Destroy();spinAV=nil end
    setBall(false); ragdolls={}
    -- ESP缓存清空（重生后角色变了，旧缓存失效）
    pcall(clearAllEsp); boxCache={}; pcall(X.clearSkel)
    -- 桥/黑洞/喷气背包对象清理
    if X.bridgeParts then for _,p in ipairs(X.bridgeParts) do pcall(function() p:Destroy() end) end; X.bridgeParts={} end
    pcall(function() X.setBlackHole(false) end)
    pcall(function() X.setJetpack(false) end)
    -- 自由视角/相机模式恢复
    if S.freeCam then S.freeCam=false; if oldCam then cam.CameraType=oldCam; oldCam=nil end end
    pcall(function() X.setCamMode("默认") end)
    -- 命中框属性恢复
    local r=root(); if r and r:GetAttribute("XuHB") then r:SetAttribute("XuHB",false); r.Size=Vector3.new(2,2,1); r.Transparency=0; r.CanCollide=true end
    task.wait(0.5)
    local h=hum() if h and S.moveMod then pcall(function() h.WalkSpeed=S.walkSpeed; h.JumpPower=S.jumpPower end) end
    if S.invis then local c=char(); for _,x in ipairs(c:GetChildren()) do if x:IsA("BasePart") then x.Transparency=1
        elseif x:IsA("Accessory") then local hd=x:FindFirstChild("Handle"); if hd then hd.Transparency=1 end end end end
end)

----------------------------------------------------------------
-- 启动
----------------------------------------------------------------
goBtn.MouseButton1Click:Connect(function()
    wgui:Destroy()
    started=true
    task.defer(function()
        buildUI()
        pcall(makeFloatBall)
        notify(HUB.." "..VER,"加载完成 作者: "..AUTHOR,4)
    end)
end)
notify(HUB.." "..VER,"正在加载...",2)