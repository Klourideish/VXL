-- Small authoring helper for character-pose@0.1. Run once when the rig loads.
-- Arithmetic on input handles records a formula. Ordinary numbers remain constants.
-- Use gt, ge and choose for dynamic choices. Both branches must be valid.
local Pose=require("character-pose")
local Assembly=require("spatial-assembly")
local Snapshot=require("pose-snapshot")
local A=require("articulation")
local Kit={}

function Kit.graph(count)
    assert(count%1==0 and count>=1 and count<=4096,"invalid graph width")
    local ops,constants={},{}
    local nextSlot=count+1
    local symbol={}
    local function token(id) return setmetatable({id},symbol) end
    local function ref(value)
        if type(value)=="number" then
            -- Preserve signed zero when a constant feeds atan2.
            local key=if value==0 and 1/value<0 then "-0" else value
            local slot=constants[key]
            if not slot then
                slot=nextSlot
                nextSlot+=1
                constants[key]=slot
                table.insert(ops,{"const",value})
            end
            return slot
        end
        assert(getmetatable(value)==symbol,"expected a number or input from this graph")
        return value[1]
    end
    local function emit(op)
        table.insert(ops,op)
        local slot=nextSlot
        nextSlot+=1
        return token(slot)
    end
    local function unary(name)
        return function(a) return emit({name,ref(a)}) end
    end
    local function binary(name)
        return function(a,b) return emit({name,ref(a),ref(b)}) end
    end
    symbol.__add=binary("add")
    symbol.__sub=binary("sub")
    symbol.__mul=binary("mul")
    symbol.__div=binary("div")
    symbol.__unm=unary("neg")

    local g={inputs=table.create(count),gt=binary("gt"),ge=binary("ge")}
    for i=1,count do g.inputs[i]=token(i) end
    function g.choose(test,yes,no)
        return emit({"select",ref(test),ref(yes),ref(no)})
    end
    local function reduce(name)
        local combine=binary(name)
        return function(a,b,...)
            local result=combine(a,b)
            for i=1,select("#",...) do result=combine(result,select(i,...)) end
            return result
        end
    end
    local m={pi=math.pi,sin=unary("sin"),cos=unary("cos"),sqrt=unary("sqrt"),
             abs=unary("abs"),atan2=binary("atan2"),min=reduce("min"),max=reduce("max")}
    function m.clamp(x,lo,hi) return m.min(m.max(x,lo),hi) end
    g.math=m

    local function matrix(op)
        table.insert(ops,op)
        local result=table.create(16)
        for i=1,16 do result[i]=token(nextSlot);nextSlot+=1 end
        return result
    end
    function g.transform(t)
        return matrix({"transform",ref(t.x or 0),ref(t.y or 0),ref(t.z or 0),
            ref(t.pitch or 0),ref(t.yaw or 0),ref(t.roll or 0),
            ref(t.sx or 1),ref(t.sy or 1),ref(t.sz or 1)})
    end
    function g.compose(a,b)
        local op={"compose"}
        for i=1,16 do op[i+1]=ref(a[i]) end
        for i=1,16 do op[i+17]=ref(b[i]) end
        return matrix(op)
    end
    local function matrices(rows)
        local mapped={}
        for name,row in rows or {} do
            local values=table.create(16)
            for i=1,16 do values[i]=ref(row[i]) end
            mapped[name]=values
        end
        return mapped
    end
    function g.compile(outputs)
        return Pose.compile({
            inputs=count,ops=ops,
            locals=matrices(outputs.locals),
            palette=matrices(outputs.palette),
            anchors=matrices(outputs.anchors),
        })
    end
    return g
end

local function number(x)
    return type(x)=="number" and math.abs(x)<math.huge
end
local function nameOf(row,map)
    local name=row.name
    assert(type(name)=="string" and name~="" and not map[name],"missing or duplicate name "..tostring(name))
    return name
end
local function lookup(map,key,kind)
    return (assert(map[key],"unknown "..kind.." "..tostring(key)))
end

