-- Optional replay audit. Bound to benchmark seed 33 so it never stalls normal play.
local Kit=require("pose-kit")
local C=require("spatial-construction")
local R=require("./robots")
local Shop=require("./shop")
local cast=require("./cast")
return function(s)
    if s.phase~="fight" then return end
    local rows=s.audits
    for _,a in s.fighters do
        local k=a.stun>0 and "launch" or a.dash>0 and "boost" or a.action=="jab" and a.age==6 and "punch"
            or a.action=="toss" and a.age==6 and "windup" or a.step==0 and "hover" or "move"
        local name=cast[a.id].species
        local label=name.."-"..k
        if a.out==0 and not rows[label] then
            local parts=R[a.id].snapshot.parts
            local envelope={}
            for _,part in {"portFoot","starFoot","dome","portHand","starHand"} do
                local key=part=="dome" and "helmet" or part:find("Hand") and "mitt" or "shoe"
                local m=Shop.meshes[name..key]
                local result=C.inspect(m,{pose=label,model=parts[part].model})
                assert(result.ok and result.verified,label.." / "..part)
                envelope[part]=result.bounds
            end
            local function measure(key,one,two)
                local m=Shop.meshes[name..key]
                local r=C.clearance(m,m,{a={model=parts[one].model},b={model=parts[two].model},gap=.01})
                return Kit.checkedClearance(r,.01)
            end
            rows[label]={bounds=envelope,boots=measure("shoe","portFoot","starFoot"),gloves=measure("mitt","portHand","starHand")}
            break
        end
    end
end
