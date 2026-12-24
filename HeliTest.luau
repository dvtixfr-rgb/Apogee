-- Helicopter lock-on test 0.1. H toggles while seated. F remains native.
local Players=game:GetService("Players")
local Input=game:GetService("UserInputService")
local Run=game:GetService("RunService")
local me=Players.LocalPlayer
local K=Enum.KeyCode
local clock=os.clock
local models={SmallHelicopter=true,BigHelicopter=true,VipHelicopter=true,VIPHelicopter=true,Helicopter=true}
local function aircraft(h)
    local p=h and h.SeatPart
    while p and p~=workspace do
        if models[p.Name] and p:IsA("Model") then return p end
        p=p.Parent
    end
end
local function pilot()
    local c=me.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    if h and h.Health>0 then return aircraft(h),h.SeatPart end
end
local function opponent(p)
    if p==me or p.Parent~=Players or p.Neutral or me.Neutral or not p.Team or not me.Team or p.Team==me.Team then return end
    local c=p.Character
    local h=c and c:FindFirstChildOfClass("Humanoid")
    local root=c and c:FindFirstChild("HumanoidRootPart")
    if h and h.Health>0 and root and root:IsDescendantOf(workspace) then return root,h end
end
if shared.HeliTestStop then shared.HeliTestStop() end
local heli,seat,scanner,loop,held
local untilTime=0
local queue,active,hooks={},{},{}
local function log(msg) print("[Heli 0.1] "..msg) end
local function disable()
    if scanner then scanner:Disconnect() scanner=nil end
    if loop then loop:Disconnect() loop=nil end
    heli,seat,held,untilTime=nil,nil,false,0
    queue,active={},{}
end
local function clearPath(origin,root,h,pair)
    local ignore={me.Character,heli,pair[1],pair[2]}
    local air=aircraft(h)
    if air then table.insert(ignore,air) end
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances=ignore
    local hit=workspace:Raycast(origin,root.Position-origin,params)
    return not hit or hit.Instance:IsDescendantOf(root.Parent)
end
local function launch(a,b)
    local pair={a.r,b.r}
    local origin=(a.r.Position+b.r.Position)*.5
    local best=math.cos(math.rad(30))
    local target,part
    for _,p in ipairs(Players:GetPlayers()) do
        local root,h=opponent(p)
        if root then
            local d=root.Position-origin
            local score=d.Magnitude>1 and d.Unit:Dot(a.dir) or -1
            if score>best and clearPath(origin,root,h,pair) then
                best,target,part=score,p,root
            end
        end
    end
    if not target then return log("Pair matched | no visible opposing team in cone") end
    for _,item in ipairs({a,b}) do
        item.target,item.root,item.pair=target,part,pair
        item.check=0
        active[item.r]=item
    end
    log("Pair matched | guiding 2 toward @"..target.Name)
end
local function accept(item,now)
    local r=item.r
    if not r.Parent then return false end
    local uid=r:GetAttribute("ShooterUserId")
    local creator=r:FindFirstChild("creator") or r:FindFirstChild("Creator")
    if uid~=nil and tonumber(uid)~=me.UserId then return false end
    if creator and creator:IsA("ObjectValue") and creator.Value and creator.Value~=me and creator.Value~=me.Character then return false end
    local motor=r:FindFirstChildOfClass("BodyVelocity")
    if not motor or motor.Velocity.Magnitude<1 then return nil end
    if r.Anchored or math.abs(motor.Velocity.Magnitude-200)>25 then return false end
    item.motor,item.dir=motor,motor.Velocity.Unit
    local rel=item.pos-item.seatPos
    local ahead=rel:Dot(item.dir)
    return ahead>=-3 and ahead<65 and (rel-item.dir*ahead).Magnitude<22
end
local function collect(now)
    for i=#queue,1,-1 do
        local a=queue[i]
        if now-a.time>.18 or not a.r.Parent then
            table.remove(queue,i)
        elseif now-a.time>=.012 then
            local ok=accept(a,now)
            if ok==false then table.remove(queue,i)
            elseif ok then
                for j=i+1,#queue do
                    local b=queue[j]
                    local diff=b.pos-a.pos
                    if b.dir and b.time-a.time<.075 and b.dir:Dot(a.dir)>.98
                      and math.abs(diff.Magnitude-7)<1.5 and math.abs(diff:Dot(a.dir))<2 then
                        table.remove(queue,j)
                        table.remove(queue,i)
                        launch(a,b)
                        break
                    end
                end
            end
        end
    end
end
local function steer(a,now,dt)
    local r=a.r
    if not r.Parent or a.motor.Parent~=r or now-a.time>10 then return false end
    local root,h=opponent(a.target)
    if root~=a.root then return false end
    if now>=a.check then
        a.check=now+.08
        if not clearPath(r.Position,root,h,a.pair) then return false end
    end
    local delta=root.Position-r.Position
    if delta:Dot(a.dir)<=0 then return false end
    local aim=delta+root.AssemblyLinearVelocity*math.min(.65,delta.Magnitude/200)
    if aim.Magnitude<.01 then return false end
    local angle=math.acos(math.clamp(a.dir:Dot(aim.Unit),-1,1))
    a.dir=a.dir:Lerp(aim.Unit,math.min(1,6*dt/math.max(.001,angle))).Unit
    a.motor.Velocity=a.dir*200
    return true
end
local function enable(model,driver)
    heli,seat=model,driver
    local debris=workspace:FindFirstChild("Debris")
    local bin=debris and debris:FindFirstChild("Explosives")
    if not bin then disable() return log("Explosives folder missing") end
    scanner=bin.ChildAdded:Connect(function(r)
        if r.Name~="Missile" or not r:IsA("BasePart") then return end
        if not held and clock()>untilTime and not Input:IsKeyDown(K.F) then return end
        table.insert(queue,{r=r,pos=r.Position,seatPos=seat.Position,time=clock()})
    end)
    loop=Run.PreSimulation:Connect(function(dt)
        local modelNow,driverNow=pilot()
        if modelNow~=heli or driverNow~=seat then disable() return log("OFF | seat changed") end
        local now=clock()
        if #queue>0 then collect(now) end
        for r,a in pairs(active) do
            if not steer(a,now,dt) then active[r]=nil end
        end
    end)
    log("ON | F fires normally")
end
local function bind(signal,fn) table.insert(hooks,signal:Connect(fn)) end
bind(Input.InputBegan,function(key,processed)
    if Input:GetFocusedTextBox() then return end
    if key.KeyCode==K.H and not processed then
        if heli then disable() return log("OFF") end
        local model,driver=pilot()
        if not model then return log("Sit in a helicopter first") end
        enable(model,driver)
    elseif heli and key.KeyCode==K.F then
        held=true
        untilTime=clock()+.35
    end
end)
bind(Input.InputEnded,function(key)
    if key.KeyCode==K.F and held then held=false untilTime=clock()+.3 end
end)
bind(Input.WindowFocusReleased,disable)
bind(me.CharacterRemoving,disable)
local function shutdown()
    disable()
    for _,hook in ipairs(hooks) do hook:Disconnect() end
    if shared.HeliTestStop==shutdown then shared.HeliTestStop=nil end
end
shared.HeliTestStop=shutdown
log("Ready | H toggles helicopter lock")
