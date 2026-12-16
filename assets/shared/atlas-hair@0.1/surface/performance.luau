-- ATLAS human@0.2 rig sampler with an optional stride for Character & Hair.
-- ATLAS. Stateless bind-space transforms. Positive X is the actor's left.
local A=require("articulation")
local S=require("spatial-render")
local mul,frame=A.compose,A.zyx
local sin,cos,abs,sqrt=math.sin,math.cos,math.abs,math.sqrt
local R={}
local function at(parent,p,r,yaw,pitch)
    return mul(parent,mul(frame(p[1],p[2],p[3],r,yaw,pitch),frame(-p[1],-p[2],-p[3])))
end
-- All four matrix branches are needed for the wrist and distal phalanges.
local function pose(m)
    local x,y,z,w
    local t=m[1]+m[6]+m[11]
    if t>0 then
        local f=2*sqrt(1+t)
        w=f*.25 x=(m[7]-m[10])/f y=(m[9]-m[3])/f z=(m[2]-m[5])/f
    elseif m[1]>m[6] and m[1]>m[11] then
        local f=2*sqrt(1+m[1]-m[6]-m[11])
        x=f*.25 w=(m[7]-m[10])/f y=(m[5]+m[2])/f z=(m[9]+m[3])/f
    elseif m[6]>m[11] then
        local f=2*sqrt(1+m[6]-m[1]-m[11])
        y=f*.25 w=(m[9]-m[3])/f x=(m[5]+m[2])/f z=(m[10]+m[7])/f
    else
        local f=2*sqrt(1+m[11]-m[1]-m[6])
        z=f*.25 w=(m[2]-m[5])/f x=(m[9]+m[3])/f y=(m[7]+m[10])/f
    end
    return {x,y,z,w,m[13],m[14],m[15]}
end
local function ease(v)
    local x=math.clamp(v,0,1)
    return x*x*(3-2*x)
end
local function bell(t,a,b,c,d)
    return ease((t-a)/(b-a))*ease((d-t)/(d-c))
