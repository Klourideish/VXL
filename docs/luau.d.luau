-- Common VXL types. Generate project-scoped declarations with vxl types <game>.

export type VxlAction = "up" | "down" | "left" | "right" | "a" | "b" | "x" | "y"
	| "lb" | "rb" | "start" | "select" | "look_up" | "look_down" | "look_left" | "look_right"
	| "lt" | "rt"
export type VxlAxis = "x" | "y" | "look_x" | "look_y" | "lt" | "rt"
export type VxlTextAlign = "left" | "center" | "right"
export type VxlWave = "sine" | "square" | "triangle" | "noise"
export type VxlColor = string
export type VxlPolygon = {number}
export type VxlContours = {VxlPolygon}

export type VxlRegionPlan = {
    visible: {number}?, gameplay: {number}?, physics: {number}?, resident: {number}?, pins: {number}?, prefetch: {number}?,
}
export type VxlWorldObserver = {region:number,forecast:number?,visible:number?,gameplay:number?,physics:number?,resident:number?,prefetch:number?}
export type VxlWorldEdit = {number | string}
export type VxlWorldUpdate = {number | boolean}
export type VxlRegionTransition = {entered:{number},left:{number}}
export type VxlRegionStats = {
    full:number,reduced:number,dormant:number,tracked:number,clock:number,updates:number,alarms:number,fired:number,
    last_updates:number,peak_updates:number,deadline:number?,late:number,dirty:number,handles:number,
    decode_ms:number,max_decode_ms:number,expanded_bytes:number,peak_pending:number,
    world_id: string, revision: number, addressable: number, resident: number, prefetch: number,
    visible: number, gameplay: number, physics: number, pinned: number, generation: number,
    commits: number, edits: number, journal_bytes: number, directory_bytes: number,
    ready: boolean, queued: number, pages: number, bytes: number, reads: number, bytes_read: number,
    evictions: number, cancelled: number, wait_ms: number, max_wait_ms: number, blocked_commits: number, errors: number,
}
export type VxlVoxelOptions = {
    id: string, revision: number?, cell: number?, min_y: number?,
    materials: {{density: number?, tile: number?, side: number?}},
}
export type VxlVoxelSection = {
    id: string, revision: number, x: number, y: number, z: number,
    px: number?, pz: number?, removed: boolean?,
    parts: {{material: number, mesh: VxlSpatialMesh}},
}

export type VxlSurveyStamp = {x:number, z:number, radius:number, lift:number}
export type VxlSurveyConfig = {
    seed:number?, relief:number?, sea:number?, north:number?, south:number?,
    rain:number?, wind:number?, depth:number?, plates:number?, edits:{VxlSurveyStamp}?
}
export type VxlSurveyPoint = {
    id:number, x:number, z:number, height:number, surface:number, wet:boolean, form:string, cap:number,
    rock:string, ore:string, grade:number, fold:number, fault:number, layers:{{number}}, voids:{{number}},
    land:boolean, water:number, dam:boolean, sea:boolean, lake:boolean, flow:number, width:number, outlet:{number},
    basin:number, path:{{number}}, run:number, coast:number, flood:number, slope:number, soil:number,
    wood:number, fit:number, rain:number, temp:number, lat:number, season:number, moisture:number
}
export type VxlSurveyCatalog = {
    sites:{any}, roads:{any}, caves:{any}, relics:{any}, tour:{any}, sig:string, seed:number, extent:number,
    provinces:{number}, deposits:{number}, rocks:{string}, ores:{string}, bytes:number, timing:{number},
    summit:number, inland:number, channels:number, lakes:number, works:number, forest:number, loam:number, segments:number
}
export type VxlVoxelHit = {
    x: number, y: number, z: number, nx: number, ny: number, nz: number,
    cx: number, cy: number, cz: number, distance: number, material: number, shape: number,
}
export type VxlVoxelGrid = {
    -- Survey grids use focus/resident/close. Ordinary grids use the editing and save methods.
    focus: (self: VxlVoxelGrid, x: number, z: number, radius: number) -> number,
    resident: (self: VxlVoxelGrid, x: number, z: number) -> boolean,
    close: (self: VxlVoxelGrid) -> (),
    heightmap: (self: VxlVoxelGrid, x: number, z: number, nx: number, nz: number, data: buffer) -> number,
    seal: (self: VxlVoxelGrid) -> (),
    fill: (self: VxlVoxelGrid, x: number, y: number, z: number, nx: number, ny: number, nz: number, material: number, shape: number?) -> (number, number),
    edit: (self: VxlVoxelGrid, rows: {{number}}) -> (number, number),
    get: (self: VxlVoxelGrid, x: number, y: number, z: number) -> (number, number),
    ground: (self: VxlVoxelGrid, x: number, z: number, ceiling: number?) -> (number?, number),
    floor: (self: VxlVoxelGrid, x: number, y: number, z: number, fx: number, fz: number) -> number,
    shape: (self: VxlVoxelGrid, id: number) -> {volume: number, top: number, bottom: number},
    material: (self: VxlVoxelGrid, id: number) -> {density: number, side: number, tile: number},
    contact: (self: VxlVoxelGrid, x: number, y: number, z: number, dir: number) -> number,
    opening: (self: VxlVoxelGrid, x: number, y: number, z: number, dir: number, level: number?) -> number,
    free_volume: (self: VxlVoxelGrid, x: number, y: number, z: number, level: number) -> number,
    pump: (self: VxlVoxelGrid, maximum: number?, wait: boolean?) -> ({VxlVoxelSection}, number),
    ray: (self: VxlVoxelGrid, x: number, y: number, z: number, dx: number, dy: number, dz: number, length: number) -> VxlVoxelHit?,
    move: (self: VxlVoxelGrid, x: number, y: number, z: number, dx: number, dy: number, dz: number, radius: number, height: number, step: number) -> (number, number, number, boolean),
    save: (self: VxlVoxelGrid) -> string,
    load: (self: VxlVoxelGrid, checkpoint: string) -> number,
    stats: (self: VxlVoxelGrid) -> {[string]: number},
}
export type VxlGeoSurvey = {
    ready: (self: VxlGeoSurvey, wait:boolean?) -> boolean,
    revise: (self: VxlGeoSurvey, options:VxlSurveyConfig) -> (),
    swap: (self: VxlGeoSurvey) -> boolean,
    catalog: (self: VxlGeoSurvey) -> VxlSurveyCatalog,
    cell: (self: VxlGeoSurvey, x:number,z:number) -> VxlSurveyPoint,
    plate: (self: VxlGeoSurvey, layer:number, reuse:buffer?) -> buffer,
    terrain: (self: VxlGeoSurvey, options:VxlVoxelOptions) -> VxlVoxelGrid,
    horizon: (self: VxlGeoSurvey, x:number,z:number,radius:number) -> boolean,
    sky: (self: VxlGeoSurvey, wait:boolean?) -> {{mesh:VxlSpatialMesh, material:number}}?
}
export type VxlGeography = {open: (options:VxlSurveyConfig) -> VxlGeoSurvey}
export type VxlVoxelWorld = {
    new: (options: VxlVoxelOptions) -> VxlVoxelGrid,
    batch: (parts: {{mesh: VxlSpatialMesh, x: number, y: number, z: number}}) -> {VxlSpatialMesh},
}

export type VxlHydraulicShaft = {
    angle: number, rpm: number, flow: number, head: number, available_w: number,
    power_w: number, work_j: number, torque_nm: number,
}
export type VxlHydraulicStats = {
    basins: number, links: number, wheels: number, stored_m3: number,
    inlet_m3: number, outlet_m3: number, error_m3: number, elapsed_s: number,
}
export type VxlHydraulicNetwork = {
    basin: (self: VxlHydraulicNetwork, bed: number, area: number, volume: number?) -> number,
    shape: (self: VxlHydraulicNetwork, id: number, bed: number, area: number) -> (),
    source: (self: VxlHydraulicNetwork, id: number, rate: number) -> (),
    link: (self: VxlHydraulicNetwork, a: number, b: number, sill: number, width: number,
        length: number?, opening: number?, oneway: boolean?) -> number,
    aperture: (self: VxlHydraulicNetwork, link: number, sill: number, width: number) -> (),
    gate: (self: VxlHydraulicNetwork, link: number, fraction: number) -> (),
    patch: (self: VxlHydraulicNetwork, world: any, x0: number, z0: number, nx: number, nz: number,
        minY: number, maxY: number) -> (number, number),
    refresh: (self: VxlHydraulicNetwork, world: any) -> (),
    step: (self: VxlHydraulicNetwork, dt: number) -> (),
    bed: (self: VxlHydraulicNetwork, id: number) -> number,
    level: (self: VxlHydraulicNetwork, id: number) -> number,
    volume: (self: VxlHydraulicNetwork, id: number) -> number,
    flow: (self: VxlHydraulicNetwork, link: number) -> number,
    fields: (self: VxlHydraulicNetwork) -> (buffer, buffer),
    wheel: (self: VxlHydraulicNetwork, link: number, tailwater: number, efficiency: number,
        radius: number, inertia: number, loadNm: number) -> number,
    load: (self: VxlHydraulicNetwork, wheel: number, loadNm: number) -> (),
    shaft: (self: VxlHydraulicNetwork, wheel: number) -> VxlHydraulicShaft,
    stats: (self: VxlHydraulicNetwork) -> VxlHydraulicStats,
    snapshot: (self: VxlHydraulicNetwork) -> string,
    restore: (self: VxlHydraulicNetwork, data: string) -> (),
}
export type VxlHydraulics = {
    new: () -> VxlHydraulicNetwork,
}

export type VxlWorldSession = {
    plan: (self: VxlWorldSession, regions: VxlRegionPlan, deadline:number?) -> (),
    restore_clock:(self: VxlWorldSession, tick:number)->(),
    track:(self:VxlWorldSession,id:number,region:number?,interval:number?,urgent:boolean?)->(),
    wake:(self:VxlWorldSession,id:number,tick:number?)->(),
    members:(self:VxlWorldSession,region:number)->{number},
    advance:(self:VxlWorldSession)->({VxlWorldUpdate},VxlRegionTransition?),
    mesh:(self:VxlWorldSession,region:number,slot:number)->VxlSpatialMesh,
    finish:(self:VxlWorldSession,region:number,slot:number)->VxlLayeredMaterial,
    patch:(self:VxlWorldSession,rows:{VxlWorldEdit})->(),
    try_checkpoint:(self:VxlWorldSession)->boolean,
    cancel: (self: VxlWorldSession) -> (),
    ready: (self: VxlWorldSession) -> boolean,
    commit: (self: VxlWorldSession) -> {entered: {number}, left: {number}},
    regions: (self: VxlWorldSession, set: "visible" | "physics" | "gameplay" | "pins" | "resident" | "prefetch") -> {number},
    page: (self: VxlWorldSession, id: number, slot:number?) -> buffer,
    read: (self: VxlWorldSession, id: number, key: string) -> string?,
    edit: (self: VxlWorldSession, id: number, key: string, value: string?) -> (),
    transfer: (self: VxlWorldSession, from: number, to: number, key: string, value: string, sourceMarker: string?) -> (),
    changes: (self: VxlWorldSession, id: number) -> {[string]: string},
    checkpoint: (self: VxlWorldSession) -> (),
    flush: (self: VxlWorldSession) -> (),
    stats: (self: VxlWorldSession) -> VxlRegionStats,
}
export type VxlWorldStream = {
    window:(columns:number,rows:number,observers:{VxlWorldObserver})->VxlRegionPlan,
    open: () -> VxlWorldSession,
    normalize: (cell: number, offset: number, cellSize: number) -> (number, number),
    relative: (cell: number, offset: number, origin: number, cellSize: number) -> number,
}

export type VxlGame<State> = {
	update: (dt: number) -> (),
	draw: (alpha: number) -> (),
	state: State?,
	benchmark: ((seed: number) -> ())?,
}

export type VxlRuntime = {
	resources: () -> {[string]:any},
	canvas_size: () -> (number, number),
	clear: (color: VxlColor) -> (),
	rect: (x: number, y: number, width: number, height: number, color: VxlColor, radius: number?) -> (),
	gradient_rect: (x: number, y: number, width: number, height: number, startColor: VxlColor, endColor: VxlColor, radius: number?) -> (),
	path_gradient: (svgPath: string, startColor: VxlColor, endColor: VxlColor, x1: number, y1: number, x2: number, y2: number) -> (),
	circle: (x: number, y: number, radius: number, color: VxlColor) -> (),
	line: (x1: number, y1: number, x2: number, y2: number, width: number, color: VxlColor) -> (),
	polygon: (vertices: VxlPolygon, color: VxlColor) -> (),
	path: (svgPathData: string, color: VxlColor, strokeWidth: number?) -> (),
	text: (text: string, x: number, baselineY: number, size: number, color: VxlColor, align: VxlTextAlign?) -> (),
	push: () -> (),
	pop: () -> (),
	clip: (x: number, y: number, width: number, height: number) -> (),
	unclip: () -> (),
	translate: (x: number, y: number) -> (),
	rotate: (radians: number) -> (),
	scale: (x: number, y: number?) -> (),
	button: (player: number, action: VxlAction) -> boolean,
	pressed: (player: number, action: VxlAction) -> boolean,
	axis: (player: number, axis: VxlAxis) -> number,
	players: () -> number,
	pointer: () -> (number, number, boolean, boolean, boolean, boolean, boolean),
	sound: (frequency: number, seconds: number, gain: number?, wave: VxlWave?, pan: number?) -> (),
	audio_play: (asset: string, gain: number?, pan: number?, looping: boolean?, beat: number?) -> number,
	audio_prepare: (asset: string) -> (),
	audio_stop: (soundId: number) -> (),
	audio_tempo: (beatsPerMinute: number) -> (),
	audio_beat: () -> number?,
	asset_text: (asset: string) -> string,
	cooked_read: (path: string, kind: string, revision: number, parameters: string, inputs: {string}) -> buffer?,
	cooked_store: (path: string, kind: string, revision: number, parameters: string, inputs: {string}, payload: buffer) -> boolean,
	-- JSON helpers are available to games declaring runtime 0.2 or later.
	json_null: unknown,
	json_encode: (data: any) -> (string?, string?),
	json_decode: (text: string) -> (any, string?),
	save_read: () -> (string?, string?),
	save_write: (data: string) -> (boolean, string?),
}

export type VxlMath = {
	clamp: (value: number, minimum: number, maximum: number) -> number,
	lerp: (start: number, finish: number, fraction: number) -> number,
	approach: (current: number, target: number, maxDelta: number) -> number,
}

export type VxlImageComparison = {
	score: number, shape: number, composition: number, color: number,
	edge: number, detail: number, coverage: number, referenceCoverage: number,
}
export type VxlImageReference = {
	compare: (self: VxlImageReference, rgba: buffer) -> VxlImageComparison,
}
export type VxlImageSimilarity = {
	prepare: (width: number, height: number, rgba: buffer, paper: VxlColor,
		options: {grid: number?, tolerance: number?}?) -> VxlImageReference,
}

export type VxlBounds = {x: number, y: number, width: number, height: number}
export type VxlView = {
	x: number, y: number, width: number, height: number,
	center_x: number, center_y: number, zoom: number?, angle: number?,
}
export type VxlCameraFollow = {
	left: number, top: number, right: number, bottom: number,
	dead_x: number?, dead_y: number?, response_x: number?, response_y: number?,
}
export type VxlCamera = {
	draw: (view: VxlView, render: () -> ()) -> (),
	world_to_screen: (view: VxlView, x: number, y: number) -> (number, number),
	screen_to_world: (view: VxlView, x: number, y: number) -> (number, number),
	bounds: (view: VxlView) -> (number, number, number, number),
	follow: (view: VxlView, targetX: number, targetY: number, dt: number, settings: VxlCameraFollow) -> (),
}

export type VxlGameplayEffects = {
	new: (definitions: {[string]: any}, options: {[string]: any}?) -> any,
	apply: (engine: any, target: string | number, id: string, options: {[string]: any}?) -> (any, string?, {any}),
	remove: (engine: any, target: string | number, id: string, reason: string?) -> (boolean, nil, {any}),
	event: (engine: any, target: (string | number)?, name: string, payload: {[string]: any}?) -> {any},
	step: (engine: any, ticks: number) -> {any},
	stat: (engine: any, target: string | number, key: string, base: number, context: {[string]: any}?) -> number,
	list: (engine: any, target: string | number) -> {any},
}

export type VxlSpatialGrid = {size: number}
export type VxlSpatial = {
	new: (cellSize: number) -> VxlSpatialGrid,
	clear: (grid: VxlSpatialGrid) -> (),
	insert: (grid: VxlSpatialGrid, x: number, y: number, width: number, height: number, value: any) -> (),
	query: (grid: VxlSpatialGrid, left: number, top: number, right: number, bottom: number, out: {any}?) -> {any},
}

-- 16 column-major numbers representing an affine matrix.
export type VxlMatrix = {number}
-- Three numbers in XYZ order.
export type VxlVector3 = {number}
export type VxlPath = {length: number}
export type VxlSpatialPath = {
	new: (points: {VxlVector3}, resolution: number?) -> VxlPath,
	sample: (path: VxlPath, distance: number) -> (number, number, number, number, number, number),
	project: (path: VxlPath, x: number, y: number, z: number,
		startDistance: number?, endDistance: number?) -> (number, number),
}

