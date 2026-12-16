local spatial = require("spatial-render")
local physics2 = require("physics")
local physics3 = require("physics-3d")
local emotion = require("character-emotion")

local Studio = {}
local identity = spatial.transform({})
local TAU = 2 * math.pi
local EMPTY = {}

local function rgba(color, opacity)
    color = color or "#FFFFFF"
    local alpha = if #color == 9 then tonumber(string.sub(color,8,9),16) or 255 else 255
    return string.sub(color,1,7) .. string.format("%02X",math.floor(math.clamp(alpha*opacity,0,255)))
end

local function multiply(a,b)
    local c = table.create(16)
    for column = 0,12,4 do
        for row = 1,4 do
            c[column+row] = a[row]*b[column+1]+a[4+row]*b[column+2]+a[8+row]*b[column+3]+a[12+row]*b[column+4]
        end
    end
    return c
end

local function at(m,x,y,z)
    return m[1]*x+m[5]*y+m[9]*z+m[13],
        m[2]*x+m[6]*y+m[10]*z+m[14],
        m[3]*x+m[7]*y+m[11]*z+m[15]
end

local function scaleOf(m)
    return math.sqrt(m[1]^2+m[2]^2+m[3]^2),
        math.sqrt(m[5]^2+m[6]^2+m[7]^2),
        math.sqrt(m[9]^2+m[10]^2+m[11]^2)
end

local function trs(t, flat)
    return spatial.transform({
        x=t.x,y=t.y,z=if flat then 0 else t.z,
        yaw=if flat then 0 else t.ry,pitch=if flat then 0 else t.rx,roll=t.rz,
        sx=t.sx,sy=t.sy,sz=if flat then 1 else t.sz,
    })
end

local function quatPose(x,y,z,qx,qy,qz,qw,sx,sy,sz)
    local xx, xy, xz = qx*qx, qx*qy, qx*qz
    local yy, yz, zz = qy*qy, qy*qz, qz*qz
    local xw, yw, zw = qx*qw, qy*qw, qz*qw
    return {
        (1-2*(yy+zz))*sx, 2*(xy+zw)*sx, 2*(xz-yw)*sx, 0,
        2*(xy-zw)*sy, (1-2*(xx+zz))*sy, 2*(yz+xw)*sy, 0,
        2*(xz+yw)*sz, 2*(yz-xw)*sz, (1-2*(xx+yy))*sz, 0,
        x,y,z,1,
    }
end

local function quaternion(m)
    local sx,sy,sz = scaleOf(m)
    local a,b,c = m[1]/sx,m[6]/sy,m[11]/sz
    local trace = a+b+c
    if trace > 0 then
        local s = math.sqrt(trace+1)*2
        return (m[7]/sy-m[10]/sz)/s,(m[9]/sz-m[3]/sx)/s,(m[2]/sx-m[5]/sy)/s,s*.25
    elseif a > b and a > c then
        local s = math.sqrt(1+a-b-c)*2
        return s*.25,(m[5]/sy+m[2]/sx)/s,(m[9]/sz+m[3]/sx)/s,(m[7]/sy-m[10]/sz)/s
    elseif b > c then
        local s = math.sqrt(1+b-a-c)*2
        return (m[5]/sy+m[2]/sx)/s,s*.25,(m[10]/sz+m[7]/sy)/s,(m[9]/sz-m[3]/sx)/s
    else
        local s = math.sqrt(1+c-a-b)*2
        return (m[9]/sz+m[3]/sx)/s,(m[10]/sz+m[7]/sy)/s,s*.25,(m[2]/sx-m[5]/sy)/s
    end
end

