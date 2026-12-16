-- ATLAS / human 0.2 • construction in cm, Y up, +Z anterior. Runs in a coroutine.
local S=require("spatial-render")
local C=require("spatial-construction")
local Rig=require("./assets/human/rig")
local Shape=require("./assets/human/shape")
local folder="assets/human/"
local schema=assert(vxl.json_decode(vxl.asset_text(folder.."schema.json")))
local inputs={folder.."schema.json",folder.."surface.skin",folder.."finish.skin",folder.."human.luau",folder.."rig.luau",folder.."shape.luau"}
for _,f in schema.chunks do table.insert(inputs,folder..f..".skin") end
local H={sample=Rig.sample,anchors=schema.anchors,controls={"height","form","muscle","fat","breast","buttocks"}}
for _,n in schema.regions do table.insert(H.controls,n) end
for _,n in Shape.controls do table.insert(H.controls,n) end
H.range=Shape.limit
local keys={}
for i,k in H.controls do keys[k]=i end
function H.describe(description)
    local d={height=172}
    for name,value in description do
        assert(keys[name] and type(value)=="number" and value==value,"invalid anatomy field "..tostring(name))
        d[name]=value
    end
    for _,key in H.controls do
        d[key]=math.clamp(d[key] or 0,H.range(key))
    end
    return d
end
local function coefficients(description)
    local d=Shape.composition(description)
    local mix={}
    local function add(key,w)
        if math.abs(w)>1e-7 then table.insert(mix,{key,w}) end
    end
    add("form",d.form)
    -- Piecewise trilinear muscle/fat interaction within each form endpoint.
    for i=0,1 do
        local a=(1+(i*2-1)*d.form)*.5
        for j=0,2 do
            local b=math.max(0,1-math.abs(j-1-d.muscle))
            for k=0,2 do
                local c=math.max(0,1-math.abs(k-1-d.fat))
                if j~=1 or k~=1 then add("m"..i..j..k,a*b*c) end
            end
        end
    end
    for _,key in schema.regions do
        local v=Shape.response(key,d[key])
        if key=="hands" then v=math.max(-1,v) end
        if key=="bridge" then v=math.max(-.73,v) end
        if key=="abs" and v<0 then v*=.52 end
        if key=="eyeHeight" then v*=1-.31*math.abs(d.opening) end
        if key=="jawDrop" then v*=1-.17*math.abs(d.lowerFace) end
        if key=="neckLength" and v<0 then v*=.68 end
        if key=="shoulders" and v<0 then v*=.83 end
        add(key..(if v<0 then "N" else "P"),math.abs(v))
    end
    -- Keep general circumference (chest, hips) distinct from regional volume.
    local masculine=.5+.5*d.form
    local soft=.5+.5*d.fat
    if d.breast~=0 then
        local endKey=if d.breast<0 then "N" else "P"
        local size=math.abs(d.breast)
        local tissue=1-masculine+masculine*(.055+.14*soft)
        for j=0,2 do
            for k=0,2 do
                local w=math.max(0,1-math.abs(j-1-d.muscle))*math.max(0,1-math.abs(k-1-d.fat))
                add("bust"..endKey..j..k,w*tissue*size*(if d.breast>0 then .52 else .81))
            end
        end
        add("pec"..endKey,masculine*size*(.61+.13*d.muscle))
    end
    if d.buttocks~=0 then
        local direction=if d.buttocks<0 then "N" else "P"
        local weight=math.abs(d.buttocks)
        add("gluteWide"..direction,(1-masculine)*weight*(.79+.11*d.fat))
        add("gluteRear"..direction,masculine*weight*(.71+.12*d.muscle))
    end
    local pec=Shape.response("pecs",d.pecs)
    add(if pec<0 then "pecN" else "pecP",math.abs(pec)*.83)
    add("relief",d.definition*1.29)
    add("mantle",d.coverage*(1-.49*math.abs(d.fat)))
    add("brachial",.88*math.max(0,d.upperArms)+.21*math.max(0,d.muscle))
    return mix