export type VxlPlaneBounds = {left: number, right: number, bottom: number, top: number}
export type VxlFramingTracking = VxlPlaneBounds & {x: number, y: number, px: number, py: number}
export type VxlFramingResponse = {center_x: number?, center_y: number?, shrink_x: number?, shrink_y: number?}
export type VxlSpatialFraming = {
	track: (state: VxlFramingTracking?, bounds: VxlPlaneBounds, dt: number, settings: VxlFramingResponse?) -> VxlFramingTracking,
	distance: (bounds: VxlPlaneBounds, x: number, y: number, focal: number,
		halfWidth: number, halfHeight: number, pitch: number) -> number,
}
export type VxlSpatialTransform = {
	x: number?, y: number?, z: number?,
	sx: number?, sy: number?, sz: number?,
	yaw: number?, pitch: number?, roll: number?,
}
export type VxlSpatialLight = {
	position: VxlVector3, range: number?, color: VxlColor?, intensity: number?,
	direction: VxlVector3?, inner: number?, outer: number?, shadow: boolean?,
	-- Extended sources are active in quality lighting views from spatial-render@0.4.
	shape: ("rectangle" | "line" | "sphere")?, width: number?, height: number?,
	radius: number?, right: VxlVector3?,
}
export type VxlSpatialOccluder = {min: VxlVector3, max: VxlVector3}
-- An opaque userdata handle returned by spatial.occluders.
export type VxlSpatialOccluders = {_spatial_occluders: never}
export type VxlIrradianceGrid = {_irradiance_grid: never}
export type VxlIrradianceGridOptions = {
	origin: VxlVector3, spacing: VxlVector3, size: {number}, colors: {number},
}
export type VxlSpatialLightingOptions = {
	exposure: number?, samples: number?,
	sky: VxlColor?, skyIntensity: number?, skyVisibility: number?,
	ground: VxlColor?, groundIntensity: number?, contact: number?, shadowDistance: number?,
	sun: {direction: VxlVector3, color: VxlColor?, intensity: number?, radius: number?, distance: number?}?,
	indirect: VxlIrradianceGrid?, indirectNight: VxlIrradianceGrid?,
	indirectMix: number?, indirectStrength: number?,
}
export type VxlSpatialLightingProfile = "reference" | "balanced"
export type VxlSpatialProfileLightingOptions = VxlSpatialLightingOptions & {
	profile: VxlSpatialLightingProfile?,
}
export type VxlSpatialCameraBase = {
	eye: VxlVector3?, forward: VxlVector3?, up: VxlVector3?, right: VxlVector3?,
	near: number?, far: number?, focal: number?, orthographic: number?,
	shift_x: number?, shift_y: number?, screen_space: boolean?,
	light_dir: VxlVector3?, fog_color: VxlColor?, fog_start: number?, fog_end: number?, fog_amount: number?,
	-- Dynamic lighting fields require spatial-render@0.2.
	ambient: number?, lights: {VxlSpatialLight}?, occluders: ({VxlSpatialOccluder} | VxlSpatialOccluders)?,
}
export type VxlSpatialCamera = VxlSpatialCameraBase & {
	-- Optional scene-linear lighting requires spatial-render@0.4.
	lighting: VxlSpatialLightingOptions?,
}
export type VxlSpatialProfileCamera = VxlSpatialCameraBase & {
	lighting: VxlSpatialProfileLightingOptions?,
}
export type VxlSpatialPersistentLightingOptions = VxlSpatialLightingOptions & {
	profile: (VxlSpatialLightingProfile | "persistent")?,
}
export type VxlSpatialPersistentCamera = VxlSpatialCameraBase & {
	lighting: VxlSpatialPersistentLightingOptions?,
	-- Supply both caster layers together. Keep occluders as the combined set for other visibility terms.
	static_occluders: ({VxlSpatialOccluder} | VxlSpatialOccluders)?,
	dynamic_occluders: ({VxlSpatialOccluder} | VxlSpatialOccluders)?,
}
export type VxlSpatialLocalVisibilityCamera = VxlSpatialCameraBase & {
	-- A directional override replaces scene lights for this view.
	shading: ("unlit" | "conventional" | "cel")?, light_color: VxlColor?, light_intensity: number?,
	wireframe: (boolean | VxlColor)?,
	lighting: (VxlSpatialPersistentLightingOptions & {localVisibility: boolean?})?,
	static_occluders: ({VxlSpatialOccluder} | VxlSpatialOccluders)?,
	dynamic_occluders: ({VxlSpatialOccluder} | VxlSpatialOccluders)?,
}

export type VxlCameraSubject = {
	id: number, x: number, y: number, z: number?,
	height: number?, radius: number?, half_width: number?, half_depth: number?,
	face_x: number?, face_y: number?, face_z: number?, face_yaw: number?, face_pitch: number?, face_span: number?,
	tint: VxlColor?,
}
export type VxlCompositorRect = {x: number, y: number, width: number, height: number}
export type VxlCompositorProfile = {yaw: number?, pitch: number?, roll: number?, perspective: number?}
export type VxlCompositorGroupRole = "main" | "secondary"
export type VxlCompositorRole = VxlCompositorGroupRole | "dock" | "continuity"
export type VxlCompositorOptions = {
	yaw: number?, pitch: number?, roll: number?, perspective: number?,
	strip: number?, gameplay_height: number?, secondary_height: number?, dock_height: number?,
	min_main_size: number?, min_secondary_size: number?, occlusion_depth: number?, occlusion_overlap: number?,
	hysteresis: number?, classify_interval: number?, group_delay: number?, swap_delay: number?,
	handoff_time: number?, response: number?, eye_distance: number?, depth_range: number?,
	dock_order: {number}?,
	orient: ((subjects: {VxlCameraSubject}, role: VxlCompositorGroupRole) -> VxlCompositorProfile?)?,
	visible: ((subject: VxlCameraSubject, camera: VxlSpatialCamera, viewport: VxlCompositorRect,
		role: VxlCompositorGroupRole) -> boolean)?,
}
export type VxlCompositorView = VxlCompositorRect & {
	id: number, members: {number}, role: VxlCompositorRole, tint: VxlColor?,
	clip: VxlCompositorRect, camera: VxlSpatialCamera, blend: number,
}
export type VxlCompositorState = {
	primary: number, primary_members: {number}, secondary: {{id: number, members: {number}}},
	secondary_count: number, allocated_area: number, docked_count: number, handoff: boolean,
}
export type VxlCompositor = {
	update: (self: VxlCompositor, dt: number, width: number, height: number, subjects: {VxlCameraSubject}) -> (),
	views: (self: VxlCompositor, alpha: number?) -> {VxlCompositorView},
	state: (self: VxlCompositor) -> VxlCompositorState,
}
export type VxlCameraCompositor = {new: (options: VxlCompositorOptions?) -> VxlCompositor}

-- Weights and joints are paired four-lane arrays. Correction-only meshes omit both arrays.
export type VxlSpatialSkin = {joints: {number}, weights: {number}, correction: {number}?, smooth: boolean?, normals: {number}?}
	| {joints: nil?, weights: nil?, correction: {number}?, smooth: boolean?, normals: {number}?}
-- Version 0.3 skin transforms contain QX, QY, QZ, QW, X, Y, Z.
export type VxlSkinPose = {number}
export type VxlDualPalette = {_dual_palette: never}
export type VxlSpatialInstanceOptions = {
	color: VxlColor?, light: number?, emissive: number?, transparent: boolean?,
	palette: {VxlMatrix}?, dual_palette: VxlDualPalette?, morph: number?,
	roughness: number?, specular: number?, detail_px: number?, ray_mask: number?,
}
export type VxlSpatialMesh = {
	replace: (self: VxlSpatialMesh, vertices: {number}, indices: {number}?, colors: {VxlColor}?, skin: VxlSpatialSkin?) -> (),
	geometry: (self: VxlSpatialMesh) -> ({number}, {number}),
}
export type VxlSpatialRender = {
	mesh: (vertices: {number}, indices: {number}?, colors: {VxlColor}?, skin: VxlSpatialSkin?) -> VxlSpatialMesh,
	view: (x: number, y: number, width: number, height: number, camera: VxlSpatialCamera, render: () -> ()) -> (),
	draw: (mesh: VxlSpatialMesh, model: VxlMatrix?, options: VxlSpatialInstanceOptions?) -> (),
	transform: (options: VxlSpatialTransform) -> VxlMatrix,
	transform_2d: () -> (number, number, number, number, number, number),
}
export type VxlSpatialRenderWithLighting = VxlSpatialRender & {
	occluders: (boxes: {VxlSpatialOccluder}) -> VxlSpatialOccluders,
}
export type VxlSpatialRenderWithDualSkin = VxlSpatialRenderWithLighting & {
	dual_palette: (poses: {VxlSkinPose}) -> VxlDualPalette,
}
export type VxlSpatialRenderWithIrradiance = VxlSpatialRenderWithDualSkin & {
	probes: (options: VxlIrradianceGridOptions) -> VxlIrradianceGrid,
}

export type VxlSpatialSheet = {_spatial_sheet: never}
export type VxlSpatialMaterialOptions = {
	color: VxlColor?, light: number?, emissive: number?, transparent: boolean?,
	roughness: number?, specular: number?, detail_px: number?, ray_mask: number?,
}
export type VxlSpatialMaterial = {
	sheet: (width: number, height: number, rgba: buffer, mip_filter: ("linear" | "encoded")?) -> VxlSpatialSheet,
	draw: (sheet: VxlSpatialSheet, model: VxlMatrix?, options: VxlSpatialMaterialOptions?) -> (),
}

export type VxlSpatialDrawable = VxlSpatialMesh | VxlSpatialSheet
export type VxlSpatialModel = VxlMatrix | VxlSpatialTransform
export type VxlSpatialViewport = {x: number, y: number, width: number, height: number}
export type VxlSpatialView = {
	project: (self: VxlSpatialView, x: number, y: number, z: number) -> (number?, number?, number?, boolean),
	ray: (self: VxlSpatialView, x: number, y: number) -> (number?, number?, number?, number?, number?, number?),
}
export type VxlSpatialRenderUnifiedBase = {
	mesh: (vertices: {number}, indices: {number}?, colors: {VxlColor}?, skin: VxlSpatialSkin?) -> VxlSpatialMesh,
	draw: (geometry: VxlSpatialDrawable, model: VxlSpatialModel?, options: VxlSpatialInstanceOptions?) -> (),
	transform: (options: VxlSpatialTransform) -> VxlMatrix,
	transform_2d: () -> (number, number, number, number, number, number),
	occluders: (boxes: {VxlSpatialOccluder}) -> VxlSpatialOccluders,
	dual_palette: (poses: {VxlSkinPose}) -> VxlDualPalette,
	probes: (options: VxlIrradianceGridOptions) -> VxlIrradianceGrid,
}
export type VxlSpatialRenderUnified = VxlSpatialRenderUnifiedBase & {
	view: (x: number, y: number, width: number, height: number, camera: VxlSpatialCamera, render: (VxlSpatialView) -> ()) -> (),
	describe_view: (x: number, y: number, width: number, height: number, camera: VxlSpatialCamera, clip: VxlSpatialViewport?) -> VxlSpatialView,
}
export type VxlSpatialRenderWithProfiles = VxlSpatialRenderUnifiedBase & {
	view: (x: number, y: number, width: number, height: number, camera: VxlSpatialProfileCamera, render: (VxlSpatialView) -> ()) -> (),
	describe_view: (x: number, y: number, width: number, height: number, camera: VxlSpatialProfileCamera, clip: VxlSpatialViewport?) -> VxlSpatialView,
}
export type VxlSpatialRenderPersistent = VxlSpatialRenderUnifiedBase & {
	view: (x: number, y: number, width: number, height: number, camera: VxlSpatialPersistentCamera, render: (VxlSpatialView) -> ()) -> (),
	describe_view: (x: number, y: number, width: number, height: number, camera: VxlSpatialPersistentCamera, clip: VxlSpatialViewport?) -> VxlSpatialView,
}
export type VxlSpatialPacket = {_spatial_packet: never}
export type VxlSpatialRenderLocalVisibility = VxlSpatialRenderUnifiedBase & {
	packet: (rows: {{any}}) -> VxlSpatialPacket,
	prime: (geometry: VxlSpatialDrawable, level: number?) -> (),
	capture_packet: (reuse: VxlSpatialPacket?) -> VxlSpatialPacket,
	draw_packet: (packet: VxlSpatialPacket) -> (),
	prepared_mesh: (label: string, revision: number, parameters: string, inputs: {string}, build: () -> VxlSpatialMesh) -> (VxlSpatialMesh, number, number),
	prepared_mesh_read: (label: string, revision: number, parameters: string, inputs: {string}) -> (VxlSpatialMesh?, number?, number?),
	prepared_mesh_store: (label: string, revision: number, parameters: string, inputs: {string}, mesh: VxlSpatialMesh) -> (VxlSpatialMesh, number, number),
	view: (x: number, y: number, width: number, height: number, camera: VxlSpatialLocalVisibilityCamera, render: (VxlSpatialView) -> ()) -> (),
	describe_view: (x: number, y: number, width: number, height: number, camera: VxlSpatialLocalVisibilityCamera, clip: VxlSpatialViewport?) -> VxlSpatialView,
}
export type VxlSpatialMaterialUnified = {
	sheet: (width: number, height: number, rgba: buffer, mip_filter: ("linear" | "encoded")?) -> VxlSpatialSheet,
	draw: (sheet: VxlSpatialSheet, model: VxlSpatialModel?, options: VxlSpatialMaterialOptions?) -> (),
}

export type VxlLayeredMaterial = {_layered_material: never}
export type VxlMaterialPath = {path: string, width: number?, color: string?, opacity: number?}
export type VxlMaterialMask = {
	kind: "solid" | "noise" | "edge" | "cells",
	scale: number?, scaleY: number?, octaves: number?, seed: number?,
	low: number?, high: number?, invert: boolean?, art: {VxlMaterialPath}?,
}
export type VxlMaterialLayer = {
	name: string?, enabled: boolean?, color: string?, opacity: number?,
	blend: ("normal" | "multiply" | "screen" | "add")?,
	roughness: number?, emission: number?, height: number?,
	mask: VxlMaterialMask?, masks: {VxlMaterialMask}?, art: {VxlMaterialPath}?,
}
export type VxlMaterialRecipe = {
	name: string?, width: number?, height: number?, seed: number?, relief: number?,
	layers: {VxlMaterialLayer},
}
export type VxlSpatialVariation = {
    bind: (base: VxlSpatialSheet, variation: VxlLayeredMaterial, baseMap: {number}?, variationMap: {number}?, mode: ("coat" | "modulate")?) -> VxlSpatialSheet,
}
export type VxlSurfaceStats = {
    unified: boolean, total_bytes: number, generated_bytes: number, prepared_bytes: number,
    count: number, peak_bytes: number, peak_count: number, product_file_bytes: number,
    product_capacity_bytes: number, backing_bytes: number, peak_backing_bytes: number,
    cache_only_bytes: number, cache_shared_bytes: number, cache_evictions: number,
    topology_surface_bytes: number, topology_evictions: number,
    pressure_evictions: number, refused_allocations: number, cpu_limit_bytes: number,
    gpu_limit_bytes: number, cache_limit_bytes: number,
}
export type VxlMaterialStats = {
    surfaces: VxlSurfaceStats,
	bakes: number, hits: number, maskBuilds: number, artBuilds: number,
	bakeMs: number, bytes: number, cacheBytes: number,
    cachePeakBytes: number, cacheEvictions: number, cacheLimitBytes: number,
}
export type VxlLayeredSpatialMaterial = VxlSpatialMaterialUnified & {
	prepared_sheet: (label: string, revision: number, parameters: string, inputs: {string}, build: () -> VxlSpatialSheet) -> VxlSpatialSheet,
	bake: (recipe: VxlMaterialRecipe | string, relief_patch: VxlSpatialDrawable?) -> VxlLayeredMaterial,
	bind: (mesh: VxlSpatialDrawable?, finish: VxlLayeredMaterial | VxlSpatialSheet, uv: {number}?) -> VxlSpatialSheet,
	stats: () -> VxlMaterialStats,
}

export type VxlSpatialSceneDetail = {mesh: VxlSpatialMesh, distance: number?}
export type VxlAssemblyMaterial = VxlSpatialMaterialOptions & {visible: boolean?, morph: number?}
export type VxlAssemblyDefinition = {
	nodes: {{parent: number?, model: VxlSpatialModel?}},
	materials: {VxlAssemblyMaterial},
	parts: {{node: number, geometry: VxlSpatialDrawable, material: number, skin: number?}},
}
export type VxlAssemblyStats = {
	nodes: number, parts: number, visible_parts: number, prepares: number, nodes_resolved: number,
	draws: number, parts_submitted: number, palette_updates: number, material_updates: number,
	timing_enabled: boolean, prepare_cpu_ns: number, submit_cpu_ns: number,
}
export type VxlAssemblyActor = {
	prepare: (self: VxlAssemblyActor, root: VxlSpatialModel?, locals: {[number]: VxlSpatialModel}?,
		skins: {[number]: VxlDualPalette | {VxlMatrix}}?, materials: {[number]: VxlAssemblyMaterial}?) -> (),
	draw: (self: VxlAssemblyActor) -> number,
	stats: (self: VxlAssemblyActor) -> VxlAssemblyStats,
}
export type VxlAssemblyTemplate = {instance: (self: VxlAssemblyTemplate, measure: boolean?) -> VxlAssemblyActor}
export type VxlSpatialAssemblyModule = {new: (definition: VxlAssemblyDefinition) -> VxlAssemblyTemplate}
export type VxlPoseProgram = {readonlyPoseProgram: never}
export type VxlPoseGraph = {
	inputs: number, ops: {{string | number}}, locals: {[number]: {number}}?,
	palette: {{number}}?, anchors: {[string]: {number}}?,
}
export type VxlPoseRequest = {
	actor: VxlAssemblyActor, program: VxlPoseProgram?, inputs: {number}?, root: VxlSpatialModel?,
	locals: {[number]: VxlSpatialModel}?, materials: {[number]: VxlAssemblyMaterial}?,
}
export type VxlPoseStats = {
	batches: number, actors: number, graphs: number, cached: number, operations: number,
	input_ns: number, solve_ns: number, bodies_ns: number, dispatch_ns: number, join_ns: number,
	commit_ns: number, helpers: number, parallel_batches: number, pool_threads: number,
}
export type VxlCharacterPoseModule = {
	compile: (definition: VxlPoseGraph) -> VxlPoseProgram,
	prepare: (requests: {VxlPoseRequest}) -> {{[string]: VxlMatrix}},
	stats: () -> VxlPoseStats,
}
export type VxlPlacementBounds = {
	x: number, y: number, z: number, rx: number, ry: number, rz: number, always: boolean?,
}
export type VxlPlacement = VxlPlacementBounds & {actor: VxlAssemblyActor, triangles: number?}
export type VxlPlacementSpan = {number}
export type VxlPlacementCamera = {
	eye: {number}, forward: {number}, width: number, height: number, focal: number, near: number,
	nearPadding: number?, targetMargin: number?, cull: boolean?,
}
export type VxlPlacementCounts = {
	submitted: number, frustum: number, blocked: number, triangles: number, blockedTriangles: number,
}
export type VxlPlacements = {
	moving: (self: VxlPlacements, spans: {VxlPlacementSpan}) -> (),
	draw: (self: VxlPlacements, camera: VxlPlacementCamera) -> (VxlPlacementCounts, {boolean}),
}
export type VxlSpatialPlacementsModule = {
	new: (items: {VxlPlacement}, targets: {VxlPlacementBounds}?, walls: {VxlPlacementSpan}?) -> VxlPlacements,
}
export type VxlSpatialSceneDrawOptions = {
	color: VxlColor?, light: number?, emissive: number?, distance: number?,
}
export type VxlSpatialSceneOptions = VxlSpatialSceneDrawOptions & {transparent: boolean?, horizontal: boolean?}
export type VxlSpatialScene = {
	add: (self: VxlSpatialScene, mesh: VxlSpatialMesh | {VxlSpatialSceneDetail},
		model: (VxlMatrix | VxlSpatialTransform)?, settings: VxlSpatialSceneOptions?) -> number,
	remove: (self: VxlSpatialScene, id: number) -> boolean,
	set_visible: (self: VxlSpatialScene, id: number, visible: boolean) -> (),
	set_transform: (self: VxlSpatialScene, id: number, model: VxlMatrix | VxlSpatialTransform) -> (),
	update: (self: VxlSpatialScene, transforms: buffer, rows: number?) -> (),
	query: (self: VxlSpatialScene, x: number, z: number, radius: number, out: {number}?) -> {number},
	draw: (self: VxlSpatialScene, settings: VxlSpatialSceneDrawOptions?) -> number,
}
export type VxlSpatialScenes = {
	new: (cell_size: number?) -> VxlSpatialScene,
	submit: (mesh: VxlSpatialMesh, instances: buffer, rows: number?) -> number,
}

