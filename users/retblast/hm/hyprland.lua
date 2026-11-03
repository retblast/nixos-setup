-- Hyprland configuration, Lua format (0.57 removes the hyprlang .conf
-- format). Hand-written body, injected by home-manager's extraConfig.
-- The dynamic border palette is applied at runtime by the shell's
-- palette reader via hyprctl eval (hyprctl keyword is refused under
-- the 0.57 Lua config).

-- Laptop panel: 133% — the same fraction GNOME applies on this
-- machine (monitors.xml stores its float32 rounding: 1.3333333730697632).
--
-- The panel has no fixed position: the automatic layout puts it to the
-- right of the screens that are placed explicitly, so it follows the
-- external screen wherever that one stands. Alone, it sits at the
-- origin.
hl.monitor({
	output = "eDP-1",
	scale = 4/3,
})

-- External screen, matched by EDID instead of port: vendor code "CRT"
-- (unregistered in the PNP table, so it stays literal) + product name
-- "HDMI" from the EDID 0xFC descriptor. Port-independent; a different
-- screen with a different EDID falls through to the catch-all below.
--
-- It is the left screen and the main display. The position is explicit
-- and the offset is written with an "x" between the coordinates — the
-- parser only accepts that separator.
hl.monitor({
	output = "desc:CRT HDMI",
	scale = 5/3,
	position = "0x0",
})

-- Catch-all: any other screen (projectors, new docks) at 100%.
hl.monitor({
	output = "",
	scale = 1,
})

-- The external screen is the main display when it is connected: it
-- takes the focus, so the keyboard and the new workspaces follow it.
-- The screen is found by its EDID description, so the port does not
-- matter.
hl.on("monitor.added", function(mon)
	if mon.description == "CRT HDMI" then
		hl.dispatch(hl.dsp.focus({ monitor = mon.name }))
	end
end)

hl.config({
    xwayland = {
        force_zero_scaling = true
    },

	input = {
		-- es is the boot default; SUPER+K and the bar's layout widget
		-- toggle es <-> us at runtime through hl.config (see below).
		kb_layout = "es",
		follow_mouse = 1,
		touchpad = {
			natural_scroll = true,
			tap_to_click = true,
		},
	},

	cursor = {
		no_hardware_cursors = true,
	},

	general = {
		gaps_in = 4,
		gaps_out = 8,
		border_size = 2,
		col = {
			active_border = "rgba(3584e4b2)",
			inactive_border = "rgba(1d1d20aa)",
		},
		layout = "dwindle",
	},

	decoration = {
		rounding = 8,
		blur = {
			enabled = true,
			size = 6,
			passes = 2,
		},
	},

	misc = {
		disable_hyprland_logo = true,
		force_default_wallpaper = 0,
	},

	-- Hyprland 0.56 does not write its own log to the file by default:
	-- debug.disable_logs is true out of the box, so the logger drops
	-- every message the compositor itself produces. The input backend
	-- writes through a separate connection, so its lines still arrive
	-- and the file looks alive, but the compositor is silent.
	--
	-- The workspace reaping diagnostics are debug messages, so they
	-- never reached the file and the reaping could not be checked.
	-- Logging is turned on here, with the timestamps, so the order of
	-- the events can be read back.
	debug = {
		disable_logs = false,
		disable_time = false,
	},
})

hl.curve("smooth", { type = "bezier", points = { { 0.25, 0.9 }, { 0.1, 1.0 } } })
hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "smooth" })
hl.animation({ leaf = "fade", enabled = true, speed = 4, bezier = "smooth" })
-- The workspace switch moves two things at once: the windows of the
-- workspace change their monitor ("windows", and "windowsMove" inherits
-- from it) and the workspace itself moves its render offset
-- ("workspaces", and "workspacesIn" inherits from it). Both curves are
-- added together, so they have to be the same: with different speeds
-- the band wobbles on the way to its place.
hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "smooth" })

-- Session start: publish env to systemd/D-Bus, then regenerate the
-- wallpaper palette (the daemon needs a moment to restore the image).
hl.on("hyprland.start", function()
	hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP XDG_SESSION_TYPE")
	hl.exec_cmd("fish -c 'sleep 4; and update-palette'")
end)

local term = "ptyxis"

