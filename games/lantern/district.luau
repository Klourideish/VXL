-- The index owns stable addresses. This module owns transient scene handles.
local W=require("world-stream")
local Scene=require("spatial-scene")
local Actors=require("./actors")
local build=require("./crossing")
local width=512
local templates,proxies={},{}
local batch=Scene.new(32)
local stream
local cells={}
local flying,rolling={},{}
local M={width=width}
local function key(x,z)
    if x<0 or z<0 or x>=width or z>=width then return nil end
    return z*width+x+1
end
local function show(cell,dense)
    local template=templates[cell.plan]
    local options=if dense then nil else {proxy=proxies[cell.plan].scene,distance=62,max_distance=112}
    cell.handle=batch:attach(template.scene,cell.x,0,cell.z,options)
    cell.dense=dense
end
local function stop(cell)
    if cell.balls then Actors.deactivate(cell) end
    if cell.drone then Actors.leave(cell) end
end
function M.activate(s,cx,cz)
    local dx,dz=32*(cx-s.cx),32*(cz-s.cz)
    local required,near,live,ahead={},{},{},{}
    local play,sim={},{}
    local radius=if s.dense then 7 else 3
    for j=-4,4 do for i=-radius-1,radius+1 do
        local id=key(cx+i,cz+j)
        if not id then continue end
        if math.abs(i)<=radius and math.abs(j)<=3 then
            table.insert(required,id)
        else
            table.insert(ahead,id)
        end
        if math.max(math.abs(i),math.abs(j))<=1 then
            table.insert(near,id)
            play[id]=true
        end
        if math.abs(i)+math.abs(j)<=1 then
            table.insert(live,id)
            sim[id]=true
        end
    end end
    -- The preceding speculative ring covers every normal one-step handoff.
    stream:plan({visible=required,gameplay=near,physics=live,prefetch=ahead})
    local change=stream:commit()
    for _,id in change.left do
        local c=cells[id]
        stop(c)
        batch:detach(c.handle)
        cells[id]=nil
    end
    for _,id in change.entered do
        local page=stream:page(id)
        local plan=buffer.readu8(page,0)
        cells[id]={id=id,plan=plan,phase=buffer.readu8(page,1),colour=buffer.readu8(page,2)}
    end
    if dx~=0 or dz~=0 then
        Actors.shift(dx,dz)
        s.transitions+=1
    end
    -- Release before admitting, regardless of traversal direction. The peak now
    -- equals the steady five-cell physics footprint even when heading west.
    for _,c in ipairs(flying) do
        if c.drone and not play[c.id] then stop(c)
        elseif c.balls and not sim[c.id] then Actors.deactivate(c) end
    end
    table.clear(flying)
    table.clear(rolling)
    s.placements,s.parts=0,0
    for _,id in ipairs(required) do
        local c=cells[id]
        c.x=W.relative((id-1)%width,0,cx,32)
        c.z=W.relative(math.floor((id-1)/width),0,cz,32)
        if c.handle and c.dense==s.dense then
            batch:move_region(c.handle,c.x,0,c.z)
        else
            if c.handle then batch:detach(c.handle) end
            show(c,s.dense)
        end
        if play[id] then
            if not c.drone then
                local done=stream:read(id,"drop")=="1"
                if done then s.restored+=1 end
                Actors.enter(c,done)
            end
            table.insert(flying,c)
            if sim[id] then
                if c.balls then
                    if dx~=0 or dz~=0 then Actors.translate(c,dx,dz) end
                else Actors.activate(c,if s.stress then 48 else 4) end
                table.insert(rolling,c)
            end
        end
        s.placements+=templates[c.plan].n
        s.parts+=templates[c.plan].parts
    end
    s.cx,s.cz=cx,cz
    s.address=key(cx,cz)
    s.admitted+=#change.entered
    s.retired+=#change.left
    local stats=stream:stats()
    -- Host timings and worker progress are observers only. No gameplay reads them.
    s.stream={wait_ms=stats.wait_ms,max_wait_ms=stats.max_wait_ms or 0,
        blocked_commits=stats.blocked_commits or 0,commits=stats.commits,
        reads=stats.reads,cancelled=stats.cancelled,bytes_read=stats.bytes_read}
    s.resident,s.gameplay,s.physics,s.prefetch=stats.resident,#flying,#rolling,stats.prefetch
    s.done=cells[s.address].done
    s.district=math.ceil(cells[s.address].plan/2)
end
function M.load(s)
    if #templates<8 then
        local t=build(#templates+1,false)
        if #templates>0 then assert(t.n==templates[1].n) end
        table.insert(templates,t)
        return false
    elseif #proxies<8 then
        table.insert(proxies,build(#proxies+1,true))
        return false
    end
    stream=W.open()
    assert(stream:stats().addressable==width*width)
    s.total=width*width*templates[1].n
    s.perBlock=templates[1].n
    Actors.start()
    M.activate(s,s.cx,s.cz)
    for _,cell in ipairs(flying) do Actors.fly(cell,0) end
    Actors.statistics(s)
    return true
end
function M.stress(s)
    s.stress=true
    for _,cell in ipairs(rolling) do
        Actors.deactivate(cell)
        Actors.activate(cell,48)
    end
end
function M.tick(s,deliver,pulse)
    if deliver and not s.done and math.max(math.abs(s.x),math.abs(s.z))<=9.5 then
        local cell=cells[s.address]
        stream:edit(cell.id,"drop","1")
        stream:checkpoint()
        Actors.label(cell,true)
        s.done=true
        s.deliveries+=1
        s.receipt=s.tick
    end
    for _,cell in ipairs(flying) do Actors.fly(cell,s.tick/120) end
    Actors.step(rolling,s,pulse)
end
function M.draw()
    batch:draw()
    Actors.draw()
end
function M.stats() return batch:statistics() end
return M