export type VxlSpatialLevel = {geometry: VxlSpatialDrawable, distance: number?}
	| {mesh: VxlSpatialDrawable, distance: number?}
export type VxlSceneGeometry = VxlSpatialDrawable | {VxlSpatialLevel}
export type VxlSpatialSceneDrawUnified = VxlSpatialMaterialOptions & {distance: number?}
export type VxlSpatialSceneOptionsUnified = VxlSpatialSceneDrawUnified & {horizontal: boolean?}
export type VxlSpatialSceneUnified = {
	add: (self: VxlSpatialSceneUnified, geometry: VxlSceneGeometry, model: VxlSpatialModel?, settings: VxlSpatialSceneOptionsUnified?) -> number,
	remove: (self: VxlSpatialSceneUnified, id: number) -> boolean,
	set_geometry: (self: VxlSpatialSceneUnified, id: number, geometry: VxlSceneGeometry) -> (),
	set_material: (self: VxlSpatialSceneUnified, id: number, settings: VxlSpatialMaterialOptions?) -> (),
	set_visible: (self: VxlSpatialSceneUnified, id: number, visible: boolean) -> (),
	set_transform: (self: VxlSpatialSceneUnified, id: number, model: VxlSpatialModel) -> (),
	update: (self: VxlSpatialSceneUnified, transforms: buffer, rows: number?) -> (),
	query: (self: VxlSpatialSceneUnified, x: number, z: number, radius: number, out: {number}?) -> {number},
	draw: (self: VxlSpatialSceneUnified, settings: VxlSpatialSceneDrawUnified?) -> number,
}
export type VxlSpatialScenesUnified = {
	new: (cell_size: number?) -> VxlSpatialSceneUnified,
	submit: (geometry: VxlSpatialDrawable, instances: buffer, rows: number?) -> number,
}

export type VxlProjectedSceneGeometry = VxlSceneGeometry | {{geometry: VxlSpatialDrawable, min_pixels: number?}}
export type VxlRegion = {size: (self: VxlRegion) -> (number, number)}
export type VxlRegionOptions = {proxy: VxlRegion?, distance: number?, max_distance: number?}
export type VxlSceneRegionStats = {regions:number, stored:number, visible_regions:number,
    coarse_regions:number, submitted:number, pages:number, skipped_groups:number, masked:number}
export type VxlProjectedSpatialScene = {
    prime: (self: VxlProjectedSpatialScene) -> number,
    retain_full_view: (self: VxlProjectedSpatialScene, enable:boolean) -> (),
    prepare: (self: VxlProjectedSpatialScene) -> VxlRegion,
    attach: (self: VxlProjectedSpatialScene, region: VxlRegion, x: number, y: number, z: number, options: VxlRegionOptions?) -> number,
    detach: (self: VxlProjectedSpatialScene, id: number) -> boolean,
    move_region: (self: VxlProjectedSpatialScene, id: number, x: number, y: number, z: number) -> (),
    mask: (self: VxlProjectedSpatialScene, id: number, row: number, hidden: boolean) -> (),
    query_regions: (self: VxlProjectedSpatialScene, x: number, z: number, radius: number) -> {number},
    statistics: (self: VxlProjectedSpatialScene) -> VxlSceneRegionStats,
	add: (self: VxlProjectedSpatialScene, geometry: VxlProjectedSceneGeometry, model: VxlSpatialModel?, settings: VxlSpatialSceneOptionsUnified?) -> number,
	remove: (self: VxlProjectedSpatialScene, id: number) -> boolean,
	set_geometry: (self: VxlProjectedSpatialScene, id: number, geometry: VxlProjectedSceneGeometry) -> (),
	set_material: (self: VxlProjectedSpatialScene, id: number, settings: VxlSpatialMaterialOptions?) -> (),
	set_visible: (self: VxlProjectedSpatialScene, id: number, visible: boolean) -> (),
	set_transform: (self: VxlProjectedSpatialScene, id: number, model: VxlSpatialModel) -> (),
	update: (self: VxlProjectedSpatialScene, transforms: buffer, rows: number?) -> (),
	query: (self: VxlProjectedSpatialScene, x: number, z: number, radius: number, out: {number}?) -> {number},
	lod_counts: (self: VxlProjectedSpatialScene, out: {number}?) -> {number},
	draw: (self: VxlProjectedSpatialScene, settings: VxlSpatialSceneDrawUnified?) -> number,
}
export type VxlProjectedSpatialScenes = {
	new: (cell_size: number?) -> VxlProjectedSpatialScene,
	submit: (geometry: VxlSpatialDrawable, instances: buffer, rows: number?) -> number,
}

export type VxlSpatialCharacterBoxColors = {
	base: VxlColor, front: VxlColor?, back: VxlColor?, side: VxlColor?,
	top: VxlColor?, bottom: VxlColor?, edge: VxlColor?,
}
export type VxlSpatialCharacterSurface = {
	polygon: (self: VxlSpatialCharacterSurface, color: VxlColor, points: {number}, depth: number?) -> (),
	ellipse: (self: VxlSpatialCharacterSurface, color: VxlColor, x: number, y: number,
		rx: number, ry: number, depth: number?, sides: number?) -> (),
	stroke: (self: VxlSpatialCharacterSurface, color: VxlColor, points: {number}, width: number, depth: number?) -> (),
}
export type VxlSpatialCharacterBuilder = {
	polygon: (self: VxlSpatialCharacterBuilder, bone: number, color: VxlColor, points: {number}) -> (),
	box: (self: VxlSpatialCharacterBuilder, bone: number, x: number, y: number, z: number,
		w: number, h: number, d: number, colors: VxlColor | VxlSpatialCharacterBoxColors, bevel: number?) -> (),
	surface: (self: VxlSpatialCharacterBuilder, bone: number, origin: VxlVector3,
		right: VxlVector3, up: VxlVector3) -> VxlSpatialCharacterSurface,
	-- The unskinned argument is available in spatial-character@0.2.
	mesh: (self: VxlSpatialCharacterBuilder, unskinned: boolean?) -> VxlSpatialMesh,
}
export type VxlSpatialCharacterJoint = {x: number?, y: number?, z: number?, parent: number?}
export type VxlSpatialCharacterRig = {
	palette: (self: VxlSpatialCharacterRig, poses: {VxlSpatialTransform}, out: {VxlMatrix}?) -> {VxlMatrix},
}
export type VxlSpatialCharacter = {
	builder: () -> VxlSpatialCharacterBuilder,
	rig: (joints: {VxlSpatialCharacterJoint}) -> VxlSpatialCharacterRig,
}

export type VxlBooleanOperation = "difference" | "union" | "intersection" | "xor"
export type VxlVectorOperation = {
    path: string, color: string, width: number?,
    gradient: {x1: number, y1: number, x2: number, y2: number, color: string}?,
}
export type VxlVectorAssembly = { draw: (self: VxlVectorAssembly) -> () }
export type VxlVectorAssemblyModule = {
	compile: (ops: {VxlVectorOperation}) -> VxlVectorAssembly,
	prepared_assembly: (label: string, revision: number, parameters: string, inputs: {string}, build: () -> VxlVectorAssembly) -> VxlVectorAssembly,
}

export type VxlArtStroke = {
	width: number?, pressure: {number}?, taper: number?, roughness: number?, wavelength: number?,
	seed: number?, frame: number?, boil: number?,
}
export type VxlArtLayer = {
	kind: "fill" | "stroke" | "graphite" | "ink" | "paint" | "wash" | "hatch" | "stipple" | "paper",
	path: string?, color: string?, tint: string?, seed: number?, opacity: number?,
	blend: ("normal" | "multiply" | "screen")?,
	width: number?, pressure: {number}?, taper: number?, roughness: number?, wavelength: number?, boil: number?,
	grain: number?, scale: number?, variation: number?, angle: number?, cross_angle: number?,
	spacing: number?, length: number?, density: number?, coverage: number?, edge: number?, pool: number?, passes: number?,
}
export type VxlArtRecipe = {width: number, height: number, seed: number?, frame: number?, layers: {VxlArtLayer}}
export type VxlArtImage = {
    replace: (self: VxlArtImage, rgba: buffer) -> (),
	size: (self: VxlArtImage) -> (number, number),
	draw: (self: VxlArtImage, x: number, y: number, width: number, height: number) -> (),
}
export type VxlArtworkModule = {
	stroke_path: (path: string, options: VxlArtStroke?) -> string,
	bake: (recipe: VxlArtRecipe) -> buffer,
	prepared_rgba: (label: string, revision: number, parameters: string, inputs: {string}, width: number, height: number, build: () -> buffer) -> buffer,
	image: (width: number, height: number, rgba: buffer) -> VxlArtImage,
	boil_frame: (seconds: number, frames: number?, fps: number?) -> number,
}

export type VxlPaintCanvas = {
	size: (self: VxlPaintCanvas) -> (number, number),
	draw: (self: VxlPaintCanvas, x: number, y: number, width: number, height: number) -> (),
	begin: (self: VxlPaintCanvas) -> (),
	commit: (self: VxlPaintCanvas) -> (),
	stroke: (self: VxlPaintCanvas, x1: number, y1: number, x2: number, y2: number, width: number, ink: string) -> boolean,
	shape: (self: VxlPaintCanvas, kind: "line" | "rect" | "ellipse" | "triangle" | "diamond",
		x1: number, y1: number, x2: number, y2: number, width: number, ink: string, filled: boolean?) -> boolean,
	polygon: (self: VxlPaintCanvas, points: {number}, ink: string) -> boolean,
	fill: (self: VxlPaintCanvas, x: number, y: number, ink: string) -> boolean,
	clear: (self: VxlPaintCanvas) -> boolean,
	reset: (self: VxlPaintCanvas) -> boolean,
	undo: (self: VxlPaintCanvas) -> boolean,
	redo: (self: VxlPaintCanvas) -> boolean,
	pixels: (self: VxlPaintCanvas) -> buffer,
	load: (self: VxlPaintCanvas, rgba: buffer) -> boolean,
}

export type VxlPaintCanvasModule = {
	new: (width: number, height: number, background: string, history: number?) -> VxlPaintCanvas,
}

export type VxlPaintStream = {
	apply: (self: VxlPaintStream, sequence: number, operations: {{number}}) -> (number, boolean),
	after: (self: VxlPaintStream, sequence: number) -> (number, {{number}}, boolean),
	seal: (self: VxlPaintStream) -> (),
}

export type VxlPaintStreamModule = {
	new: (canvas: VxlPaintCanvas, paper: string, palette: {string}) -> VxlPaintStream,
}

export type VxlCompanionOptions = {
	title: string,
	max_players: number?, -- 1–20 addressed seats, default 8
	port: number?,
	admission: boolean?,
}

export type VxlCompanionInfo = {
	url: string,
	join_url: string,
	code: string,
	port: number,
	admission: boolean,
	max_players: number,
	running: boolean,
}

export type VxlCompanionPlayer = {
	id: number,
	name: string,
	color: string,
	connected: boolean,
}

export type VxlCompanionEvent =
	{ kind: "join" | "resume" | "disconnect" | "leave", player_id: number }
	| { kind: "action", player_id: number, action: string, value: string?, revision: number, at: number? }

export type VxlCompanionTone = "neutral" | "accent" | "secondary" | "success" | "warning" | "danger"
export type VxlCompanionTimer = { seconds: number, label: string? }
export type VxlCompanionStatus = { text: string, tone: VxlCompanionTone? }
export type VxlCompanionChoice = {
	label: string,
	value: string?,
	action: string?,
	disabled: boolean?,
	color: string?,
	description: string?,
}

export type VxlCompanionElement =
	{ type: "text", label: string?, text: string }
	| { type: "private", label: string?, text: string, description: string?, tone: VxlCompanionTone? }
	| { type: "button", label: string, action: string, value: string?, tone: VxlCompanionTone?, disabled: boolean? }
	| { type: "grid" | "vote", label: string?, action: string?, options: {VxlCompanionChoice} }
	| { type: "input", label: string, action: string, placeholder: string?, submitLabel: string?, maxLength: number?, disabled: boolean? }
	| { type: "confirm", label: string, action: string, value: string?, prompt: string?, disabled: boolean? }
	| { type: "timer", seconds: number, label: string? }
	| { type: "status", text: string, tone: VxlCompanionTone? }

export type VxlCompanionView = {
	title: string,
	game: string?,
	eyebrow: string?,
	text: string?,
	timer: VxlCompanionTimer?,
	status: VxlCompanionStatus?,
	theme: {
		background: string?,
		surface: string?,
		text: string?,
		accent: string?,
		secondary: string?,
		muted: string?,
	}?,
	elements: {VxlCompanionElement}?,
}

export type VxlCompanionSession = {
	info: (self: VxlCompanionSession) -> VxlCompanionInfo,
	qr: (self: VxlCompanionSession) -> {string},
	players: (self: VxlCompanionSession) -> {VxlCompanionPlayer},
	poll: (self: VxlCompanionSession) -> {VxlCompanionEvent},
	admission: (self: VxlCompanionSession, accepting: boolean) -> (boolean, string?),
	view: (self: VxlCompanionSession, player_id: number, view: VxlCompanionView?) -> (boolean, string?),
	public: (self: VxlCompanionSession, view: VxlCompanionView?) -> (boolean, string?),
	remove: (self: VxlCompanionSession, player_id: number) -> (boolean, string?),
	close: (self: VxlCompanionSession) -> (),
}

export type VxlCompanion = {
	open: (options: VxlCompanionOptions) -> (VxlCompanionSession?, string?),
}

export type VxlPocketOptions = VxlCompanionOptions & { microphone: boolean?, pocket_only: boolean? }
export type VxlPocketInfo = VxlCompanionInfo & { apk_url: string? }
export type VxlPocketClient = {
    protocol: number, appearance: string, motion: boolean, heading: boolean, gyro: boolean,
    accelerometer: boolean, ink: boolean, microphone: boolean, transfer: boolean, pad: boolean,
}
export type VxlPocketPlayer = VxlCompanionPlayer & { appearance: string?, client: VxlPocketClient? }
export type VxlPocketEvent = { kind: "join" | "resume" | "disconnect" | "leave", player_id: number }
	| { kind: "action", player_id: number, revision: number, action: string, value: string?, request_id: string?, at: number?, age_ms: number? }
export type VxlPocketItem = { id: string, [string]: any }
export type VxlPocketPortrait = { character: string, color: string?, mood: string?, intensity: number? }
export type VxlPocketNode = {
	type: "rect" | "oval" | "text" | "path" | "group" | "rack" | "symbol" | "portrait" | "motion-meter" | "swing-meter" | "wheel",
	x: number?, y: number?, w: number?, h: number?,
	fill: string?, stroke: string?, line: number?, radius: number?,
	text: string?, size: number?, align: string?, bold: boolean?,
	d: string?, points: {{number}}?, closed: boolean?,
	character: string?, color: string?, mood: string?, intensity: number?,
	scale: number?, rotate: number?, alpha: number?, parallax: number?, clip: {x: number, y: number, w: number, h: number}?,
	nodes: {VxlPocketNode}?,
	id: string?, template: string?, itemTemplate: string?, items: {VxlPocketItem}?, itemSource: string?, itemScale: number?, spacing: number?,
	layout: ("fan" | "row")?, role: ("source" | "chosen")?,
	swipePastTray: boolean?,
	directPlay: boolean?, retrieveAction: string?, reorder: boolean?, itemVerb: string?, singleSelect: boolean?, rows: number?, rowOverlap: number?,
    stateLabel: boolean?, detent: number?, holdAction: string?, accessibilityLabel: string?,
	swipeAction: string?,
	dragId: string?, dragLabel: string?, dropAction: string?, dropValue: string?,
	action: string?, value: string?, label: string?, disabled: boolean?, group: string?, localAction: string?,
}
export type VxlPocketLayout = { w: number, h: number, bg: string, nodes: {VxlPocketNode}, pad: VxlPocketPad? }
export type VxlPocketTemplate = { w: number, h: number, nodes: {VxlPocketNode} }
export type VxlPocketPad = {
	version: number, action: string,
	stick: {x: number, y: number, w: number, h: number, style: string?, label: string?}?,
	buttons: {{x: number, y: number, w: number, h: number, label: string, bit: number}}?,
}
export type VxlPocketMotionInput = {
	version: number, action: string, mode: "tilt" | "swing" | "shake" | "point" | "gesture",
	rate: number?, sensitivity: number?, flickSensitivity: number?,
    centerAction: string?, edgeScope: string?, stateAction: string?, requireCenter: boolean?, diagnostic: boolean?,
}
export type VxlPocketScene = {
	version: number,
	orientation: ("portrait" | "reverse-portrait" | "landscape" | "reverse-landscape")?,
	orientationLock: ("portrait" | "reverse-portrait" | "landscape" | "reverse-landscape" | "held")?,
	orientationAction: string?,
	profile: VxlPocketPortrait?,
	profileAction: string?,
	motion: boolean?,
	motionInput: VxlPocketMotionInput?,
    motionDiagnosticsAction: string?, inkFeatureAction: string?,
    motionStatus: {received: number, x: number, y: number, power: number, spin: number}?,
	presentation: "panels"?,
	ackMode: "receipt"?,
	portrait: VxlPocketLayout?, landscape: VxlPocketLayout?, templates: {[string]: VxlPocketTemplate}?,
	collections: {[string]: {VxlPocketItem}}?,
	controls: {{action: string, maxLength: number}}?,
	pad: VxlPocketPad?,
	ack: {id: string, ok: boolean, message: string?}?,
	feedback: {id: string, haptic: string?, tone: string?}?,
	arrival: {id: string, items: {string}, from: string?}?,
}
export type VxlPocketView = VxlCompanionView & { pocket: VxlPocketScene? }
export type VxlPocketMicrophone = { packets: number, samples: number, peak: number }
export type VxlPocketSession = {
	info: (self: VxlPocketSession) -> VxlPocketInfo,
	qr: (self: VxlPocketSession) -> {string},
	apk_qr: (self: VxlPocketSession) -> {string}?,
	players: (self: VxlPocketSession) -> {VxlPocketPlayer},
	poll: (self: VxlPocketSession) -> {VxlPocketEvent},
	admission: (self: VxlPocketSession, accepting: boolean) -> (boolean, string?),
	view: (self: VxlPocketSession, player_id: number, view: VxlPocketView?) -> (boolean, string?),
	public: (self: VxlPocketSession, view: VxlCompanionView?) -> (boolean, string?),
	remove: (self: VxlPocketSession, player_id: number) -> (boolean, string?),
	microphone: (self: VxlPocketSession, player_id: number) -> VxlPocketMicrophone?,
	close: (self: VxlPocketSession) -> (),
}
export type VxlPocketCompanion = { open: (options: VxlPocketOptions) -> (VxlPocketSession?, string?) }