-- Apps and session
hl.bind("SUPER + Return", hl.dsp.exec_cmd(term))
hl.bind("F12", hl.dsp.exec_cmd(term))
hl.bind("CTRL + ALT + ntilde", hl.dsp.exec_cmd("env TERM=xterm-256color fish -c dmmm-mouse-fix"))
hl.bind("SUPER + E", hl.dsp.exec_cmd("nautilus"))
hl.bind("SUPER + D", hl.dsp.exec_cmd("fuzzel"))
hl.bind("SUPER + V", hl.dsp.exec_cmd("clipboard-pick"))
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("quickshell -c shell ipc call overview toggle"))
hl.bind("SUPER + S", hl.dsp.exec_cmd("quickshell -c shell ipc call quicksettings toggle"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("quickshell -c shell ipc call notifcenter toggle"))
hl.bind("SUPER + SHIFT + F", hl.dsp.exec_cmd("float-workspace"))
hl.bind("SUPER + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind("SUPER + M", hl.dsp.exit())

-- Window management
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + F", hl.dsp.window.fullscreen())
hl.bind("SUPER + Space", hl.dsp.window.float({ action = "toggle" }))

-- Keyboard layouts follow the keyboard that is used.
--
-- The internal laptop keyboard goes through keyd: the rightalt trick
-- needs the key events to be remapped, and keyd grabs the device and
-- re-emits them on a virtual keyboard. That virtual keyboard has no
-- layout of its own, so it uses the global one.
--
-- The external keyboard is not grabbed by keyd, so it stays a device
-- of its own. The compositor keeps one xkb state per keyboard and
-- applies the layout of that device to it, so the external keyboard
-- types in its own layout while the internal one keeps the global
-- layout. The device rule below names the external keyboard: the
-- kernel reports it as "DaKai Keyboard", and the rule matches the
-- name with dashes instead of spaces.
local EXTERNAL_KEYBOARD = "DaKai-Keyboard"

hl.device({
	name = EXTERNAL_KEYBOARD,
	kb_layout = "us",
})

-- Keyboard layout toggle (es <-> us). hl.config called from a bind
-- closure is a dynamic parse (isDynamicParse = not parsing config), so
-- the input:kb_layout refresh bit schedules setKeyboardLayout and the
-- keyboards reconfigure live. Runtime flips do not persist: a reload
-- or relog returns to the es boot default above.
local function currentLayout()
	local v = hl.get_config("input:kb_layout")
	if type(v) == "string" and #v > 0 then
		return v
	end
	return "es"
end

local function toggleLayout()
	local next = currentLayout() == "us" and "es" or "us"
	hl.config({
		input = {
			kb_layout = next,
		},
	})
	-- The external keyboard has a layout of its own, so it follows the
	-- toggle: the two layouts swap places. The device rule is replaced
	-- field by field, and the refresh bit re-applies it to the device.
	hl.device({
		name = EXTERNAL_KEYBOARD,
		kb_layout = next == "us" and "es" or "us",
	})
end

hl.bind("SUPER + K", function()
	toggleLayout()
end)

-- Workspaces
-- Numeric binds never focus beyond the highest existing id + 1, so a
-- far jump cannot create holes in the numbering: workspaces stay
-- packed. Empty unfocused workspaces are destroyed by the compositor.
local function maxWorkspaceId()
	local maxId = 0
	for _, ws in ipairs(hl.get_workspaces()) do
		if ws.id > maxId then
			maxId = ws.id
		end
	end
	return maxId
end

-- Sliding workspace window across monitors. The strip is the packed
-- id sequence; monitor i (physical left-to-right order) shows
-- base+i-1, so with two displays the visible pair is (base, base+1).
-- A swipe moves the whole window: (1,2) -> (2,3) -> (3,4) -> (4,5),
-- where 5 is created as the new right edge; swiping back retracts it
-- and the empty edge dies. The right edge may sit one empty workspace
-- past the last populated one, no further.
local function monitorsByPosition()
	local mons = {}
	for _, mon in ipairs(hl.get_monitors()) do
		table.insert(mons, mon)
	end
	table.sort(mons, function(a, b)
		if a.x ~= b.x then
			return a.x < b.x
		end
		return a.y < b.y
	end)
	return mons
end

-- The base anchors to the leftmost monitor's active workspace — the
-- left monitor IS the base by definition. Taking the minimum active id
-- instead mis-anchors when the monitors' actives are inverted (e.g.
-- left on 3, right on 2): the first swipe would move the wrong
-- monitor. A special workspace on the left monitor bails the step.
local function stripBase(mons)
	local ws = mons[1].active_workspace
	if ws and ws.id > 0 then
		return ws.id
	end
	return nil
end

local function restoreFocus(name)
	if name then
		hl.dispatch(hl.dsp.focus({ monitor = name }))
	end
end

-- One unit slide. Every monitor shows base+i-1 before the call and
-- base+delta+i-1 after. Each monitor's pass: create the target id if
-- it died as an empty workspace (focus creates on the focused
-- monitor), claim ownership if another monitor holds it, then settle
-- the monitor on the target. The compositor's gap-plug fallback can
-- activate a dormant workspace instead of creating the expected id,
-- so ownership is never assumed — it is claimed. Right-slide passes
-- run right to left: a claim steals the source monitor's active
-- workspace, whose monitor is settled later in the loop. Left-slide
-- passes run left to right: the claimed workspace is dormant on the
-- already-settled left neighbour, so the claim is silent, and the
-- just-deactivated workspace is then passed to the right neighbour.
-- The user's focused monitor is restored last; focus churn inside
-- the sequence never renders a frame.
local function settleMonitor(mon, targetId)
	local tid = tostring(targetId)
	if not hl.get_workspace(tid) then
		hl.dispatch(hl.dsp.focus({ monitor = mon.name }))
		hl.dispatch(hl.dsp.focus({ workspace = tid }))
	end
	hl.dispatch(hl.dsp.workspace.move({ workspace = tid, monitor = mon.name }))
	hl.dispatch(hl.dsp.focus({ monitor = mon.name }))
	hl.dispatch(hl.dsp.focus({ workspace = tid }))
end

local function slideUnit(delta)
	local mons = monitorsByPosition()
	local n = #mons
	local base = stripBase(mons)
	if not base or n == 0 then
		return
	end
	if n == 1 then
		local target = base + delta
		if target >= 1 then
			hl.dispatch(hl.dsp.focus({ workspace = tostring(target) }))
		end
		return
	end
	local focused = hl.get_active_monitor()
	if delta > 0 then
		for i = n, 1, -1 do
			settleMonitor(mons[i], base + i)
		end
	else
		for i = 1, n do
			settleMonitor(mons[i], base + i - 2)
			if i < n then
				-- pass the just-deactivated workspace right; it may have
				-- died as an empty workspace, the next settle re-creates
				-- the id if so
				local passId = base + i - 1
				if hl.get_workspace(tostring(passId)) then
					hl.dispatch(hl.dsp.workspace.move({ workspace = tostring(passId), monitor = mons[i + 1].name }))
				end
			end
		end
	end
	restoreFocus(focused and focused.name or nil)
end

-- The strip must not keep an empty workspace in the middle of the band:
-- a forward slide that would leave one behind is refused.
--
-- Only the workspaces that stay in the band count. A forward slide
-- moves every workspace of the band one monitor to the left and takes
-- a new one on the right, so with one monitor nothing stays and the
-- slide is always allowed. That is the way GNOME works too: a swipe
-- past the last workspace creates a new one, and the empty workspace
-- that is left behind dies on its own.
local function edgeBlocked(base, n)
	for i = 1, n - 1 do
		local ws = hl.get_workspace(tostring(base + i))
		if ws and ws.windows == 0 then
			return true
		end
	end
	return false
end

local function slideStrip(delta)
	local mons = monitorsByPosition()
	local base = stripBase(mons)
	if not base then
		return
	end
	if delta > 0 and edgeBlocked(base, #mons) then
		return
	end
	if delta < 0 and base <= 1 then
		return
	end
	slideUnit(delta)
end

-- Can the strip move one step in this direction? The same limits as
-- the slide: the left edge of the list is the end, and the band may
-- not keep an empty workspace in the middle. A swipe past the end of
-- the list is not refused: it creates the next workspace, the way
-- GNOME does it.
local function stripCanSlide(delta)
	local mons = monitorsByPosition()
	local base = stripBase(mons)
	if not base or #mons == 0 then
		return false
	end
	if delta > 0 then
		return not edgeBlocked(base, #mons)
	end
	return base > 1
end

-- Numeric binds slide the window until the focused monitor shows the
-- requested workspace. Deliberate navigation, so the empty-edge limit
-- does not apply; the loop stops if a unit slide stops making
-- progress.
for i = 1, 10 do
	hl.bind("SUPER + " .. (i % 10), function()
		local mons = monitorsByPosition()
		local focused = hl.get_active_monitor()
		if not focused then
			return
		end
		local k = nil
		for idx, mon in ipairs(mons) do
			if mon.name == focused.name then
				k = idx
				break
			end
		end
		if not k then
			return
		end
		local target = i - (k - 1)
		local cur = stripBase(mons)
		while cur and cur < target do
			local before = cur
			slideUnit(1)
			cur = stripBase(monitorsByPosition())
			if not cur or cur <= before then
				break
			end
		end
		while cur and cur > target and cur > 1 do
			local before = cur
			slideUnit(-1)
			cur = stripBase(monitorsByPosition())
			if not cur or cur >= before then
				break
			end
		end
	end)
end
hl.bind("SUPER + mouse_down", function()
	slideStrip(1)
end)
hl.bind("SUPER + mouse_up", function()
	slideStrip(-1)
end)
hl.bind("CTRL + ALT + left", function()
	slideStrip(-1)
end)
hl.bind("CTRL + ALT + right", function()
	slideStrip(1)
end)
hl.bind("CTRL + ALT + SHIFT + left", hl.dsp.window.move({ workspace = "e-1" }))
hl.bind("CTRL + ALT + SHIFT + right", hl.dsp.window.move({ workspace = "e+1" }))

-- Media and capture keys
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("pamixer -i 5"))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("pamixer -d 5"))
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("pamixer -t"))
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set +5%"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 5%-"))
hl.bind("Print", hl.dsp.exec_cmd("screenshot-region"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("screenshot-full"))

-- Mouse: move/resize with SUPER + drag
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Trackpad gestures. The 3-finger horizontal swipe drags the
-- workspace strip with the finger; the 3-finger up swipe opens the
-- overview. Focus cycling runs its command.
--
-- The swipe is finger tracked: the content of the strip follows the
-- fingers, and the gesture decides how far the content travels.
--
-- The factor follows the model GNOME uses for its own workspace swipe
-- (js/ui/swipeTracker.js and js/ui/workspaceAnimation.js in
-- gnome-shell): the drag follows the finger one to one, a full
-- horizontal swipe is TOUCHPAD_BASE_WIDTH touchpad units, and the
-- release snaps to the nearest workspace. The screen width is
-- therefore STRIP_SWIPE_UNITS units of finger travel. This is
-- normalized, so it does not depend on the resolution of the touchpad:
-- the touchpad reports no resolution and libinput has no public API for
-- one, so nothing better is available.
--
-- The strip keeps its layout while it moves: the leftmost monitor
-- shows the base workspace, the next monitor the next id. The drag
-- moves the whole band, so the content of the right monitor slides
-- across the border onto the left one while the left monitor's
-- content leaves the screen. The release commits the step through the
-- same path the keyboard binds use.
--
-- The commit rules of GNOME:
-- - a slow drag commits when it has covered half a workspace. Here it
--   is 40 %, a little less than GNOME, so a single finger movement is
--   enough to move on.
-- - a flick commits on its own: the velocity of the last 150 ms
--   projects the end position past the snap point (the deceleration
--   curve of the shell).
local STRIP_SWIPE_UNITS = 400
local STRIP_FLICK_MS = 150
local STRIP_COMMIT_RATIO = 0.4
local STRIP_FLICK_VELOCITY = 0.6
local STRIP_FLICK_PROJECTION = 0.997 / (1 - 0.997) / 1000

-- The compositor patch can prepare the layout of a workspace for the
-- monitor it is about to move to. A compositor without the binding
-- keeps the strip working: the refit at the switch stays.
local canPrepareLayout = hl.ws ~= nil and hl.ws.prepare_layout ~= nil

-- The width of a monitor in logical pixels. The render offset of a
-- workspace is in logical pixels, so the geometry of the strip has to
-- use the logical size too. The width field of the monitor object is
-- the pixel size, which is bigger on a scaled monitor: using it makes
-- the content travel faster than the finger and puts the neighbour of
-- the strip in the wrong place.
local function stripMonitorWidth(mon)
	local mode = mon.mode
	if mode and mode.width and mode.width > 0 then
		return mode.width
	end
	local scale = mon.scale or 1
	if mon.width and scale > 0 then
		return math.floor(mon.width / scale)
	end
	return nil
end

-- Pixels per touchpad unit on this monitor. A full screen width is a
-- full swipe of STRIP_SWIPE_UNITS units.
local function stripPixelsPerUnit(mon)
	local width = stripMonitorWidth(mon)
	if not width or width <= 0 then
		return nil
	end
	return width / STRIP_SWIPE_UNITS
end

-- The workspaces of the strip: one per monitor, the ids counting up
-- from the base of the leftmost monitor.
local function stripIds(base, count)
	local ids = {}
	for i = 1, count do
		ids[i] = base + i - 1
	end
	return ids
end

local stripDrag = nil

-- The velocity of the gesture, in touchpad units per millisecond. The
-- samples of the last STRIP_FLICK_MS are used, the same history the
-- shell keeps for its own swipes.
local function stripVelocity(drag)
	local samples = drag.samples
	if #samples < 2 then
		return 0
	end
	local first = samples[1]
	local last = samples[#samples]
	local period = last.time - first.time
	if period <= 0 then
		return 0
	end
	local total = 0
	for i = 2, #samples do
		total = total + samples[i].delta
	end
	return total / period
end

-- The neighbours of the strip: the workspace before the base and the
-- workspace after the last one. They slide in from the outside while
-- the strip moves, so the workspace that comes next is visible during
-- the drag instead of the wallpaper.
--
-- The ids are kept, not the workspaces: an empty workspace that is not
-- active dies on its own, so the neighbour can be gone before the drag
-- ends. Every use of it looks it up again.
local function stripNeighbours(ids)
	local out = {}
	local before = ids[1] - 1
	local after = ids[#ids] + 1
	if before >= 1 and hl.get_workspace(tostring(before)) then
		table.insert(out, { id = before, side = -1 })
	end
	if hl.get_workspace(tostring(after)) then
		table.insert(out, { id = after, side = 1 })
	end
	return out
end

-- Where a neighbour has to be drawn. The compositor draws a forced
-- workspace on the monitor that owns it, shifted by the render offset,
-- so the offset has to place the neighbour exactly one band to the
-- left or to the right of the strip.
--
-- The next neighbour slides in at the right edge of the strip. The
-- previous one has to clear the strip: it sits one screen to the left
-- of the left edge, so it never covers the content of the strip.
--
-- The travel is a parameter: the drag moves the neighbour with the
-- band, the release moves it back to the edge of the band, which is
-- where it rests.
local function stripNeighbourOffset(drag, nb, travel)
	local ws = hl.get_workspace(tostring(nb.id))
	if not ws then
		return nil
	end
	local owner = ws.monitor
	if not owner then
		return nil
	end
	local left = nil
	local right = nil
	for _, mon in ipairs(drag.monitorList) do
		if left == nil or mon.x < left then
			left = mon.x
		end
		local edge = mon.x + (stripMonitorWidth(mon) or mon.width)
		if right == nil or edge > right then
			right = edge
		end
	end
	local edge = right
	if nb.side < 0 then
		edge = left - (stripMonitorWidth(owner) or owner.width)
	end
	return (travel or drag.travel) + edge - owner.x
end

-- The workspaces that the drag forces the compositor to draw. The flag
-- has to survive the release animation: without it the compositor
-- draws the workspaces that slide back behind the apps of the current
-- one. The next drag clears the leftovers.
local stripForced = {}

local function stripClearForced()
	for id in pairs(stripForced) do
		if hl.get_workspace(id) then
			hl.ws.force_render(id, false)
		end
	end
	stripForced = {}
end

-- Moves the whole strip by the travelled distance. Every workspace
-- gets the same offset, so the band keeps its shape.
--
-- The alpha of a workspace that is not active is zero, and the
-- renderer skips those. The neighbours have to be visible while they
-- slide in, so the drag gives them their alpha back.
local function stripApply(drag)
	for i = 1, #drag.ids do
		local id = tostring(drag.ids[i])
		if hl.get_workspace(id) then
			hl.ws.force_render(id, true)
			hl.ws.set_alpha(id, 1)
			hl.ws.set_render_offset(id, drag.travel, 0)
			stripForced[id] = true
		end
	end
	for _, nb in ipairs(drag.neighbours) do
		local offset = stripNeighbourOffset(drag, nb)
		local id = tostring(nb.id)
		if offset and hl.get_workspace(id) then
			hl.ws.force_render(id, true)
			hl.ws.set_alpha(id, 1)
			hl.ws.set_render_offset(id, offset, 0)
			stripForced[id] = true
		end
	end
end

-- Where the gesture is going to end: the travel plus the distance the
-- last velocity still carries it. A flick commits on its own, because
-- the projection passes the snap point even when the finger did not
-- travel that far.
local function stripProjection(drag)
	local progress = drag.travel / drag.width
	local velocity = stripVelocity(drag)
	if math.abs(velocity) >= STRIP_FLICK_VELOCITY then
		local sign = velocity > 0 and 1 or -1
		return progress + sign * math.abs(velocity) * STRIP_FLICK_PROJECTION
	end
	return progress
end

-- The monitor every workspace of the strip is on when the gesture
-- starts. The layout of a workspace goes back to that monitor when the
-- gesture does not commit.
local function stripOwners(ids, neighbours)
	local owners = {}
	local function owner(id)
		local ws = hl.get_workspace(tostring(id))
		if ws and ws.monitor then
			owners[id] = ws.monitor.name
		end
	end
	for _, id in ipairs(ids) do
		owner(id)
	end
	for _, nb in ipairs(neighbours) do
		owner(nb.id)
	end
	return owners
end

-- The workspaces that change monitor when the strip moves one step,
-- and the monitor they land on.
--
-- A forward slide moves every workspace of the strip except the first
-- one a monitor to the left, and the next workspace comes in on the
-- right. A backward slide moves every workspace except the last one a
-- monitor to the right, and the previous workspace comes in on the
-- left.
local function stripMoves(drag)
	local mons = drag.monitorList
	local n = #mons
	local moves = {}
	if drag.step > 0 then
		for i = 2, n do
			table.insert(moves, { id = drag.ids[i], monitor = mons[i - 1].name })
		end
		for _, nb in ipairs(drag.neighbours) do
			if nb.side > 0 then
				table.insert(moves, { id = nb.id, monitor = mons[n].name })
			end
		end
	elseif drag.step < 0 then
		for i = 1, n - 1 do
			table.insert(moves, { id = drag.ids[i], monitor = mons[i + 1].name })
		end
		for _, nb in ipairs(drag.neighbours) do
			if nb.side < 0 then
				table.insert(moves, { id = nb.id, monitor = mons[1].name })
			end
		end
	end
	return moves
end

-- The layout of a workspace that changes monitor is prepared for its
-- destination while the strip slides: the content gets the dimensions
-- of the monitor it lands on, at its own place. The switch then has
-- nothing left to refit, so the content does not resize while it
-- lands. Without it, the refit of the layout is the jank of the
-- cross-monitor swipe.
local function stripPrepare(drag)
	if not canPrepareLayout then
		return
	end
	for _, move in ipairs(stripMoves(drag)) do
		-- A workspace that stays on its monitor has nothing to prepare:
		-- the layout it has is already the one of its destination.
		if drag.owners[move.id] ~= move.monitor
			and drag.prepared[move.id] ~= move.monitor
			and hl.get_workspace(tostring(move.id))
		then
			hl.ws.prepare_layout(tostring(move.id), move.monitor)
			drag.prepared[move.id] = move.monitor
		end
	end
end

-- The gesture does not commit after all: the layout goes back to the
-- monitor the workspace is on.
local function stripRestore(drag)
	if not canPrepareLayout then
		return
	end
	for id in pairs(drag.prepared) do
		local owner = drag.owners[id]
		if owner then
			hl.ws.prepare_layout(tostring(id), owner)
		end
		drag.prepared[id] = nil
	end
end

-- Puts the workspaces back into their resting state. When animate is
-- true, it animates the workspaces back home; when false, it resets
-- everything instantly.
--
-- The neighbours do not go home: they were never at home, they slide
-- in from outside the band. Their resting place is the edge of the
-- band, so the release slides them back out. They keep the forced
-- rendering while they move, or the compositor draws them behind the
-- apps of the current workspace.
local function stripRelease(drag, animate)
	local function home(id, offset)
		if not hl.get_workspace(id) then
			return
		end
		if animate then
			hl.ws.animate_render_offset(id, offset, 0)
		else
			hl.ws.reset(id)
			hl.ws.force_render(id, false)
		end
	end
	for i = 1, #drag.ids do
		home(tostring(drag.ids[i]), 0)
	end
	for _, nb in ipairs(drag.neighbours) do
		local parked = stripNeighbourOffset(drag, nb, 0)
		home(tostring(nb.id), parked or 0)
	end
end

-- The commit hands the workspaces over to the compositor: the step
-- moves them between the monitors and the compositor animates it.
--
-- The compositor owns the animation from here. Its switch animation
-- continues from the render offset of the drag (the compositor patch
-- makes it skip the warp to the screen edge), so the content slides
-- from where the finger left it into its new place. Calling the offset
-- animation from here would restart that curve in the middle of the
-- slide, and the content would catch before it settled.
local function stripCommit(drag)
	local before = stripBase(monitorsByPosition())
	slideStrip(drag.step)
	if stripBase(monitorsByPosition()) == before then
		-- The slide was refused after all: the workspaces keep their
		-- monitors, so their layout goes back, and the band slides back
		-- to where the finger left it.
		stripRestore(drag)
		stripRelease(drag, true)
		return
	end
	-- The neighbour behind the strip goes back to its resting place. It
	-- sits off the screen, so the reset is invisible. The neighbour in
	-- front of the strip becomes part of the strip, and the compositor
	-- slides it in.
	for _, nb in ipairs(drag.neighbours) do
		if nb.side < 0 then
			local id = tostring(nb.id)
			if hl.get_workspace(id) then
				hl.ws.reset(id)
			end
		end
	end
	-- The switch animation moves the outgoing workspaces one screen
	-- width away and leaves the render offset there. A workspace that
	-- is still force-rendered is then drawn on the monitor its offset
	-- box touches, which is the neighbouring screen: a stale window
	-- appears on the wrong workspace. Drop the flag after the hand-off.
	-- The offsets stay, the compositor is already animating them home.
	local function release(id)
		local s = tostring(id)
		if hl.get_workspace(s) then
			hl.ws.force_render(s, false)
		end
	end
	for i = 1, #drag.ids do
		release(drag.ids[i])
	end
	for _, nb in ipairs(drag.neighbours) do
		release(nb.id)
	end
	stripForced = {}
end

hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = {
		start = function(event)
			-- The leftovers of the last gesture: the release keeps the
			-- forced rendering while the workspaces slide back, so the
			-- flag is cleared here, at the start of the next one.
			stripClearForced()
			local mons = monitorsByPosition()
			local base = stripBase(mons)
			if not base or #mons == 0 then
				return
			end
			local focused = hl.get_active_monitor()
			local reference = focused and focused.name or mons[1].name
			local mon = nil
			for _, candidate in ipairs(mons) do
				if candidate.name == reference then
					mon = candidate
					break
				end
			end
			if not mon then
				return
			end
			local units = stripPixelsPerUnit(mon)
			local width = stripMonitorWidth(mon)
			if not units or not width then
				return
			end
			local ids = stripIds(base, #mons)
			local neighbours = stripNeighbours(ids)
			stripDrag = {
				ids = ids,
				-- The monitor objects, in position order: the edges of
				-- the band are read from them.
				monitorList = mons,
				neighbours = neighbours,
				-- The monitor every workspace is on, and the monitor
				-- its layout is prepared for.
				owners = stripOwners(ids, neighbours),
				prepared = {},
				units = units,
				-- The width of one workspace of the strip.
				width = width,
				limit = width,
				travel = 0,
				previous = 0,
				time = event.time_ms,
				previousTime = event.time_ms,
				step = 0,
				-- The history of the gesture, for the velocity.
				samples = { { time = event.time_ms, delta = 0 } },
			}
		end,
		update = function(event)
			local drag = stripDrag
			if not drag then
				return
			end
			-- The gesture delta is the movement of this event, not the
			-- total since the gesture began, so the travel accumulates
			-- here.
			local travel = drag.travel + event.delta.x * drag.units
			if travel > drag.limit then
				travel = drag.limit
			elseif travel < -drag.limit then
				travel = -drag.limit
			end
			if drag.step == 0 and math.abs(travel) > 4 then
				-- Fingers left push the strip forward, fingers right pull
				-- it back.
				drag.step = travel < 0 and 1 or -1
			end
			if drag.step ~= 0 and not stripCanSlide(drag.step) then
				-- The band cannot move this way: the swipe is refused,
				-- so the content stays where it is instead of showing
				-- the workspace on the other side of the edge.
				stripDrag = nil
				stripRestore(drag)
				stripRelease(drag, true)
				return
			end
			drag.previous = drag.travel
			drag.previousTime = drag.time
			drag.travel = travel
			drag.time = event.time_ms
			-- The velocity history: the samples of the last
			-- STRIP_FLICK_MS, the same window the shell keeps.
			table.insert(drag.samples, { time = event.time_ms, delta = event.delta.x })
			while #drag.samples > 1 and event.time_ms - drag.samples[1].time > STRIP_FLICK_MS do
				table.remove(drag.samples, 1)
			end
			stripApply(drag)
			-- The gesture is going to commit: the layout of the
			-- workspaces that change monitor is prepared for their
			-- destination now, so the switch does not have to refit
			-- them. A gesture that turns back gets the layout back.
			if math.abs(stripProjection(drag)) >= STRIP_COMMIT_RATIO then
				stripPrepare(drag)
			else
				stripRestore(drag)
			end
		end,
		finish = function(event)
			local drag = stripDrag
			stripDrag = nil
			if not drag or drag.step == 0 then
				if drag then
					-- No real swipe: nothing committed, so animate
					-- back home.
					stripRelease(drag, true)
				end
				return
			end
			-- The commit follows the shell: a slow drag commits when it
			-- has covered 40 % of a workspace, a flick commits on its own
			-- because the velocity projects the end position past the
			-- snap point.
			local projected = stripProjection(drag)
			if math.abs(projected) >= STRIP_COMMIT_RATIO then
				stripCommit(drag)
			else
				-- Cancelled swipe: nothing moved between monitors, so
				-- the strip animates the workspaces back home. The
				-- layout of the workspaces goes back with it.
				stripRestore(drag)
				stripRelease(drag, true)
			end
		end,
	},
})
hl.gesture({
	fingers = 3,
	direction = "up",
	action = function()
		hl.exec_cmd("quickshell -c shell ipc call overview toggle")
	end,
})
hl.gesture({
	fingers = 4,
	direction = "left",
	action = function()
		hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
	end,
})
hl.gesture({
	fingers = 4,
	direction = "right",
	action = function()
		hl.dispatch(hl.dsp.window.cycle_next({ next = true }))
	end,
})

-- Fullscreen isolation.
--
-- The workspace list is positional: the workspaces above the
-- fullscreened one move one place to the right, so the fullscreened
-- window takes the place right after the one it came from.
--
-- - The origin workspace holds only the fullscreened window: the window
--   is fullscreened in place. The list keeps its shape.
--
-- - The origin workspace holds other windows too: the content of every
--   workspace above the origin moves one id up, the fullscreened window
--   moves into the next id, and the strip advances by one place. The
--   window stays on the monitor it was fullscreened on. The content of
--   the other monitors moves in the background, without an animation
--   of their own.
--
-- The origin workspace is reaped by the compositor when the window
-- leaves it and it was the last window there. Unfullscreening puts
-- everything back: the content moves down again, the window returns to
-- its origin id, and the origin workspace is recreated on its monitor.
--
-- The workspace change animates on the monitor of the fullscreened
-- window. The other monitors change in the background.
--
-- TODO: support the same for vertical setups.
local fullscreenOrigins = {}

-- Filled in by the dynamic numbering section at the end of the file.
local scheduleCompact

-- The windows of a workspace.
local function workspaceWindows(id)
	local ws = hl.get_workspace(tostring(id))
	if not ws then
		return {}
	end
	return ws:get_windows() or {}
end

-- Moves the content of the workspaces from `lowest` to `highest` one id
-- up: the workspace that held the content of id `n` holds it under id
-- `n+1`. The windows move silently, so the change happens in the
-- background, no monitor follows them and no workspace is activated.
--
-- The workspaces above the origin are walked from the top down, so the
-- target of a move is empty when the windows arrive. Only the topmost
-- workspace needs a new id: a silent window move creates it on the
-- focused monitor, so the monitor of the source is focused first.
local function shiftContentUp(lowest, highest)
	local focused = hl.get_active_monitor()
	for id = highest, lowest, -1 do
		local ws = hl.get_workspace(tostring(id))
		if ws then
			local monitor = ws.monitor and ws.monitor.name or nil
			local target = tostring(id + 1)
			local wins = ws:get_windows() or {}
			if #wins > 0 then
				if not hl.get_workspace(target) and monitor then
					hl.dispatch(hl.dsp.focus({ monitor = monitor }))
				end
				for _, win in ipairs(wins) do
					hl.dispatch(hl.dsp.window.move({ workspace = target, window = win, follow = false }))
				end
			end
		end
	end
	restoreFocus(focused and focused.name or nil)
end

-- The other way round: the content of id `n` moves to id `n-1`. The
-- workspaces are walked from the bottom up, so the target of a move is
-- empty when the windows arrive.
local function shiftContentDown(lowest, highest)
	local focused = hl.get_active_monitor()
	for id = lowest, highest do
		local ws = hl.get_workspace(tostring(id))
		if ws then
			local monitor = ws.monitor and ws.monitor.name or nil
			local target = tostring(id - 1)
			local wins = ws:get_windows() or {}
			if #wins > 0 then
				if not hl.get_workspace(target) and monitor then
					hl.dispatch(hl.dsp.focus({ monitor = monitor }))
				end
				for _, win in ipairs(wins) do
					hl.dispatch(hl.dsp.window.move({ workspace = target, window = win, follow = false }))
				end
			end
		end
	end
	restoreFocus(focused and focused.name or nil)
end

-- The strip advances by one place: every monitor shows the next
-- workspace of the list. The monitor of the fullscreened window keeps
-- its own window and follows it; the other monitors change in the
-- background.
local function advanceStrip(monitor, delta)
	for _, mon in ipairs(monitorsByPosition()) do
		if mon.name ~= monitor then
			local ws = mon.active_workspace
			if ws and ws.id > 0 then
				local target = tostring(ws.id + delta)
				if hl.get_workspace(target) then
					hl.dispatch(hl.dsp.workspace.move({ workspace = target, monitor = mon.name }))
				end
			end
		end
	end
end

local function focusMonitorByName(name)
	if name then
		hl.dispatch(hl.dsp.focus({ monitor = name }))
	end
end

hl.on("window.fullscreen", function(w)
	local mode = w.fullscreen
	local origin = fullscreenOrigins[w.address]
	if mode == 2 and not origin then
		local monitor = w.monitor and w.monitor.name or nil
		local id = w.workspace.id
		local others = workspaceWindows(id)
		-- The fullscreened window is the only window of its workspace:
		-- it is fullscreened in place and the list keeps its shape.
		if #others <= 1 then
			fullscreenOrigins[w.address] = { workspace = id, monitor = monitor, shifted = false }
			return
		end
		fullscreenOrigins[w.address] = { workspace = id, monitor = monitor, shifted = true }
		-- The workspaces above the origin move one place to the right.
		shiftContentUp(id + 1, maxWorkspaceId())
		-- The fullscreened window takes the place right after its own.
		focusMonitorByName(monitor)
		if hl.get_workspace(tostring(id + 1)) then
			hl.dispatch(hl.dsp.workspace.move({ workspace = tostring(id + 1), monitor = monitor }))
		end
		hl.dispatch(hl.dsp.window.move({ workspace = tostring(id + 1), window = w }))
		-- The strip advances by one place.
		advanceStrip(monitor, 1)
	elseif mode == 0 and origin then
		fullscreenOrigins[w.address] = nil
		if not origin.shifted then
			return
		end
		-- The window returns to its origin, which the compositor
		-- recreates on the monitor it came from.
		focusMonitorByName(origin.monitor)
		hl.dispatch(hl.dsp.window.move({ workspace = tostring(origin.workspace), window = w }))
		-- The workspaces above the origin move one place back.
		shiftContentDown(origin.workspace + 2, maxWorkspaceId())
		-- The strip goes back by one place.
		advanceStrip(origin.monitor, -1)
		-- The origin hole is closed now, but the moves above may have
		-- left another gap; normalize once they are done.
		scheduleCompact(150)
	end
end)

hl.on("window.close", function(w)
	local origin = fullscreenOrigins[w.address]
	fullscreenOrigins[w.address] = nil
	-- The origin hole of a shifted fullscreen is intentional only while
	-- the window is fullscreen; close it now.
	if origin and origin.shifted then
		scheduleCompact(150)
	end
end)

-- Dynamic workspace numbering, GNOME style.
--
-- The compositor reaps an empty workspace that is not active, which
-- leaves a hole: 1, 3, 4, 5 after 2 dies. GNOME closes the hole: the
-- workspaces above the removed one move down, so the list stays packed
-- from 1 to n. Renumber the workspace objects in place with
-- change_id. The windows, the tile layout and the monitor references
-- travel with the object, so nothing moves on screen and no switch
-- animation runs.
--
-- change_id refuses a target id that is still taken. Walk the list from
-- the bottom up: every earlier entry has moved below the current one by
-- the time its target is used, so the target is free.
--
-- Apply the numbering lazily. A removal can happen inside a strip slide
-- or inside the fullscreen isolation, and both own the ids while they
-- run. A short timer lets them finish first. The pass normalizes by the
-- current set of workspaces, not by the workspace that was removed, so
-- a stale or repeated event is harmless.
local compactScheduled = false

local function compactWorkspaces()
	local ids = {}
	for _, ws in ipairs(hl.get_workspaces()) do
		-- A renamed workspace has no numbered id: the field is nil.
		if ws.id and ws.id > 0 then
			table.insert(ids, ws.id)
		end
	end
	table.sort(ids)
	for target, id in ipairs(ids) do
		if id ~= target and not hl.get_workspace(tostring(target)) then
			hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(id), id = target }))
		end
	end
end

-- The fullscreen isolation leaves a hole on purpose: the origin
-- workspace is emptied and reaped, and the content above it moves one
-- id up until the window leaves fullscreen. Do not close that hole.
local function fullscreenHoldsHole()
	for _, origin in pairs(fullscreenOrigins) do
		if origin.shifted then
			return true
		end
	end
	return false
end

scheduleCompact = function(delay)
	if compactScheduled then
		return
	end
	compactScheduled = true
	hl.timer(function()
		compactScheduled = false
		if stripDrag then
			-- The gesture owns the ids of the strip while it runs.
			scheduleCompact(250)
			return
		end
		if fullscreenHoldsHole() then
			-- The hole is the fullscreen isolation. The unfullscreen
			-- and close paths schedule another pass once it is gone.
			return
		end
		compactWorkspaces()
	end, { timeout = delay, type = "oneshot" })
end

hl.on("workspace.removed", function()
	scheduleCompact(300)
end)

-- Normalize the workspaces that already exist, e.g. after a reload.
-- On a fresh start the list is empty or already packed.
scheduleCompact(300)
