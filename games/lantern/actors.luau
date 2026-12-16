-- Actors live in local metres. Only the van and the loose practice balls use Rapier.
local G=require("./assets/general/catalogue")
local A=require("articulation")
local P=require("physics-3d")
local paint={"#FFB638","#16ADAC","#E74E4A","#5693EE","#96CE57","#DA66A9"}
local M={}
local world=G.world()
local physics=P.world(0,-12,0,1/120)
local van,bumper
local function place(name,x,y,z,w,h,d,color,r)
    return G.place(world,name,{x=x,y=y,z=z,sx=w,sy=h,sz=d,yaw=r or 0},
        {plain=true,moving=true,color=color})
end
local function erase(object)
    for _,handle in object.handles do world.scene:remove(handle) end
end
local function model()
    local pieces={}
    function pieces:add(...)
        local b=place(...)
        table.insert(self,{asset=b,bind=b.root})
    end
    function pieces:set(x,y,z,yaw)
        local transform=A.zyx(x,y,z,0,yaw)
        for _,part in ipairs(self) do
            G.set(part.asset,nil,A.compose(transform,part.bind))
        end
    end
    function pieces:remove()
        for _,part in ipairs(self) do erase(part.asset) end
    end
    return pieces
end
function M.start()
    van=model()
    local red,cream="#F74736","#FFF2CD"
    van:add("shade-mark",0,.035,0,4.85,1,3.02,"#142943D5")
    van:add("soft-wall",0,.32,0,1.62,.205,11.25,red)
    van:add("soft-wall",-.55,.87,0,.99,.362,11.25,red)
    van:add("wall",.91,.91,0,.46,.263,10.45,"#174059")
    van:add("soft-wall",.42,1.72,0,1.05,.08,11.33,cream)
    van:add("soft-wall",-.64,1.89,0,.82,.056,10.76,cream)
    van:add("soft-wall",1.58,.37,0,.113,.076,11.16,cream)
    van:add("parcel",-.49,2.04,0,1.57,1.42,1.48)
    for _,s in {-1,1} do
        van:add("wall",-.59,1.21,.904*s,.94,.05,.08,cream)
        van:add("wall",-1.59,.6,.557*s,.04,.065,1.86,"#FFBA36")
        van:add("wall",1.611,.68,.517*s,.04,.07,2.05,"#FFF4A6")
        for _,x in {-1.01,1.02} do
            van:add("wheel",x,.017,.861*s,.81,.81,.96,nil,if s<0 then math.pi else 0)
        end
    end
    physics:add({mode="fixed",shape="box",w=150,h=1,d=150,y=-.48})
    bumper=physics:add({mode="kinematic",shape="box",w=3.2,h=1.69,d=1.86,y=.91})
end
-- Cell-specific parcel drones and roadside drop markers are present in the
-- 3x3 gameplay neighbourhood only. Their phases survive a change of origin.
function M.enter(cell,delivered)
    local drone=model()
    drone:add("ball",0,.18,0,2.74,1.25,1.46,paint[cell.colour])
    drone:add("wall",0,.42,0,.26,.033,12.72,"#FFF2C0")
    drone:add("parcel",0,-.17,0,.81,.81,.92)
    cell.drone=drone
    cell.marker=place("column",0,0,0,1.03,.49,1.03,"#16334A")
    M.label(cell,delivered)
end
function M.label(cell,done)
    if cell.flag then erase(cell.flag) end
    cell.done=done
    cell.flag=place(if done then "ball" else "parcel",0,0,0,1.46,1.46,1.46,
        if done then "#5BF5AF" else nil)
end
function M.leave(cell)
    cell.drone:remove()
    erase(cell.marker)
    erase(cell.flag)
    cell.drone,cell.marker,cell.flag=nil,nil,nil
    cell.px,cell.pz=nil,nil
end
function M.fly(cell,time)
    local angle=time*.5+cell.phase*math.pi/128
    local x,z=cell.x,cell.z
    cell.drone:set(x+7*math.sin(angle),6.17+.28*math.sin(2*angle),z+5.19*math.cos(angle),angle)
    if cell.px~=x or cell.pz~=z then
        G.set(cell.marker,nil,{x=x+3.97,y=.16,z=z+4.14,sx=1.03,sy=.49,sz=1.03})
        cell.px,cell.pz=x,z
    end
    G.set(cell.flag,nil,{x=x+3.97,y=1.75+.167*math.sin(time*3.55+angle),z=z+4.14,
        yaw=time*1.78,sx=1.46,sy=1.46,sz=1.46})
end
local function spot(cell,n)
    local group=math.floor((n-1)/2)
    local along=6.02+(group%8)*.91
    local across=(math.floor(group/8)-1)*.83
    if not cell.stress then across=.1 end
    if n%2==0 then return cell.x+along,cell.z+across end
    return cell.x-across,cell.z+along
end
function M.activate(cell,n)
    cell.balls={}
    cell.stress=n>4
    for i=1,n do
        local x,z=spot(cell,i)
        local body=physics:add(G.body("ball",{x=x,y=.55+(i%4)*.39,z=z}))
        local item=place("ball",x,.265+(i%4)*.39,z,1,1,1,paint[(i+cell.colour)%6+1])
        cell.balls[i]={body=body,item=item}
    end
end
function M.deactivate(cell)
    for _,ball in cell.balls do
        erase(ball.item)
        physics:remove(ball.body)
    end
    cell.balls=nil
end
function M.shift(dx,dz)
    local x,y,z,qx,qy,qz,qw=physics:pose(bumper)
    physics:set_pose(bumper,x-dx,y,z-dz,qx,qy,qz,qw)
end
function M.translate(cell,dx,dz)
    for _,ball in cell.balls do
        local x,y,z,qx,qy,qz,qw=physics:pose(ball.body)
        physics:set_pose(ball.body,x-dx,y,z-dz,qx,qy,qz,qw)
    end
end
function M.statistics(state)
    local info=physics:statistics()
    state.bodies,state.awake,state.contacts=info.bodies,info.awake,info.contacts
end
function M.step(cells,state,pulse)
    local px,pz,a=state.x,state.z,state.angle
    van:set(px,0,pz,a)
    physics:set_target(bumper,px,.91,pz,0,math.sin(a*.5),0,math.cos(a*.5))
    if pulse then
        for _,cell in ipairs(cells) do
            for _,ball in cell.balls do
                local x,_,z=physics:pose(ball.body)
                local dx,dz=x-px,z-pz
                local d=dx*dx+dz*dz
                if d<225 or state.stress then
                    local k=2.7/math.max(1,math.sqrt(d))
                    physics:impulse(ball.body,k*dx,3.99,k*dz)
                    state.impulses+=1
                end
            end
        end
    end
    physics:step()
    for _,cell in ipairs(cells) do
        for i,ball in cell.balls do
            local x,y,z=physics:pose(ball.body)
            -- Recycle wandering practice balls before they cross a plot boundary.
            local dx,dz=math.abs(x-cell.x),math.abs(z-cell.z)
            if math.max(dx,dz)>15.75 or math.min(dx,dz)>3.4 or y>9 then
                x,z=spot(cell,i)
                y=1.4
                physics:set_pose(ball.body,x,y,z)
                physics:set_velocity(ball.body,0,0,0,0,0,0)
            end
            if x~=ball.x or y~=ball.y or z~=ball.z then
                G.set(ball.item,nil,{x=x,y=y-.285,z=z})
                ball.x,ball.y,ball.z=x,y,z
            end
        end
    end
    M.statistics(state)
end
function M.draw() world.scene:draw() end
return M