export type VxlPocketInkSurface = {
	id: string, width: number, height: number, paper: string, palette: {string},
	history: number, seconds: number, sealed: boolean?,
	title: string?, text: string?, accent: string?, inkNames: {string}?,
	prompt: string?,
	caption: { action: string, label: string?, placeholder: string?, maxLength: number? }?,
}
export type VxlPocketInkView = VxlCompanionView & { pocket: (VxlPocketScene & {ink: VxlPocketInkSurface?})? }
export type VxlPocketInkOperation = {number}
export type VxlPocketInkEvent = VxlPocketEvent
	| {kind: "ink", player_id: number, surface: string, seq: number, ops: {VxlPocketInkOperation}}
	| {kind: "ink_sync", player_id: number, surface: string, seq: number}
export type VxlPocketDiagnostics = {
    queued: number, high_water: number, oldest_ms: number, max_wait_ms: number, busy: number,
    deferred: number, stale: number, retries: number, reply_full: number, command_full: number, lifecycle_full: number,
}
export type VxlPocketInkSession = {
    diagnostics: (self: VxlPocketInkSession) -> VxlPocketDiagnostics,
	info: (self: VxlPocketInkSession) -> VxlPocketInfo,
	qr: (self: VxlPocketInkSession) -> {string},
	apk_qr: (self: VxlPocketInkSession) -> {string}?,
	players: (self: VxlPocketInkSession) -> {VxlPocketPlayer},
	poll: (self: VxlPocketInkSession) -> {VxlPocketInkEvent},
	admission: (self: VxlPocketInkSession, accepting: boolean) -> (boolean, string?),
	view: (self: VxlPocketInkSession, player_id: number, view: VxlPocketInkView?) -> (boolean, string?, string?),
	public: (self: VxlPocketInkSession, view: VxlCompanionView?) -> (boolean, string?, string?),
	remove: (self: VxlPocketInkSession, player_id: number) -> (boolean, string?),
	microphone: (self: VxlPocketInkSession, player_id: number) -> VxlPocketMicrophone?,
	ink_ack: (self: VxlPocketInkSession, player_id: number, surface: string, seq: number) -> (boolean, string?),
	ink_sync: (self: VxlPocketInkSession, player_id: number, surface: string, seq: number, ops: {VxlPocketInkOperation}, done: boolean) -> (boolean, string?),
	close: (self: VxlPocketInkSession) -> (),
}
export type VxlPocketInkCompanion = { open: (options: VxlPocketOptions) -> (VxlPocketInkSession?, string?) }

export type VxlGeometry = {
	flatten: (svgPathData: string, tolerance: number?) -> VxlContours,
	boolean: (operation: VxlBooleanOperation, subject: VxlContours, clip: VxlContours) -> VxlContours,
	to_svg: (contours: VxlContours) -> string,
	contains: (contours: VxlContours, x: number, y: number) -> boolean,
	signed_area: (contours: VxlContours) -> number,
	bounds: (contours: VxlContours) -> VxlBounds?,
}

export type VxlBodyMode = "dynamic" | "fixed" | "kinematic" | "kinematic_velocity"
export type VxlBodyOptions = {
	shape: "box" | "circle" | "convex",
	mode: VxlBodyMode?,
	x: number?,
	y: number?,
	angle: number?,
	-- Boxes use w and h. Circles use radius. Convex colliders use vertices.
	w: number?,
	h: number?,
	radius: number?,
	vertices: VxlPolygon?,
	gravity_scale: number?,
	damping: number?,
	angular_damping: number?,
	friction: number?,
	restitution: number?,
	mass: number?,
	ccd: boolean?,
	sensor: boolean?,
	lock_rotation: boolean?,
}

export type VxlBodyId = number
export type VxlJointId = number

export type VxlSpringOptions = {
	ax: number?,
	ay: number?,
	bx: number?,
	by: number?,
	max_length: number?,
	max_force: number?,
	contacts: boolean?,
}

export type VxlWorld = {
	add: (self: VxlWorld, options: VxlBodyOptions) -> VxlBodyId,
	step: (self: VxlWorld) -> (),
	remove: (self: VxlWorld, id: VxlBodyId) -> boolean,
	pose: (self: VxlWorld, id: VxlBodyId) -> (number, number, number),
	velocity: (self: VxlWorld, id: VxlBodyId) -> (number, number, number),
	set_pose: (self: VxlWorld, id: VxlBodyId, x: number, y: number, angle: number?) -> (),
	set_velocity: (self: VxlWorld, id: VxlBodyId, vx: number, vy: number, angularVelocity: number?) -> (),
	set_target: (self: VxlWorld, id: VxlBodyId, x: number, y: number, angle: number?) -> (),
	set_force: (self: VxlWorld, id: VxlBodyId, fx: number, fy: number) -> (),
	impulse: (self: VxlWorld, id: VxlBodyId, ix: number, iy: number) -> (),
	impulse_at: (self: VxlWorld, id: VxlBodyId, ix: number, iy: number, x: number, y: number) -> (),
	touching: (self: VxlWorld, a: VxlBodyId, b: VxlBodyId) -> boolean,
	contact_impulse: (self: VxlWorld, a: VxlBodyId, b: VxlBodyId) -> number,
	pin: (self: VxlWorld, a: VxlBodyId, b: VxlBodyId, ax: number, ay: number, bx: number, by: number) -> VxlJointId,
	spring: (self: VxlWorld, a: VxlBodyId, b: VxlBodyId, length: number, stiffness: number, damping: number, options: VxlSpringOptions?) -> VxlJointId,
	joint_points: (self: VxlWorld, id: VxlJointId) -> (number?, number?, number?, number?),
	remove_joint: (self: VxlWorld, id: VxlJointId) -> boolean,
}

export type VxlPhysics = {
	world: (gravityX: number?, gravityY: number?, fixedDt: number?) -> VxlWorld,
}

export type VxlBodyMode3D = VxlBodyMode
export type VxlShapePart3D = {
	shape: "box" | "ball" | "capsule",
	x: number?, y: number?, z: number?, yaw: number?,
	w: number?, h: number?, d: number?, radius: number?, half_height: number?,
}
export type VxlBodyOptions3D = {
	shape: "box" | "ball" | "capsule" | "compound",
	mode: VxlBodyMode3D?,
	x: number?, y: number?, z: number?, yaw: number?,
	w: number?, h: number?, d: number?, radius: number?, half_height: number?,
	mass: number?, gravity_scale: number?, damping: number?, angular_damping: number?,
	friction: number?, restitution: number?, ccd: boolean?, sensor: boolean?, lock_rotation: boolean?,
	-- These options require physics-3d@0.2.
	parts: {VxlShapePart3D}?, grip: number?, com_x: number?, com_y: number?, com_z: number?,
}
export type VxlContact3D = {a: VxlBodyId, b: VxlBodyId, impulse: number, sensor: boolean}
export type VxlRayHit3D = {id: VxlBodyId, distance: number, x: number, y: number, z: number, nx: number, ny: number, nz: number}
export type VxlCharacterOptions3D = {offset: number?, max_slope: number?, snap: number?}
export type VxlPinOptions3D = {
	ax: number?, ay: number?, az: number?,
	bx: number?, by: number?, bz: number?,
	contacts: boolean?,
}
export type VxlAxisJointOptions3D = {
	ax: number?, ay: number?, az: number?, bx: number?, by: number?, bz: number?,
	x: number?, y: number?, z: number?, min: number?, max: number?, contacts: boolean?,
}
export type VxlBodyProperties3D = {
	mass: number, total_mass: number, com_x: number, com_y: number, com_z: number,
	inertia_x: number, inertia_y: number, inertia_z: number, friction: number, grip: number,
}
export type VxlWorldStatistics3D = {
	bodies: number, dynamic: number, awake: number, colliders: number, joints: number,
	characters: number, contacts: number, grips: number, solverMs: number, controllerMs: number, fixedDt: number,
}
export type VxlWorld3D = {
	add: (self: VxlWorld3D, options: VxlBodyOptions3D) -> VxlBodyId,
	step: (self: VxlWorld3D) -> (),
	remove: (self: VxlWorld3D, id: VxlBodyId) -> boolean,
	pose: (self: VxlWorld3D, id: VxlBodyId) -> (number, number, number, number, number, number, number),
	velocity: (self: VxlWorld3D, id: VxlBodyId) -> (number, number, number, number, number, number),
	set_pose: (self: VxlWorld3D, id: VxlBodyId, x: number, y: number, z: number, qx: number?, qy: number?, qz: number?, qw: number?) -> (),
	set_target: (self: VxlWorld3D, id: VxlBodyId, x: number, y: number, z: number, qx: number?, qy: number?, qz: number?, qw: number?) -> (),
	set_velocity: (self: VxlWorld3D, id: VxlBodyId, vx: number, vy: number, vz: number, wx: number?, wy: number?, wz: number?) -> (),
	set_mode: (self: VxlWorld3D, id: VxlBodyId, mode: VxlBodyMode3D) -> (),
	set_sensor: (self: VxlWorld3D, id: VxlBodyId, sensor: boolean) -> (),
	set_payload: (self: VxlWorld3D, id: VxlBodyId, mass: number, options: {x: number?, y: number?, z: number?, w: number?, h: number?, d: number?}?) -> (),
	impulse: (self: VxlWorld3D, id: VxlBodyId, ix: number, iy: number, iz: number) -> (),
	impulse_at: (self: VxlWorld3D, id: VxlBodyId, ix: number, iy: number, iz: number, x: number, y: number, z: number) -> (),
	touching: (self: VxlWorld3D, a: VxlBodyId, b: VxlBodyId) -> boolean,
	contact_impulse: (self: VxlWorld3D, a: VxlBodyId, b: VxlBodyId) -> number,
	contacts: (self: VxlWorld3D, output: {VxlContact3D}?) -> {VxlContact3D},
	scan: (self: VxlWorld3D, rays: buffer, output: buffer, count: number, excludeId: VxlBodyId?) -> number,
	raycast: (self: VxlWorld3D, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, maxDistance: number, excludeId: VxlBodyId?) -> VxlRayHit3D?,
	move_character: (self: VxlWorld3D, id: VxlBodyId, dx: number, dy: number, dz: number, options: VxlCharacterOptions3D?) -> (number, number, number, boolean, boolean),
	pin: (self: VxlWorld3D, a: VxlBodyId, b: VxlBodyId, options: VxlPinOptions3D?) -> VxlJointId,
	joint_points: (self: VxlWorld3D, id: VxlJointId) -> (number?, number?, number?, number?, number?, number?),
	remove_joint: (self: VxlWorld3D, id: VxlJointId) -> boolean,
	-- These operations require physics-3d@0.2.
	hinge: (self: VxlWorld3D, a: VxlBodyId, b: VxlBodyId, options: VxlAxisJointOptions3D) -> VxlJointId,
	slider: (self: VxlWorld3D, a: VxlBodyId, b: VxlBodyId, options: VxlAxisJointOptions3D) -> VxlJointId,
	body_properties: (self: VxlWorld3D, id: VxlBodyId) -> VxlBodyProperties3D,
	statistics: (self: VxlWorld3D) -> VxlWorldStatistics3D,
}
export type VxlPhysics3D = {
	world: (gravityX: number?, gravityY: number?, gravityZ: number?, fixedDt: number?) -> VxlWorld3D,
}

-- collision@0.1. Positions and angles use the same axes as the matching physics world.
export type VxlCollisionVector = { x: number?, y: number?, z: number? }
export type VxlCollisionPose = VxlCollisionVector & {
	angle: number?, yaw: number?, pitch: number?, roll: number?,
}
export type VxlCollisionPart = VxlCollisionPose & {
	shape: ("circle" | "sphere" | "ball" | "capsule" | "box" | "convex" | "polygon" | "mesh")?,
	w: number?, h: number?, d: number?, radius: number?, half_height: number?,
	vertices: {number}?, indices: {number}?, metadata: any?, sensor: boolean?, layer: number?, mask: number?,
}
export type VxlCollider = VxlCollisionPart & { parts: {VxlCollisionPart}? }
export type VxlCollisionFilter = {
	layer: number?, mask: number?, exclude: number?, first: boolean?, sensors: boolean?,
}
export type VxlCollisionIdentity = { id: number, part: number, metadata: any?, sensor: boolean }
export type VxlCollisionContact = {
	nx: number?, ny: number?, nz: number?, distance: number?, depth: number?, toi: number?, status: string?,
}
export type VxlCollisionHit = VxlCollisionIdentity & VxlCollisionContact & { x: number, y: number, z: number? }
export type VxlCollisionEvent = VxlCollisionContact & VxlCollisionVector & {
	kind: "enter" | "persist" | "exit" | "impact", a: VxlCollisionIdentity, b: VxlCollisionIdentity,
	sensor: boolean, vx: number?, vy: number?, vz: number?,
}
export type VxlCollisionWorld = {
	add: (self: VxlCollisionWorld, collider: VxlCollider) -> number,
	remove: (self: VxlCollisionWorld, id: number) -> boolean,
	set_pose: (self: VxlCollisionWorld, id: number, x: number, y: number, angleOrZ: number?, qx: number?, qy: number?, qz: number?, qw: number?) -> (),
	set_transform: (self: VxlCollisionWorld, id: number, pose: VxlCollisionPose | {number}) -> (),
	set_transforms: (self: VxlCollisionWorld, posesById: {[number]: VxlCollisionPose | {number}}) -> (),
	point: (self: VxlCollisionWorld, position: VxlCollisionVector, filter: VxlCollisionFilter?) -> {VxlCollisionHit},
	ray: (self: VxlCollisionWorld, origin: VxlCollisionVector, direction: VxlCollisionVector, distance: number, filter: VxlCollisionFilter?) -> {VxlCollisionHit},
	overlap: (self: VxlCollisionWorld, shape: VxlCollisionPart, filter: VxlCollisionFilter?) -> {VxlCollisionHit},
	near: (self: VxlCollisionWorld, shape: VxlCollisionPart, distance: number, filter: VxlCollisionFilter?) -> {VxlCollisionHit},
	cast: (self: VxlCollisionWorld, shape: VxlCollisionPart, displacement: VxlCollisionVector, filter: VxlCollisionFilter?) -> {VxlCollisionHit},
	events: (self: VxlCollisionWorld, dt: number, sweep: boolean?) -> ({VxlCollisionEvent}, {VxlCollisionEvent}),
}
export type VxlCollision = { world: (dimensions: number) -> VxlCollisionWorld }

export type VxlAuthoredCollider2D = {
	shape: "box" | "circle" | "convex" | "polygon",
	x: number?, y: number?, angle: number?,
	w: number?, h: number?, radius: number?, vertices: VxlPolygon?,
	layer: number?, mask: number?, sensor: boolean?, friction: number?, restitution: number?,
}
export type VxlAuthoredCollider3D = {
	shape: "box" | "ball" | "capsule" | "convex",
	x: number?, y: number?, z: number?, yaw: number?, pitch: number?, roll: number?,
	w: number?, h: number?, d: number?, radius: number?, half_height: number?, vertices: {number}?,
	layer: number?, mask: number?, sensor: boolean?, friction: number?, restitution: number?,
}
export type VxlAuthoredBody2D = {
	parts: {VxlAuthoredCollider2D}, mode: VxlBodyMode?,
	x: number?, y: number?, angle: number?, gravity_scale: number?,
	damping: number?, angular_damping: number?, mass: number?, ccd: boolean?, lock_rotation: boolean?,
}
export type VxlAuthoredBody3D = {
	parts: {VxlAuthoredCollider3D}, mode: VxlBodyMode3D?,
	x: number?, y: number?, z: number?, yaw: number?, gravity_scale: number?,
	damping: number?, angular_damping: number?, mass: number?, ccd: boolean?, lock_rotation: boolean?,
}
export type VxlAuthoringWorld2D = VxlWorld & {
	add: (self: VxlAuthoringWorld2D, body: VxlAuthoredBody2D) -> VxlBodyId,
	contacts: (self: VxlAuthoringWorld2D, output: {VxlContact3D}?) -> {VxlContact3D},
}
export type VxlAuthoringWorld3D = VxlWorld3D & {
	add: (self: VxlAuthoringWorld3D, body: VxlAuthoredBody3D) -> VxlBodyId,
}
export type VxlAuthoringPhysics2D = {
	world: (gravityX: number?, gravityY: number?, fixedDt: number?) -> VxlAuthoringWorld2D,
}
export type VxlAuthoringPhysics3D = {
	world: (gravityX: number?, gravityY: number?, gravityZ: number?, fixedDt: number?) -> VxlAuthoringWorld3D,
}

export type VxlStudioContext = {
	state: any, scene: any, document: any, world: VxlAuthoringWorld2D | VxlAuthoringWorld3D,
	object: string?, parameters: {[string]: any},
	get: (self: VxlStudioContext, id: string) -> any?,
	set: (self: VxlStudioContext, id: string, property: string, value: any) -> (),
	action: (self: VxlStudioContext, command: any, source: string?, other: string?) -> (),
	event: (self: VxlStudioContext, kind: string, source: string?, other: string?, details: any?) -> (),
	score: (self: VxlStudioContext, player: number, amount: number) -> (),
	body: (self: VxlStudioContext, id: string) -> VxlBodyId?,
	find: (self: VxlStudioContext, name: string) -> string?,
}
export type VxlStudioScript = {
	start: ((context: VxlStudioContext) -> ())?,
	update: ((context: VxlStudioContext, dt: number) -> ())?,
	draw: ((context: VxlStudioContext, alpha: number) -> ())?,
	event: ((context: VxlStudioContext, kind: string, source: string?, other: string?, details: any?) -> ())?,
}
export type VxlStudioGameplay = {
	start: (document: any, scripts: {[string]: VxlStudioScript}?, options: any?) -> {
		state: any, update: (dt: number) -> (), draw: (alpha: number) -> (),
	},
}