end
function R.sample(actor,t,options)
    local opt=options or {}
    t=t%12
    local stride=opt.stride
    local idle=t*math.pi*.5
    local move=opt.motion or "sequence"
    local act=move=="sequence"
    local bind=move=="bind"
    local step=if act then bell(t,6.64,7.92,8.38,10.36) elseif move=="step" then 1 else 0
    local reach=if act then bell(t,1.68,3.76,4.47,6.49) elseif move=="reach" then 1 else 0
    local scan=if act then sin(t*math.pi/6) else 0
    local breath=if act then (1-cos(idle))*.5 else 0
    local smile=math.clamp(opt.smile or (if act then bell(t,1.13,2.94,4.53,6.32) else 0),0,1)
    local lift=math.clamp(opt.brow or (if act then bell(t,.56,1.26,1.84,3) else 0),-1,1)
    local blink=math.clamp(opt.blink or (if act then bell(t,.86,.95,.994,1.136)+bell(t,4.62,4.715,4.75,4.91)+bell(t,9.25,9.35,9.4,9.56) else 0),0,1)
    local gaze=math.clamp(opt.gaze or .17*sin(t*math.pi/3)*(if act then 1 else 0),-.38,.38)
    local jaw=math.clamp(opt.jawOpen or (if act then .48*bell(t,2.25,2.69,2.78,3.18)+.29*bell(t,3.17,3.45,3.56,3.94) else 0),0,1)
    -- Reduce excursion where a foreshortened maxilla and large sockets
    -- leave less compliant surface above the corners.
    local d=actor.body
    local foreshorten=math.max(0,-d.lowerFace)+.45*math.max(0,-d.faceLength)+.29*math.max(0,d.eyeSize)
    smile*=1/(1+.33*foreshorten)
    local b=actor.bind
    local f={}
    local support={}
    -- Alternate contact sides. Both feet travel relative to the ground
    -- as this is a treadmill preview. Lengths are unchanged.
    local phase=if stride then math.sin(stride) else 0
    local root=frame(if stride then -.81*phase else 0,if stride then -.86*phase*phase else 0,0)
    if stride then step=.68*phase end
    f.pelvis=at(root,b.pelvis,.033*step,.045*reach,-.032*step)
    f.lumbar=at(f.pelvis,b.lumbar,-.052*step,-.093*reach,.044*reach)
    f.thorax=at(f.lumbar,b.thorax,-.037*step,-.1*reach-.04*scan,-.021*breath)
    f.chest=at(f.thorax,b.chest,0,0,-.01*breath)
    f.neck=at(f.chest,b.neck,-.026*scan,.13*scan-.075*reach,.018*breath)
    f.head=at(f.neck,b.head,.04*reach,opt.turn or .23*scan-.094*reach,opt.nod or .06*reach+.06*step)
    for _,side in {"L","R"} do
        local s=if side=="L" then 1 else -1
        local left=side=="L"
        f["eye"..side]=at(f.head,b["eye"..side],0,gaze*(1-blink)-s*.016,math.clamp(opt.lookDown or 0,-.24,.29)*(1-blink))
        local h,k,a,toe="hip"..side,"knee"..side,"ankle"..side,"toe"..side
        local load=math.clamp(actor.body.fat+.6*actor.body.coverage+.35*actor.body.thighs-.66,0,1)
        local liftKnee=if left then step*(1-.24*load) else 0
        local swing=s*phase
        if stride then liftKnee=(.07+.48*math.max(0,s*math.cos(stride))^2)*(1-.24*load) end
        f[h]=at(root,b[h],0,0,if stride then -.32*swing-.46*liftKnee else -.57*liftKnee)
        f[k]=at(f[h],b[k],0,0,.92*liftKnee)
        f[a]=at(f[k],b[a],0,0,(if stride then .32*swing-.47*liftKnee else -.24*liftKnee)+(opt.ankle or 0))
        f[toe]=at(f[a],b[toe],0,0,-.23*liftKnee+(opt.toes or 0))
        local clav,arm,elbow,hand="clav"..side,"arm"..side,"elbow"..side,"hand"..side
        local raise=if left then reach else 0
        local back=if left then 0 else reach
        local down=if bind then 0 else 1
        local spread=math.max(.184*math.max(actor.body.fat,0),.087*math.max(actor.body.form,0))
        local d=actor.body
        local reserve=math.max(0,.040*d.hips-.037*d.shoulders+.022*d.hands+.018*d.quads+.014*d.upperArms+.018*d.coverage)
        local bulk=math.max(0,.38*d.upperArms+.39*d.lats+.23*d.deltoids+.34*(d.muscle-1)-.34*d.shoulders-.53)
        local girth=math.max(0,.76*d.chest+.41*d.lats-.24-.23*d.shoulders)
        local adduct=math.max(.048,-.21*girth+.478-spread-.055*math.max(d.muscle,0)-reserve-.145*bulk)
        local pitch=-.96*raise+.17*back+(if left then .3 else -.34)*step-.014*breath
        f[clav]=at(f.chest,b[clav],s*(.105*raise+.017*breath),-s*.09*raise,0)
        local base=at(f[clav],b[arm],0,0,pitch)
        f[arm]=at(base,b[arm],s*(-adduct*down+.03*raise),-s*.04*raise,0)
        local bend=.48*down-.77*raise-.14*step-.056*back
        -- Forearm flexes about the transverse body axis after relaxing the A pose.
        local drop=s*(-adduct*down+.03*raise)
        local function elbowPose(angle)
            local j=at(f[arm],b[elbow],-drop,0,0)
            j=at(j,b[elbow],0,s*.066*raise,angle)
            return at(j,b[elbow],drop,0,0)
        end
        f[elbow]=elbowPose(bend)
        f[hand]=at(f[elbow],b[hand],s*.078*raise,s*.056*down+s*.28*raise,.11*down-.08*raise)
        local curl=opt.curl or (.22*down+.13*step)*(1-raise)
        for finger=1,5 do
            local parent=f[hand]
            for knuckle=1,3 do
                local key="d"..finger..knuckle..side
                local u=math.clamp(curl,0,1)*(if knuckle==2 then 1.05 else .79)
                parent=at(parent,b[key],if finger==1 then -.2*s*u else -.48*s*u,
                    if finger==1 then .52*s*u else -.55*s*u,if finger==1 then .17*u else .15*u)
                f[key]=parent
            end
        end
        -- Virtual mid-bend transforms preserve tissue on the outside of folds.
        local radius=actor.scale
        support[elbow]=mul(elbowPose(bend*.5),frame(0,0,.074*radius*(1-cos(bend))))
        support[k]=mul(at(f[h],b[k],0,0,.46*liftKnee),frame(0,0,.104*radius*liftKnee^2))
    end
    local transforms={}
    for _,key in actor.names do table.insert(transforms,pose(f[key])) end
    for _,lane in actor.extra do
        local offset={0,0,0}
        offset[lane[2]]=lane[3]*actor.scale*actor.map.head*(if lane[1]=="smile" then smile else lift)
        table.insert(transforms,pose(mul(f.head,frame(offset[1],offset[2],offset[3]))))
    end
    local hinge={0,b.head[2]-.041*actor.scale*actor.map.head,b.head[3]-.045*actor.scale*actor.map.head}
    f.jaw=at(f.head,hinge,0,0,.094*jaw)
    table.insert(transforms,pose(f.jaw))
    for _,pair in actor.supports do table.insert(transforms,pose(support[pair[2]])) end
    return {dual_palette=S.dual_palette(transforms),morph=blink*(.92-.076*math.clamp(d.eyeSize+d.opening-3.44,0,1)),detail_px=0,light=1},f
end
return R