end
local function skeleton(d,mix)
    local L=schema.landmarks
    local p={} for i,v in L.base do p[i]=v end
    for _,term in mix do
        local delta=L[term[1]]
        if delta then
            if delta[1]==0 then
                for k=2,#delta,2 do p[delta[k]]+=term[2]*delta[k+1]*.2 end
            else
                for k=2,#delta do p[k-1]+=term[2]*delta[k]*.2 end
            end
        end
    end
    local raw={}
    for i,key in schema.joints do raw[key]={p[3*i-2]/2000,p[3*i-1]/2000,p[3*i]/2000} end
    local map=Shape.frame(d,raw)
    local lo,hi=1e8,-1e8
    for k=#schema.joints*3+2,#p,3 do
        local _,y=map.point(p[k-1]/2000,p[k]/2000,p[k+1]/2000)
        lo=math.min(lo,y) hi=math.max(hi,y)
    end
    local scale=d.height/(hi-lo)
    local bind,slot={},{}
    for i,key in schema.joints do
        local x,y,z=map.joint(key,table.unpack(raw[key]))
        bind[key]={x*scale,(y-lo)*scale,z*scale}
        slot[key]=i
    end
    return {bind=bind,slot=slot,scale=scale,base=lo*scale,body=d,map=map,
        names=schema.joints,extra=schema.extra,supports=schema.supports}