export type VxlPhysicalCharacterOptions = {
	x: number?, y: number?, z: number?, yaw: number?,
	height: number?, mass: number?, strength: number?, agility: number?, reach: number?, ringOut: boolean?,
}
export type VxlPhysicalCharacterIntent = {
	moveX: number?, moveZ: number?, faceX: number?, faceZ: number?, left: number?, right: number?,
	gripLeft: boolean?, gripRight: boolean?, jump: boolean?, dodge: boolean?, brace: boolean?, lift: boolean?,
}
export type VxlPhysicalParts<T> = {
	pelvis: T, chest: T, head: T,
	leftUpperArm: T, leftForearm: T, leftHand: T, rightUpperArm: T, rightForearm: T, rightHand: T,
	leftThigh: T, leftShin: T, leftFoot: T, rightThigh: T, rightShin: T, rightFoot: T,
}
export type VxlPhysicalBindPart = {
	x: number, y: number, z: number, qx: number, qy: number, qz: number, qw: number,
	radius: number, length: number,
}
export type VxlPhysicalCharacterState = {
	x: number, y: number, z: number, vx: number, vy: number, vz: number, yaw: number, speed: number,
	stamina: number, balance: number, consciousness: number, grounded: boolean, support: number,
	mode: "upright" | "stumble" | "ragdoll" | "recover" | "out",
	leftGrip: VxlBodyId?, rightGrip: VxlBodyId?, leftStrike: number, rightStrike: number,
	leftLoad: number, rightLoad: number, leftGripEffort: number, rightGripEffort: number,
	leftControl: number, rightControl: number, lastImpact: number, lastSource: VxlBodyId?,
	grabs: number, drops: number, breaks: number, impacts: number, stumbles: number,
	falls: number, recoveries: number, twoHandTicks: number, climbs: number, strikes: number, steps: number,
}
export type VxlPhysicalCharacter = {
	id: number, parts: VxlPhysicalParts<VxlBodyId>, bind: VxlPhysicalParts<VxlPhysicalBindPart>,
	drive: (self: VxlPhysicalCharacter, options: VxlPhysicalCharacterIntent) -> (),
	state: (self: VxlPhysicalCharacter) -> VxlPhysicalCharacterState,
	reset: (self: VxlPhysicalCharacter, x: number, y: number, z: number, yaw: number?) -> (),
	incapacitate: (self: VxlPhysicalCharacter) -> (),
	remove: (self: VxlPhysicalCharacter) -> boolean,
}
export type VxlPhysicalCharacterModule = {
	spawn: (world: VxlWorld3D, options: VxlPhysicalCharacterOptions?) -> VxlPhysicalCharacter,
	bind: (options: VxlPhysicalCharacterOptions?) -> VxlPhysicalParts<VxlPhysicalBindPart>,
}

export type VxlAthleticAssistance = "casual" | "standard" | "expert" | number
export type VxlAthleticCharacterOptions = {
	x: number?, y: number?, z: number?, yaw: number?,
	height: number?, mass: number?, strength: number?, agility: number?, reach: number?, ringOut: boolean?,
	assistance: VxlAthleticAssistance?,
}
export type VxlAthleticPose = {
	pelvis: {x: number?, y: number?, z: number?}?,
	chest: {x: number?, y: number?, z: number?}?,
	leftFoot: {x: number?, y: number?, z: number?}?,
	rightFoot: {x: number?, y: number?, z: number?}?,
	leftHand: {x: number?, y: number?, z: number?}?,
	rightHand: {x: number?, y: number?, z: number?}?,
}
export type VxlAthleticCharacterIntent = {
	moveX: number?, moveZ: number?, faceX: number?, faceZ: number?, left: number?, right: number?,
	gripLeft: boolean?, gripRight: boolean?, jump: boolean?, dodge: boolean?, brace: boolean?, lift: (boolean | number)?,
	maxSpeed: number?, jumpPower: number?, pace: number?, effort: number?, assistance: VxlAthleticAssistance?,
	posture: number?, steer: number?, pitch: number?, twist: number?, roll: number?, crouch: number?,
	leftStride: (number | boolean)?, rightStride: (number | boolean)?,
	gripTargetLeft: VxlBodyId?, gripTargetRight: VxlBodyId?,
	pose: (string | VxlAthleticPose)?, poseWeight: number?,
}
export type VxlAthleticCharacterState = VxlPhysicalCharacterState & {
	phase: number, cadence: number, rhythm: number, athleticEffort: number,
	airTime: number, landingSpeed: number, approachSpeed: number, takeoffs: number, landings: number,
	airPitch: number, airTwist: number, airRoll: number,
	landingPitch: number, landingTwist: number, landingRoll: number,
}
export type VxlAthleticCharacter = {
	id: number, root: VxlBodyId, parts: VxlPhysicalParts<VxlBodyId>, bind: VxlPhysicalParts<VxlPhysicalBindPart>,
	world: VxlWorld3D,
	motion: {phase: number, cadence: number, landing: number, pose: string, weight: number, exertion: number},
	drive: (self: VxlAthleticCharacter, options: VxlAthleticCharacterIntent?) -> (),
	state: (self: VxlAthleticCharacter) -> VxlAthleticCharacterState,
	pose: (self: VxlAthleticCharacter, action: (string | VxlAthleticPose)?, strength: number?) -> (),
	attach: (self: VxlAthleticCharacter, side: number | "left" | "right", target: VxlBodyId, localX: number?, localY: number?, localZ: number?) -> boolean,
	impulse: (self: VxlAthleticCharacter, x: number, y: number, z: number) -> (),
	disrupt: (self: VxlAthleticCharacter, severity: number, side: number?, forward: number?) -> (),
	reset: (self: VxlAthleticCharacter, x: number, y: number, z: number, yaw: number?) -> (),
	incapacitate: (self: VxlAthleticCharacter) -> (),
	remove: (self: VxlAthleticCharacter) -> boolean,
}
export type VxlAthleticCharacterModule = {
	spawn: (world: VxlWorld3D, options: VxlAthleticCharacterOptions?) -> VxlAthleticCharacter,
	bind: (options: VxlPhysicalCharacterOptions?) -> VxlPhysicalParts<VxlPhysicalBindPart>,
	poses: {[string]: VxlAthleticPose},
}

export type VxlAffine = {a: number, b: number, c: number, d: number, tx: number, ty: number}
export type VxlRigJoint = {name: string, parent: string?, x: number?, y: number?}
export type VxlRigLayer = {
	joint: string?, path: string?, color: VxlColor?, width: number?, draw: ((context: any) -> ())?,
}
export type VxlRigTransform = {x: number?, y: number?, angle: number?, sx: number?, sy: number?}
export type VxlRigPose = {[string]: VxlRigTransform}
export type VxlRigEasing = "linear" | "smooth" | "in" | "out" | "step"
export type VxlRigKeyframe = {time: number, pose: VxlRigPose, ease: VxlRigEasing?}
export type VxlRigModel = {names: {[string]: number}}
export type VxlRigClip = {model: VxlRigModel, frames: {VxlRigKeyframe}, looping: boolean}
export type VxlRigBlendOptions = {mask: {[string]: number}?, shortest_angle: boolean?}
export type VxlTwoBoneOptions = {axis: VxlAxis?, bend: number?, min_reach: number?, max_reach: number?}
export type VxlRig = {
	new: (joints: {VxlRigJoint}, layers: {VxlRigLayer}) -> VxlRigModel,
	pose: (model: VxlRigModel) -> VxlRigPose,
	clip: (model: VxlRigModel, frames: {VxlRigKeyframe}, looping: boolean?) -> VxlRigClip,
	sample: (clip: VxlRigClip, time: number, out: VxlRigPose?) -> VxlRigPose,
	draw: (model: VxlRigModel, pose: VxlRigPose, x: number, y: number, facing: number?, scale: number?, context: any?) -> (),
	point: (model: VxlRigModel, pose: VxlRigPose, joint: string, x: number, y: number,
		facing: number?, scale: number?, localX: number?, localY: number?) -> (number, number),
	-- These three operations require rig@0.2.
	blend: (model: VxlRigModel, from: VxlRigPose, to: VxlRigPose, weight: number,
		out: VxlRigPose?, options: VxlRigBlendOptions?) -> VxlRigPose,
	solve_two_bone: (dx: number, dy: number, firstLength: number, secondLength: number,
		options: VxlTwoBoneOptions?) -> (number, number, number),
	skin_transforms: (model: VxlRigModel, pose: VxlRigPose, out: {VxlAffine}?) -> {VxlAffine},
}

export type VxlDeformInfluence = {bone: number, weight: number}
export type VxlDeformKnot = {x: number, y: number, influences: {VxlDeformInfluence}}
export type VxlDeformContour = {knots: {VxlDeformKnot}, samples: number, maxBone: number}
export type VxlEdgeSampler = (fraction: number, index: number) -> (number, number, number, number)
export type VxlDeform = {
	new: (knots: {VxlDeformKnot}, samples: number?) -> VxlDeformContour,
	sample: (contour: VxlDeformContour, bones: {VxlAffine}, out: VxlPolygon?, posedKnots: VxlPolygon?,
		correct: ((points: VxlPolygon) -> ())?) -> VxlPolygon,
	ribbon: (steps: number, edges: VxlEdgeSampler, out: VxlPolygon?) -> VxlPolygon,
	wave: (fraction: number, time: number, amplitude: number, rate: number, lag: number, phase: number?) -> number,
}

export type VxlSpatialDeformOptions = {
	indices: {number}?, colors: {VxlColor}?, correction_knots: {number}?,
}
export type VxlSpatialDeform = {
	mesh: (contour: VxlDeformContour, options: VxlSpatialDeformOptions?) -> VxlSpatialMesh,
	matrix: (a: number, b: number, c: number, d: number, tx: number, ty: number, depth: number?, out: VxlMatrix?) -> VxlMatrix,
	palette: (bones: {VxlAffine}, out: {VxlMatrix}?) -> {VxlMatrix},
}

export type VxlKinematicCollider = {
	x: number, y: number, w: number, h: number?,
	one_way: boolean?, enabled: boolean?, previous_x: number?, previous_y: number?,
}
export type VxlJumpAssist = {coyote: number, buffer: number}
export type VxlKinematic = {
	-- Entries follow VxlKinematicCollider and can include game fields. Hits retain the entry type.
	sweep_x: <T>(x: number, y: number, target: number, half: number, height: number,
		colliders: {T}, skin: number?) -> (number, T?),
	sweep_y: <T>(x: number, y: number, target: number, half: number, height: number,
		colliders: {T}, skin: number?, carried: T?) -> (number, T?, boolean),
	carry: (x: number, y: number, support: VxlKinematicCollider?) -> (number, number),
	jump_timers: (coyote: number, buffer: number, grounded: boolean, pressed: boolean,
		dt: number, assist: VxlJumpAssist) -> (number, number),
	cut_jump: (vy: number, held: boolean, canCut: boolean, releaseSpeed: number) -> (number, boolean),
}

export type VxlTopdownSolid = {x: number, y: number, w: number, h: number, enabled: boolean?}
export type VxlTopdown = {
	-- Entries follow VxlTopdownSolid and can include game fields. Hits retain the entry type.
	move: <T>(x: number, y: number, dx: number, dy: number, halfWidth: number, halfHeight: number,
		solids: {T}) -> (number, number, T?, T?),
	cast: <T>(x: number, y: number, dx: number, dy: number, solids: {T},
		padding: number?) -> (number, T?),
}

export type VxlCombatPhase = "windup" | "active" | "recovery" | "done"
export type VxlCombatClock = {
	update_buffer: (remaining: number, pressed: boolean, duration: number, dt: number) -> number,
	phase: (age: number, first: number, last: number, total: number, includeEnd: boolean?) -> VxlCombatPhase,
	cancel_ready: (age: number, first: number, last: number, remaining: number) -> boolean,
	hitstop: (remaining: number, dt: number) -> (number, boolean),
	crossed: (previous: number, age: number, threshold: number) -> boolean,
}

export type VxlEmotionId = string | number
export type VxlEmotionExpression = "neutral" | "relaxed" | "curious" | "attentive" | "happy" | "excited"
	| "confident" | "smug" | "concerned" | "frightened" | "surprised" | "startled" | "strained"
	| "exhausted" | "frustrated" | "angry" | "dazed" | "confused" | "relieved" | "embarrassed"
export type VxlEmotionGesture = "glance" | "tilt" | "listen" | "shift" | "fidget" | "inspect" | "check"
	| "settle" | "celebrate" | "startle" | "shiver" | "exhale"
export type VxlEmotionTemperamentBasic = "warm" | "wary" | "cocky" | "grumpy"
export type VxlEmotionTemperament = VxlEmotionTemperamentBasic | "determined"
export type VxlEmotionPersonalityOptions<T> = {
	boldness: number?, sensitivity: number?, expressiveness: number?, recovery: number?, empathy: number?, temperament: T?,
}
export type VxlEmotionResolvedTraits<T> = {
	boldness: number, sensitivity: number, expressiveness: number, recovery: number, empathy: number, temperament: T,
}
export type VxlEmotionPersonalityBasic = VxlEmotionPersonalityOptions<VxlEmotionTemperamentBasic>
export type VxlEmotionTraitsBasic = VxlEmotionResolvedTraits<VxlEmotionTemperamentBasic>
export type VxlEmotionBehaviour = {frequency: number?, intensity: number?, duration: number?, variation: number?, recovery: number?}
export type VxlEmotionPersonality = VxlEmotionPersonalityOptions<VxlEmotionTemperament> & {
	frequency: number?, intensity: number?, duration: number?, variation: number?, behaviours: {[string]: VxlEmotionBehaviour}?,
}
export type VxlEmotionTraits = VxlEmotionResolvedTraits<VxlEmotionTemperament> & {
	frequency: number, intensity: number, duration: number, variation: number, behaviours: {[string]: VxlEmotionBehaviour},
}
export type VxlEmotionSourceBasic = {id: VxlEmotionId?, x: number?, y: number?, z: number?}
export type VxlEmotionSource = VxlEmotionSourceBasic & {perceived: boolean?}
export type VxlEmotionCandidateBasic = {
	id: VxlEmotionId?, x: number, y: number, z: number, vx: number?, vy: number?, vz: number?,
	radius: number?, mass: number?, visible: boolean?,
}
export type VxlEmotionCandidate = VxlEmotionCandidateBasic & {perceived: boolean?}
export type VxlEmotionTarget = {
	id: VxlEmotionId, kind: string?, x: number, y: number, z: number, visible: boolean?, perceived: boolean?,
	interest: number?, distress: number?, excitement: number?,
}
export type VxlEmotionPerception<T> = {
	x: number, y: number, z: number, vx: number?, vy: number?, vz: number?, fx: number?, fy: number?, fz: number?,
	radius: number?, minSpeed: number?, sight: number?, fov: number?, omniscient: boolean?, visible: ((target: T) -> boolean)?,
}
export type VxlEmotionObserverBasic = VxlEmotionPerception<VxlEmotionCandidateBasic>
export type VxlEmotionObserver = VxlEmotionPerception<VxlEmotionCandidate | VxlEmotionTarget>
export type VxlEmotionInputs<Observer, Candidate> = {
	observer: Observer?, candidates: {Candidate}?, load: number?, tension: number?, acceleration: number?,
	fall: number?, intensity: number?,
}
export type VxlEmotionContextBasic = VxlEmotionInputs<VxlEmotionObserverBasic, VxlEmotionCandidateBasic>
export type VxlEmotionContext = VxlEmotionInputs<VxlEmotionObserver, VxlEmotionCandidate> & {
	targets: {VxlEmotionTarget}?, moving: number?, uncertainty: number?, activity: boolean?, embodied: boolean?,
}
export type VxlEmotionThreat = {
	id: VxlEmotionId?, time: number, closestTime: number, distance: number, separation: number, urgency: number,
	intersects: boolean, x: number, y: number, z: number,
}
export type VxlEmotionSampleBasic = {
	expression: VxlEmotionExpression, from: VxlEmotionExpression, blend: number, weight: number, weights: {[string]: number},
	age: number, event: string?, serial: number, variant: number, gazeX: number, gazeY: number, gazeZ: number,
	brace: number, flinch: number, recovery: number, blink: number, threat: VxlEmotionThreat?,
}
export type VxlEmotionAttention = {
	id: VxlEmotionId, kind: string, x: number, y: number, z: number, weight: number, visible: boolean,
	age: number, distress: number, excitement: number,
}
export type VxlEmotionMood = {
	stress: number, fatigue: number, confidence: number, interest: number, excitement: number, embarrassment: number, relief: number,
}
export type VxlEmotionGestureValues = {
	glance: number, tilt: number, listen: number, shift: number, fidget: number, inspect: number, check: number,
	settle: number, celebrate: number, startle: number, shiver: number, exhale: number, [string]: number,
}
export type VxlEmotionSample = VxlEmotionSampleBasic & {
	attention: VxlEmotionAttention?, mood: VxlEmotionMood, actions: VxlEmotionGestureValues, actionSides: VxlEmotionGestureValues,
	actionPhases: VxlEmotionGestureValues, actionSerials: VxlEmotionGestureValues, actionSerial: number, actionSide: number,
}
export type VxlEmotionActorBasic = {clock: number, serial: number, traits: VxlEmotionTraitsBasic, view: VxlEmotionSampleBasic}
export type VxlEmotionActor = {clock: number, serial: number, traits: VxlEmotionTraits, view: VxlEmotionSample}
export type VxlEmotionSnapshot = {version: number, actor: VxlEmotionActor}
export type VxlCharacterEmotionCore<Actor, Options, Traits, Observer, Candidate, Source, Context, Sample> = {
	expressions: {VxlEmotionExpression},
	new: (personality: Options?, seed: number?) -> Actor,
	personality: (actor: Actor, options: Options) -> Traits,
	predict: (observer: Observer, candidate: Candidate, personality: Options?) -> VxlEmotionThreat?,
	event: (actor: Actor, kind: string, strength: number?, source: Source?) -> boolean,
	override: (actor: Actor, expression: string?, strength: number?, seconds: number?) -> boolean,
	step: (actor: Actor, dt: number, context: Context?) -> Sample,
	sample: (actor: Actor) -> Sample,
}
export type VxlCharacterEmotionBasic = VxlCharacterEmotionCore<VxlEmotionActorBasic, VxlEmotionPersonalityBasic, VxlEmotionTraitsBasic,
	VxlEmotionObserverBasic, VxlEmotionCandidateBasic, VxlEmotionSourceBasic, VxlEmotionContextBasic, VxlEmotionSampleBasic>
export type VxlCharacterEmotion = VxlCharacterEmotionCore<VxlEmotionActor, VxlEmotionPersonality, VxlEmotionTraits,
	VxlEmotionObserver, VxlEmotionCandidate, VxlEmotionSource, VxlEmotionContext, VxlEmotionSample> & {
	gestures: {VxlEmotionGesture},
	notice: (actor: VxlEmotionActor, observer: VxlEmotionObserver, target: VxlEmotionTarget, kind: string, strength: number?) -> boolean,
	gesture: (actor: VxlEmotionActor, name: string, strength: number?, seconds: number?, side: number?) -> boolean,
	snapshot: (actor: VxlEmotionActor) -> VxlEmotionSnapshot,
	restore: (saved: VxlEmotionSnapshot) -> VxlEmotionActor,
}

export type VxlLobbyOptions = {
	join: VxlAction?, leave: VxlAction?, start: VxlAction?, locked_slot: number?,
}
export type VxlRosterOptions = {teams: number?, minimum_per_team: number?, fill_even: boolean?}
export type VxlRosterEntry = {slot: number, team: number, lane: number, bot: boolean}
export type VxlLobby = {
	new: (slots: number, initialSlot: number?) -> {boolean},
	poll: (joined: {boolean}, pressed: (player: number, action: VxlAction) -> boolean,
		options: VxlLobbyOptions?, onChange: ((player: number, joined: boolean) -> ())?) -> number?,
	roster: (joined: {boolean}, options: VxlRosterOptions?) -> {VxlRosterEntry},
}

