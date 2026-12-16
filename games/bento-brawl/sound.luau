local Motion=require("motion")
local paths={}
for _,key in {"wallop","pick","flick","serve","jet","clang","chirp1","chirp2","chirp3","chirp4","out","gong","express"} do
    paths[key]="assets/"..key..".wav"
end
local bank=Motion.bank(paths)
local B={prepare=bank.prepare}
local track,score,trackRow
local map={
    swing={"flick",.43},boost={"jet",.41},hit={"wallop",.39},throw={"serve",.39},
    out={"out",.43},["return"]={"clang",.43},pickup={"pick",.24},win={"gong",.61},
}
function B.record(s)
    score=Motion.score(60,4096)
    s.score={hz=60,ticks=0,events=score.events}
end
function B.play(s,name,vol,pan,loop)
    -- Leave headroom for simultaneous volleys on top of the music.
    vol*=.72
    if score and #score.events<4094 then
        local row=score:add({tick=s.tick},bank.path(name),pan,vol,loop)
        if loop then trackRow=row end
    end
    return bank.play(name,vol,pan,loop)
end
function B.update(s)
    if score then s.score.ticks=s.tick end
    if s.music and not track then
        track=B.play(s,"express",.36,0,true)
    elseif not s.music and track then
        vxl.audio_stop(track)
        if score and trackRow then score:stop(s.tick,trackRow) trackRow=nil end
        track=nil
    end
    if s.phase=="ready" and s.clock%36==0 then B.play(s,"pick",.28) end
    if s.phase=="fight" and s.time==0 then B.play(s,"gong",.53) end
    for _,e in s.events do
        local row=map[e.key]
        if row then B.play(s,row[1],row[2],math.clamp(-e.x*.069,-.79,.79)) end
        if e.key=="hit" or e.key=="win" then
            B.play(s,"chirp"..e.id,e.key=="win" and .62 or .34,-e.x*.05)
        end
    end
end
return B
