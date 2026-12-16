local cream,sun,mint,navy="#FFF7DA","#FFD15B","#92EAD7","#0F2B39F5"
local districts={"Tangerine Hill","Jade Market","Fountain Row","Harbour Park"}
local fmt=string.format
local function text(t,x,y,h,c,align)
    vxl.text(t,x,y,h,c or cream,align or "left")
end
return function(s,view)
    -- Parcel emblem, current district, and local progress.
    vxl.rect(28,26,363,107,navy,17)
    vxl.rect(47,45,46,46,sun,11)
    vxl.rect(56,56,29,23,"#153445",4)
    vxl.rect(68,56,5,23,sun)
    vxl.rect(56,64,29,4,sun)
    text("LANTERN LINE",110,68,26)
    text(districts[s.district],110,94,18,sun)
    text(fmt("Block  %03d  /  %03d",s.cx+1,s.cz+1),50,118,16,mint)
    text(fmt("%d delivered",s.deliveries),369,118,16,cream,"right")
    vxl.rect(1365,26,327,115,navy,17)
    text(if s.dense then "DISTRICT SURVEY" elseif s.automatic then "AUTO ROUTE" else "MANUAL DRIVE",1386,57,19,sun)
    text(fmt("%d m",math.floor(s.distance)),1670,57,18,cream,"right")
    text(fmt("%d blocks    /    %d drones",s.resident,s.gameplay),1386,86,17,mint)
    text(fmt("%d static parts    /    %d awake",view.submitted,s.awake),1386,115,16,cream)
    local ready=math.max(math.abs(s.x),math.abs(s.z))<=9.5
    local message=if s.tick-s.receipt<112 then "Parcel delivered" elseif s.done then "Stop complete"
        elseif ready then "C     Deliver parcel" else "Next stop ahead"
    if s.tick-s.signal<50 then message="Pulse sent" end
    vxl.rect(750,571,220,46,if s.done then mint else sun,23)
    text(message,860,602,20,"#0B303C","center")
    vxl.rect(186,645,1348,49,navy,15)
    text("Arrows / WASD    Drive        X    Cruise        Z    Pulse        C    Deliver        V    Survey        J L    Orbit        I K    Zoom        Enter    Hide",860,677,19,cream,"center")
end