local function shapes()
    local box = spatial.mesh({
        -.5,-.5,-.5, .5,-.5,-.5, .5,.5,-.5, -.5,.5,-.5,
        -.5,-.5,.5, .5,-.5,.5, .5,.5,.5, -.5,.5,.5,
    },{
        1,3,2,1,4,3, 5,6,7,5,7,8, 1,5,8,1,8,4,
        2,3,7,2,7,6, 1,2,6,1,6,5, 4,8,7,4,7,3,
    })
    local ramp = spatial.mesh({
        -.5,-.5,-.5, .5,-.5,-.5, -.5,-.5,.5, .5,-.5,.5, -.5,.5,.5, .5,.5,.5,
    },{1,2,4,1,4,3, 1,5,6,1,6,2, 3,4,6,3,6,5, 1,3,5, 2,6,4})
    local vertices, indices = {},{}
    local segments, bands = 24,12
    for j = 0,bands do
        local tilt = math.pi*j/bands
        for i = 0,segments-1 do
            local azimuth = TAU*i/segments
            vertices[#vertices+1] = .5*math.sin(tilt)*math.cos(azimuth)
            vertices[#vertices+1] = .5*math.cos(tilt)
            vertices[#vertices+1] = .5*math.sin(tilt)*math.sin(azimuth)
            if j < bands then
                local a,b = j*segments+i+1,j*segments+(i+1)%segments+1
                for _, index in {a,a+segments,b,b,a+segments,b+segments} do
                    indices[#indices+1] = index
                end
            end
        end
    end
    return {box=box,ramp=ramp,sphere=spatial.mesh(vertices,indices)}
end

local function isMarker(object)
    if object.kind=="spawn" then
        for _,behavior in object.behaviors or EMPTY do
            if (behavior.type or behavior.kind)=="movement" then return false end
        end
        return true
    end
    return object.kind=="group" or object.kind=="light" or object.kind=="camera"
end

local function artDraw(render,w,h,time)
    local width,height = math.max(1,render.width or 1),math.max(1,render.height or 1)
    vxl.push()
    vxl.translate(-w*.5,-h*.5)
    vxl.scale(w/width,h/height)
    if render.kind == "pixel" then
        local frames = render.frames or EMPTY
        if #frames > 0 then
            local index = math.floor(time*math.max(0,render.fps or 0))%#frames+1
            for _,run in frames[index] do
                vxl.rect(run[1],run[2],run[3],1,run[4])
            end
        end
    elseif render.kind == "vector" then
        for _,path in render.paths or EMPTY do
            if type(path.fill) == "string" then
                local g = path.gradient
                if g and vxl.path_gradient then
                    vxl.path_gradient(path.d,path.fill,g.to,g.x1,g.y1,g.x2,g.y2)
                else
                    vxl.path(path.d,path.fill)
                end
            end
            if type(path.stroke) == "string" and (path.strokeWidth or 0) > 0 then
                vxl.path(path.d,path.stroke,path.strokeWidth)
            end
        end
    end
    vxl.pop()
end

local function pointList(w,h,kind)
    if kind == "ramp" then return {-w/2,h/2, w/2,h/2, w/2,-h/2} end
    return {-w/2,-h/2, w/2,-h/2, w/2,h/2, -w/2,h/2}
end

local function capsuleSketch(w,h,ink)
    local r = math.min(w,h)/2
    if h >= w then
        vxl.rect(-r,-h/2+r,r*2,h-r*2,ink)
        vxl.circle(0,-h/2+r,r,ink)
        vxl.circle(0,h/2-r,r,ink)
    else
        vxl.rect(-w/2+r,-r,w-r*2,r*2,ink)
        vxl.circle(-w/2+r,0,r,ink)
        vxl.circle(w/2-r,0,r,ink)
    end
end

local function strokePolygon(points,ink,line)
    for i=1,#points,2 do
        local j=(i+1)%#points+1
        vxl.line(points[i],points[i+1],points[j],points[j+1],line,ink)
    end
end

local function strokeOval(cx,cy,rx,ry,ink,line)
    local px,py = cx+rx,cy
    for i=1,28 do
        local a = TAU*i/28
        local x,y = cx+rx*math.cos(a),cy+ry*math.sin(a)
        vxl.line(px,py,x,y,line,ink)
        px,py=x,y
    end
end

local function colorFor(record)
    return record.live.color or (record.object.material or EMPTY).color or record.object.color or "#75CFD7"
end

local function drawFlat(record,artwork,time)
    local object = record.object
    local asset = record.asset
    local render = artwork[object.asset] or (asset and asset.render)
    local w,h = record.w,record.h
    if render then
        artDraw(render,w,h,time)
    elseif record.canvasModel then
        local pose=table.clone(record.pose)
        for key,value in record.poseSamples or EMPTY do pose[key]=value end
        record.canvasModel:draw(w,h,time,pose)
    elseif record.adapter and record.adapter.draw then
        local p = table.clone(object.parameters or EMPTY)
        p.width,p.height,p.time = w,h,time
        if asset and asset.adapter == "scenery" then vxl.translate(0,h/2) end
        record.adapter.draw(p)
    elseif object.kind=="circle" or object.kind=="sphere" then
        vxl.push()
        vxl.scale(w*.5,h*.5)
        vxl.circle(0,0,1,colorFor(record))
        vxl.pop()
    elseif object.kind=="ramp" or object.kind=="polygon" then
        vxl.polygon(object.points or pointList(w,h,object.kind),colorFor(record))
    elseif object.kind=="capsule" then
        capsuleSketch(w,h,colorFor(record))
    elseif object.kind=="path" then
        vxl.path(object.path or "M-50 0 L50 0",colorFor(record),(object.material or EMPTY).strokeWidth or 4)
    elseif object.kind=="text" then
        vxl.text(object.text or object.name,0,0,h,colorFor(record),"center")
    else
        local material = object.material or EMPTY
        if material.color2 then
            vxl.gradient_rect(-w/2,-h/2,w,h,colorFor(record),material.color2,material.radius or 0)
        else
            vxl.rect(-w/2,-h/2,w,h,colorFor(record),material.radius or 0)
        end
    end
end

local function matrixFor(record,flat,useSimulation,cache)
    local cached = cache[record.object.id]
    if cached then return cached end
    local t = record.animated or record.original
    local screen = record.plane and record.plane.kind=="screen"
    local parent = if record.parent and (not screen or record.parent.plane==record.plane)
        then matrixFor(record.parent,flat,useSimulation,cache) else identity
    local m = multiply(parent,trs(t,flat or screen))
    local live = record.live
    if useSimulation and live.x ~= nil and (record.mode~="fixed" or not record.animated) then
        local sx,sy,sz = scaleOf(m)
        if flat then
            m = trs({x=live.x,y=live.y,rz=live.angle,sx=sx,sy=sy},true)
        else
            m = quatPose(live.x,live.y,live.z,live.qx,live.qy,live.qz,live.qw,sx,sy,sz)
        end
    elseif live.offset then
        m[13] += live.offset.x or 0
        m[14] += live.offset.y or 0
        m[15] += live.offset.z or 0
    end
    cache[record.object.id]=m
    return m
end

local function drawFlatTransform(record,cache,sim)
    local live = record.live
    if sim and live.x ~= nil and (record.mode~="fixed" or not record.animated) then
        local m = cache[record.object.id]
        local sx,sy = scaleOf(m)
        vxl.translate(live.x,live.y)
        vxl.rotate(live.angle)
        vxl.scale(sx,sy)
        return
    end
    if record.parent and (not (record.plane and record.plane.kind=="screen") or record.parent.plane==record.plane) then
        drawFlatTransform(record.parent,cache,sim)
    end
    local t = record.animated or record.original
    vxl.translate(t.x or 0,t.y or 0)
    vxl.rotate(t.rz or 0)
    vxl.scale(t.sx or 1,t.sy or 1)
end

local function cameraFor(scene,settings,editor,records,width,height,positions)
    local camera = scene.camera or settings.camera or EMPTY
    local target = (editor and editor.target) or camera.target or EMPTY
    local tx,ty,tz = target.x or target[1] or 0,target.y or target[2] or 1,target.z or target[3] or 0
    local yaw,pitch = .61,.53
    local zoom = camera.zoom or 1
    local ortho = scene.mode=="2.5d" or camera.ortho==true
    if editor then
        yaw,pitch = editor.yaw or yaw,editor.pitch or pitch
        zoom,ortho = editor.zoom or zoom,editor.ortho==true
    else
        local chosen
        for _, record in records do
            if record.object.kind=="camera" and record.object.active~=false then chosen=record break end
        end
        if chosen then
            local o = chosen.object.camera or chosen.object
            local m = positions[chosen.object.id]
            local forward = o.forward or {m[9],m[10],m[11]}
            local orthoSize = if o.ortho then o.orthographic or 12 else nil
            return {eye={m[13],m[14],m[15]},forward=forward,near=.05,far=240,
                focal=o.focal or width*.68,orthographic=orthoSize}
        end
        yaw,pitch = camera.yaw or yaw,camera.pitch or pitch
        local follow = positions[camera.follow]
        if follow then tx,ty,tz = follow[13],follow[14],follow[15] end
    end
    pitch=math.clamp(pitch,-1.52,1.52)
    local distance = math.clamp((camera.distance or 19)/math.max(zoom,.04),.7,220)
    local dx,dy,dz = math.sin(yaw)*math.cos(pitch),math.sin(pitch),-math.cos(yaw)*math.cos(pitch)
    return {
        eye={tx+dx*distance,ty+dy*distance,tz+dz*distance},forward={-dx,-dy,-dz},near=.05,far=480,
        focal=camera.focal or width*.68,orthographic=if ortho then (camera.orthographic or 14)/math.max(zoom,.04) else nil,
    }
end

local function positionScreen(project,m,w,h,d,axis)
    local x,y,depth,visible = project(m[13],m[14],m[15])
    if not x or not y then return {visible=false} end
    local left,top,right,bottom = x-5,y-5,x+5,y+5
    for _,i in {-1,1} do
        for _,j in {-1,1} do
            for _,k in {-1,1} do
                local a,b=project(at(m,i*w*.5,j*h*.5,k*d*.5))
                if a and b then
                    left,top=math.min(left,a),math.min(top,b)
                    right,bottom=math.max(right,a),math.max(bottom,b)
                end
            end
        end
    end
    local function location(a,b,c)
        local px,py=project(m[13]+a,m[14]+b,m[15]+c)
        return {x=px or x,y=py or y}
    end
    return {x=x,y=y,depth=depth or 0,visible=visible,
        bounds={x=left,y=top,w=right-left,h=bottom-top},
        axes={x=location(axis,0,0),y=location(0,axis,0),z=location(0,0,axis)}}
end

local function drawRasterGrid(width,height,zoom,panX,panY,step)
    step *= zoom
    if step < 8 then return end
    for x=(width*.5+panX)%step,width,step do vxl.line(x,0,x,height,1,"#31415D50") end
    for y=(height*.5+panY)%step,height,step do vxl.line(0,y,width,y,1,"#31415D50") end
    vxl.line(0,height*.5+panY,width,height*.5+panY,1,"#A454654D")
    vxl.line(width*.5+panX,0,width*.5+panX,height,1,"#5BAEAC4D")
end

local function drawSpatialGrid(spatialView,width,height)
    for i=-20,20 do
        local tint = if i==0 then "#43829075" elseif i%5==0 then "#526A9080" else "#50678248"
        local a,b=spatialView:project(i,0,-20)
        local c,d=spatialView:project(i,0,20)
        if a and b and c and d then
            if math.abs(a)<width*4 and math.abs(c)<width*4 and math.abs(b)<height*4 and math.abs(d)<height*4 then
                vxl.line(a,b,c,d,1,tint)
            end
        end
        a,b=spatialView:project(-20,0,i)
        c,d=spatialView:project(20,0,i)
        if a and b and c and d then
            if math.abs(a)<width*4 and math.abs(c)<width*4 and math.abs(b)<height*4 and math.abs(d)<height*4 then
                vxl.line(a,b,c,d,1,tint)
            end
        end
    end
end

local function drawMarker(record,position)
    local x,y = position.x,position.y
    if not x or not y or not position.visible then return end
    local label = record.object.kind
    local color = if label=="camera" then "#90ACFF" elseif label=="light" then "#F7CB79"
        elseif label=="spawn" then "#78E3B7" else "#BACBE9"
    vxl.rect(x-7,y-7,14,14,rgba(color,.24),3)
    vxl.line(x-4,y,x+4,y,2,color)
    vxl.line(x,y-4,x,y+4,2,color)
end

local function shadowProxy(record,m)
    local w,h,d=record.w*.45,record.h*.47,record.d*.45
    local minX,minY,minZ=math.huge,math.huge,math.huge
    local maxX,maxY,maxZ=-math.huge,-math.huge,-math.huge
    for _,i in {-1,1} do
        for _,j in {-1,1} do
            for _,k in {-1,1} do
                local x,y,z=at(m,i*w,j*h,k*d)
                minX,minY,minZ=math.min(minX,x),math.min(minY,y),math.min(minZ,z)
                maxX,maxY,maxZ=math.max(maxX,x),math.max(maxY,y),math.max(maxZ,z)
            end
        end
    end
    return {min={minX,minY,minZ},max={maxX,maxY,maxZ}}
end

local function sceneTable(document,options)
    local sceneId = options.sceneId or document.sceneId
    local selected
    for _,scene in document.scenes or EMPTY do
        if scene.id==sceneId then selected=scene break end
        if not selected then selected=scene end
    end
    assert(selected,"Studio project must contain a scene")
    local scene = table.clone(selected)
    scene.mode = scene.mode or document.mode or "2d"
    return scene
end

local function withBlueprints(owner,blueprints)
    if not owner.blueprintIds or #owner.blueprintIds==0 then return owner end
    local combined=table.clone(owner)
    combined.rules,combined.behaviors={},{}
    for _,id in owner.blueprintIds do
        local blueprint=blueprints[id]
        assert(blueprint,"Missing attached Studio blueprint " .. id)
        for _,rule in blueprint.rules or EMPTY do table.insert(combined.rules,rule) end
        for _,behavior in blueprint.behaviors or EMPTY do table.insert(combined.behaviors,behavior) end
    end
    for _,rule in owner.rules or EMPTY do table.insert(combined.rules,rule) end
    for _,behavior in owner.behaviors or EMPTY do table.insert(combined.behaviors,behavior) end
    return combined
end

local function definitionFor(entry, adapter)
    if not adapter then return nil end
    local source = entry and entry.sourceId
    if adapter.get and source then return adapter.get(source) end
    if adapter.definitions and source then return adapter.definitions[source] end
    if source and adapter.id~=source then
        for _,candidate in adapter do
            if type(candidate)=="table" and candidate.id==source then return candidate end
        end
        return nil
    end
    return adapter
end

local function setupRecords(scene,document,options,state,deferMeshes,preparedModels,nextModels)
    local adapters,assets = options.adapters or EMPTY,{}
    for key,asset in document.assets or EMPTY do
        assets[asset.id or key]=asset
    end
    local records,index = {},{}
    local planes = {}
    for _,plane in scene.planes or EMPTY do planes[plane.id]=plane end
    local models, pending, jobs = nextModels or {},{},{}
    local function modelFor(record,build,prepare,params,key,canvas)
        local model=models[key] or (preparedModels and preparedModels[key])
        if not model and (deferMeshes or prepare) then
            local job=pending[key]
            if not job then
                job={build=build,prepare=prepare,params=params,records={},models=models,key=key,canvas=canvas}
                pending[key]=job
                jobs[#jobs+1]=job
            end
            job.records[#job.records+1]=record
            return
        end
        if not model then model=build(params) end
        models[key]=model
        if canvas then record.canvasModel=model else record.model=model end
    end
    for _,object in scene.objects or EMPTY do
        assert(type(object.id)=="string" and not index[object.id],"Studio object IDs must be unique strings")
        local entry = assets[object.asset]
        local adapter = definitionFor(entry,adapters[object.asset])
        local size = object.size or EMPTY
        local nominal = adapter and adapter.size or EMPTY
        local flat = scene.mode=="2d"
        local defaultSize = if flat then 72 else 1
        local live = {active=object.enabled~=false,properties=table.clone(object.properties or EMPTY)}
        local record = {
            object=object, original=object.transform or EMPTY, live=live,
            w=size.x or size[1] or nominal[1] or defaultSize,
            h=size.y or size[2] or nominal[2] or defaultSize,
            d=size.z or size[3] or nominal[3] or defaultSize,
            asset=entry, adapter=adapter, pose={}, ordinal=#records+1,
            authored=object.colliders or EMPTY,
        }
        local params=table.clone(object.parameters or EMPTY)
        if entry and entry.adapter=="bouncy" and not params.primary then
            params.primary=(object.material or EMPTY).color
        end
        if adapter and adapter.buildCanvas then
            local encoded=vxl.json_encode(params) or tostring(params)
            local key=table.concat({"canvas",scene.id,object.id,object.asset,tostring(adapter.buildCanvas),encoded},"\n")
            modelFor(record,adapter.buildCanvas,adapter.prepare,params,key,true)
        end
        if not flat and adapter and (adapter.build or adapter.new) then
            local build=adapter.build or adapter.new
            local encoded=vxl.json_encode(params) or tostring(params)
            local key=if adapter.cacheKey then "custom\n"..adapter.cacheKey.."\n"..encoded
                else table.concat({scene.id,object.id,object.asset,entry and entry.sourceId or "",tostring(build),encoded},"\n")
            modelFor(record,build,adapter.prepare,params,key,false)
        end
        if object.emotion and object.emotion.enabled==true then
            if adapter and adapter.personality then
                local traits,context=adapter.personality,nil
                if type(traits)=="function" then traits,context=traits(params) end
                record.emotionTraits=traits
                record.emotionContext=table.clone(context or EMPTY)
            end
            record.emotion=emotion.new(record.emotionTraits,record.ordinal)
            emotion.personality(record.emotion,object.emotion)
            record.emotionContext=record.emotionContext or {}
        end
        if object.asset and not entry and not adapter then
            state.diagnostics[#state.diagnostics+1] = "Asset " .. object.asset .. " is unavailable on " .. object.id
        end
        state.objects[object.id]=live
        index[object.id]=record
        records[#records+1]=record
    end
    for _,record in records do record.parent=index[record.object.parent] end
    for _,record in records do
        local cursor,visited=record,{}
        while cursor do
            assert(not visited[cursor],"Scene object hierarchy contains a cycle at " .. record.object.id)
            if not record.plane and cursor.object.plane then
                record.plane=planes[cursor.object.plane]
            end
            visited[cursor]=true
            cursor=cursor.parent
        end
    end
    return records,index,jobs
end

local function screenSpace(record)
    return record.plane~=nil and record.plane.kind=="screen"
end

local function canSimulate(record)
    return not screenSpace(record) and (not record.plane or record.plane.physics~=false)
end

local function canvasInSpatial(record)
    local plane=record.plane
    if plane then return plane.kind~="spatial" end
    return record.object.kind=="sprite" and record.asset~=nil
end

local function shown(record)
    return record.live.active and record.object.visible~=false and (not record.plane or record.plane.visible~=false)
end

local function canvasOrder(a,b)
    local ap,bp=a.plane or EMPTY,b.plane or EMPTY
    if screenSpace(a)~=screenSpace(b) then return screenSpace(a)~=true end
    if (ap.order or 0)~=(bp.order or 0) then return (ap.order or 0)<(bp.order or 0) end
    if (ap.depth or 0)~=(bp.depth or 0) then return (ap.depth or 0)<(bp.depth or 0) end
    return a.ordinal<b.ordinal
end

local function drawScreen(record,positions,sim,artwork,time)
    vxl.push()
    local offset=record.live.offset
    if offset then vxl.translate(offset.x or 0,offset.y or 0) end
    drawFlatTransform(record,positions,sim)
    drawFlat(record,artwork,time)
    vxl.pop()
end

local function canvasBillboard(record,m,project)
    local x,y,depth,visible=project(m[13],m[14],m[15])
    if not x or not y then return end
    local sx,sy,sz=scaleOf(m)
    local orientation=(record.plane or EMPTY).orientation or "camera"
    local px,py=project(m[13],m[14]+1,m[15])
    local pixels=if py and px then math.sqrt((px-x)^2+(py-y)^2) else 0
    local scaleX,scaleY,angle=sx*pixels,sy*pixels,(record.animated or record.original).rz or 0
    if orientation~="camera" then
        local ux,uy=project(at(m,if orientation=="yz" then 0 else 1,if orientation=="yz" then 1 else 0,0))
        local vx,vy=project(at(m,0,if orientation=="xy" then 1 else 0,if orientation=="xy" then 0 else 1))
        if ux and uy and vx and vy then
            local dx,dy=ux-x,uy-y
            scaleX=math.sqrt(dx^2+dy^2)
            if scaleX>.001 then
                scaleY=(dy*(vx-x)-dx*(vy-y))/scaleX
                angle=math.atan2(dy,dx)
            end
        end
    end
    return {x=x,y=y,sx=scaleX,sy=scaleY,rotation=angle,depth=depth or 0,visible=visible}
end

local function canvasFootprint(x,y,sx,sy,angle,w,h)
    local c,s=math.cos(angle),math.sin(angle)
    local function corner(a,b)
        return {x=x+a*sx*c-b*sy*s,y=y+a*sx*s+b*sy*c}
    end
    return {corner(-w/2,-h/2),corner(w/2,-h/2),corner(w/2,h/2),corner(-w/2,h/2)}
end

local function outline(project,m,w,h)
    local function corner(a,b)
        local x,y=project(at(m,a,b,0))
        return {x=x,y=y}
    end
    return {corner(-w/2,-h/2),corner(w/2,-h/2),corner(w/2,h/2),corner(-w/2,h/2)}
end

local function animationSample(keys,time)
    local previous=keys[1]
    if not previous then return nil end
    if time<=previous.t then return previous.value end
    for i=2,#keys do
        local nextKey = keys[i]
        if time<=nextKey.t then
            local t=math.clamp((time-previous.t)/math.max(.00001,nextKey.t-previous.t),0,1)
            if nextKey.ease=="step" then t=0 elseif nextKey.ease=="smooth" then t=t*t*(3-2*t) end
            return previous.value+(nextKey.value-previous.value)*t
        end
        previous=nextKey
    end
    return previous.value
end

local function animate(record,time,editor)
    local clock=time
    local preview = editor and editor.animationTime
    local selected = editor and editor.selection and table.find(editor.selection,record.object.id)
    local clip
    for _,candidate in record.object.animations or EMPTY do
        if preview and selected and (not editor.animationId or editor.animationId==candidate.id) then
            clip=candidate
            time=preview
            break
        elseif not editor and ((record.live.animation and record.live.animation==candidate.id)
            or (not record.live.animation and candidate.autoplay)) then
            clip=candidate
            time-=record.live.animationStart or 0
            break
        end
    end
    record.animated=nil
    if not clip then return end
    local duration=math.max(.001,clip.duration or 1)
    local t=if clip.loop and not preview then time%duration else math.clamp(time,0,duration)
    local transition=if not editor then record.transition else nil
    local blend=if transition then math.clamp((clock-transition.start)/transition.duration,0,1) else 1
    local poseSamples={}
    local transformSamples={}
    for _,track in clip.tracks or EMPTY do
        local value=animationSample(track.keys or EMPTY,t)
        local property=track.property or ""
        if value~=nil then
            if string.sub(property,1,5)=="pose." then
                poseSamples[string.sub(property,6)]=value
            elseif string.find(" x y z rx ry rz sx sy sz "," "..property.." ",1,true) then
                transformSamples[property]=value
            end
        end
    end
    local function defaultTransform(key)
        return record.original[key] or (if string.sub(key,1,1)=="s" then 1 else 0)
    end
    if transition and blend<1 then
        for key,value in transition.transform do
            transformSamples[key]=value+( (transformSamples[key] or defaultTransform(key))-value)*blend
        end
        for key,value in transition.pose do
            poseSamples[key]=value+((poseSamples[key] or 0)-value)*blend
        end
    elseif transition then record.transition=nil end
    for key,value in transformSamples do
        record.animated=record.animated or table.clone(record.original)
        record.animated[key]=value
    end
    record.poseSamples=poseSamples
end

local function drawWorld(scene,settings,dynamic,records,index,meshes,options)
    local editor = dynamic.editor
    if editor and editor.enabled==false then editor=nil end
    local flat = scene.mode=="2d"
    local sim = not editor or editor.testCollisions
    local width,height = vxl.canvas_size()
    vxl.clear(scene.background or settings.background or "#161E2D")
    local positions,canvas,canvasPoses = {},{},{}
    local time,zoom,panX,panY = dynamic.time,1,0,0
    for _,record in records do
        record.poseSamples=nil
        animate(record,time,editor)
        local override = editor and editor.overrides and editor.overrides[record.object.id]
        if override then
            record.animated = record.animated or table.clone(record.original)
            for key, value in override do record.animated[key] = value end
        end
    end
    for _,record in records do
        matrixFor(record,flat,sim,positions)
        if flat or canvasInSpatial(record) then table.insert(canvas,record) end
    end
    table.sort(canvas,canvasOrder)
    local artwork=options.artwork or EMPTY
    local function flatProject(x,y,z,scale,offsetX,offsetY)
        x,y=(x-width*.5)*scale+width*.5+offsetX,(y-height*.5)*scale+height*.5+offsetY
        return x,y,z,x>=0 and x<=width and y>=0 and y<=height
    end
    local function cameraCanvas(record,x,y,z)
        if screenSpace(record) then return flatProject(x,y,z,1,0,0) end
        local parallax=(record.plane or EMPTY).parallax or 1
        return flatProject(x,y,z,zoom,panX*parallax,panY*parallax)
    end
    local spatialView
    if flat then
        if editor then
            zoom=math.max(.05,editor.zoom or 1)
            panX,panY=editor.panX or 0,editor.panY or 0
            if editor.grid~=false then drawRasterGrid(width,height,zoom,panX,panY,editor.gridSize or 32) end
        else
            local camera=scene.camera or EMPTY
            local follow = positions[camera.follow]
            zoom=camera.zoom or 1
            if follow then
                panX=(width*.5-follow[13])*zoom
                panY=(height*.5-follow[14])*zoom
            end
        end
        for _,record in canvas do
            if shown(record) and not isMarker(record.object) then
                vxl.push()
                if not screenSpace(record) then
                    local parallax=(record.plane or EMPTY).parallax or 1
                    vxl.translate(width*.5+panX*parallax,height*.5+panY*parallax)
                    vxl.scale(zoom,zoom)
                    vxl.translate(-width*.5,-height*.5)
                end
                drawScreen(record,positions,sim,artwork,time)
                vxl.pop()
            end
        end
    else
        local camera=cameraFor(scene,settings,editor,records,width,height,positions)
        local lights = {}
        local lighting = scene.lighting or settings.lighting or EMPTY
        if lighting.enabled~=false then
            camera.lighting = {
                localVisibility=lighting.localVisibility==true,
                exposure=lighting.exposure or 1,sky=lighting.sky or "#C8DBFF",skyIntensity=lighting.ambient or .52,
                ground=lighting.ground or "#F4C9B7",groundIntensity=lighting.groundIntensity or .23,
                sun={direction=lighting.sunDirection or {-.48,.82,-.39},color=lighting.sunColor or "#FFF0CF",
                     intensity=lighting.sunIntensity or 1.14,radius=lighting.sunRadius or .075},
            }
            if lighting.shadows then
                local casters={}
                for _,record in records do
                    local o=record.object
                    if #casters>=128 then break end
                    if shown(record) and not isMarker(o) and not canvasInSpatial(record)
                        and (o.material or EMPTY).castsShadow~=false then
                        casters[#casters+1]=shadowProxy(record,positions[o.id])
                    end
                end
                if #casters>0 then camera.occluders=spatial.occluders(casters) end
            end
        end
        for _,record in records do
            local o=record.object
            if o.kind=="light" and shown(record) and not canvasInSpatial(record) and #lights<32 then
                local m=positions[o.id]
                local light=o.light or o
                local range,intensity=light.range or 8,light.intensity or 2
                lights[#lights+1]={position={m[13],m[14],m[15]},color=light.color or "#FFE2B5",
                    range=range,intensity=intensity,radius=light.radius or .15}
            end
        end
        camera.lights=lights
        if editor and editor.grid~=false then
            drawSpatialGrid(spatial.describe_view(0,0,width,height,camera),width,height)
        end
        spatial.view(0,0,width,height,camera,function(view)
            spatialView=view
            for _,record in records do
                local o=record.object
                if not shown(record) or isMarker(o) or canvasInSpatial(record) then continue end
                local m=positions[o.id]
                if record.model then
                    local nominal=record.adapter.size or {record.w,record.h,record.d}
                    local placement=multiply(m,spatial.transform({
                        sx=record.w/(nominal[1] or record.w),
                        sy=record.h/(nominal[2] or record.h),
                        sz=record.d/(nominal[3] or record.d),
                        y=if (record.adapter.rig or EMPTY).origin=="feet" then -record.h*.5 else 0,
                        yaw=record.facing or 0,
                    }))
                    local pose=table.clone(record.pose)
                    pose.time=time
                    for key,value in record.poseSamples or EMPTY do pose[key]=value end
                    record.model:draw(pose,placement)
                    if record.model.attachment then
                        for slot,id in record.live.equipment or EMPTY do
                            local item=index[id]
                            if not item or item==record then continue end
                            local anchor=record.model:attachment(slot,pose,placement)
                            if not anchor then continue end
                            if item.model then
                                local native=item.adapter.size or {item.w,item.h,item.d}
                                item.model:draw(item.pose,multiply(anchor,spatial.transform({
                                    sx=item.w/(native[1] or item.w),
                                    sy=item.h/(native[2] or item.h),
                                    sz=item.d/(native[3] or item.d),
                                })))
                            elseif not isMarker(item.object) then
                                local itemMesh=meshes[item.object.kind] or meshes.box
                                spatial.draw(itemMesh,multiply(anchor,spatial.transform({
                                    sx=item.w,sy=item.h,sz=item.d,
                                })),{color=colorFor(item),light=1})
                            end
                        end
                    end
                elseif o.kind~="sprite" or not record.asset then
                    local mesh=meshes[if o.kind=="circle" or o.kind=="ball" or o.kind=="capsule" then "sphere" else o.kind]
                        or meshes.box
                    local material=o.material or EMPTY
                    spatial.draw(mesh,multiply(m,spatial.transform({sx=record.w,sy=record.h,sz=record.d})),{
                        color=colorFor(record), light=if lighting.enabled==false or (record.plane or EMPTY).lighting==false then 0 else 1,
                        roughness=material.roughness or .63,specular=material.specular or material.metallic or .2,
                        emissive=material.emissive or 0,
                    })
                end
            end
        end)
        local referenceView
        local function projectCanvas(record,x,y,z)
            local px,py,depth,visible=spatialView:project(x,y,z)
            local parallax=(record.plane or EMPTY).parallax or 1
            if parallax~=1 and px and py then
                referenceView=referenceView or spatial.describe_view(0,0,width,height,
                    cameraFor(scene,settings,nil,records,width,height,positions))
                local bx,by=referenceView:project(x,y,z)
                if bx and by then
                    px,py=bx+(px-bx)*parallax,by+(py-by)*parallax
                    visible=px>=0 and px<=width and py>=0 and py<=height
                end
            end
            return px,py,depth,visible
        end
        for _,record in canvas do
            if not shown(record) then continue end
            local o=record.object
            if screenSpace(record) then
                if not isMarker(o) then drawScreen(record,positions,sim,artwork,time) end
            elseif spatialView then
                local function projectPoint(x,y,z) return projectCanvas(record,x,y,z) end
                local pose=canvasBillboard(record,positions[o.id],projectPoint)
                canvasPoses[o.id]={pose=pose,project=projectPoint}
                if pose and pose.visible and not isMarker(o) then
                    vxl.push()
                    vxl.translate(pose.x,pose.y)
                    vxl.rotate(pose.rotation)
                    vxl.scale(pose.sx,pose.sy)
                    drawFlat(record,artwork,time)
                    vxl.pop()
                end
            end
        end
        for _,record in records do
            local o=record.object
            if not editor and settings.playerLabels and record.live.active and record.live.player and spatialView then
                local m=positions[o.id]
                local x,y,_,visible=spatialView:project(m[13],m[14]+record.h*.67,m[15])
                if x and y and visible then
                    local ink=if record.live.player==1 then "#C6FFDB" else "#FFE0AF"
                    vxl.rect(x-15,y-19,30,20,"#13283EB8",4)
                    vxl.text("P"..record.live.player,x,y-4,14,ink,"center")
                end
            end
        end
    end
    local function project(x,y,z)
        if not flat and spatialView then return spatialView:project(x,y,z) end
        return flatProject(x,y,z,zoom,panX,panY)
    end
    if editor or options.projections then
        local projections = {}
        local drawOrder={}
        for order,record in canvas do drawOrder[record.object.id]=order end
        for _,record in records do
            local o=record.object
            local m=positions[o.id]
            local screen=screenSpace(record)
            local axis = if screen then 60 elseif flat then 60/zoom else 1.15
            local poseInfo=canvasPoses[o.id]
            local function pickProject(x,y,z)
                if flat or screen then return cameraCanvas(record,x,y,z) end
                if poseInfo then return poseInfo.project(x,y,z) end
                return project(x,y,z)
            end
            local projected = positionScreen(pickProject,m,record.w,record.h,if flat or screen then 0 else record.d,axis)
            if flat or screen then
                projected.footprint=outline(pickProject,m,record.w,record.h)
            elseif poseInfo and poseInfo.pose then
                local pose=poseInfo.pose
                projected.footprint=canvasFootprint(pose.x,pose.y,pose.sx,pose.sy,pose.rotation,record.w,record.h)
            end
            projected.flat=flat or screen or poseInfo~=nil
            projected.axisStep=axis
            projected.screenSpace=screen
            projected.plane=record.plane and record.plane.id
            projected.renderOrder=drawOrder[o.id]
            projected.visible=projected.visible and shown(record)
            projections[o.id]=projected
            if editor and projected.visible and isMarker(o) then drawMarker(record,projected) end
        end
        dynamic.projections=projections
        dynamic.origin=positionScreen(project,identity,0,0,0,if flat then 60/zoom else 1.15)
    end
    return positions,project
end

local function pointsFlat(input)
    local vertices={}
    for _,v in input or EMPTY do
        if type(v)=="table" then
            vertices[#vertices+1]=v.x or v[1]
            vertices[#vertices+1]=v.y or v[2]
        else
            vertices[#vertices+1]=v
        end
    end
    return vertices
end

local function automaticCollider(record,flat)
    local o=record.object
    local w,h,d=record.w,record.h,record.d
    if o.kind=="ramp" then
        if flat then return {shape="convex",vertices=pointList(w,h,"ramp")} end
        return {shape="convex",vertices={
            -w/2,-h/2,-d/2, w/2,-h/2,-d/2, -w/2,-h/2,d/2,
            w/2,-h/2,d/2, -w/2,h/2,d/2, w/2,h/2,d/2,
        }}
    elseif flat and o.kind=="polygon" then
        return {shape="polygon",vertices=o.points}
    elseif o.kind=="circle" or o.kind=="sphere" or o.kind=="ball" or (o.kind=="spawn" and flat) then
        return {shape=if flat then "circle" else "ball",radius=math.min(w,h,if flat then math.huge else d)/2}
    elseif o.kind=="capsule" and not flat then
        local r=math.min(w,d,h*.98)/2
        return {shape="capsule",radius=r,halfHeight=h/2-r}
    end
    return {shape="box",w=w,h=h,d=d}
end

local function sourceColliders(record)
    local a=record.adapter
    if not a then return EMPTY end
    if a.collider then return a.collider.parts or {a.collider} end
    local shapes={}
    for _,source in a.colliders or EMPTY do
        local part=table.clone(source)
        if part.center then
            part.x,part.y,part.z=part.center[1],part.center[2],part.center[3]
        end
        if (a.rig or EMPTY).origin=="feet" then part.y=(part.y or 0)-(a.size or {0,.9})[2]*.5 end
        shapes[#shapes+1]=part
    end
    return shapes
end

local function colliderParts(record,flat)
    if record.colliders then return record.colliders end
    local authored = record.authored
    local o=record.object
    local p=o.physics or EMPTY
    local b=record.behaviors or EMPTY
    local gameplayBody=b.movement or b.movingPlatform or b.collectible or b.checkpoint or b.hazard or b.trigger
    if p.useAssetCollider and record.adapter then
        local nominal=record.adapter.size or {record.w,record.h,record.d}
        local sx,sy,sz=record.w/(nominal[1] or record.w),record.h/(nominal[2] or record.h),record.d/(nominal[3] or record.d)
        authored={}
        for _,source in sourceColliders(record) do
            local scaled=table.clone(source)
            scaled.x,scaled.y,scaled.z=(source.x or 0)*sx,(source.y or 0)*sy,(source.z or 0)*sz
            if scaled.w then scaled.w*=sx end
            if scaled.h then scaled.h*=sy end
            if scaled.d then scaled.d*=sz end
            if scaled.radius then scaled.radius*=math.min(sx,sy,sz) end
            if scaled.half_height then scaled.half_height*=sy end
            if source.shape=="convex" or source.shape=="polygon" then
                local points=pointsFlat(source.vertices or source.points)
                local stride=if flat then 2 else 3
                for i=1,#points,stride do
                    points[i]*=sx
                    points[i+1]*=sy
                    if not flat then points[i+2]*=sz end
                end
                scaled.vertices=points
            end
            authored[#authored+1]=scaled
        end
        if #authored==0 then
            return authored
        end
    elseif #authored==0 and (gameplayBody or p.auto==true or (p.auto~=false and not isMarker(o) and o.kind~="path" and o.kind~="text")) then
        authored={automaticCollider(record,flat)}
    end
    record.colliders=authored
    return authored
end

local function shapePointsPart(part,flat,sx,sy,sz)
    local vertices=pointsFlat(part.vertices or part.points)
    local step=if flat then 2 else 3
    assert(#vertices>=step*(if flat then 3 else 4) and #vertices%step==0,"Invalid collider vertices")
    for i=1,#vertices,step do
        vertices[i]*=sx
        vertices[i+1]*=sy
        if not flat then vertices[i+2]*=sz end
    end
    return vertices
end

local function physicsPart(record,part,flat,sx,sy,sz,isTrigger)
    local shape=part.shape or "box"
    if shape=="sphere" then shape="ball" end
    assert((flat and (shape=="box" or shape=="circle" or shape=="convex" or shape=="polygon"))
        or (not flat and (shape=="box" or shape=="ball" or shape=="capsule" or shape=="convex")),
        "Unsupported collider shape " .. shape .. " on " .. record.object.id)
    local p=record.object.physics or EMPTY
    local s = {
        shape=shape, x=(part.x or 0)*sx, y=(part.y or 0)*sy, z=(part.z or 0)*sz,
        angle=part.angle or part.rz or 0,yaw=part.yaw or part.ry or 0,
        pitch=part.pitch or part.rx or 0,roll=part.roll or part.rz or 0,
        friction=part.friction or p.friction or .65,restitution=part.restitution or p.restitution or 0,
        layer=part.layer or p.layer or 1,mask=part.mask or p.mask or 4294967295,
        sensor=if part.sensor~=nil then part.sensor else (p.sensor==true or isTrigger),
    }
    if shape=="convex" or shape=="polygon" then
        s.vertices=shapePointsPart(part,flat,sx,sy,sz)
    elseif shape=="box" then
        s.w,s.h,s.d=(part.w or record.w)*sx,(part.h or record.h)*sy,(part.d or record.d)*sz
    else
        local r=part.r or part.radius or math.min(record.w,record.h,if flat then math.huge else record.d)*.5
        local horizontal=if flat then sy else sz
        assert(math.abs(sx-horizontal)<1e-4 and (shape=="capsule" or flat or math.abs(sx-sy)<1e-4),
            "Circle, ball and capsule colliders need uniform radial scale on " .. record.object.id)
        s.radius=r*sx
        if shape=="capsule" then
            s.half_height=(part.halfHeight or part.half_height or math.max(.005,record.h*.5-r))*sy
        end
    end
    return s
end

local function attachBehaviors(record)
    local behaviors={}
    for _,b in record.object.behaviors or EMPTY do
        local kind=b.type or b.kind
        if kind then behaviors[kind]=b end
    end
    record.behaviors=behaviors
    local move=behaviors.movement
    local health=behaviors.health
    if move then record.live.player=move.player or 1 end
    if health or move then
        record.live.maxHealth=(health or EMPTY).max or 3
        record.live.health=record.live.maxHealth
        record.live.lives=(health or EMPTY).lives or 3
    end
    if behaviors.team then record.live.team=behaviors.team.name or "Team" end
    if behaviors.inventory or move then
        record.live.inventory={}
        record.live.equipment={}
    end
end

local function setupPhysics(scene,records,settings,options,state)
    local flat=scene.mode=="2d"
    local gravity=scene.gravity or settings.gravity or (if flat then {y=920} else {y=-19.6})
    local world=if flat then physics2.world(gravity.x or 0,gravity.y or gravity[2] or 0)
        else physics3.world(gravity.x or 0,gravity.y or gravity[2] or 0,gravity.z or 0)
    local cache,bodies={},{}
    local spawn=options.spawnId and options.spawnId or nil
    local anchors={}
    for _,record in records do
        local mark=record.object
        local b=record.behaviors.spawn
        if mark.kind=="spawn" or b then
            local player=(b and b.player) or mark.player or 1
            if not anchors[player] or mark.id==spawn then
                anchors[player]=matrixFor(record,flat,false,cache)
            end
        end
    end
    for _,record in records do
        local o,p,b = record.object,record.object.physics or EMPTY,record.behaviors
        if not canSimulate(record) then continue end
        local mode=p.body or p.mode
        if b.movement then mode="dynamic"
        elseif b.movingPlatform then mode="kinematic"
        elseif (not mode or mode=="none") and (b.hazard or b.collectible or b.checkpoint or b.trigger) then
            mode="fixed"
        elseif not mode and (#record.authored>0 or p.auto==true or p.useAssetCollider) then
            mode="fixed"
        end
        if not mode or mode=="none" then continue end
        local parts = colliderParts(record,flat)
        if #parts==0 then continue end
        local m=matrixFor(record,flat,false,cache)
        local sx,sy,sz=scaleOf(m)
        local crossXY=math.abs(m[1]*m[5]+m[2]*m[6]+m[3]*m[7])/math.max(1e-8,sx*sy)
        local crossXZ=math.abs(m[1]*m[9]+m[2]*m[10]+m[3]*m[11])/math.max(1e-8,sx*sz)
        local crossYZ=math.abs(m[5]*m[9]+m[6]*m[10]+m[7]*m[11])/math.max(1e-8,sy*sz)
        local det=m[1]*(m[6]*m[11]-m[7]*m[10])-m[5]*(m[2]*m[11]-m[3]*m[10])+m[9]*(m[2]*m[7]-m[3]*m[6])
        assert(det>0 and math.min(sx,sy,sz)>.0001 and math.max(crossXY,crossXZ,crossYZ)<.001,
            "Physics requires an orthogonal, non-reflected object transform on " .. o.id)
        local sensors = b.collectible~=nil or b.checkpoint~=nil or b.trigger~=nil
        local drivers=b.movement or EMPTY
        local spawnPoint=anchors[record.live.player]
        local topdown=flat and drivers.style~="platform"
        local scale = p.gravityScale
        if scale==nil and b.movement and topdown then scale=0 end
        local x,y,z=m[13],m[14],m[15]
        if spawnPoint then x,y,z=spawnPoint[13],spawnPoint[14],spawnPoint[15] end
        local opts = {
            mode=mode, x=x,y=y,z=z,
            angle=math.atan2(m[2],m[1]),
            mass=p.mass or (if b.movement then (if flat then 1 else 4) else nil),
            gravity_scale=scale,damping=p.linearDamping or p.damping, angular_damping=p.angularDamping,
            lock_rotation=if p.lockRotation~=nil then p.lockRotation else b.movement~=nil,
            ccd=if p.ccd~=nil then p.ccd else b.movement~=nil,
            parts={},
        }
        for _,part in parts do opts.parts[#opts.parts+1]=physicsPart(record,part,flat,sx,sy,sz,sensors) end
        local id=world:add(opts)
        if not flat then
            world:set_pose(id,x,y,z,quaternion(m))
        end
        record.body,record.mode=id,mode
        record.spawn={x=x,y=y,z=z}
        bodies[id]=record
    end
    local constraints={}
    local byId={}
    for _,record in records do byId[record.object.id]=record end
    for _,joint in scene.joints or EMPTY do
        local a,b=byId[joint.a],byId[joint.b]
        if a and b and (not canSimulate(a) or not canSimulate(b)) then continue end
        assert(a and b and a.body and b.body,"Joint references objects with no physical body")
        local opt=table.clone(joint.options or joint)
        local function anchor(record,point,localName)
            if not localName then return end
            local loc=(record.object.attachments or EMPTY)[localName] or
                (record.adapter and record.adapter.attachments or EMPTY)[localName]
            assert(loc,"Unknown joint attachment " .. localName)
            local sx,sy,sz=scaleOf(cache[record.object.id])
            if not (record.object.attachments or EMPTY)[localName] and record.adapter and record.adapter.size then
                local nominal=record.adapter.size
                sx,sy,sz=sx*record.w/(nominal[1] or record.w),sy*record.h/(nominal[2] or record.h),
                    sz*record.d/(nominal[3] or record.d)
            end
            opt[point.."x"]=(loc.x or loc[1] or 0)*sx
            opt[point.."y"]=(loc.y or loc[2] or 0)*sy
            opt[point.."z"]=(loc.z or loc[3] or 0)*sz
        end
        anchor(a,"a",joint.attachmentA)
        anchor(b,"b",joint.attachmentB)
        local id
        if flat and (joint.type=="pin" or joint.type=="hinge") then
            id=world:pin(a.body,b.body,opt.ax or 0,opt.ay or 0,opt.bx or 0,opt.by or 0)
        elseif flat and joint.type=="spring" then
            id=world:spring(a.body,b.body,opt.length or 40,opt.stiffness or 300,opt.damping or 25,opt)
        elseif not flat and joint.type=="pin" then
            id=world:pin(a.body,b.body,opt)
        elseif not flat and joint.type=="hinge" then
            opt.y=opt.y or 1
            id=world:hinge(a.body,b.body,opt)
        elseif not flat and joint.type=="slider" then
            opt.x=opt.x or 1
            id=world:slider(a.body,b.body,opt)
        else
            error("Unsupported joint " .. tostring(joint.type),2)
        end
        constraints[#constraints+1]=id
    end
    return world,bodies,constraints
end

local function syncBodies(world,flat,records)
    for _,record in records do
        local id=record.body
        if not id then continue end
        local live=record.live
        if flat then
            live.x,live.y,live.angle=world:pose(id)
        else
            live.x,live.y,live.z,live.qx,live.qy,live.qz,live.qw=world:pose(id)
        end
    end
end

local function projectLine(project,x1,y1,z1,x2,y2,z2,ink)
    local a,b=project(x1,y1,z1)
    local c,d=project(x2,y2,z2)
    if a and b and c and d then vxl.line(a,b,c,d,1.6,ink) end
end

local function collisionOverlay(scene,records,state,positions,project,joints,world)
    local flat=scene.mode=="2d"
    local contacts={}
    for _,contact in state.contacts do contacts[contact.a]=true contacts[contact.b]=true end
    for _,record in records do
        if not canSimulate(record) then continue end
        local isTrigger=record.behaviors.collectible or record.behaviors.checkpoint or record.behaviors.trigger
        if not record.body and #record.authored==0 and not (record.object.physics or EMPTY).auto
            and not (record.object.physics or EMPTY).useAssetCollider then continue end
        for _,part in colliderParts(record,flat) do
            local trigger=part.sensor or isTrigger
            local ink = if contacts[record.object.id] then "#FFD069" elseif trigger then "#FB80CC" else "#77EEBD"
            local m=multiply(positions[record.object.id],trs({
                x=part.x,y=part.y,z=part.z,rz=part.rz or part.angle or part.roll,
                rx=part.rx or part.pitch,ry=part.ry or part.yaw,
            },flat))
            local function edge(a,b,c,d,e,f)
                local x,y,z=at(m,a,b,c)
                local u,v,w=at(m,d,e,f)
                projectLine(project,x,y,z,u,v,w,ink)
            end
            if flat and (part.shape=="convex" or part.shape=="polygon") then
                local points=pointsFlat(part.vertices or part.points)
                for i=1,#points,2 do
                    local j=(i+1)%#points+1
                    edge(points[i],points[i+1],0,points[j],points[j+1],0)
                end
            elseif part.shape=="circle" or part.shape=="ball" or part.shape=="sphere" or part.shape=="capsule" then
                local r=part.radius or part.r or math.min(record.w,record.h)*.5
                local hh=if part.shape=="capsule" then part.halfHeight or part.half_height or 0 else 0
                for i=0,23 do
                    local a,b=TAU*i/24,TAU*(i+1)/24
                    local x,y,u,v=r*math.cos(a),r*math.sin(a),r*math.cos(b),r*math.sin(b)
                    edge(x,y+(if y>=0 then hh else -hh),0,u,v+(if v>=0 then hh else -hh),0)
                    if not flat then
                        edge(0,y+(if y>=0 then hh else -hh),x,0,v+(if v>=0 then hh else -hh),u)
                        edge(x,0,y,u,0,v)
                    end
                end
            elseif part.shape=="convex" then
                local vertices=part.vertices or part.points or EMPTY
                for i=1,#vertices,3 do
                    local x,y=project(at(m,vertices[i],vertices[i+1],vertices[i+2]))
                    if x and y then vxl.circle(x,y,3,ink) end
                end
            else
                local w,h,d=(part.w or record.w)*.5,(part.h or record.h)*.5,(part.d or record.d)*.5
                if flat then
                    edge(-w,-h,0, w,-h,0) edge(w,-h,0, w,h,0)
                    edge(w,h,0, -w,h,0) edge(-w,h,0,-w,-h,0)
                else
                    for _,i in {-1,1} do
                        for _,j in {-1,1} do
                            edge(-w,i*h,j*d, w,i*h,j*d)
                            edge(i*w,-h,j*d, i*w,h,j*d)
                            edge(i*w,j*h,-d, i*w,j*h,d)
                        end
                    end
                end
            end
        end
    end
    if world then
        for _,id in joints do
            local ax,ay,az,bx,by,bz=world:joint_points(id)
            if ax then
                if flat then bx,by,az,bz=az,bx,0,0 end
                projectLine(project,ax,ay,az,bx,by,bz,"#B4ABFF")
                local a,b=project(ax,ay,az)
                if a and b then vxl.circle(a,b,3,"#B4ABFF") end
            end
        end
    end
end

local function templates(document,scene,records)
    local collected={}
    local function add(list)
        for _,b in list or EMPTY do
            local key=b.type or b.kind
            if key then collected[key]=b end
        end
    end
    add(document.behaviors)
    add(scene.behaviors)
    for _,record in records do
        if record.behaviors.round then collected.round=record.behaviors.round end
        if record.behaviors.camera then collected.camera=record.behaviors.camera end
    end
    return collected
end

local function recordsAvailable(record,activePlayers)
    return record.live.active and (not record.live.player or record.live.player<=activePlayers)
end

local function bindEmotion(record,kind,strength)
    local binding=((record.object.emotion or EMPTY).bindings or EMPTY)[kind]
    if binding then
        if binding.expression then emotion.override(record.emotion,binding.expression,strength,binding.duration or .8) end
        if binding.gesture then emotion.gesture(record.emotion,binding.gesture,strength,binding.duration) end
    end
end

local function emotionalEvent(record,kind,strength,source)
    if not record.emotion then return end
    if emotion.event(record.emotion,kind,strength,source) then
        bindEmotion(record,kind,strength)
        record.boundEmotionEvent=record.emotion.serial
    end
end

local function emotionPose(record,sample)
    record.pose.emotionTime=record.emotion.clock
    if sample.serial~=record.boundEmotionEvent and sample.event then
        bindEmotion(record,sample.event,math.max(.35,sample.weight))
        record.boundEmotionEvent=sample.serial
    end
    if record.object.emotion.gaze==false then
        sample=table.clone(sample)
        sample.gazeX,sample.gazeY,sample.gazeZ,sample.attention=0,0,0,nil
    end
    record.pose.emotionSample=sample
    record.pose.emotions=sample.weights
    if record.emotionTraits or (record.asset or EMPTY).supportsEmotion==true then
        record.pose.expression=sample.expression
        record.pose.weight=sample.weight
    end
    return sample
end

local function emotionPreview(record,event,age,dt)
    local context=record.emotionContext
    local config=record.object.emotion
    context.observer={x=0,y=0,z=0,fy=0,fz=1,sight=config.visionRange or 14,
        fov=math.rad(config.visionAngle or 150),minSpeed=2.1}
    local isApproach=event=="approach"
    context.candidates=if isApproach and age<.94 then
        {{id="preview-threat",x=.16,y=0,z=math.max(.15,6.4-age*7),vx=0,vy=0,vz=-7,radius=.3,mass=3}}
        else EMPTY
    if age==0 and not isApproach then
        emotionalEvent(record,event,.85,{id="preview-event",x=.46,y=.2,z=1})
    elseif isApproach and age>=.86 and age-dt<.86 then
        emotionalEvent(record,"impact",.64,{id="preview-threat",x=.16,y=0,z=1})
    end
    local sample=emotionPose(record,emotion.step(record.emotion,dt,context))
    local active,name=0,nil
    for gesture,weight in sample.actions or EMPTY do
        if weight>active then active,name=weight,gesture end
    end
    return {
        object=record.object.id,expression=sample.expression,weight=sample.weight,
        gesture=name,gestureWeight=active,gaze={x=sample.gazeX,y=sample.gazeY,z=sample.gazeZ},
        threat=sample.threat and sample.threat.urgency,brace=sample.brace,blink=sample.blink,
    }
end

local function hudValue(element,state)
    local player=element.player or 1
    local field=element.binding or element.type
    if field=="score" then return state.scores[player] or 0 end
    if field=="roundWins" then return state.roundWins[player] or 0 end
    if field=="timer" or field=="remaining" then return math.max(0,math.ceil(state.remaining or 0)) end
    if field=="round" then return state.round end
    if field=="phase" then return state.phase end
    local object=element.object and state.objects[element.object]
    if field=="health" or field=="lives" then
        if object then return object[field] or 0 end
        return ((state.players[player] or EMPTY)[field]) or 0
    end
    if type(field)=="string" and field~="text" and field~="button" and field~="image" then
        if object and object.properties[field]~=nil then return object.properties[field] end
        return state.properties[field]
    end
    return nil
end

local function hudRect(item,width,height)
    local anchor=item.anchor or "top-left"
    local x,y=item.x or 24,item.y or 20
    local w,h=item.w or 140,item.h or 42
    if anchor=="top-right" or anchor=="bottom-right" then x=width-x-w end
    if anchor=="bottom-left" or anchor=="bottom-right" then y=height-y-h end
    if anchor=="center" then x,y=width*.5+x-w*.5,height*.5+y-h*.5 end
    return x,y,w,h
end

local function drawHud(scene,document,state,options)
    local width,height=vxl.canvas_size()
    local function drawItem(item)
        if item.player and item.player>state.playerCount then return end
        local x,y,w,h=hudRect(item,width,height)
        local color=item.color or "#F3F7FF"
        if item.background then vxl.rect(x,y,w,h,item.background,item.radius or 6) end
        if item.type=="image" then
            local art=(options.artwork or EMPTY)[item.asset]
            if not art then
                for key,asset in document.assets or EMPTY do
                    if (asset.id or key)==item.asset then art=asset.render break end
                end
            end
            if art then
                vxl.push()
                vxl.translate(x+w*.5,y+h*.5)
                artDraw(art,w,h,state.time)
                vxl.pop()
            end
            return
        end
        if item.type=="button" and not item.background then vxl.rect(x,y,w,h,"#365882",8) end
        local value=hudValue(item,state)
        local title=item.text or ""
        if value~=nil then
            if string.find(title,"{value}",1,true) then
                title=string.gsub(title,"{value}",function() return tostring(value) end)
            elseif title=="" then title=tostring(value)
            else title..=" " .. tostring(value) end
        end
        local size=item.size or 22
        local align=item.align or (if item.type=="button" then "center" else "left")
        local tx=if align=="center" then x+w/2 elseif align=="right" then x+w-10 else x+10
        vxl.text(title,tx,y+(h+size*.75)/2,size,color,align)
    end
    for _,item in document.hud or EMPTY do drawItem(item) end
    for _,item in scene.hud or EMPTY do drawItem(item) end
    if state.phase=="results" then
        vxl.rect(0,0,width,height,"#101827A8")
        vxl.rect(width*.5-265,height*.5-122,530,244,"#192944",18)
        local result=if state.playerCount==1 then "ROUND COMPLETE"
            elseif state.tied then "ROUND TIED" else "PLAYER " .. state.winner .. " WINS"
        vxl.text(result,
            width*.5,height*.5-50,41,"#EEF4FF","center")
        vxl.text("Round " .. state.round .. "  ·  " .. (state.scores[state.winner] or 0) .. " points",
            width*.5,height*.5+14,24,"#A5C2EC","center")
        vxl.text("Z / A   " .. (if state.seriesOver then "Play again" else "Next round"),
            width*.5,height*.5+68,23,"#82E4CA","center")
    end
end

local function when(condition,value)
    local literal=condition.value
    local op=condition.op or "eq"
    if op=="eq" then return value==literal end
    if op=="ne" then return value~=literal end
    if type(value)~="number" or type(literal)~="number" then return false end
    if op=="gt" then return value>literal end
    if op=="ge" then return value>=literal end
    if op=="lt" then return value<literal end
    if op=="le" then return value<=literal end
    return false
end

local function drawLoading(scene,title)
    local width,height=vxl.canvas_size()
    vxl.clear(scene.background or "#282340")
    vxl.rect(width*.5-162,height*.5-29,324,58,"#2E244C",14)
    vxl.text("Setting up " .. (scene.name or title),width*.5,height*.5+7,19,"#FFF0D7","center")
end

local function startScene(document,scripts,options,resources)
    options,scripts=options or EMPTY,scripts or EMPTY
    assert(document.schema==1,"Unsupported Studio authoring schema")
    local blueprints={}
    for _,blueprint in document.blueprints or EMPTY do blueprints[blueprint.id]=blueprint end
    document=withBlueprints(document,blueprints)
    local scene=withBlueprints(sceneTable(document,options),blueprints)
    local placed={}
    for _,object in scene.objects or EMPTY do
        table.insert(placed,withBlueprints(object,blueprints))
    end
    scene.objects=placed
    local flat=scene.mode=="2d"
    local settings=table.clone(document.settings or EMPTY)
    for key,value in scene.settings or EMPTY do settings[key]=value end
    if not flat and not resources.meshes then resources.meshes=shapes() end
    local meshes=resources.meshes
    local preparedModels={}
    local state={
        sceneId=scene.id,scene=scene.id, mode=scene.mode, time=0,tick=0,phase="playing",round=1,
        scores={},score=0,roundWins={},players={},objects={},contacts={},properties={},diagnostics={},project=document.title,
        playerCount=1,editor=options.editor,lastEvent="",
    }
    local world,bodies,joints,records,byId,gameTemplates,round,ruleList,custom,previousPairs,previousGround
    local meshJobs,meshJob
    local dispatch,endRound
    local ctx={state=state,scene=scene,document=document}
    local restart=false
    local eventDepth=0
    local previewNonce,previewAge,previewRecord

    local function initialPlayers()
        local requested=options.playerCount or settings.players or document.players or 1
        if type(requested)=="table" then requested=requested.max or 1 end
        return math.clamp(math.max(1,math.min(requested,vxl.players())),1,8)
    end

    local function resolve(ref,source,other)
        if not ref or ref=="self" then return source end
        if ref=="other" then return other end
        return byId[ref]
    end

    local function setPose(record,x,y,z,kinematic)
        local live = record.live
        if not record.body then
            local origin=record.original
            record.live.offset={x=x-(origin.x or 0),y=y-(origin.y or 0),z=z-(origin.z or 0)}
            return
        end
        if flat then
            if kinematic then world:set_target(record.body,x,y,live.angle)
            else world:set_pose(record.body,x,y,live.angle) end
        else
            if kinematic then
                world:set_target(record.body,x,y,z,live.qx,live.qy,live.qz,live.qw)
            else
                world:set_pose(record.body,x,y,z,live.qx,live.qy,live.qz,live.qw)
            end
        end
    end

    local function clearVelocity(record)
        if record.mode~="dynamic" and record.mode~="kinematic_velocity" then return end
        if flat then world:set_velocity(record.body,0,0,0)
        else world:set_velocity(record.body,0,0,0,0,0,0) end
    end

    local function setActive(record,active)
        local live=record.live
        if active==live.active then return end
        live.active=active
        if not record.body then return end
        if not active then
            record.restore = {x=live.x,y=live.y,z=live.z or 0}
            setPose(record,record.restore.x,if flat then -12000 else -1200,record.restore.z,false)
            clearVelocity(record)
        elseif record.restore then
            setPose(record,record.restore.x,record.restore.y,record.restore.z,false)
            record.restore=nil
        end
    end

    local function addScore(player,amount,source)
        player = player or 1
        state.scores[player]=(state.scores[player] or 0)+amount
        state.score=state.scores[1] or 0
        if source then emotionalEvent(source,"victory",.74) end
    end

    local function respawn(record)
        if not record or not record.spawn then return end
        local point=record.checkpoint or record.spawn
        setActive(record,true)
        setPose(record,point.x,point.y,point.z,false)
        clearVelocity(record)
        record.live.health=record.live.maxHealth
        record.moveCooldown=.17
    end

    local function applyDamage(record,amount,source)
        if not record or not record.live.health then return end
        local live=record.live
        live.health=math.clamp(live.health-amount,0,live.maxHealth)
        if amount>0 then emotionalEvent(record,"impact",.75) end
        if live.health<=0 then
            live.lives=math.max(0,(live.lives or 1)-1)
            dispatch("healthDepleted",record,source,nil)
            local health=record.behaviors.health or EMPTY
            if live.health<=0 then
                if live.lives>0 and health.respawn~=false then
                    respawn(record)
                else
                    setActive(record,false)
                    if state.playerCount==1 then
                        dispatch("eliminated",record,nil,nil)
                        endRound()
                    end
                end
            end
        end
    end

    local function setCheckpoint(record,target)
        if not record or not target then return end
        local m=matrixFor(target,flat,true,{})
        local rise=if flat then -record.h*.7 else record.h*.65
        record.checkpoint={x=m[13],y=m[14]+rise,z=m[15]}
        record.live.checkpoint=target.object.id
    end

    endRound=function()
        if state.phase=="results" then return end
        state.phase,state.winner="results",1
        local tied=false
        for player=2,state.playerCount do
            local score,high=state.scores[player] or 0,state.scores[state.winner] or 0
            if score>high then state.winner,tied=player,false elseif score==high then tied=true end
        end
        state.tied=tied
        if not tied then state.roundWins[state.winner]+=1 end
        state.seriesOver=state.round>=(round.rounds or 1)
        dispatch("roundEnd",nil,nil,nil)
    end

    local function action(command,source,other,event)
        local typeName=command.type or command.kind
        local target=resolve(command.target,source,other)
        local player=command.player or (target and target.live.player) or (other and other.live.player) or 1
        local amount=command.amount or 1
        if typeName=="score" then
            addScore(player,amount,target and target.live.player and target or other)
        elseif typeName=="endRound" then endRound()
        elseif typeName=="restartRound" then restart=true
        elseif typeName=="sound" then vxl.sound(command.frequency or 620,command.duration or .15,command.gain or .25,command.wave or "triangle")
        elseif typeName=="set" and command.field then
            local properties=if target then target.live.properties else state.properties
            properties[command.field]=command.value
            if target and command.field=="color" then target.live.color=command.value end
        elseif target then
            if typeName=="move" then
                local live=target.live
                local m=matrixFor(target,flat,true,{})
                local x,y,z=command.x or 0,command.y or 0,command.z or 0
                if command.relative~=false then x+=m[13] y+=m[14] z+=m[15] end
                setPose(target,x,y,z,false)
            elseif typeName=="hide" then setActive(target,false)
            elseif typeName=="show" then setActive(target,true)
            elseif typeName=="toggle" then setActive(target,not target.live.active)
            elseif typeName=="damage" then applyDamage(target,amount,source)
            elseif typeName=="heal" then
                local live=target.live
                if live.health then live.health=math.min(live.maxHealth,live.health+amount) end
            elseif typeName=="respawn" then respawn(target)
            elseif typeName=="checkpoint" then setCheckpoint(target,source)
            elseif typeName=="impulse" and target.body then
                if flat then world:impulse(target.body,command.x or 0,command.y or 0)
                else world:impulse(target.body,command.x or 0,command.y or 0,command.z or 0) end
            elseif typeName=="inventory" and target.live.inventory then
                local items=target.live.inventory
                local key=command.key or command.item or "item"
                local capacity=(target.behaviors.inventory or EMPTY).capacity or 99
                items[key]=math.clamp((items[key] or 0)+amount,0,capacity)
            elseif typeName=="equip" and target.live.equipment then
                local slot=command.attachment or "rightGrip"
                local equipped=command.item or command.key or command.value
                local old=byId[target.live.equipment[slot]]
                if old and old~=target then setActive(old,true) end
                target.live.equipment[slot]=equipped
                local item=byId[equipped]
                if item and item~=target then setActive(item,false) end
            elseif typeName=="emotion" and target.emotion then
                emotion.override(target.emotion,command.expression or "happy",math.clamp(amount,0,1),command.duration or 1)
            elseif typeName=="animation" then
                if (command.transition or 0)>0 then
                    animate(target,state.time,nil)
                    target.transition={start=state.time,duration=command.transition,
                        transform=target.animated or target.original,pose=target.poseSamples or EMPTY}
                else target.transition=nil end
                target.live.animation=command.key or command.clip or command.value
                target.live.animationStart=state.time
            end
        end
    end

    local function conditionValue(condition,source,other,event)
        local record=resolve(condition.target,source,other)
        local field=condition.field
        local player=condition.player or (record and record.live.player) or (other and other.live.player) or 1
        if field=="score" then return state.scores[player] or 0 end
        if field=="impulse" then return (event or EMPTY).impulse or 0 end
        if record and record.live[field]~=nil then return record.live[field] end
        if record and record.live.properties[field]~=nil then return record.live.properties[field] end
        if state[field]~=nil then return state[field] end
        return state.properties[field]
    end

    dispatch=function(kind,source,other,event)
        if eventDepth>=8 then
            state.diagnostics[#state.diagnostics+1]="Rule event recursion limit reached at " .. kind
            return
        end
        if kind~="tick" then state.lastEvent=kind end
        eventDepth+=1
        for _,entry in ruleList[kind] or EMPTY do
            local rule=entry.rule
            local activeSource=source or (kind=="tick" and entry.owner) or (kind=="start" and entry.owner)
            if entry.owner and entry.owner~=activeSource then continue end
            if rule.source and (not activeSource or activeSource.object.id~=rule.source) then continue end
            if rule.other and (not other or other.object.id~=rule.other) then continue end
            if rule.button and (not event or event.button~=rule.button) then continue end
            if (rule.minImpulse or 0)>((event or EMPTY).impulse or 0) then continue end
            if rule.cooldown and entry.last and state.time-entry.last<rule.cooldown then continue end
            local accepts=true
            for _,condition in rule.conditions or EMPTY do
                if not when(condition,conditionValue(condition,activeSource,other,event)) then accepts=false break end
            end
            if accepts then
                entry.last=state.time
                for _,command in rule.actions or EMPTY do action(command,activeSource,other,event) end
            end
        end
        for _,entry in custom do
            if entry.module.event and (not entry.record or entry.record==source) then
                ctx.object=entry.record and entry.record.object.id or nil
                ctx.parameters=entry.params
                entry.module.event(ctx,kind,source and source.object.id,other and other.object.id,event)
            end
        end
        eventDepth-=1
    end

    function ctx:get(id) return state.objects[id] end
    function ctx:set(id,key,value) local live=state.objects[id] if live then live.properties[key]=value end end
    function ctx:action(command,source,other) action(command,byId[source],byId[other],nil) end
    function ctx:event(kind,source,other,details) dispatch(kind,byId[source],byId[other],details) end
    function ctx:score(player,amount) addScore(player,amount,nil) end
    function ctx:body(id) return byId[id] and byId[id].body end
    function ctx:find(name)
        for _,record in records do
            if record.object.name==name then return record.object.id end
        end
        return nil
    end

    local function invoke(method,...)
        for _,entry in custom do
            local fn=entry.module[method]
            if fn and (not state.editor or entry.module.preview==true) then
                ctx.object=entry.record and entry.record.object.id or nil
                ctx.parameters=entry.params
                fn(ctx,...)
            end
        end
    end

    local function ensurePhysics()
        if world then return end
        world,bodies,joints=setupPhysics(scene,records,settings,options,state)
        ctx.world=world
        syncBodies(world,flat,records)
    end

    local function init(advance)
        previousPairs,previousGround,ruleList,custom={},{},{},{}
        state.objects,state.players,state.scores,state.contacts={},{},{},{}
        state.playerCount=initialPlayers()
        state.score,state.phase,state.seconds,state.lastEvent=0,"playing",0,""
        for player=1,8 do
            state.players[player]={}
            state.scores[player]=0
        end
        if advance then
            if state.seriesOver then state.roundWins={} end
            state.round=if state.seriesOver then 1 else state.round+1
        end
        for player=1,8 do state.roundWins[player]=state.roundWins[player] or 0 end
        state.seriesOver=false
        if not state.editor then table.clear(preparedModels) end
        local deferMeshes=state.editor~=nil or settings.prepareAcrossTicks==true
        records,byId,meshJobs=setupRecords(scene,document,options,state,deferMeshes,resources.models,preparedModels)
        meshJob=1
        state.preparing=if #meshJobs>0 then #meshJobs else nil
        for _,record in records do
            attachBehaviors(record)
            if record.live.player then
                local player=record.live.player
                state.players[player]=record.live
                state.scores[player]=0
            end
        end
        gameTemplates=templates(document,scene,records)
        round=gameTemplates.round or scene.round or document.round or {seconds=settings.roundSeconds}
        local camera=gameTemplates.camera
        if camera then
            scene.camera=table.clone(scene.camera or EMPTY)
            for key,value in camera do if key~="type" then scene.camera[key]=value end end
        end
        state.remaining=round.seconds or 0
        world,bodies,joints=nil,nil,nil
        ctx.world=nil
        if not state.editor then
            ensurePhysics()
            for _,record in records do
                local equipment=record.behaviors.equipment
                if equipment then
                    action({type="equip",item=equipment.item,attachment=equipment.attachment},record,nil,nil)
                end
                if record.live.player and record.live.player>state.playerCount then
                    setActive(record,false)
                    record.unjoined=true
                end
            end
        end
        local function queue(list,owner)
            for _,rule in list or EMPTY do
                if rule.enabled==false or not rule.event then continue end
                ruleList[rule.event]=ruleList[rule.event] or {}
                table.insert(ruleList[rule.event],{rule=rule,owner=owner})
            end
        end
        queue(document.rules,nil)
        queue(scene.rules,nil)
        for _,record in records do queue(record.object.rules,record) end
        local function useScript(path,record,params)
            local module=scripts[path]
            if not module then return end
            assert(type(module)=="table","Studio script " .. path .. " must return its callback table")
            custom[#custom+1]={module=module,record=record,params=params or EMPTY}
        end
        local attached={}
        for _,record in records do
            for _,binding in record.object.scripts or EMPTY do
                local path=if type(binding)=="string" then binding else binding.path
                local params=if type(binding)=="string" then record.object.properties else binding.properties
                if path then attached[path]=true useScript(path,record,params) end
            end
        end
        for _,entry in document.scripts or EMPTY do
            if entry.enabled==false or attached[entry.path] then continue end
            local target=entry.target and byId[entry.target]
            if not entry.target or target then
                useScript(entry.path,target,entry.values or entry.parameters)
            end
        end
        if not state.editor then
            invoke("start")
            dispatch("start",nil,nil,nil)
        end
    end

    local function drive(record,dt,grounds)
        local live,move=record.live,record.behaviors.movement
        local id=record.body
        if not id or not move or not recordsAvailable(record,state.playerCount) then return end
        local player=live.player
        local speed=move.speed or (if flat then 260 else 6)
        local dx,dy=vxl.axis(player,"x"),vxl.axis(player,"y")
        local length=math.max(1,math.sqrt(dx*dx+dy*dy))
        dx,dy=dx/length,dy/length
        local action=move.jumpButton or "a"
        local contact=grounds[record.object.id]
        local t=record.moveCooldown or 0
        record.moveCooldown=math.max(t-dt,0)
        if flat then
            local vx,vy=world:velocity(id)
            if move.style=="platform" then
                if vxl.pressed(player,action) and contact then vy=-(move.jump or 480) end
                if record.mode=="kinematic" then
                    setPose(record,live.x+dx*speed*dt,live.y+vy*dt,0,true)
                else world:set_velocity(id,dx*speed,vy) end
            else
                if record.mode=="kinematic" then
                    setPose(record,live.x+dx*speed*dt,live.y+dy*speed*dt,0,true)
                else world:set_velocity(id,dx*speed,dy*speed) end
            end
        else
            local vx,vy,vz=world:velocity(id)
            local grounded=contact
            if not grounded and math.abs(vy)<2 then
                local hit=world:raycast(live.x,live.y,live.z,0,-1,0,record.h*.55+.14,id)
                grounded=hit and hit.ny>.5
            end
            if vxl.pressed(player,action) and grounded then vy=move.jump or 7 end
            local mx,mz=dx,dy
            if move.cameraRelative then
                local camera=scene.camera or EMPTY
                local y=camera.yaw or .61
                mx,mz=dx*math.cos(y)-dy*math.sin(y),dy*math.cos(y)+dx*math.sin(y)
            end
            if record.mode=="kinematic" then
                world:move_character(id,mx*speed*dt,vy*dt,mz*speed*dt,{snap=.12})
            else world:set_velocity(id,mx*speed,vy,mz*speed) end
            record.pose.pace=math.min(1,math.sqrt(mx*mx+mz*mz))
            if record.pose.pace>.18 then
                local forward=if record.adapter and record.adapter.rig and record.adapter.rig.forward=="+Z" then 1 else -1
                local desired=math.atan2(mx*forward,mz*forward)
                local yaw=record.facing or 0
                record.facing=yaw+((desired-yaw+math.pi)%TAU-math.pi)*math.min(1,dt*17)
            end
            record.pose.stride=(record.pose.stride or 0)+dt*8*record.pose.pace
            record.pose.air=if grounded then 0 else 1
            record.pose.landing=if grounded and not record.wasGrounded then .85 else math.max(0,(record.pose.landing or 0)-dt*3)
            record.wasGrounded=grounded
        end
        if t<=0 then
            for _,button in {"a","b","x","y","lb","rb","start","select","up","down","left","right"} do
                if vxl.pressed(player,button) then dispatch("button",record,nil,{button=button,player=player}) end
            end
        end
        local interaction=record.behaviors.interaction
        if not interaction or not vxl.pressed(player,interaction.button or "x") then return end
        local range=interaction.range or (if flat then 85 else 2)
        local closest,distance
        for _,other in records do
            if other==record or not other.live.active or not canSimulate(other) or
                (not other.behaviors.interactable and other.mode~="dynamic") then continue end
            local target=matrixFor(other,flat,true,{})
            local x,y,z=target[13]-live.x,target[14]-live.y,target[15]-(live.z or 0)
            local d=math.sqrt(x*x+y*y+z*z)
            if d<range and (not distance or d<distance) then closest,distance=other,d end
        end
        if closest then
            if closest.mode=="dynamic" then
                local target=closest.live
                local force=(interaction.force or (if flat then 380 else 18))/math.max(distance,.01)
                action({type="impulse",target=closest.object.id,
                    x=(target.x-live.x)*force,y=(target.y-live.y)*force,z=((target.z or 0)-(live.z or 0))*force},
                    record,closest,nil)
            end
            dispatch("interact",record,closest,nil)
            dispatch("interact",closest,record,nil)
        end
    end

    local function contactEvents(pair,a,b)
        local ba=a.behaviors
        if b.live.player then
            if ba.collectible then
                addScore(b.live.player,ba.collectible.points or 1,b)
                dispatch("collect",a,b,pair)
                if ba.collectible.once~=false then setActive(a,false) end
                if ba.collectible.sound~=false then vxl.sound(720,.1,.19,"triangle") end
            end
            if ba.hazard then applyDamage(b,ba.hazard.damage or 1,a) end
            if ba.checkpoint then setCheckpoint(b,a) dispatch("checkpoint",a,b,pair) end
        end
        if a.emotion and pair.impulse>(if flat then 50 else 4) then
            emotionalEvent(a,"impact",.7,{id=b.object.id,
                x=b.live.x-a.live.x,y=b.live.y-a.live.y,z=(b.live.z or 0)-(a.live.z or 0)})
        end
        dispatch("contact",a,b,pair)
    end

    local function contacts(fireEvents)
        local map,ground,reported={},{},{}
        for _,pair in world:contacts() do
            local a,b=bodies[pair.a],bodies[pair.b]
            if not a or not b or not recordsAvailable(a,state.playerCount) or not recordsAvailable(b,state.playerCount) then
                continue
            end
            local aid,bid=a.object.id,b.object.id
            local key=pair.a .. ":" .. pair.b .. (if pair.sensor then ":sensor" else "")
            map[key]={a=a,b=b}
            reported[#reported+1]={a=aid,b=bid,sensor=pair.sensor,impulse=pair.impulse}
            if not pair.sensor then
                if (b.live.y-a.live.y)*(if flat then 1 else -1)>a.h*.28 then ground[aid]=true end
                if (a.live.y-b.live.y)*(if flat then 1 else -1)>b.h*.28 then ground[bid]=true end
            end
            if fireEvents and not previousPairs[key] then
                contactEvents(pair,a,b)
                if a.live.active and b.live.active then contactEvents(pair,b,a) end
            end
            if fireEvents and pair.impulse>0 and (not previousPairs[key] or pair.impulse>(if flat then 95 else 8)) then
                dispatch("impact",a,b,pair) dispatch("impact",b,a,pair)
            end
        end
        if fireEvents then
            for key,value in previousPairs do
                if not map[key] then dispatch("contactEnd",value.a,value.b,nil) dispatch("contactEnd",value.b,value.a,nil) end
            end
        end
        state.contacts,previousPairs,previousGround=reported,map,ground
    end

    local function prepare()
        if not state.preparing then return true end
        local job=meshJobs[meshJob]
        if job.prepare then
            local ready=job.prepare(job.params)
            assert(type(ready)=="boolean","Studio adapter prepare must return true or false")
            if ready then job.prepare=nil end
            return false
        end
        local model=job.build(job.params)
        if job.models then job.models[job.key]=model end
        for _,record in job.records do
            if job.canvas then record.canvasModel=model else record.model=model end
        end
        meshJob+=1
        state.preparing=if meshJob<=#meshJobs then #meshJobs-meshJob+1 else nil
        if not state.preparing then meshJobs={} end
        return state.preparing==nil
    end

    local function update(dt)
        if state.preparing then prepare() return end
        if state.editor and state.editor.enabled~=false then
            if state.editor.testCollisions then
                ensurePhysics()
                world:step()
                syncBodies(world,flat,records)
                contacts(false)
            end
            local preview=state.editor.emotionPreview
            if preview and preview.nonce~=previewNonce then
                if previewRecord then previewRecord.pose={} end
                previewNonce,previewAge=preview.nonce,0
                previewRecord=byId[preview.object]
                if previewRecord and previewRecord.emotion then
                    previewRecord.emotion=emotion.new(previewRecord.emotionTraits,previewRecord.ordinal)
                    emotion.personality(previewRecord.emotion,previewRecord.object.emotion)
                    previewRecord.boundEmotionEvent=nil
                end
            end
            if preview and previewRecord and previewRecord.emotion then
                state.emotionPreview=emotionPreview(previewRecord,preview.event,previewAge,dt)
                previewAge+=dt
            else
                if previewRecord then previewRecord.pose={} end
                previewRecord,previewNonce,state.emotionPreview=nil,nil,nil
            end
            return
        end
        state.tick+=1
        state.time+=dt
        if restart or (state.phase=="results" and vxl.pressed(1,"a")) then
            restart=false
            init(true)
            return
        end
        if state.phase~="playing" then return end
        local count=initialPlayers()
        if count~=state.playerCount then
            state.playerCount=count
        end
        local width,height=vxl.canvas_size()
        local mx,my,inside,_,pressed=vxl.pointer()
        local function tap(items)
            for _,item in items or EMPTY do
                if item.type=="button" and item.action then
                    local x,y,w,h=hudRect(item,width,height)
                    if mx>=x and mx<=x+w and my>=y and my<=y+h then
                        action(item.action,nil,nil,nil)
                    end
                end
            end
        end
        if inside and pressed then tap(document.hud) tap(scene.hud) end
        local function perceive(record)
            local config=record.object.emotion
            local units=if flat then .01 else 1
            local function describe(target)
                local m=matrixFor(target,flat,true,{})
                local vx,vy,vz=0,0,0
                if target.body then
                    local a,b,c=world:velocity(target.body)
                    vx,vy,vz=a,b,if flat then 0 else c
                end
                if flat then vy,vz=0,vy end
                return {id=target.object.id,x=m[13]*units,y=(if flat then 0 else m[14])*units,
                    z=(if flat then m[14] else m[15])*units,vx=vx*units,vy=vy*units,vz=vz*units,
                    radius=math.max(.07,math.min(target.w,target.h,if flat then math.huge else target.d)*units*.5)}
            end
            local observer=describe(record)
            local yaw=record.facing or record.original.ry or 0
            observer.fx,observer.fz=math.sin(yaw),math.cos(yaw)
            observer.sight,observer.fov=config.visionRange or 14,math.rad(config.visionAngle or 150)
            observer.omniscient=flat
            local nearby={}
            for _,other in records do
                if other==record or not recordsAvailable(other,state.playerCount) or
                    (other.mode~="dynamic" and other.mode~="kinematic") then continue end
                local target=describe(other)
                local dx,dy,dz=target.x-observer.x,target.y-observer.y,target.z-observer.z
                target.distance=dx^2+dy^2+dz^2
                if target.distance<=observer.sight^2 then table.insert(nearby,target) end
            end
            table.sort(nearby,function(a,b) return a.distance<b.distance end)
            local context=record.emotionContext
            context.observer,context.candidates=observer,table.move(nearby,1,math.min(12,#nearby),1,{})
            context.moving,context.grounded=record.pose.pace or 0,record.wasGrounded
            return context
        end
        for _,record in records do
            if record.live.player then
                local offered=record.live.player<=state.playerCount
                if not offered and record.live.active then
                    setActive(record,false)
                    record.unjoined=true
                elseif offered and record.unjoined then
                    record.unjoined=false
                    respawn(record)
                end
            end
            drive(record,dt,previousGround)
            if record.emotion and recordsAvailable(record,state.playerCount) then
                emotionPose(record,emotion.step(record.emotion,dt,perceive(record)))
            end
            local platform=record.behaviors.movingPlatform
            if platform and record.body and record.live.active then
                local t=state.time/math.max(.03,platform.period or 3)
                local factor=(1-math.cos(TAU*t))*.5
                local start=record.spawn
                setPose(record,start.x+(platform.x or 0)*factor,start.y+(platform.y or 0)*factor,
                    start.z+(platform.z or 0)*factor,record.mode=="kinematic")
            elseif record.mode=="kinematic" and record.live.active and not record.behaviors.movement
                and #(record.object.animations or EMPTY)>0 then
                animate(record,state.time,nil)
                if record.animated then
                    local m=matrixFor(record,flat,false,{})
                    if flat then world:set_target(record.body,m[13],m[14],math.atan2(m[2],m[1]))
                    else world:set_target(record.body,m[13],m[14],m[15],quaternion(m)) end
                end
            elseif record.live.player and record.body and record.live.active then
                local boundary=settings.fallBoundary or (if flat then height+280 else -16)
                if (flat and record.live.y>boundary) or (not flat and record.live.y<boundary) then
                    applyDamage(record,record.live.maxHealth or 1,nil)
                end
            end
        end
        world:step()
        syncBodies(world,flat,records)
        contacts(true)
        dispatch("tick",nil,nil,nil)
        invoke("update",dt)
        if round.seconds and round.seconds>0 then
            local previous=state.remaining
            state.remaining=math.max(0,previous-dt)
            if previous>0 and state.remaining<=1e-6 then
                state.remaining=0
                dispatch("timer",nil,nil,nil)
                if round.autoEnd~=false then endRound() end
            end
        end
        if round.target and round.target>0 and state.phase=="playing" then
            for _,score in state.scores do if score>=round.target then endRound() break end end
        end
    end

    local function draw(alpha)
        if state.preparing and not state.editor then
            drawLoading(scene,document.title)
            return
        end
        local positions,project=drawWorld(scene,settings,state,records,byId,meshes,options)
        if (state.editor and state.editor.collisions) or options.collisions then
            ensurePhysics()
            collisionOverlay(scene,records,state,positions,project,joints,world)
        end
        if not state.editor or state.editor.hud or state.editor.uiPreview then drawHud(scene,document,state,options) end
        invoke("draw",alpha)
    end

    init(false)
    return {state=state,update=update,draw=draw,prepare=prepare},preparedModels
end

function Studio.start(document,scripts,options)
    options=options or EMPTY
    local resources={}
    local function finishLoading(session)
        local candidate,settings,scene=session.document,session.settings,session.scene
        settings.editor=session.state.editor
        if options.install_finishes then
            local active=table.clone(candidate)
            active.scenes={scene}
            options.install_finishes(active,settings.adapters)
        end
        session.game,session.models=startScene(candidate,scripts,settings,resources)
        session.state=session.game.state
        session.loading,session.document,session.settings,session.scene=nil,nil,nil,nil
    end

    local function build(candidate,editor,adapterPaths,known)
        local settings=table.clone(options)
        settings.adapters=table.clone(options.adapters or EMPTY)
        local scene=sceneTable(candidate,settings)
        local session={
            document=candidate,settings=settings,scene=scene,adapters={},loading={},nextModule=1,
            state={editor=editor,sceneId=scene.id,scene=scene.id,mode=scene.mode,project=candidate.title},
        }
        if options.adapter_loader then
            local ids={}
            for _,items in {scene.objects or EMPTY,scene.hud or EMPTY,candidate.hud or EMPTY} do
                for _,object in items do if object.asset then ids[object.asset]=true end end
            end
            local ordered,unknown={},{}
            for asset in ids do ordered[#ordered+1]=asset end
            table.sort(ordered)
            for _,asset in ordered do
                local path=(adapterPaths or EMPTY)[asset]
                if not path then continue end
                local cached=known[path]
                if cached then
                    session.adapters[path]=cached
                    settings.adapters[asset]=cached
                else
                    local job=unknown[path]
                    if not job then
                        job={path=path,assets={}}
                        unknown[path]=job
                        session.loading[#session.loading+1]=job
                    end
                    job.assets[#job.assets+1]=asset
                end
            end
        end
        if #session.loading==0 then
            finishLoading(session)
        else
            -- Adapter modules and scene construction get separate preparation steps.
            session.state.preparing=#session.loading+1
        end
        return session
    end

    local active=build(document,options.editor,options.adapter_paths,EMPTY)
    if options.editor then resources.models=active.models end
    local pending
    local result={state=active.state}
    if options.editor then
        function result.stage_document(candidate,editor,adapterPaths)
            assert(not pending,"a Studio edit is already staged")
            pending=build(candidate,editor,adapterPaths,active.adapters)
            result.state=pending.state
        end
        function result.finish_document(commit)
            if commit and pending then
                assert(pending.game,"a Studio edit is still preparing")
                active=pending
                resources.models=active.models
            end
            pending=nil
            result.state=active.state
        end
    end

    function result.prepare()
        local session=pending or active
        if session.loading then
            local job=session.loading[session.nextModule]
            if job then
                local ok,adapter=pcall(options.adapter_loader,job.path)
                if not ok then
                    error("Load Studio adapter for "..table.concat(job.assets,", ")..": "..tostring(adapter),0)
                end
                assert(type(adapter)=="table","Studio adapter for "..table.concat(job.assets,", ").." must return a table")
                session.adapters[job.path]=adapter
                for _,asset in job.assets do session.settings.adapters[asset]=adapter end
                session.nextModule+=1
                session.state.preparing-=1
                return false
            end
            finishLoading(session)
            if session==active and options.editor then resources.models=active.models end
            result.state=session.state
            return not session.state.preparing
        end
        return session.game.prepare()
    end
    function result.update(dt)
        local session=pending or active
        if session.game then session.game.update(dt) end
    end
    function result.draw(alpha)
        local session=pending or active
        if session.game then session.game.draw(alpha) else drawLoading(session.scene,session.document.title) end
    end
    return result
end

return Studio
