local D=require("./assets/hair/cast")
local U=require("./assets/light/studio")
local R={}
function R.cut(i,dye,shine,ombre)
    local h=table.clone(D.cuts[i])
    h.base,h.light,h.shine,h.ombre=D.colours[dye][2],D.colours[dye][3],shine,ombre
    return h
end
function R.make(i)
    local subject=D.people[i]
    local h=R.cut(subject.cut,subject.dye,subject.shine,subject.ombre)
    return {version=1,name=subject.name,role=subject.role,body=subject.body,look=subject.look,hair=h,
        style=2,surface=U.defaults(2),light=1,wind=.32}
end
local function encode(v)
    local ty=type(v)
    if ty=="string" then return string.format("%q",v) end
    if ty=="number" then return string.format("%.9g",v) end
    if ty=="boolean" then return tostring(v) end
    assert(ty=="table","expected plain recipe data")
    local out={}
    if #v>0 then
        for i,q in v do out[i]=encode(q) end
    else
        local keys={}
        for key in v do table.insert(keys,key) end
        table.sort(keys)
        for _,key in keys do
            local field=if key:match("^[A-Za-z_][A-Za-z0-9_]*$") then key else "["..encode(key).."]"
            table.insert(out,field.."="..encode(v[key]))
        end
    end
    return "{"..table.concat(out,",").."}"
end
function R.write(r)
    local lines={"-- ATLAS | Character & Hair 0.1","return {"}
    for _,key in {"version","name","role","body","look","hair","style","surface","light","wind"} do
        table.insert(lines,"    "..key.."="..encode(r[key])..",")
    end
    return table.concat(lines,"\n").."\n}\n"
end
return R