export type VxlPartyFormat = "ffa" | "team" | "asymmetric"
export type VxlPartyPhase = "intro" | "countdown" | "playing" | "results"
export type VxlPartyParticipant = {
	id: number, slot: number, human: boolean, team: number, points: number, wins: number,
}
export type VxlPartyPlacement = {id: number, rank: number, value: number, award: number}
export type VxlPartyRound = {
	id: string, number: number, seed: number, format: VxlPartyFormat, phase: VxlPartyPhase,
	time: number, duration: number, remaining: number, countdown: number, results: {VxlPartyPlacement},
}
export type VxlPartySession = {
	players: {VxlPartyParticipant}, seed: number, queue: {string}, cursor: number, roundNumber: number,
	roleCursor: number, round: VxlPartyRound?,
}
export type VxlPartyAward = (placement: VxlPartyPlacement, format: VxlPartyFormat, playerCount: number, tied: boolean) -> number
export type VxlParty = {
	allocate: (joined: {boolean}, size: number) -> {VxlPartyParticipant},
	new: (players: {VxlPartyParticipant}, seed: number) -> VxlPartySession,
	random: (session: VxlPartySession) -> number,
	shuffle: <T>(session: VxlPartySession, items: {T}) -> {T},
	schedule: (session: VxlPartySession, ids: {string}, count: number) -> (),
	next_event: (session: VxlPartySession) -> string?,
	begin_round: (session: VxlPartySession, id: string, duration: number, format: VxlPartyFormat, countdown: number?) -> VxlPartyRound,
	advance: (round: VxlPartyRound, dt: number, ready: boolean?) -> VxlPartyPhase,
	rank: (values: {number}) -> {VxlPartyPlacement},
	settle: (session: VxlPartySession, values: {number}, award: VxlPartyAward?) -> {VxlPartyPlacement}?,
}

export type VxlMachineVector = {x: number, y: number, z: number}
export type VxlMachinePart = {
	body: VxlBodyId, kind: string, fn: string?, w: number, h: number, d: number,
	mass: number?, fixed: boolean?, active: boolean?, broken: boolean?, strength: number?,
	power: number?, speed: number?, thrust: number?, torque: number?, threshold: number?,
	stroke: number?, minLength: number?, outlet: VxlMachineVector?,
	capacity: number?, liquid: number?, rate: number?, spout: number?,
}
export type VxlMachineJoint = "fixed" | "hinge" | "drive" | "rope" | "spring"
export type VxlMachineMount = {
	pivot: VxlMachineVector?, axis: VxlMachineVector?, anchorA: VxlMachineVector?,
	anchorB: VxlMachineVector?, rest: number?, stiffness: number?, strength: number?,
}
export type VxlMachineLink = {
	a: VxlMachinePart, b: VxlMachinePart, mode: VxlMachineJoint, pulley: VxlMachinePart?,
	rest: number?, stiffness: number?, strength: number, load: number?, joints: {VxlJointId},
}
export type VxlMachineEvent = {kind: string, a: VxlMachinePart, b: VxlMachinePart?, value: number}
export type VxlMachineSegment = {
	kind: "air" | "water" | "rope", a: VxlMachinePart, value: number,
	x: number, y: number, z: number, tx: number, ty: number, tz: number,
}
export type VxlMachine = {
	world: VxlWorld3D, objects: {VxlMachinePart}, links: {VxlMachineLink}, segments: {VxlMachineSegment},
	add: (self: VxlMachine, part: VxlMachinePart) -> VxlMachinePart,
	remove: (self: VxlMachine, part: VxlMachinePart) -> boolean,
	activate: (self: VxlMachine, part: VxlMachinePart, on: boolean?) -> boolean,
	connect: (self: VxlMachine, a: VxlMachinePart, b: VxlMachinePart, mode: VxlMachineJoint?, pulley: (VxlMachinePart | false)?, options: VxlMachineMount?) -> (VxlMachineLink?, string?),
	disconnect: (self: VxlMachine, a: VxlMachinePart, b: VxlMachinePart?) -> number,
	mass: (self: VxlMachine, part: VxlMachinePart) -> (number, number, number, number),
	matrix: (self: VxlMachine, part: VxlMachinePart) -> {number},
	air: (self: VxlMachine, x: number, y: number, z: number) -> (number, number, number, number),
	step: (self: VxlMachine, dt: number, contacts: {VxlContact3D}?) -> {VxlMachineEvent},
}
export type VxlContraption = {
	new: (world: VxlWorld3D, objects: {VxlMachinePart}?) -> VxlMachine,
}

export type VxlPhysicsSceneOptions = {gravity_x: number?, gravity_y: number?, dt: number?}
export type VxlPhysicsSceneVelocity = {vx: number, vy: number, spin: number?}
export type VxlPhysicsScenePin = {
	kind: "pin", a: string, b: string, ax: number?, ay: number?, bx: number?, by: number?,
}
export type VxlPhysicsSceneSpring = {
	kind: "spring", a: string, b: string, length: number, stiffness: number,
	damping: number, options: VxlSpringOptions?,
}
export type VxlPhysicsSceneJoint = VxlPhysicsScenePin | VxlPhysicsSceneSpring
export type VxlPhysicsSceneInstance = {world: VxlWorld}
export type VxlPhysicsSceneSnapshot = {
	schema: number,
	options: VxlPhysicsSceneOptions,
	bodies: {{tag: string, options: VxlBodyOptions, velocity: VxlPhysicsSceneVelocity?}},
	joints: {{tag: string, definition: VxlPhysicsSceneJoint}},
}
export type VxlPhysicsScene = {
	new: (options: VxlPhysicsSceneOptions?) -> VxlPhysicsSceneInstance,
	add_body: (scene: VxlPhysicsSceneInstance, tag: string, options: VxlBodyOptions, velocity: VxlPhysicsSceneVelocity?) -> VxlBodyId,
	body: (scene: VxlPhysicsSceneInstance, tag: string) -> VxlBodyId?,
	remove_body: (scene: VxlPhysicsSceneInstance, tag: string) -> boolean,
	add_joint: (scene: VxlPhysicsSceneInstance, tag: string, definition: VxlPhysicsSceneJoint) -> VxlJointId,
	joint: (scene: VxlPhysicsSceneInstance, tag: string) -> VxlJointId?,
	remove_joint: (scene: VxlPhysicsSceneInstance, tag: string) -> boolean,
	capture: (scene: VxlPhysicsSceneInstance) -> VxlPhysicsSceneSnapshot,
	restore: (snapshot: VxlPhysicsSceneSnapshot) -> VxlPhysicsSceneInstance,
}

export type VxlParticle = {x: number, y: number, vx: number, vy: number, life: number, duration: number}
export type VxlParticleBurst = {speed: number, life: number, limit: number?, speed_floor: number?, life_floor: number?}
export type VxlEmission = {
	fan: (center: number, count: number, spacing: number, spawn: (angle: number, index: number) -> ()) -> (),
	ring: (phase: number, count: number, spawn: (angle: number, index: number) -> ()) -> (),
	due: <T>(events: {T}, cursor: number, elapsed: number, time: (event: T) -> number,
		spawn: (event: T) -> (), limit: number?) -> number,
	burst: ((particles: {VxlParticle}, x: number, y: number, count: number, style: VxlParticleBurst,
		random: () -> number, decorate: nil?) -> number)
		& (<P>(particles: {P}, x: number, y: number, count: number, style: VxlParticleBurst,
			random: () -> number, decorate: (particle: VxlParticle) -> P) -> number),
	advance: (particles: {VxlParticle}, dt: number, retention: number?) -> (),
}

export type VxlPerspectiveCameraOptions = {
	x: number, y: number, z: number,
	yaw: number?, pitch: number?, roll: number?,
	viewport_x: number?, viewport_y: number?, width: number, height: number,
	fov_y: number?, near: number?, center_x: number?, center_y: number?,
}

export type VxlPerspectiveCamera = {
	x: number, y: number, z: number,
	right_x: number, right_y: number, right_z: number,
	up_x: number, up_y: number, up_z: number,
	forward_x: number, forward_y: number, forward_z: number,
	viewport_x: number, viewport_y: number, width: number, height: number,
	center_x: number, center_y: number, focal: number, near: number,
	scratch: {number},
}

export type VxlPerspective = {
	camera: (options: VxlPerspectiveCameraOptions, reuse: VxlPerspectiveCamera?) -> VxlPerspectiveCamera,
	to_camera: (view: VxlPerspectiveCamera, x: number, y: number, z: number) -> (number, number, number),
	to_world: (view: VxlPerspectiveCamera, x: number, y: number, z: number) -> (number, number, number),
	project: (view: VxlPerspectiveCamera, x: number, y: number, z: number) -> (number?, number?, number),
	project_camera: (view: VxlPerspectiveCamera, x: number, y: number, z: number) -> (number?, number?, number),
	project_polygon: (view: VxlPerspectiveCamera, vertices: {number}, output: {number}) -> number?,
	clip_segment: (view: VxlPerspectiveCamera, x1: number, y1: number, z1: number,
		x2: number, y2: number, z2: number) -> (number?, number?, number?, number?, number?, number?),
	screen_ray: (view: VxlPerspectiveCamera, x: number, y: number) -> (number, number, number),
}

export type VxlProgressKey = string | number
export type VxlProgressReadCodec = {decode: (payload: string) -> (any, string?)}
export type VxlProgressWriteCodec = {encode: (data: any) -> (string?, string?)}
export type VxlProgressCodec = VxlProgressReadCodec & VxlProgressWriteCodec
export type VxlProgress = {
	read: <T>(defaults: T, codec: VxlProgressReadCodec) -> (T, string?),
	write: (data: any, codec: VxlProgressWriteCodec) -> (boolean, string?),
	json: (schema: number, migrate: ((data: any, oldSchema: number) -> (any, string?))?) -> VxlProgressCodec,
	unlocked: (cleared: {[any]: boolean}, requires: (VxlProgressKey | {VxlProgressKey})?) -> boolean,
	checkpoint: (checkpoints: {[any]: number}, stage: VxlProgressKey, ordinal: number) -> boolean,
	has: (mask: number, index: number) -> boolean,
	collect: (mask: number, index: number) -> (number, boolean),
	count: (mask: number) -> number,
	charge: (value: number, active: boolean, dt: number, seconds: number, decay: number) -> (number, boolean),
}

export type VxlLevelRegionDefinition = {length: number, rise: number?, checkpoint: boolean?}
export type VxlLevelRegion = {index: number, left: number, right: number, start_y: number, end_y: number}
export type VxlLevelRegions = {regions: {VxlLevelRegion}, checkpoints: {VxlLevelRegion}, left: number, right: number}
export type VxlLevelSignalBus = {
	read: (self: VxlLevelSignalBus, channel: string) -> boolean,
	write: (self: VxlLevelSignalBus, channel: string, value: boolean) -> boolean,
	snapshot: (self: VxlLevelSignalBus) -> {[string]: boolean},
}
export type VxlLevelRegionsModule = {
	compile: (definitions: {VxlLevelRegionDefinition}, start_x: number?, start_y: number?) -> VxlLevelRegions,
	locate: (level: VxlLevelRegions, x: number) -> VxlLevelRegion,
	signals: (initial: {[string]: boolean}?) -> VxlLevelSignalBus,
}

export type VxlKitbagItem = {slot: string, [string]: any}
export type VxlKitbagStoredItem = {slot: string, id: number, [string]: any}
export type VxlKitbagState = {
	capacity: number,
	nextId: number,
	items: {VxlKitbagStoredItem},
	loadouts: {{[string]: number}},
}
export type VxlKitbag = {
	new: (capacity: number, actors: number) -> VxlKitbagState,
	add: (bag: VxlKitbagState, item: VxlKitbagItem) -> (VxlKitbagStoredItem?, string?),
	get: (bag: VxlKitbagState, id: number) -> VxlKitbagStoredItem?,
	owner: (bag: VxlKitbagState, id: number) -> number?,
	equipped: (bag: VxlKitbagState, actor: number, slot: string) -> VxlKitbagStoredItem?,
	equip: (bag: VxlKitbagState, actor: number, id: number) -> (boolean, string?),
	unequip: (bag: VxlKitbagState, actor: number, slot: string) -> VxlKitbagStoredItem?,
	remove: (bag: VxlKitbagState, id: number) -> (VxlKitbagStoredItem?, string?),
}

export type VxlRhythmPress = {player: number, action: VxlAction, time: number, position: number?}
export type VxlRhythmStatus = "loading" | "playing" | "paused" | "stopped" | "error"
export type VxlRhythmTiming = {
	available: () -> boolean,
	now: () -> number,
	play: (asset: string, start: number?, gain: number?, paused: boolean?) -> number,
	position: (handle: number) -> (number?, VxlRhythmStatus?, number?, string?),
	position_at: (handle: number, time: number) -> number?,
	pause: (handle: number) -> boolean,
	resume: (handle: number) -> boolean,
	seek: (handle: number, seconds: number) -> boolean,
	stop: (handle: number) -> boolean,
	presses: (handle: number?) -> {VxlRhythmPress},
}

export type VxlBeatmapNote = {t: number, lane: number}
export type VxlBeatmapBeat = {t: number, strength: number}
export type VxlBeatmapSection = {t: number, name: string}
export type VxlBeatmapGrid = {beats: {VxlBeatmapBeat}, sections: {VxlBeatmapSection}}
export type VxlBeatmap = {
	chart: (text: string?, lanes: number, duration: number) -> ({VxlBeatmapNote}?, string?),
	encode: (notes: {VxlBeatmapNote}) -> string,
	grid: (text: string?, duration: number) -> (VxlBeatmapGrid?, string?),
	lower_bound: (rows: {{t: number}} | {VxlBeatmapNote} | {VxlBeatmapBeat} | {VxlBeatmapSection}, time: number) -> number,
	phase: (beats: {VxlBeatmapBeat}, time: number, period: number) -> (number, number, number),
}


export type VxlSpatialCameraBasic = {
	eye: VxlVector3?, forward: VxlVector3?, up: VxlVector3?, right: VxlVector3?,
	near: number?, far: number?, focal: number?, orthographic: number?,
	shift_x: number?, shift_y: number?, screen_space: boolean?,
	light_dir: VxlVector3?, fog_color: VxlColor?, fog_start: number?, fog_end: number?, fog_amount: number?,
}

export type VxlSpatialCameraDynamic = {
	eye: VxlVector3?, forward: VxlVector3?, up: VxlVector3?, right: VxlVector3?,
	near: number?, far: number?, focal: number?, orthographic: number?,
	shift_x: number?, shift_y: number?, screen_space: boolean?,
	light_dir: VxlVector3?, fog_color: VxlColor?, fog_start: number?, fog_end: number?, fog_amount: number?,
	-- Dynamic lighting fields require spatial-render@0.2.
	ambient: number?, lights: {VxlSpatialLight}?, occluders: ({VxlSpatialOccluder} | VxlSpatialOccluders)?,
}

export type VxlSpatialInstanceBasic = {
	color: VxlColor?, light: number?, emissive: number?, transparent: boolean?,
	palette: {VxlMatrix}?, morph: number?,
}

export type VxlSpatialInstanceDual = {
	color: VxlColor?, light: number?, emissive: number?, transparent: boolean?,
	palette: {VxlMatrix}?, dual_palette: VxlDualPalette?, morph: number?,
}

export type VxlSpatialRenderBasic = {
	mesh: (vertices: {number}, indices: {number}?, colors: {VxlColor}?, skin: VxlSpatialSkin?) -> VxlSpatialMesh,
	view: (x: number, y: number, width: number, height: number, camera: VxlSpatialCameraBasic, render: () -> ()) -> (),
	draw: (mesh: VxlSpatialMesh, model: VxlMatrix?, options: VxlSpatialInstanceBasic?) -> (),
	transform: (options: VxlSpatialTransform) -> VxlMatrix,
	transform_2d: () -> (number, number, number, number, number, number),
}

export type VxlSpatialRenderDynamic = {
	mesh: (vertices: {number}, indices: {number}?, colors: {VxlColor}?, skin: VxlSpatialSkin?) -> VxlSpatialMesh,
	view: (x: number, y: number, width: number, height: number, camera: VxlSpatialCameraDynamic, render: () -> ()) -> (),
	draw: (mesh: VxlSpatialMesh, model: VxlMatrix?, options: VxlSpatialInstanceBasic?) -> (),
	transform: (options: VxlSpatialTransform) -> VxlMatrix,
	transform_2d: () -> (number, number, number, number, number, number),
	occluders: (boxes: {VxlSpatialOccluder}) -> VxlSpatialOccluders,
}

export type VxlSpatialRenderDual = {
	mesh: (vertices: {number}, indices: {number}?, colors: {VxlColor}?, skin: VxlSpatialSkin?) -> VxlSpatialMesh,
	view: (x: number, y: number, width: number, height: number, camera: VxlSpatialCameraDynamic, render: () -> ()) -> (),
	draw: (mesh: VxlSpatialMesh, model: VxlMatrix?, options: VxlSpatialInstanceDual?) -> (),
	transform: (options: VxlSpatialTransform) -> VxlMatrix,
	transform_2d: () -> (number, number, number, number, number, number),
	occluders: (boxes: {VxlSpatialOccluder}) -> VxlSpatialOccluders,
	dual_palette: (poses: {VxlSkinPose}) -> VxlDualPalette,
}

export type VxlSpatialMaterialBasicOptions = {
	color: VxlColor?, light: number?, emissive: number?, transparent: boolean?,
}

export type VxlSpatialMaterialBasic = {
	sheet: (width: number, height: number, rgba: buffer, mip_filter: ("linear" | "encoded")?) -> VxlSpatialSheet,
	draw: (sheet: VxlSpatialSheet, model: VxlMatrix?, options: VxlSpatialMaterialBasicOptions?) -> (),
}

export type VxlSpatialCharacterBuilderBasic = {
	polygon: (self: VxlSpatialCharacterBuilderBasic, bone: number, color: VxlColor, points: {number}) -> (),
	box: (self: VxlSpatialCharacterBuilderBasic, bone: number, x: number, y: number, z: number,
		w: number, h: number, d: number, colors: VxlColor | VxlSpatialCharacterBoxColors, bevel: number?) -> (),
	surface: (self: VxlSpatialCharacterBuilderBasic, bone: number, origin: VxlVector3,
		right: VxlVector3, up: VxlVector3) -> VxlSpatialCharacterSurface,
	mesh: (self: VxlSpatialCharacterBuilderBasic) -> VxlSpatialMesh,
}

export type VxlSpatialCharacterBasic = {
	builder: () -> VxlSpatialCharacterBuilderBasic,
	rig: (joints: {VxlSpatialCharacterJoint}) -> VxlSpatialCharacterRig,
}

