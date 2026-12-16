# Session link 0.1

Opt-in player-hosted TCP for small private sessions. With no launcher settings, step returns solo and no network socket opens. Use on a trusted network. The code is a plain-text room check, with no encryption, secure authentication, NAT traversal or relay. Only open a host when you mean to accept peers.

To opt in on a trusted, isolated network, a custom launcher can set VXL_SESSION as host|0.0.0.0:47618|roomcode or join|192.168.1.10:47618|roomcode. Use a numeric socket address and 4–20 ASCII alphanumerics. The host answers UDP VXL1 DISCOVER with VXL1 ROOM on that port. A launcher may set VXL_PHRASES to a loopback UDP port for short UTF-8 messages from its own local speech recogniser. Leave it unset by default.

```luau
local link=require("session-link")
-- Once in update
local role,seat,peers,inbox,words=link.step()
for _,packet in inbox do
    local id,payload=packet.seat,packet.data
    -- Host validates controls here. Only the host advances the shared world.
end
if role=="client" then link.send(1,"ready") end
```

Host seat is 1. Clients take seats 2 through 4. The mask contains active peer bits at seat minus one. Joining uses seat zero. Check for error or offline and let players relaunch. The inbox contains remote seat numbers assigned by the transport. Payloads are single-line UTF-8, up to 1 KiB towards the host and 128 KiB towards a client. Send returns false on rejection. Service the link every tick, bound traffic and include heartbeats. The transport uses nonblocking I/O and drops stalled or malformed peers.