function Kit.layout(fields)
    local slots,ordered,n={},{},0
    for _,field in fields do
        local f=if type(field)=="string" then {name=field} else field
        local name=nameOf(f,slots)
        local width=f.width or 1
        assert(width>=1 and width%1==0 and n+width<=4096,"bad field width for "..name)
        slots[name]=n+1
        table.insert(ordered,{name,width,f.default})
        n+=width
    end
    local g=Kit.graph(n)
    local function pack(values,out)
        out=out or table.create(n)
        assert(#out<=n,"too many input slots")
        for name in values do lookup(slots,name,"input") end
        for _,field in ordered do
            local name,width,default=unpack(field)
            local v=values[name]
            if v==nil then v=default end
            if width==1 then
                assert(number(v),"expected finite input "..name)
                out[slots[name]]=v
            else
                assert(type(v)=="table" and #v==width,"wrong width for "..name)
                for j=1,width do
                    assert(number(v[j]),"expected finite input "..name)
                    out[slots[name]+j-1]=v[j]
                end
            end
        end
        return out
    end
    local inputs={}
    for _,field in ordered do
        local name,width=unpack(field)
        local i=slots[name]
        inputs[name]=if width==1 then g.inputs[i] else {unpack(g.inputs,i,i+width-1)}
    end
    return {graph=g,inputs=inputs,slots=table.freeze(slots),pack=pack,count=n}
end

local empty=table.freeze({})
local function remap(index,rows,numeric,kind)
    local result={}
    for k,v in rows or empty do
        result[if numeric and type(k)=="number" then k else lookup(index,k,kind)]=v
    end
    return result
end

-- Atomic commit is native. Only explicitly requested data crosses back to Luau.
function Kit.new(def)
    local nodes,parts,materials={},{},{}
    local raw={nodes={},parts={},materials=def.materials}
    for i,row in def.nodes do
        local parent=if row.parent then lookup(nodes,row.parent,"earlier parent") else nil
        nodes[nameOf(row,nodes)]=i
        raw.nodes[i]={parent=parent,model=row.model}
    end
    for i,row in def.materials do
        if row.name then materials[nameOf(row,materials)]=i end
    end
    for i,row in def.parts do
        parts[nameOf(row,parts)]=i
        raw.parts[i]={node=lookup(nodes,row.node,"node"),geometry=row.geometry,
            material=if type(row.material)=="string" then lookup(materials,row.material,"material") else row.material or 1,
            skin=row.skin}
    end
    local template=Assembly.new(raw)
    local kit={nodes=table.freeze(nodes),parts=table.freeze(parts),materials=table.freeze(materials)}
    function kit:request(spec)
        local request={nodes={},parts={},points={}}
        local nodeNames,partNames,pointNames,offsets={},{},{},{}
        for i,k in spec.nodes or empty do
            request.nodes[i]=lookup(nodes,k,"node")
            nodeNames[i]=k
        end
        for i,k in spec.parts or empty do
            request.parts[i]=lookup(parts,k,"part")
            partNames[i]=k
        end
        for name,socket in spec.sockets or empty do
            if socket.node then
                table.insert(request.nodes,lookup(nodes,socket.node,"node"))
                table.insert(nodeNames,socket.node)
                offsets[name]={socket.node,socket.offset or {0,0,0}}
            else
                local q=table.clone(socket)
                q.part=lookup(parts,q.part,"socket part")
                table.insert(request.points,q)
                table.insert(pointNames,name)
            end
        end
        return function(actor,extra)
            assert(actor.template==kit,"request belongs to another topology")
            local sample=Snapshot.read(actor.raw,request)
            local out={generation=sample.generation,root=sample.root,nodes={},parts={},points={}}
            for i,k in nodeNames do out.nodes[k]=sample.nodes[i] end
            for i,k in partNames do out.parts[k]=sample.parts[i] end
            for i,k in pointNames do out.points[k]=sample.points[i] end
            for k,pair in offsets do out.points[k]=A.point(out.nodes[pair[1]],unpack(pair[2])) end
            for k,p in extra or empty do
                assert(not out.points[k],"duplicate socket "..k)
                out.points[k]=A.point(sample.root,unpack(p))
            end
            return out
        end
    end
    function kit:locals(rows) return remap(nodes,rows,false,"local") end
    function kit:instance(measure)
        local actor={raw=template:instance(measure),template=kit}
        function actor:prepare(root,locals,skins,styles)
            self.raw:prepare(root,locals and kit:locals(locals),skins,styles and remap(materials,styles,true,"material"))
        end
        function actor:draw() return self.raw:draw() end
        function actor:stats() return self.raw:stats() end
        return actor
    end
    return kit
end

-- Study adapter for the ordered attach(add) recipes. Callbacks retain ownership of art,
-- geometry construction, UVs and validation. Include their source in inputs.
local S=require("spatial-render")
function Kit.study(spec)
    local template,worker,request
    local model={id=spec.id,size=spec.size}
    local stats={vertices=0,uniqueTriangles=0,triangles=0,meshes=0,bytes=0}
    local function build()
        local def={nodes={},parts={},materials=spec.materials}
        local cache={}
        local function add(name,parent,recipe,style,skin,shared,finish,uv)
            table.insert(def.nodes,{name=name,parent=parent})
            if not recipe then return end
            local key=shared or name
            if not cache[key] then
                local label="assets/cooked/"..spec.id.."/"..key..".vxc"
                local params=if spec.params then spec.params(key) else "full"
                local revision=spec.revision or 1
                local mesh,n,v=S.prepared_mesh_read(label,revision,params,spec.inputs)
                if not mesh then
                    local source=spec.build(recipe,key)
                    mesh,n,v=S.prepared_mesh_store(label,revision,params,spec.inputs,source)
                end
                if spec.inspect then stats.bytes+=spec.inspect(mesh,key,finish,v) or 0 end
                if finish then mesh=spec.finish(mesh,finish,uv) end
                stats.vertices+=v
                stats.uniqueTriangles+=n
                stats.meshes+=1
                cache[key]={mesh,n}
            end
            stats.triangles+=cache[key][2]
            table.insert(def.parts,{name=name,node=name,geometry=cache[key][1],material=style,skin=skin})
        end
        for _,attach in spec.attach do attach(add) end
        template=Kit.new(def)
        request=template:request(spec.request or {})
        stats.nodes,stats.parts=#def.nodes,#def.parts
    end
    function model.warm()
        if not template then
            worker=worker or coroutine.create(build)
            local ok,msg=coroutine.resume(worker)
            if not ok then error(msg,0) end
        end
        return template~=nil
    end
    function model.metrics() return stats end
    function model.new()
        assert(template,"run warm until ready")
        local actor=template:instance()
        local points,snapshot
        function actor:prepare(pose,root)
            local l,skins,sockets,styles=spec.solve(pose)
            self.raw:prepare(root or {},template:locals(l),skins,styles)
            points,snapshot=sockets,nil
            return points
        end
        function actor:snapshot()
            snapshot=snapshot or request(self,points)
            return snapshot
        end
        return actor
    end
    return model
end

local function copy(points)
    local result={}
    for k,v in points do
        assert(type(k)=="string" and number(v[1]) and number(v[2]) and number(v[3]),"invalid xyz socket "..tostring(k))
        result[k]=table.freeze({v[1],v[2],v[3]})
    end
    return table.freeze(result)
end
local function ring(capacity)
    assert(capacity%1==0 and capacity>=1 and capacity<=4096,"expected a capacity in 1..4096")
    local r={size=0,last=0,rows=table.create(capacity)}
    function r:clear()
        self.size,self.last=0,0
        table.clear(self.rows)
    end
    return r
end
function Kit.history(capacity)
    local h=ring(capacity)
    function h:push(time,points,cut)
        assert(number(time),"invalid history time")
        local frozen=copy(points)
        if cut then self:clear() end
        local last=self.rows[self.last]
        assert(not last or time>=last[1],"seek or teleport requires a cut")
        if not last or time~=last[1] then
            self.last=self.last%capacity+1
            self.size=math.min(self.size+1,capacity)
        end
        self.rows[self.last]={time,frozen}
    end
    function h:at(name,t)
        assert(number(t),"invalid history time")
        local nextRow
        for i=0,self.size-1 do
            local row=self.rows[(self.last-i-1)%capacity+1]
            if row[1]==t then return row[2][name] end
            if row[1]<t then
                local a,b=row[2][name],nextRow and nextRow[2][name]
                if not a or not b then return nil end
                local w=(t-row[1])/(nextRow[1]-row[1])
                return {math.lerp(a[1],b[1],w),math.lerp(a[2],b[2],w),math.lerp(a[3],b[3],w)}
            end
            nextRow=row
        end
        return nil
    end
    return h
end

-- One revision (clip + all solver dependencies) per cache. Exact, unquantised time.
function Kit.cache(capacity)
    local c=ring(capacity)
    local byTime={}
    local clear=c.clear
    function c:clear()
        clear(self)
        table.clear(byTime)
    end
    function c:get(revision,time,sample)
        assert(revision~=nil and number(time),"expected a revision and finite socket time")
        if revision~=self.revision then
            self:clear()
            self.revision=revision
        end
        if byTime[time] then return byTime[time] end
        local points=copy(sample(revision,time))
        self.last=self.last%capacity+1
        if self.size==capacity then byTime[self.rows[self.last]]=nil else self.size+=1 end
        self.rows[self.last]=time
        byTime[time]=points
        return points
    end
    return c
end
function Kit.checkedClearance(report,minimum)
    assert(number(minimum) and minimum>=0,"invalid minimum gap")
    assert(report.verified==true,"incomplete clearance: "..tostring(report.reason))
    assert(report.ok and report.kind=="clear" and report.distance>=minimum,
        "clearance "..tostring(report.kind).." at "..tostring(report.distance).." below requested gap or touching")
    return report.distance
end
return Kit