export type VxlRigBasic = {
	new: (joints: {VxlRigJoint}, layers: {VxlRigLayer}) -> VxlRigModel,
	pose: (model: VxlRigModel) -> VxlRigPose,
	clip: (model: VxlRigModel, frames: {VxlRigKeyframe}, looping: boolean?) -> VxlRigClip,
	sample: (clip: VxlRigClip, time: number, out: VxlRigPose?) -> VxlRigPose,
	draw: (model: VxlRigModel, pose: VxlRigPose, x: number, y: number, facing: number?, scale: number?, context: any?) -> (),
	point: (model: VxlRigModel, pose: VxlRigPose, joint: string, x: number, y: number,
		facing: number?, scale: number?, localX: number?, localY: number?) -> (number, number),
}

export type VxlBodyOptions3dBasic = {
	shape: "box" | "ball" | "capsule",
	mode: VxlBodyMode3D?,
	x: number?, y: number?, z: number?, yaw: number?,
	w: number?, h: number?, d: number?, radius: number?, half_height: number?,
	mass: number?, gravity_scale: number?, damping: number?, angular_damping: number?,
	friction: number?, restitution: number?, ccd: boolean?, sensor: boolean?, lock_rotation: boolean?,
}

export type VxlWorld3dBasic = {
	add: (self: VxlWorld3dBasic, options: VxlBodyOptions3dBasic) -> VxlBodyId,
	step: (self: VxlWorld3dBasic) -> (),
	remove: (self: VxlWorld3dBasic, id: VxlBodyId) -> boolean,
	pose: (self: VxlWorld3dBasic, id: VxlBodyId) -> (number, number, number, number, number, number, number),
	velocity: (self: VxlWorld3dBasic, id: VxlBodyId) -> (number, number, number, number, number, number),
	set_pose: (self: VxlWorld3dBasic, id: VxlBodyId, x: number, y: number, z: number, qx: number?, qy: number?, qz: number?, qw: number?) -> (),
	set_target: (self: VxlWorld3dBasic, id: VxlBodyId, x: number, y: number, z: number, qx: number?, qy: number?, qz: number?, qw: number?) -> (),
	set_velocity: (self: VxlWorld3dBasic, id: VxlBodyId, vx: number, vy: number, vz: number, wx: number?, wy: number?, wz: number?) -> (),
	set_mode: (self: VxlWorld3dBasic, id: VxlBodyId, mode: VxlBodyMode3D) -> (),
	set_sensor: (self: VxlWorld3dBasic, id: VxlBodyId, sensor: boolean) -> (),
	impulse: (self: VxlWorld3dBasic, id: VxlBodyId, ix: number, iy: number, iz: number) -> (),
	impulse_at: (self: VxlWorld3dBasic, id: VxlBodyId, ix: number, iy: number, iz: number, x: number, y: number, z: number) -> (),
	touching: (self: VxlWorld3dBasic, a: VxlBodyId, b: VxlBodyId) -> boolean,
	contact_impulse: (self: VxlWorld3dBasic, a: VxlBodyId, b: VxlBodyId) -> number,
	contacts: (self: VxlWorld3dBasic, output: {VxlContact3D}?) -> {VxlContact3D},
	raycast: (self: VxlWorld3dBasic, ox: number, oy: number, oz: number, dx: number, dy: number, dz: number, maxDistance: number, excludeId: VxlBodyId?) -> VxlRayHit3D?,
	move_character: (self: VxlWorld3dBasic, id: VxlBodyId, dx: number, dy: number, dz: number, options: VxlCharacterOptions3D?) -> (number, number, number, boolean, boolean),
	pin: (self: VxlWorld3dBasic, a: VxlBodyId, b: VxlBodyId, options: VxlPinOptions3D?) -> VxlJointId,
	joint_points: (self: VxlWorld3dBasic, id: VxlJointId) -> (number?, number?, number?, number?, number?, number?),
	remove_joint: (self: VxlWorld3dBasic, id: VxlJointId) -> boolean,
}

export type VxlPhysics3dBasic = {
	world: (gravityX: number?, gravityY: number?, gravityZ: number?, fixedDt: number?) -> VxlWorld3dBasic,
}

export type VxlMusicTrack = {
    id: string, title: string, artist: string, album: string, file: string, format: string,
    size: number, source: string, analysed: boolean, bpm: number?, duration: number?,
}
export type VxlMusicAnalysis = {
    frames: number, sample_rate: number, playable: boolean, duration: number, bpm: number,
    period: number, confidence: number, beats: {number}, strength: {number}, half: {number},
    quarter: {number}, bar: {number}, energy: {number}, low: {number}, high: {number},
    onsets: {number}, onset_strength: {number}, grid: string,
    sections: {{t: number, label: string, energy: number}},
}
export type VxlMusicLibrary = {
    available: () -> boolean, roots: () -> {string}, scan: (refresh: boolean?) -> {VxlMusicTrack},
    analyse: (id: string) -> (string, number, VxlMusicAnalysis?, string?),
    forget: (id: string) -> boolean,
    store: (id: string, key: string, text: string) -> boolean,
    recall: (id: string, key: string) -> string?,
}
export type VxlChartLane = {id: number, level: number?, weight: number?, accent: number?, mirror: number?}
export type VxlChartOptions = {
    lanes: {VxlChartLane}, difficulty: number?, seed: number?, leadIn: number?, tail: number?,
    halves: boolean?, minGap: number?, density: number?, pause: (() -> ())?,
    hold: {lane: number, count: number?, minBeats: number?, maxBeats: number?, prepare: number?}?,
    transition: ((VxlChartLane?, VxlChartLane, number, number) -> number)?,
}
export type VxlChartResult = {
    notes: {{t: number, lane: number, beat: number?, accent: number?}},
    holds: {{t0: number, t1: number, lane: number, pulses: {number}}},
    stats: {notes: number, holds: number, lanes: {number}, perMinute: number}?,
}
export type VxlRhythmChart = {
    generate: (analysis: VxlMusicAnalysis, options: VxlChartOptions) -> VxlChartResult,
    encode: (result: VxlChartResult) -> string,
    decode: (text: string, lanes: number, duration: number, holdLane: number?, period: number) -> (VxlChartResult?, string?),
}

export type VxlBuilderOptions = {
	yield_every: number?, legacy: boolean?, density: ((number, number) -> (number, number))?,
}
export type VxlBuilderSampling = {
	columns: {number}?, rows: {number}?, lock_u: boolean?, lock_v: boolean?, reverse: boolean?,
}
export type VxlBuilderPoint = {number | string}
export type VxlBuilderSurface = (u: number, v: number, i: number, j: number) -> (number, number, number, VxlColor, number?, number?)
export type VxlBuilderSection = (u: number, v: number, i: number, j: number) -> (number, number, VxlColor, number?, number?)
export type VxlSpatialBuilder = {
	p: {number}, i: {number}, c: {VxlColor}, uv: {number}, normals: {number}?,
	joints: {number}?, weights: {number}?, correction: {number}?,
	v: (self: VxlSpatialBuilder, x: number, y: number, z: number, color: VxlColor, u: number?, v: number?) -> number,
	tri: (self: VxlSpatialBuilder, a: number, b: number, c: number) -> (),
	face: (self: VxlSpatialBuilder, color: VxlColor, ...VxlBuilderPoint) -> (),
	grid: (self: VxlSpatialBuilder, cols: number, rows: number, point: VxlBuilderSurface,
		wrapU: boolean?, wrapV: boolean?, sampling: VxlBuilderSampling?) -> (),
	loft: (self: VxlSpatialBuilder, cols: number, sections: {VxlBuilderPoint},
		point: (VxlBuilderPoint, number, number, number) -> (number, number, number, VxlColor, number?, number?),
		wrapU: boolean?, sampling: VxlBuilderSampling?) -> (),
	sweep: (self: VxlSpatialBuilder, cols: number, path: {VxlVector3}, section: VxlBuilderSection,
		guide: VxlVector3?, sampling: VxlBuilderSampling?) -> (),
	pipe: (self: VxlSpatialBuilder, color: VxlColor, path: {VxlVector3}, radius: number | ((number) -> number), cols: number?) -> (),
	turn: (self: VxlSpatialBuilder, color: VxlColor, center: VxlVector3, axis: VxlVector3,
		profile: {VxlBuilderPoint}, cols: number?) -> (),
	oval: (self: VxlSpatialBuilder, color: VxlColor, x: number, y: number, z: number,
		rx: number, ry: number, rz: number, cols: number?, power: number?) -> (),
	disc: (self: VxlSpatialBuilder, color: VxlColor, center: VxlVector3, axis: VxlVector3,
		radius: number, height: number, cols: number?) -> (),
	ring: (self: VxlSpatialBuilder, color: VxlColor, center: VxlVector3, axis: VxlVector3,
		radius: number, thickness: number, cols: number?, rows: number?) -> (),
	rod: (self: VxlSpatialBuilder, color: VxlColor, p: VxlVector3, q: VxlVector3,
		radius: number, cols: number?, endRadius: number?) -> (),
	correct: (self: VxlSpatialBuilder, x: number, y: number, z: number) -> (),
	finish: ((self: VxlSpatialBuilder, surface: nil?, flat: boolean?) -> (VxlSpatialMesh, number, number))
		& ((self: VxlSpatialBuilder, surface: VxlLayeredMaterial | VxlSpatialSheet, flat: boolean?) -> (VxlSpatialSheet, number, number)),
}
export type VxlSpatialBuilderModule = {
	X: VxlVector3, Y: VxlVector3, Z: VxlVector3, source: string,
	new: (options: VxlBuilderOptions?) -> VxlSpatialBuilder,
	curve: (segments: number, point: (number) -> (number, number, number)) -> {VxlVector3},
	bezier: (a: VxlVector3, b: VxlVector3, c: VxlVector3, d: VxlVector3, segments: number?) -> {VxlVector3},
	mix: (a: string, b: string, t: number) -> string,
	power: (value: number, exponent: number) -> number,
	weight: (builder: VxlSpatialBuilder, t: number, segments: number) -> (),
}

export type VxlSurfaceCurve = (number) -> (number, number, number)
export type VxlSurfacePaint = VxlColor | ((number, number, number, number) -> (VxlColor, number?, number?))
export type VxlSurfaceCurveOptions = {tolerance: number, marks: {number}?, max_depth: number?}
export type VxlSurfaceCurveReport = {
	segments: number, parameters: {number}, max_error: number, worst_t: number, limited: boolean,
}
export type VxlSurfaceEdges = {
	bottom: VxlSurfaceCurve, top: VxlSurfaceCurve, left: VxlSurfaceCurve, right: VxlSurfaceCurve,
}
export type VxlSurfacePatchOptions = {
	tolerance: number, u_marks: {number}?, v_marks: {number}?, max_depth: number?,
	lock_u: boolean?, lock_v: boolean?, reverse: boolean?,
}
export type VxlSurfacePatchReport = {
	us: {number}, vs: {number}, max_error: number, worst_u: number, worst_v: number, limited: boolean,
}
export type VxlSurfaceRailOptions = {
	guide: VxlVector3?, closed: boolean?, split: boolean?, reverse: boolean?,
	mitre: boolean?, mitre_limit: number?, u_period: number?, v_period: number?,
}
export type VxlSurfaceRing = {points: {VxlVector3}, marks: {number}?}
export type VxlSurfaceLoftOptions = {align: boolean?, split: boolean?, reverse: boolean?, u_period: number?}
export type VxlSurfaceGridReport = {columns: number, rows: number, seam_u: {number}, seam_v: {number}}
export type VxlSurfaceRailReport = VxlSurfaceGridReport & {length: number, correction: number}
export type VxlSurfaceBuilder = VxlSpatialBuilder & {
	topology: {number}, regions: {{name: string, first: number, count: number}},
	anchors: {[string]: number}, boundaries: {[string]: {kind: string, indices: {number}}},
	protected: {[number]: boolean},
	beginRegion: (self: VxlSurfaceBuilder, name: string) -> (),
	endRegion: (self: VxlSurfaceBuilder) -> (),
	anchor: (self: VxlSurfaceBuilder, name: string, index: number) -> (),
	boundary: (self: VxlSurfaceBuilder, name: string, indices: {number}, kind: string?) -> (),
	split: (self: VxlSurfaceBuilder, index: number, u: number, v: number) -> number,
	shade: (self: VxlSurfaceBuilder) -> {number},
	fan: (self: VxlSurfaceBuilder, hub: number, ring: {number}, reverse: boolean?) -> (),
	rail: (self: VxlSurfaceBuilder, cols: number, path: {VxlVector3}, section: VxlBuilderSection,
		options: VxlSurfaceRailOptions?) -> VxlSurfaceRailReport,
	matched: (self: VxlSurfaceBuilder, sections: {VxlSurfaceRing}, color: VxlSurfacePaint,
		options: VxlSurfaceLoftOptions?) -> VxlSurfaceGridReport,
	patch: (self: VxlSurfaceBuilder, edges: VxlSurfaceEdges, color: VxlSurfacePaint,
		options: VxlSurfacePatchOptions) -> VxlSurfacePatchReport,
}
export type VxlSpatialSurface = {
	X: VxlVector3, Y: VxlVector3, Z: VxlVector3, source: string, sources: {string},
	new: (options: VxlBuilderOptions?) -> VxlSurfaceBuilder,
	curve: (segments: number, point: VxlSurfaceCurve) -> {VxlVector3},
	bezier: (a: VxlVector3, b: VxlVector3, c: VxlVector3, d: VxlVector3, segments: number?) -> {VxlVector3},
	mix: (a: string, b: string, t: number) -> string,
	power: (value: number, exponent: number) -> number,
	weight: (builder: VxlSpatialBuilder, t: number, segments: number) -> (),
	segments: (radius: number, tolerance: number) -> number,
	adaptive: (point: VxlSurfaceCurve, options: VxlSurfaceCurveOptions) -> ({VxlVector3}, VxlSurfaceCurveReport),
}
export type VxlBoundaryMap = {[string]: {kind: string, indices: {number}}}
export type VxlMeshData = {
    boundaries: VxlBoundaryMap?,
    p: {number}, i: {number}, c: {string}?, normals: {number}?, uv: {number}?, smooth: boolean?,
    joints: {number}?, weights: {number}?, correction: {number}?, samples: number?,
    topology: {number}?, regions: {{name: string, first: number, count: number, contour: number?}}?,
    anchors: {[string]: number}?,
}
export type VxlConstructionInput = VxlMeshData | VxlSpatialDrawable | VxlSpatialBuilder | VxlSurfaceBuilder
export type VxlMeshCheck = {
    boundaries: VxlBoundaryMap?,
    model: VxlSpatialModel?, palette: {VxlMatrix}?, dual_palette: VxlDualPalette?, pose: string?, morph: number?,
    solid: boolean?, intersections: boolean?, tolerance: number?, check_uv: boolean?, budget: number?,
    regions: {{name: string, first: number, count: number}}?, anchors: {[string]: number}?, topology: {number}?,
}
export type VxlMeshAudit = {
    boundaries: {[string]: {kind: string, vertices: number, length: number, start: VxlVector3, ["end"]: VxlVector3}},
    ok: boolean, verified: boolean, vertices: number, triangles: number, logical_vertices: number, pose: string,
    retained_bytes: number, bounds: {VxlVector3}, area: number, signed_volume: number, components: number,
    edges: number, euler: number, boundary_edges: number, nonmanifold_edges: number, nonmanifold_vertices: number,
    winding_errors: number, degenerate: number, duplicates: number, seam_gaps: number, max_seam_gap: number,
    quantized_collapses: number, motion_splits: number, flipped: number, self_intersections: number?, pairs: number,
    has_uv: boolean, uv_degenerate: number, uv_mirrored: number, tolerance: number,
    regions: {[string]: number}, anchors: {[string]: VxlVector3},
    issues: {{code: string, triangle: number, other: number?, region: string, point: VxlVector3, value: number}},
}
export type VxlClearanceReport = {
    ok: boolean, verified: boolean, reason: string?, distance: number, gap: number, kind: string, pairs: number,
    point_a: VxlVector3, point_b: VxlVector3, triangle_a: number, triangle_b: number, region_a: string,
    region_b: string, pose_a: string, pose_b: string, tolerance: number,
}
export type VxlFibreOptions = VxlSpatialInstanceOptions & {
    time: number?, density: number?, rim: number?, erosion: number?,
    scale: number?, flow: number?, grain: number?, warp: number?,
}
export type VxlOpticalView = {
    reflectionRays: number?, interfaces: number?, bounceRays: number?, rayShadows: boolean?,
    rayDistance: number?, ior: number?, absorption: {number}?,
    quality: number?, contact: number?, bounce: number?, density: number?, exposure: number?,
    origin: {number}?, minimum: {number}?, maximum: {number}?, yaw: number?,
    key: {number}?, lamp: number?, keySize: {number}?, softness: number?,
    shaft: {number}?, aperture: {number}?, shaftColor: string?, strength: number?,
}
export type VxlOpticalFinish = VxlSpatialInstanceOptions & {finish: "metal" | "brushed" | "glass" | "velvet" | "glaze" | "timber" | "hide" | "iron"}
export type VxlSessionLink = {
    step: () -> (string, number, number, {{seat:number, data:string}}, string?),
    send: (seat: number, data: string) -> boolean,
}
export type VxlViewCapture = {
    request: (id:number, x:number, y:number, width:number, height:number) -> boolean,
    poll: () -> (number?, string?),
    rgba: (frame:string) -> buffer,
}
export type VxlSpatialOptics = {
    bounce: (source: VxlIrradianceGrid, geometry: VxlSpatialOccluders, amount: number) -> VxlIrradianceGrid,
    setup: (settings: VxlOpticalView) -> (),
    draw: (surface: VxlSpatialSheet | VxlSpatialMesh, model: VxlSpatialModel?, settings: VxlOpticalFinish) -> (),
}
export type VxlFilmView = { planes: {{number}}, wetness: number?, time: number?, background: string? }
export type VxlFilmOptions = VxlSpatialInstanceOptions & {plane: number?, finish: ("porous" | "glass" | "water")?}
export type VxlSpatialFilm = {
    setup: (settings: VxlFilmView) -> (),
    source: (mesh: VxlSpatialMesh, model: VxlSpatialModel?, settings: VxlSpatialInstanceOptions?) -> (),
    draw: (sheet: VxlSpatialSheet, model: VxlSpatialModel?, settings: VxlFilmOptions) -> (),
}
export type VxlSpatialInk = {
    draw: (mesh: VxlSpatialMesh, model: VxlSpatialModel?, settings: VxlFibreOptions?) -> (),
}
export type VxlSpatialFibre = {
    draw: (mesh: VxlSpatialMesh, model: VxlSpatialModel?, settings: VxlFibreOptions?) -> (),
}
export type VxlSpatialConstruction = {
    extrude: (options: {contours: {{number}}, z0: number?, z1: number?, bevel: number?, segments: number?,
        smooth_angle: number?, color: string?, colors: {[string]: string}?, uv_scale: number?,
        pockets: {{contour: {number}, depth: number}}?}) -> VxlMeshData,
    inset: (contours: {{number}}, width: number) -> {{number}},
    field: (options: {lobes: {{number}}, step: number?, blend: number?, color: string?}) -> VxlMeshData,
    mesh: (data: VxlMeshData | VxlSurfaceBuilder) -> VxlSpatialMesh,
    mapping: (mesh: VxlSpatialDrawable) -> {number},
    inspect: (input: VxlConstructionInput, options: VxlMeshCheck?) -> VxlMeshAudit,
    clearance: (a: VxlConstructionInput, b: VxlConstructionInput,
        options: {a: VxlMeshCheck?, b: VxlMeshCheck?, gap: number?, tolerance: number?, solid: boolean?, budget: number?}?) -> VxlClearanceReport,
}

