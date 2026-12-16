return function(asset,part,box,joint,anchor,collider)
    local function legs(w,d,h,r,wood)
        for _,x in {-w/2,w/2} do for _,z in {-d/2,d/2} do
            box("legs",wood or "walnut",x,h/2,z,r,h,r)
        end end
    end
    local function seat(y,z) anchor("seat",0,y,z or 0) end
    local function cylinder(slot,mat,y,r,h)
        part("disc",slot,mat,0,y,0,r,r,h,nil,0,math.pi/2)
    end
    asset("table","Dining table")
    legs(1.42,.71,.71,.085)
    part("chamfer","top","oak",0,.76,0,1.66,.1,.94)
    asset("cafe","Bistro table")
    cylinder("foot","iron",.035,.52,.07)
    cylinder("stem","brass",.39,.095,.64)
    cylinder("top","maple",.754,.95,.088)
    asset("coffee","Low coffee table")
    box("top","maple",0,.414,0,1.26,.072,.68)
    for _,x in {-.47,.47} do box("ends","walnut",x,.189,0,.077,.378,.53) end
    box("shelf","oak",0,.121,0,.863,.04,.49)
    asset("chair","Dining chair")
    legs(.407,.404,.425,.055)
    box("seat","oak",0,.458,0,.53,.066,.51)
    for _,x in {-.2035,.2035} do box("back","walnut",x,.713,-.202,.055,.444,.055) end
    part("chamfer","rest","oak",0,.858,-.165,.51,.186,.052)
    seat(.491)
    asset("stool","Round stool")
    legs(.29,.29,.56,.06)
    cylinder("seat","oak",.6,.55,.08)
    seat(.64)
    asset("bench","Park bench")
    for _,x in {-.75,.75} do
        box("foot","iron",x,.22,0,.13,.44,.47)
        box("support","iron",x,.67,-.27,.09,.65,.081,nil,-0,-.13)
    end
    box("seat","deck",0,.48,.025,1.94,.08,.525)
    for _,y in {.72,.915} do box("back","oak",0,y,-.202-(y-.72)*.13,1.94,.145,.066,nil,0,-.13) end
    seat(.52,.04)
    asset("sofa","Two seat sofa")
    legs(1.65,.64,.137,.086)
    box("plinth","navy",0,.194,0,1.89,.114,.776)
    part("chamfer","back","denim",0,.603,-.343,1.9,.704,.195)
    for _,s in {-1,1} do
        part("chamfer","arms","denim",s*.855,.45,.08,.191,.4,.65)
        part("chamfer","cushion","denim",s*.38,.361,.078,.746,.22,.632)
    end
    seat(.471,.084)
    asset("lounge","Lounge chair")
    legs(.7,.64,.24,.068)
    part("chamfer","seat","velvet",0,.35,0,.92,.22,.81)
    part("chamfer","back","velvet",0,.74,-.336,.92,.65,.19,nil,0,-.14)
    for _,s in {-1,1} do box("rest","walnut",s*.406,.545,0,.105,.17,.74) end
    seat(.46,.055)
    asset("bed","Single bed")
    legs(.88,1.85,.21,.084)
    box("frame","oak",0,.28,0,1.06,.14,2.13)
    box("head","walnut",0,.576,-1.113,1.06,.776,.096)
    part("chamfer","mattress","whitewash",0,.449,0,1.035,.198,2.09)
    box("quilt","linen",0,.586,.328,1.04,.076,1.436)
    part("chamfer","pillow","canvas",0,.628,-.748,.823,.16,.435)
    anchor("sleep",0,.646,0)
    local function case(w,h,d,mat)
        for _,s in {-1,1} do box("sides",mat,s*(w-.06)*.5,h*.5,0,.06,h,d) end
        for _,y in {.03,h-.03} do box("sides",mat,0,y,0,w-.12,.06,d) end
        box("lining","walnut",0,h*.5,-d*.5+.019,w-.12,h-.12,.038)
    end
    asset("shelf","Bookcase")
    case(1.17,1.91,.37,"oak")
    for i=1,4 do
        box("boards","maple",0,i*.376,.019,1.05,.046,.332)
        anchor("shelf"..i,0,i*.376+.023,.019)
    end
    asset("cupboard","Cupboard")
    case(1.2,1.56,.53,"walnut")
    box("shelf","maple",0,.778,.02,1.08,.055,.49)
    collider(0,.78,0,1.2,1.56,.53)
    for _,s in {-1,1} do
        local j=joint(if s==1 then "left" else "right","yaw",s*1.65,s*.591,0,.336)
        box("doors","deck",s*.3,.78,.302,.577,1.528,.055,j)
        part("disc","pull","brass",s*.087,.78,.37,.075,.075,.09,j)
        collider(s*.3,.78,.302,.577,1.528,.055,j)
    end
    local function drawer(name,x,y,z,w,h)
        local j=joint(name,"z",.34,x,y,z)
        box("front","maple",x,y,z,w,h,.044,j)
        box("pull","iron",x,y,z+.043,.19,.035,.053,j)
        box("tray","oak",x,y-h*.37,z-.232,w-.065,.032,.42,j)
        collider(x,y,z,w,h,.044,j)
        anchor(name.."-pull",x,y,z+.069,j)
    end
    asset("dresser","Chest of drawers")
    case(.93,1.01,.54,"oak")
    collider(0,.505,0,.93,1.01,.54)
    for i=1,3 do drawer("drawer"..i,0,.208+(i-1)*.297,.299,.875,.276) end
    asset("desk","Writing desk")
    box("worktop","oak",0,.77,0,1.72,.08,.72)
    for _,s in {-1,1} do box("side","walnut",s*.749,.365,0,.092,.73,.66) end
    box("rail","walnut",0,.577,-.293,1.406,.215,.047)
    collider(0,.386,0,1.72,.772,.72)
    drawer("drawer",.4,.625,.324,.579,.187)
    anchor("work",0,.81,0)
    asset("rack","Warehouse rack")
    legs(2.2,.95,2.85,.1,"poppy")
    for i=0,3 do
        box("shelves","steel",0,.14+i*.88,0,2.1,.105,1.03)
        anchor("level"..i,0,.1925+i*.88,0)
    end
    asset("counter","Kitchen island")
    box("base","navy",0,.415,0,1.56,.83,.677)
    part("chamfer","top","porcelain",0,.878,0,1.74,.096,.81)
    asset("lamp-table","Table lamp")
    cylinder("base","brass",.025,.27,.05)
    cylinder("stem","iron",.2,.033,.32)
    part("shade","shade","canvas",0,.461,0,.42,.254,.42)
    anchor("light",0,.375,0)
    asset("rug","Area rug")
    box("pile","linen",0,.009,0,2.85,.018,1.83)
    asset("coat","Coat stand")
    cylinder("foot","iron",.048,.54,.096)
    part("taper","shaft","walnut",0,.916,0,.105,1.64,.105)
    for _,s in {-1,1} do box("hooks","brass",s*.132,1.561,0,.305,.054,.054,nil,s*.58) end
    anchor("hook",.245,1.649,0)
    asset("picnic","Picnic set")
    box("top","deck",0,.784,0,2.16,.094,.86)
    for _,s in {-1,1} do
        box("seat","oak",0,.469,s*.751,2.16,.09,.31)
        box("bar","walnut",s*.765,.373,0,.112,.102,1.74)
        for _,k in {-1,1} do box("legs","walnut",s*.765,.37,k*.411,.11,.794,.093,nil,0,-k*.45) end
    end
    seat(.514,.75)
    asset("cart","Serving trolley")
    for _,s in {-1,1} do
        for _,k in {-1,1} do
            part("post","casters","rubber",s*.412,.08,k*.222,.16,.16,.058)
            box("rails","steel",s*.412,.478,k*.222,.052,.666,.052)
        end
    end
    for _,y in {.19,.846} do box("trays","maple",0,y,0,.95,.07,.554) end
end
