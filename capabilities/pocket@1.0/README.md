# VXL Pocket 1.0

> Preview restriction. Room hosting is disabled unless you explicitly set `VXL_ALLOW_COMPANION=1` before launch. Use a trusted private network only. No Android application is supplied. Pocket-specific calls are included for API reference. See [security](../../SECURITY.md).

Pin `pocket@1.0` and load `require("pocket")`. This native entry point shares VXL's Companion platform service. It forces Pocket-only admission for the running game, even if an options table requests otherwise. It has no provider dependencies. Each collection owns its own game loop, UI, saves and package.


A collection using this pin requires a host that implements it. Existing `companion@0.3` projects keep their own pin. Only one game scope can hold the platform room at once.
