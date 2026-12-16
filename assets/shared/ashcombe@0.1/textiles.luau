local P=require("./assets/ashcombe/parts")
local H=math.pi/2
local W="#FFFFFF"
local function curtains()
    return {
        {"rail",function(d)
            P.mark(d,"aged bronze pole and brackets")
            P.at(d,0,2.392,.195,0,0,H,function()
                P.rod(d,0,0,0,2.821,.014,"#695541",12)
                for _,i in {-1,1} do
                    P.rod(d,0,i*1.415,0,.031,.023,"#BF9559",12)
                    P.rod(d,0,i*1.451,0,.051,.031,"#675343",12)
                end
            end)
            for i=-1,1 do
                P.at(d,i*1.356,2.392,0,H,0,0,function()
                    P.rod(d,0,.008,0,.016,.034,"#54463A",10)
                    P.rod(d,0,.103,0,.192,.009,"#947644",8)
                end)
            end
            for _,s in {-1,1} do for k=0,6 do
                local x=s*(.775+.092*k)
                P.at(d,x,2.392,.195,0,0,H,function()
                    P.rod(d,0,0,0,.008,.021,"#C6A76A",10)
                end)
                P.box(d,x,2.358,.195,.007,.04,.009,"#A77B46")
            end end
        end},
        {"linen",function(d)
            for _,s in {-1,1} do
                P.mark(d,if s==1 then "left gather" else "right gather")
                local prev
                for _,row in {{.014,1.18,.066},{.103,1.155,.058},{.76,1.106,.055},{1.77,1.047,.046},{2.257,1,.039},{2.317,1,.034},{2.345,1,.035}} do
                    local ids={}
                    for k=0,48 do
                        local u=k/48
                        local a=12*math.pi*u
                        local drift=1-row[1]/2.345
                        local phase=a+drift*(.33*math.sin(u*14+s)+.235*s)
                        local x=s*(1.051+.552*(u-.5)*row[2]+.007*math.sin(a*.5)*drift)
                        local y=row[1]+.0036*math.sin(phase+.05)*drift
                        local z=.195+row[3]*math.sin(phase)+.006*math.sin(u*16+drift*s)
                        local slope=12*math.pi*row[3]*math.cos(phase)/(.552*row[2])
                        local c=P.tone(W,.88+.11*math.sin(phase)-.09*drift^6)
                        ids[k+1]=P.dot(d,x,y,z,-s*slope,.01,1,u,y/2.35,c)
                        if prev and k>0 then
                            if s==-1 then P.quad(d,ids[k],ids[k+1],prev[k+1],prev[k])
                            else P.quad(d,ids[k+1],ids[k],prev[k],prev[k+1]) end
                        end
                    end
                    prev=ids
                end
            end
        end}
    }
end
local function rug()
    return {
        {"kilim",function(d)
            P.face(d,{-1.2,.012,.8},{1.2,.012,.8},{1.2,.012,-.8},{-1.2,.012,-.8},W,false,2.4,1.6)
        end},
        {"binding",function(d)
            P.box(d,0,.0058,0,2.401,.0116,1.601,"#785339")
            for _,s in {-1,1} do
                P.box(d,s*1.193,.012,0,.014,.003,1.598,"#BA966C")
                for i=1,60 do
                    local z=(i-30.5)*.026
                    local x=s*(1.236+.007*math.sin(i*17))
                    local skew=.004*math.sin(i*7)
                    local function fringe(l,r)
                        P.face(d,{l,.007,z-.009},{l,.007,z+.009},{r,.007,z+.011+skew},{r,.007,z-.011+skew},
                            if i%2==1 then "#E6D0A2" else "#C8A67D")
                    end
                    if s==1 then fringe(1.2,x) else fringe(x,-1.2) end
                end
            end
        end}
    }
end
return {rug=rug,curtains=curtains}