export type VxlMotionPose = {[string | number]: number}
export type VxlMotionCurve = "linear" | "step" | "smooth" | "in" | "out" | "angle" | "shape" | "hermite"
export type VxlMotionTrackOptions = {
    names: {string}?, mode: VxlMotionCurve?, modes: {VxlMotionCurve}?, slopes: {{number}}?,
}
export type VxlMotionTrack = {
    sample: (self: VxlMotionTrack, time: number, out: VxlMotionPose?) -> VxlMotionPose,
}
export type VxlMotionLayerOptions = {
    mask: VxlMotionPose?, reference: VxlMotionPose?, angles: {[string | number]: boolean}?,
    scales: {[string | number]: boolean}?,
}
export type VxlMotionTransition = {
    pose: VxlMotionPose, age: number, duration: number,
    start: (self: VxlMotionTransition, target: VxlMotionPose, duration: number, options: VxlMotionLayerOptions?) -> VxlMotionPose,
    advance: (self: VxlMotionTransition, dt: number, target: VxlMotionPose?) -> VxlMotionPose,
}
export type VxlMotionClockOptions = {
    loop: boolean?, clip: string?, actor: string?, generation: number?, rate: number?, paused: boolean?,
    limit: number?, includeZero: boolean?,
}
export type VxlMotionCue = {any}
export type VxlMotionEvent = {
    actor: string, generation: number, clip: string, tick: number, substep: number, fraction: number,
    loop: number, sequence: number, ordinal: number, time: number, elapsed: number,
    name: string, gain: number, fx: string?, payload: any,
}
export type VxlMotionClock = {
    time: number, elapsed: number, rate: number, paused: boolean, events: {VxlMotionEvent}, duration: number,
    advance: (self: VxlMotionClock, dt: number, tick: number?, substep: number?) -> {VxlMotionEvent},
    step: (self: VxlMotionClock, tick: number?, substep: number?) -> {VxlMotionEvent},
    seek: (self: VxlMotionClock, elapsed: number) -> number,
    hitstop: (self: VxlMotionClock, steps: number) -> (),
    sample: (self: VxlMotionClock, alpha: number) -> number,
    read: (self: VxlMotionClock, consumer: string, emit: (VxlMotionEvent) -> ()) -> number,
}
export type VxlMotionBank = {
    prepare: () -> (), path: (name: string) -> string,
    play: (name: string, gain: number?, pan: number?, loop: boolean?, beat: number?) -> number,
    dispatch: (event: VxlMotionEvent, pan: number?) -> number,
}
export type VxlMotionScoreData = {
    hz: number, ticks: number, events: {any},
}
export type VxlMotionScore = {
    add: (self: VxlMotionScore, event: VxlMotionEvent, path: string, pan: number?, gain: number?, loop: boolean?) -> number,
    stop: (self: VxlMotionScore, tick: number, id: number, substep: number?) -> (),
    export: (self: VxlMotionScore, ticks: number) -> VxlMotionScoreData,
}
export type VxlMotion = {
    track: (rows: {{number}}, options: VxlMotionTrackOptions?) -> VxlMotionTrack,
    curve: (time: number, rows: {{number}}) -> ...number,
    ease: (time: number, first: number, last: number) -> number,
    hold: (time: number, start: number, up: number, down: number, finish: number) -> number,
    arc: (time: number, first: number, last: number) -> number,
    ring: (time: number, start: number, cycle: number, decay: number) -> number,
    phase: (current: number, distance: number, stride: number, offset: number?) -> number,
    spring: (state: {x: number, v: number}, goal: number, omega: number, damping: number, dt: number) -> number,
    layer: (base: VxlMotionPose, overlay: VxlMotionPose, weight: number, options: VxlMotionLayerOptions?, out: VxlMotionPose?) -> VxlMotionPose,
    slerp: (a: {number}, b: {number}, weight: number) -> {number},
    transition: (initial: VxlMotionPose) -> VxlMotionTransition,
    clock: (duration: number, cues: {VxlMotionCue}?, options: VxlMotionClockOptions?) -> VxlMotionClock,
    merge: (batches: {{VxlMotionEvent}}) -> {VxlMotionEvent},
    catalog: (kit: any) -> any,
    bank: (prefixOrMap: string | {[string]: string}, moves: {any}?, runtime: VxlRuntime?) -> VxlMotionBank,
    score: (hz: number, capacity: number?) -> VxlMotionScore,
}

export type VxlArticulationFrameReport = {determinant: number, orthogonality: number, scale_error: number, rigid: boolean}
export type VxlArticulationLimb = {
	pole: VxlVector3?, axis: VxlVector3?, bend: number?, min_angle: number?, max_angle: number?,
	min_reach: number?, max_reach: number?, extension: number?,
}
export type VxlArticulationReach = {
	distance: number, reach: number, residual: number, flexion: number, stretch: number,
	limited: boolean, axis_fallback: boolean, pole_fallback: boolean,
}
export type VxlArticulationChain = {
	iterations: number?, tolerance: number?, pole: VxlVector3?,
	limits: {[number]: {min_angle: number?, max_angle: number?, hinge: VxlVector3?}}?,
}
export type VxlArticulationResult = {iterations: number, residual: number, converged: boolean, max_link_error: number}
export type VxlArticulationLimits = {swing: number?, twist_min: number?, twist_max: number?}
export type VxlArticulationRotation = {swing: number, twist: number, limited: boolean, singular: boolean}
export type VxlArticulationFrames = {
	guide: VxlVector3?, roll: ((number) -> number)?, tangents: {VxlVector3}?, resolution: number?,
}
export type VxlArticulationStats = {length: number, fallback: boolean}
export type VxlArticulationSegment = {joint: number, a: VxlVector3, b: VxlVector3, radius: number}
export type VxlArticulationLock = {generation: number, offset: VxlVector3}
export type VxlArticulationContact = {gap: number, slip: number, distance: number}
export type VxlArticulation = {
	source: string,
	transform: (model: VxlSpatialModel?) -> VxlMatrix,
	zyx: (x: number, y: number, z: number, roll: number?, yaw: number?, pitch: number?, sx: number?, sy: number?, sz: number?) -> VxlMatrix,
	compose: (parent: VxlMatrix, localFrame: VxlMatrix) -> VxlMatrix,
	point: (m: VxlMatrix, x: number, y: number, z: number) -> VxlVector3,
	vector: (m: VxlMatrix, x: number, y: number, z: number) -> VxlVector3,
	inverse: (m: VxlMatrix) -> VxlMatrix,
	inverse_bind: (rest: {VxlMatrix}) -> {VxlMatrix},
	palette: (inverseBind: {VxlMatrix}, posed: {VxlMatrix}, out: {VxlMatrix}?) -> {VxlMatrix},
	inspect: (m: VxlMatrix) -> VxlArticulationFrameReport,
	two_link: (root: VxlVector3, target: VxlVector3, a: number, b: number, options: VxlArticulationLimb?) -> (VxlVector3, VxlVector3, VxlArticulationReach),
	chain: (points: {VxlVector3}, target: VxlVector3, options: VxlArticulationChain?) -> ({VxlVector3}, VxlArticulationResult),
	limit_rotation: (q: {number}, axis: VxlVector3, options: VxlArticulationLimits) -> ({number}, VxlArticulationRotation),
	frames: (points: {VxlVector3}, options: VxlArticulationFrames?) -> ({VxlMatrix}, VxlArticulationStats),
	spline: (points: {VxlVector3}, intervals: number, options: VxlArticulationFrames?) -> ({VxlMatrix}, VxlArticulationStats),
	flow: (intervals: number, path: (number) -> (number, number, number), side: number?) -> {VxlMatrix},
	weights: (p: VxlVector3, segments: {VxlArticulationSegment}, override: {[number]: number}?) -> ({number}, {number}, number),
	pin: (support: VxlMatrix, world: VxlVector3, generation: number) -> VxlArticulationLock,
	follow: (lock: VxlArticulationLock, support: VxlMatrix?, generation: number) -> (VxlVector3?, string?),
	plant: (lock: VxlArticulationLock?, desired: VxlVector3, weight: number, support: VxlMatrix?, generation: number, breakDistance: number?) -> (VxlVector3, VxlArticulationLock?, string),
	contact: (target: VxlVector3, actual: VxlVector3, normal: VxlVector3) -> VxlArticulationContact,
}

-- visual-effects@0.1. Frame marks are borrowed until reset. All time arguments are seconds except pool ticks.
export type VxlFxCurve = number | {{number}}
export type VxlFxTint = string | {{number | string}}
export type VxlFxDefinition = {duration: number, cost: number, _effect_definition: never}
export type VxlFxLayer = {
    kind: ("sparks" | "smoke" | "dust" | "fire" | "embers" | "debris" | "flash" | "shockwave" | "ring" | "beam" | "arc" | "sprite" | "mesh" | "particle" | "light")?,
    effect: VxlFxDefinition?, delay: number?, count: number?, segments: number?, interval: number?, life: number?,
    socket: string?, follow: boolean?, horizontal: boolean?, offset: {number}?, velocity: {number}?, acceleration: {number}?,
    speed: number?, spread: number?, angle: number?, depth: number?, length: number?, spin: number?,
    color: VxlFxTint?, size: VxlFxCurve?, scale: VxlFxCurve?, alpha: VxlFxCurve?, emissive: VxlFxCurve?,
    light: VxlFxCurve?, rotation: VxlFxCurve?, morph: VxlFxCurve?, roughness: VxlFxCurve?, specular: VxlFxCurve?,
    intensity: VxlFxCurve?, sprite: VxlArtImage?, mesh: VxlSpatialDrawable?,
}
export type VxlFxContext = {
    seed: number?, origin: {number}?, current: {number}?, target: {number}?, at: ((socket: string, relativeTime: number) -> {number}?)?,
}
export type VxlFxMark = {
    shape: string, x: number, y: number, z: number, x2: number?, y2: number?, z2: number?, size: number, rotation: number,
    alpha: number, color: string, model: VxlMatrix, style: VxlSpatialInstanceOptions, mesh: VxlSpatialDrawable?, sprite: VxlArtImage?,
}
export type VxlFxView = {
    forward: VxlVector3?, up: VxlVector3?, limit: number?, area: number?, visible: ((VxlFxMark) -> boolean)?,
    paint: ((VxlFxMark) -> boolean)?, measure: ((VxlFxMark) -> number)?,
}
export type VxlFxGeometry = {disc: VxlSpatialMesh, ring: VxlSpatialMesh, chip: VxlSpatialMesh, ribbon: VxlSpatialMesh}
export type VxlFxFrame = {
    count: number, peak: number, dropped: number, droppedLights: number, overflow: number, work: number, translucent: number,
    lights: {VxlSpatialLight}, reset: (self: VxlFxFrame) -> (),
    sample: (self: VxlFxFrame, definition: VxlFxDefinition, age: number, context: VxlFxContext?) -> (),
    mesh: (self: VxlFxFrame, geometry: VxlSpatialDrawable, model: VxlMatrix, color: string, alpha: number, style: VxlSpatialMaterialOptions?) -> boolean,
    light: (self: VxlFxFrame, position: {number}, color: string, intensity: number, range: number) -> boolean,
    trail: (self: VxlFxFrame, points: {{number} | false}, width: number, color: string, alpha: number?) -> (),
    echo: (self: VxlFxFrame, mesh: VxlSpatialDrawable, models: {VxlMatrix | false}, color: string, alpha: number, style: VxlSpatialMaterialOptions?) -> (),
    each: (self: VxlFxFrame, visit: (VxlFxMark) -> ()) -> (),
    draw2d: (self: VxlFxFrame, view: VxlFxView?) -> (number, number, number),
    draw3d: (self: VxlFxFrame, spatial: VxlSpatialRenderUnifiedBase, geometry: VxlFxGeometry?, camera: VxlFxView?) -> (number, number, number),
}
export type VxlFxParticle = {origin: {number}?, velocity: {number}?, acceleration: {number}?, life: number?, color: string?, size: number?, spin: number?, mesh: VxlSpatialDrawable?}
export type VxlFxSnapshot = {_fx_snapshot: never}
export type VxlFxPool = {
    count: number, peak: number, dropped: number, tick: number,
    spawn: (self: VxlFxPool, particle: VxlFxParticle) -> boolean,
    step: (self: VxlFxPool, ticks: number) -> (),
    sample: (self: VxlFxPool, frame: VxlFxFrame, fraction: number?) -> (),
    snapshot: (self: VxlFxPool) -> VxlFxSnapshot,
    restore: (self: VxlFxPool, snapshot: VxlFxSnapshot) -> (),
}
export type VxlVisualEffects = {
    define: (layers: {VxlFxLayer}) -> VxlFxDefinition,
    frame: (budget: {limit: number?, transparent: number?, lights: number?, work: number?}?) -> VxlFxFrame,
    pool: (options: {limit: number?, hz: number?, floor: number?, bounce: number?}?) -> VxlFxPool,
    geometry: (spatial: VxlSpatialRenderUnifiedBase) -> VxlFxGeometry,
    random: (seed: number, index: number, channel: number?) -> number,
}

export type VxlEffectBatch = {
    prepare: (self: VxlEffectBatch, frame: VxlFxFrame) -> number,
    draw: (self: VxlEffectBatch) -> number,
}
export type VxlEffectBatchModule = {new: (capacity: number) -> VxlEffectBatch}
export type VxlPosePart = VxlMeshCheck & {
    revision: number, visible: boolean, rgba: {number}, light: number, emissive: number,
    roughness: number, specular: number, transparent: boolean,
}
export type VxlSurfaceSocket = {
    vertex: number?, triangle: number?, weights: {number}?, revision: number?,
}
export type VxlPoseSnapshot = {
    read: (actor: VxlAssemblyActor, request: {
        nodes: {number}?, parts: {number}?, points: {VxlSurfaceSocket & {part: number}}?,
    }) -> {root: VxlMatrix, generation: number, nodes: {VxlMatrix}, parts: {VxlPosePart}, points: {VxlVector3}},
}
export type VxlSocketMap = {[string]: VxlVector3}
export type VxlResolvedPose = {
    root: VxlMatrix, generation: number, nodes: {[string]: VxlMatrix}, parts: {[string]: VxlPosePart}, points: VxlSocketMap,
}
export type VxlRigRequest = {
    nodes: {string}?, parts: {string}?,
    sockets: {[string]: (VxlSurfaceSocket & {part: string}) | {node: string, offset: VxlVector3?}}?,
}
export type VxlRigActor = {
    raw: VxlAssemblyActor, template: VxlRigTemplate,
    prepare: (self: VxlRigActor, root: VxlSpatialModel?, locals: {[string]: VxlSpatialModel}?,
        skins: {[number]: VxlDualPalette | {VxlMatrix}}?, styles: {[number | string]: VxlAssemblyMaterial}?) -> (),
    draw: (self: VxlRigActor) -> number, stats: (self: VxlRigActor) -> VxlAssemblyStats,
}
export type VxlRigTemplate = {
    nodes: {[string]: number}, parts: {[string]: number}, materials: {[string]: number},
    locals: (self: VxlRigTemplate, rows: {[string]: any}) -> {[number]: any},
    request: (self: VxlRigTemplate, spec: VxlRigRequest) -> (VxlRigActor, VxlSocketMap?) -> VxlResolvedPose,
    instance: (self: VxlRigTemplate, measure: boolean?) -> VxlRigActor,
}
export type VxlRigStudyActor = {
    prepare: (self: VxlRigStudyActor, pose: any, root: VxlSpatialModel?) -> VxlSocketMap,
    snapshot: (self: VxlRigStudyActor) -> VxlResolvedPose, draw: (self: VxlRigStudyActor) -> number,
    raw: VxlAssemblyActor, stats: (self: VxlRigStudyActor) -> VxlAssemblyStats,
}
export type VxlSocketHistory = {
    size: number, clear: (self: VxlSocketHistory) -> (),
    push: (self: VxlSocketHistory, time: number, points: VxlSocketMap, cut: boolean?) -> (),
    at: (self: VxlSocketHistory, name: string, time: number) -> VxlVector3?,
}
export type VxlSocketCache = {
    size: number, clear: (self: VxlSocketCache) -> (),
    get: (self: VxlSocketCache, revision: any, time: number, sample: (any, number) -> VxlSocketMap) -> VxlSocketMap,
}
export type VxlGraphBuilder = {
    inputs: {any}, math: {[string]: any}, gt: (any, any) -> any, ge: (any, any) -> any,
    choose: (any, any, any) -> any, transform: ({[string]: any}) -> {any}, compose: ({any}, {any}) -> {any},
    compile: ({locals: {[number]: {any}}?, palette: {{any}}?, anchors: {[string]: {any}}?}) -> VxlPoseProgram,
}
export type VxlPoseKit = {
    graph: (width: number) -> VxlGraphBuilder,
    layout: (fields: {string | {name: string, width: number?, default: (number | {number})?}}) -> {
        count: number, graph: VxlGraphBuilder, inputs: {[string]: any}, slots: {[string]: number},
        pack: ({[string]: number | {number}}, {number}?) -> {number},
    },
    new: (definition: {nodes: {{name: string, parent: string?, model: VxlSpatialModel?}},
        parts: {{name: string, node: string, geometry: VxlSpatialDrawable, material: (number | string)?, skin: number?}},
        materials: {VxlAssemblyMaterial & {name: string?}}}) -> VxlRigTemplate,
    study: (spec: {id: string, size: VxlVector3, materials: {VxlAssemblyMaterial}, inputs: {string},
        attach: {(any) -> ()}, build: (any, string) -> VxlSpatialMesh, solve: (any) -> (any, any, VxlSocketMap, any),
        request: VxlRigRequest?, revision: number?, params: ((string) -> string)?,
        finish: ((VxlSpatialMesh, any, any) -> VxlSpatialDrawable)?, inspect: ((VxlSpatialMesh, string, any, number) -> number?)?})
        -> {id: string, size: VxlVector3, warm: () -> boolean, metrics: () -> {[string]: number}, new: () -> VxlRigStudyActor},
    history: (capacity: number) -> VxlSocketHistory, cache: (capacity: number) -> VxlSocketCache,
    checkedClearance: (report: VxlClearanceReport, minimum: number) -> number,
}