end
-- The source files are bounded UTF8 text assets. Decode once per editing session.
local dict={[61]=0}
local chars="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
for i=1,64 do dict[string.byte(chars,i)]=i-1 end
local cache={}
local function decode(name)
    if cache[name] then return cache[name] end
    local src=vxl.asset_text(folder..name..".skin")
    local b=buffer.create(#src/4*3)
    for i=1,#src,4 do
        if i%24000==1 then coroutine.yield() end
        local a,c,d,e=string.byte(src,i,i+3)
        local k=(i-1)*.75
        buffer.writeu8(b,k,dict[a]*4+math.floor(dict[c]/16))
        buffer.writeu8(b,k+1,dict[c]*16+math.floor(dict[d]/4))
        buffer.writeu8(b,k+2,dict[d]*64+dict[e])
    end
    cache[name]=b
    return b
end
local template
local function topology()
    if template then return template end
    local a,b2=decode("surface"),decode("finish")
    local buf=buffer.create(buffer.len(a)+buffer.len(b2))
    buffer.copy(buf,0,a)
    buffer.copy(buf,buffer.len(a),b2)
    local m=3*(schema.n+#schema.joints)
    local p,i,j,w,c,b={},{},{},{},{},{}
    local colors={"#DBCBB7","#537476","#45666B"}
    for _,rgb in {{179,134,119},{119,98,83}} do
        for v=1,9 do
            local function f(a,b) return math.floor(a+(b-a)*v/9+.5) end
            table.insert(colors,string.format("#%02X%02X%02X",f(219,rgb[1]),f(203,rgb[2]),f(183,rgb[3])))
        end
    end
    for n=1,m do
        if n%12000==0 then coroutine.yield() end
        p[n]=buffer.readi16(buf,(n-1)*2)/2000
    end
    local pos=m*2
    for n=1,3*schema.tri do
        if n%16000==0 then coroutine.yield() end
        i[n]=buffer.readu16(buf,pos) pos+=2
    end
    colors[22]="#725447" colors[23]="#402D2A" colors[24]="#805F51"
    for n=1,schema.n do
        if n%1600==0 then coroutine.yield() end
        for k=0,3 do
            local lane=4*n-3+k
            j[lane]=buffer.readu8(buf,pos+k)
            w[lane]=buffer.readu8(buf,pos+k+4)/255
        end
        c[n]=colors[1+buffer.readu8(buf,pos+8)]
        pos+=9
    end
    for n=1,schema.n*3 do b[n]=buffer.readi16(buf,pos)*.0001 pos+=2 end
    local result={p=p,i=i,j=j,w=w,c=c,b=b}
    result.patch=Shape.neighbours(result)
    template=result
    return template
end
function H.warm()
    topology()
    for _,n in schema.chunks do decode(n) end
end
local function eye(t,actor,key)
    local p,c,b,j,w,ix=t.p,t.c,t.b,t.j,t.w,t.i
    local center=actor.bind[key]
    local r=actor.map.radius*actor.scale
    local d=actor.body
    local iris=math.exp(.25*d.iris)
    local pupil=math.exp(.38*d.pupil)
    local function ring(phi)
        if phi<=.166 then return phi*iris*pupil end
        if phi<=.413 then return phi*iris end
        return .413*iris+(phi-.413)*(math.pi-.413*iris)/(math.pi-.413)
    end
    local function vertex(phi,a,col)
        phi=ring(phi)
        local d=r*math.sin(phi)
        local k=#p
        p[k+1]=center[1]+d*math.cos(a)
        p[k+2]=center[2]+d*math.sin(a)
        p[k+3]=center[3]+r*math.cos(phi)
        b[k+1],b[k+2],b[k+3]=0,.93*(center[2]-.013*actor.scale*actor.map.head-p[k+2]),-.38*r
        c[#c+1]=col
        local n=#j
        for h=1,4 do j[n+h]=if h==1 then actor.slot[key] else 0 w[n+h]=if h==1 then 1 else 0 end
        return #c
    end
    local function tri(x,y,z)
        local k=#ix ix[k+1],ix[k+2],ix[k+3]=x,y,z
    end
    local pole=vertex(0,0,"#24231E")
    local old
    for _,pair in {{.144,"#211F1B"},{.166,"#554530"},{.318,"#746045"},{.367,"#483F30"},
        {.39,"#353833"},{.413,"#B9AE9E"},{.48,"#E3D9C6"},{.58,"#DFD5C3"},{.7,"#D5CAB7"},
        {.85,"#C5B7A8"},{1.1,"#AA998C"},{1.42,"#99877B"},{1.82,"#786960"},{2.25,"#726256"},{2.65,"#716459"}} do
        local row={}
        for n=1,44 do
            local a=(n-1)*math.pi/22
            row[n]=vertex(pair[1],a,if (n==15 or n==16 or n==17) and pair[1]==.166 then "#F9EBCD" else pair[2])
        end
        for n=1,#row do
            local next=n%#row+1
            if old then tri(old[n],row[n],row[next]) tri(old[n],row[next],old[next])
            else tri(pole,row[n],row[next]) end
        end
        old=row
    end
    local back=vertex(math.pi,0,"#756256")
    for n=1,#old do tri(back,old[n%#old+1],old[n]) end
end
-- Live edits use small draw ranges. Work on a single shared normal field before
-- partitioning by triangle index so duplicate boundary samples shade identically.
local function publish(t)
    local p,ix=t.p,t.i
    local normals=table.create(#p,0)
    local function accumulate(k,x,y,z)
        normals[k-2]+=x normals[k-1]+=y normals[k]+=z
    end
    for i=1,#ix,3 do
        if i%5400==1 then coroutine.yield() end
        local a,b,c=ix[i]*3,ix[i+1]*3,ix[i+2]*3
        local x,y,z=p[b-2]-p[a-2],p[b-1]-p[a-1],p[b]-p[a]
        local u,v,w=p[c-2]-p[a-2],p[c-1]-p[a-1],p[c]-p[a]
        local dx,dy,dz=y*w-z*v,z*u-x*w,x*v-y*u
        accumulate(a,dx,dy,dz) accumulate(b,dx,dy,dz) accumulate(c,dx,dy,dz)
    end
    local chunks={}
    for start=1,#ix,21000 do
        local pos,indices,colors,norm,j,w,blink,map={},{},{},{},{},{},{},{}
        for k=start,math.min(#ix,start+20999) do
            if (k-start)%4200==0 then coroutine.yield() end
            local id=ix[k]
            local dest=map[id]
            if not dest then
                dest=#colors+1 map[id]=dest colors[dest]=t.c[id]
                for h=0,2 do
                    local to,from=3*dest-h,3*id-h
                    pos[to],norm[to],blink[to]=p[from],normals[from],t.b[from]
                end
                for h=0,3 do
                    local to,from=4*dest-h,4*id-h
                    j[to],w[to]=t.j[from],t.w[from]
                end
            end
            indices[#indices+1]=dest
        end
        coroutine.yield()
        table.insert(chunks,S.mesh(pos,indices,colors,{joints=j,weights=w,normals=norm,correction=blink}))
        coroutine.yield()
    end
    return chunks
end
local function sculpt(actor,mix,observe,live)
    local m=topology()
    local p=table.clone(m.p)
    for _,term in mix do
        local info=schema.fields[term[1]]
        local buf=decode(schema.chunks[info[1]])
        local k,amount=info[2],term[2]*.0001
        for n=1,info[3] do
            if n%3400==0 then coroutine.yield() end
            local j=n
            if not info[4] then j=buffer.readu16(buf,k) k+=2 end
            j=j*3
            p[j-2]+=buffer.readi16(buf,k)*amount
            p[j-1]+=buffer.readi16(buf,k+2)*amount
            p[j]+=buffer.readi16(buf,k+4)*amount
            k+=6
        end
    end
    for k=#p,schema.n*3+1,-1 do p[k]=nil end
    local t={p=p,i=table.clone(m.i),c=table.clone(m.c),j=table.clone(m.j),w=table.clone(m.w),b=table.clone(m.b)}
    for k=1,#p,3 do
        if k%4500==1 then coroutine.yield() end
        local x,y,z,closure=actor.map.point(p[k],p[k+1],p[k+2])
        p[k],p[k+1],p[k+2]=x*actor.scale,y*actor.scale-actor.base,z*actor.scale
        local rim=math.abs(m.p[k])
        local corner=math.clamp((.20-rim)*15,0,1)
        t.b[k+1]=closure*actor.scale*m.b[k+1]*(1-.26*corner*corner)
    end
    coroutine.yield()
    Shape.fair(actor.body,p,m.patch,t.b,m.b)
    if observe then observe(t,actor) end
    if live then actor.chunks=publish(t) return nil end
    return S.mesh(p,t.i,t.c,{smooth=true,joints=t.j,weights=t.w,correction=t.b})
end
-- Supply a stable name only for prepared actors. Omitting it always evaluates
-- the live mathematical model and leaves all prepared actors immutable.
local function build(description,name,live,observe)
    local d=H.describe(description)
    local mix=coefficients(d)
    local actor=skeleton(d,mix)
    local params={}
    for _,k in H.controls do table.insert(params,string.format("%.17g",d[k])) end
    local id=table.concat(params,",")
    local path=if name then "assets/cooked/native/atlas2-"..name..".vxc" else ""
    local mesh
    if name then mesh=S.prepared_mesh_read(path,2,id,inputs) end
    actor.hit=mesh~=nil
    if not mesh then
        mesh=sculpt(actor,mix,observe,live)
        if name then mesh=S.prepared_mesh_store(path,2,id,inputs,mesh) end
    end
    actor.mesh=mesh
    coroutine.yield()
    local irisPath=if name then "assets/cooked/native/atlas2-"..name.."-eyes.vxc" else ""
    local eyes
    if name then eyes=S.prepared_mesh_read(irisPath,2,id,inputs) end
    actor.eyeHit=eyes~=nil
    if not eyes then
        local t={p={},i={},c={},j={},w={},b={}}
        eye(t,actor,"eyeL") eye(t,actor,"eyeR")
        eyes=S.mesh(t.p,t.i,t.c,{smooth=true,joints=t.j,weights=t.w,correction=t.b})
        if name then eyes=S.prepared_mesh_store(irisPath,2,id,inputs,eyes) end
    end
    actor.eyes=eyes
    if live then
        actor.triangles=schema.tri+2640
        return actor
    end
    local e=C.inspect(eyes)
    assert(e.ok and e.verified)
    local report=C.inspect(mesh)
    assert(report.verified and report.ok,vxl.json_encode(report.issues[1] or {}))
    actor.triangles=report.triangles+e.triangles actor.bytes=report.retained_bytes+e.retained_bytes
    return actor
end
function H.build(description,name,observe) return build(description,name,false,observe) end
-- Updates have a shorter time budget. Full inspection belongs to preparation or
-- an offline probe. The native mesh constructor still validates its input.
function H.edit(description) return build(description,nil,true) end
function H.draw(actor,pose,model)
    if actor.chunks then
        for _,part in actor.chunks do S.draw(part,model,pose) end
    else S.draw(actor.mesh,model,pose) end
    S.draw(actor.eyes,model,pose)
end
return H
