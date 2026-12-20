-- Hyprland configuration, Lua format (0.57 removes the hyprlang .conf
-- format). Hand-written body, injected by home-manager's extraConfig.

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
	bitdepth = 10,
	cm = "hdr",
	sdr_max_luminance = 203,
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
local gaming_workspace = "special:gaming"
local function game_workspace(workspace)
	return workspace and workspace.addressable_name == gaming_workspace
end

-- The CRT is the gaming screen when it is connected. Without it, the
-- Gaming workspace follows the focused screen, so the setup still works
-- on a laptop.
local function gaming_monitor()
	return hl.get_monitor("desc:CRT HDMI") or hl.get_active_monitor()
end

local function toggle_gaming(monitor)
	hl.dispatch(hl.dsp.focus({ monitor = monitor.name }))
	hl.dispatch(hl.dsp.workspace.toggle_special("gaming"))
end

hl.workspace_rule({ workspace = gaming_workspace, monitor = "desc:CRT HDMI" })

hl.window_rule({
	match = { initial_class = "^steam_app_1272080$" },
	workspace = gaming_workspace .. " silent",
	fullscreen = true,
	immediate = true,
})

hl.on("window.open", function(window)
	if not game_workspace(window.workspace) then return end
	local monitor = gaming_monitor()
	if monitor and not game_workspace(monitor.active_special_workspace) then
		toggle_gaming(monitor)
	end
end)

-- A special workspace only exists while it is open, so the toggle cannot
-- look for one. The toggle itself opens and closes the workspace.
hl.bind("SUPER + G", function()
	local monitor = gaming_monitor()
	if monitor then
		toggle_gaming(monitor)
	end
end)

hl.on("monitor.added", function(mon)
	if mon.description == "CRT HDMI" then
		if hl.get_workspace(gaming_workspace) then
			hl.dispatch(hl.dsp.workspace.move({ workspace = gaming_workspace, monitor = mon.name }))
		end
		hl.dispatch(hl.dsp.focus({ monitor = mon.name }))
	end
end)

hl.config({
    xwayland = {
        force_zero_scaling = true
    },

	input = {
		-- The internal keyboard starts in Spanish and can cycle to US English.
		kb_layout = "es,us",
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
		allow_tearing = true,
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

-- Session start: publish the session environment to systemd and D-Bus.
local tiled_workspaces = {}
local runtime_dir = os.getenv("XDG_RUNTIME_DIR")
local float_dir = runtime_dir and runtime_dir .. "/hypr-float-ws"
if float_dir then
	local quoted = "'" .. float_dir:gsub("'", "'\\" .. "''") .. "'"
	os.execute("mkdir -p -- " .. quoted)
	-- The table starts empty, so every workspace is tiled at load time.
	-- Drop the markers of the previous state so the shell does not show
	-- the dock on a workspace that is not floating.
	os.execute("rm -f -- " .. quoted .. "/*")
end

-- A workspace is tiled until it is toggled to floating.
local function is_tiled(id)
	return tiled_workspaces[id] ~= false
end

local function sync_float_marker(workspace)
	if not float_dir or not workspace or not workspace.id or workspace.id <= 0 then return end
	local marker = float_dir .. "/" .. workspace.id
	if is_tiled(workspace.id) then
		os.remove(marker)
	else
		local file = io.open(marker, "w")
		if file then file:close() end
	end
end

local function set_window_floating(window, floating)
	if window.floating == floating then return end
	hl.dispatch(hl.dsp.window.float({ window = window, action = floating and "set" or "unset" }))
end

local function toggle_workspace_floating()
	local workspace = hl.get_active_workspace()
	if not workspace or not workspace.id or workspace.id <= 0 then return end
	local id = workspace.id
	local tiled = not is_tiled(id)
	tiled_workspaces[id] = tiled
	for _, window in ipairs(hl.get_windows()) do
		if window.workspace and window.workspace.id == id then
			set_window_floating(window, not tiled)
		end
	end
	sync_float_marker(workspace)
end

hl.on("workspace.active", sync_float_marker)
hl.on("window.open", function(window)
	local workspace = window.workspace
	if workspace and workspace.id and workspace.id > 0 and not is_tiled(workspace.id) then
		set_window_floating(window, true)
	end
end)

local initializeStrip
hl.on("hyprland.start", function()
	initializeStrip()
	hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_CLASS")
	for _, workspace in ipairs(hl.get_workspaces()) do
		sync_float_marker(workspace)
	end
	hl.exec_cmd("rshell")
end)

local term = "ptyxis"

-- Apps and session
hl.bind("SUPER + Return", hl.dsp.exec_cmd(term))
hl.bind("F12", hl.dsp.exec_cmd(term))
hl.bind("CTRL + ALT + ntilde", hl.dsp.exec_cmd("env TERM=xterm-256color fish -c dmmm-mouse-fix"))
hl.bind("SUPER + E", hl.dsp.exec_cmd("nautilus"))
hl.bind("SUPER + Space", hl.dsp.exec_cmd("rshell launcher"))
hl.bind("SUPER + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind("SUPER + M", hl.dsp.exit())

-- Window management
hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + F", hl.dsp.window.fullscreen())
hl.bind("SUPER + SHIFT + Space", toggle_workspace_floating)

-- Keyboard layouts follow the keyboard that is used.
--
-- The internal laptop keyboard goes through keyd: the rightalt trick
-- needs the key events to be remapped, and keyd grabs the device and
-- re-emits them on a virtual keyboard. That virtual keyboard has no
-- layout of its own, so it uses the global one.
--
-- Hyprland exposes two keyboard interfaces for DaKai. Start both in US
-- English and keep Spanish available as their second layout.
for _, keyboard in ipairs({ "dakai", "dakai-keyboard" }) do
	hl.device({
		name = keyboard,
		kb_layout = "us,es",
	})
end

-- Cycle the configured layouts the same way as the rshell system menu.
hl.bind("SUPER + K", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"))

-- Workspaces
local function maxWorkspaceId()
	local maxId = 0
	for _, ws in ipairs(hl.get_workspaces()) do
		if ws.id and ws.id > maxId then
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
-- and the empty edge dies. The leftmost monitor can reach the first
-- empty workspace after the last occupied one.
local function monitorsByPosition()
	local mons = hl.get_monitors()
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
	local ws = mons[1] and mons[1].active_workspace
	if ws and ws.id and ws.id > 0 then
		return ws.id
	end
	return nil
end

local function restoreFocus(name)
	if name then
		hl.dispatch(hl.dsp.focus({ monitor = name }))
	end
end

-- The original focus factory. The shell's workspace focus goes through
-- the strip; internal settles call this directly so they do not
-- re-enter it.
local rawFocus = hl.dsp.focus

-- The strip changes focus to arrange workspaces. Some focus
-- dispatchers warp the pointer to the focused window or monitor by
-- default; keep the pointer still while a strip sequence runs.
local function withoutCursorWarps(fn)
	local previous = hl.get_config("cursor:no_warps")
	if previous then
		return fn()
	end
	hl.config({ cursor = { no_warps = true } })
	local ok, result = pcall(fn)
	hl.config({ cursor = { no_warps = previous or false } })
	if not ok then
		error(result, 0)
	end
	return result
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
		hl.dispatch(rawFocus({ workspace = tid }))
	end
	hl.dispatch(hl.dsp.workspace.move({ workspace = tid, monitor = mon.name }))
	hl.dispatch(hl.dsp.focus({ monitor = mon.name }))
	hl.dispatch(rawFocus({ workspace = tid }))
end

local stripInitialized = false

initializeStrip = function(retry)
	if stripInitialized then return end

	local crt, panel
	for _, mon in ipairs(monitorsByPosition()) do
		if mon.description == "CRT HDMI" then
			crt = mon
		elseif mon.name == "eDP-1" then
			panel = mon
		end
	end
	if not crt or not panel then return end

	local left = crt.active_workspace
	local right = panel.active_workspace
	if not left or not right then return end

	local reversed = left.id == 2 and right.id == 1
	if retry and (not reversed or left.windows ~= 0 or right.windows ~= 0) then
		return
	end

	if reversed then
		hl.dispatch(hl.dsp.workspace.swap_monitors({ monitor1 = crt.name, monitor2 = panel.name }))
	else
		if not right or right.id ~= 2 then settleMonitor(panel, 2) end
		left = crt.active_workspace
		if not left or left.id ~= 1 then settleMonitor(crt, 1) end
	end
	left = crt.active_workspace
	right = panel.active_workspace
	stripInitialized = left and left.id == 1 and right and right.id == 2
	restoreFocus(crt.name)
end

hl.on("monitor.added", function(mon)
	if mon.description == "CRT HDMI" or mon.name == "eDP-1" then
		initializeStrip(true)
	end
end)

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
			if #hl.get_monitors() > 1 then
				local focused = hl.get_active_monitor()
				settleMonitor(mons[1], target)
				restoreFocus(focused and focused.name or nil)
			else
				hl.dispatch(rawFocus({ workspace = tostring(target) }))
			end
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

-- Allow one trailing empty workspace per monitor.
-- Pinned windows follow the monitor and do not extend this limit.
local function maxStripBase()
	local lastOccupied = 0
	for _, window in ipairs(hl.get_windows()) do
		local ws = window.workspace
		if window.mapped and not window.pinned and ws and ws.id then
			lastOccupied = math.max(lastOccupied, ws.id)
		end
	end
	return lastOccupied + 1
end

local function stripCanSlide(delta)
	local mons = monitorsByPosition()
	local base = stripBase(mons)
	if not base then return false end
	if delta < 0 then return base > 1 end
	return base < maxStripBase()
end

local function slideStrip(delta, origin)
	if not stripCanSlide(delta) then return false end

	local focused = hl.get_active_monitor()
	origin = origin or (focused and focused.name)
	local before = stripBase(monitorsByPosition())
	withoutCursorWarps(function()
		slideUnit(delta)
	end)
	if stripBase(monitorsByPosition()) ~= before + delta then return false end

	local monitor = gaming_monitor()
	if monitor and monitor.name == origin and game_workspace(monitor.active_special_workspace) then
		toggle_gaming(monitor)
	end
	return true
end

-- Put a workspace on the main screen: the main monitor shows `id`,
-- the monitors to its right show the following ids and the monitors to
-- its left the previous ones. The strip stays packed and anchored to
-- the leftmost monitor. The settle order matches slideUnit: rightward
-- jumps run right to left, leftward jumps left to right, so every
-- target workspace is dormant when it is claimed.
local function focusWorkspaceOnMain(id, mons, maxBase)
	local n = #mons
	if n < 2 then return end
	local base = stripBase(mons)
	if not base then return end

	local mainIndex = 1
	for i, mon in ipairs(mons) do
		if mon.description == "CRT HDMI" then
			mainIndex = i
			break
		end
	end
	local targetBase = math.min(id - (mainIndex - 1), maxBase)
	if targetBase < 1 then targetBase = 1 end
	if targetBase == base then return end

	if targetBase > base then
		for i = n, 1, -1 do
			settleMonitor(mons[i], targetBase + i - 1)
		end
	else
		for i = 1, n do
			settleMonitor(mons[i], targetBase + i - 1)
		end
	end
end

-- The shell focuses a workspace through the IPC dispatch command, which
-- in the Lua config evaluates hl.dispatch(hl.dsp.focus({ workspace = id })).
-- Wrap the focus factory so that request scrolls the strip instead of
-- jumping the workspace onto whichever monitor holds it. The scroll and
-- the final focus run together when the dispatcher is invoked.
hl.dsp.focus = function(target)
	local plainWorkspace = type(target) == "table"
		and target.workspace ~= nil
		and target.monitor == nil
		and target.window == nil
		and target.direction == nil
		and not target.on_current_monitor
	if not plainWorkspace then
		return rawFocus(target)
	end
	local id = tonumber(target.workspace)
	if not id or id < 1 or id ~= math.floor(id) then
		return rawFocus(target)
	end
	return function()
		local mons = monitorsByPosition()
		local maxBase = maxStripBase()
		if id > maxBase + #mons - 1 then return end
		withoutCursorWarps(function()
			focusWorkspaceOnMain(id, mons, maxBase)
			hl.dispatch(rawFocus(target))
		end)
	end
end

-- Numeric shortcuts use the same limits as a swipe.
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
		while cur and cur < target and stripCanSlide(1) do
			local before = cur
			slideStrip(1, focused.name)
			cur = stripBase(monitorsByPosition())
			if not cur or cur <= before then
				break
			end
		end
		while cur and cur > target and cur > 1 do
			local before = cur
			slideStrip(-1, focused.name)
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
local move_window = hl.dsp.window.drag()
local awaiting_move_release = false
local dragged_address
hl.bind("SUPER + mouse:272", function()
	local cursor = awaiting_move_release and hl.get_cursor_pos()
	local result = hl.dispatch(move_window)
	if awaiting_move_release then
		awaiting_move_release = false
		local window = hl.get_active_window()
		local event = "rshell:workspace-drag:end"
		if result.ok and dragged_address and window and window.address == dragged_address then
			event = event .. string.format(":%.3f,%.3f", cursor.x, cursor.y)
		end
		dragged_address = nil
		hl.dispatch(hl.dsp.event(event))
	else
		awaiting_move_release = result.request_release == true
		if result.ok and not result.pass_event and awaiting_move_release then
			local window = hl.get_active_window()
			if window and window.address:match("^0x%x+$") then
				dragged_address = window.address
				hl.dispatch(hl.dsp.event("rshell:workspace-drag:begin:" .. dragged_address))
			end
		end
	end
	return result
end, { mouse = true })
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

-- The patch owns temporary render state for each gesture.
local strip = hl.ws and hl.ws.begin and hl.ws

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

local function stripApply(drag)
	if not strip then return end

	local function preview(id, offset)
		local ws = drag.participants[id]
		if not ws then
			ws = hl.get_workspace(tostring(id))
			if not ws or not strip.acquire(drag.generation, ws) then return end
			drag.participants[id] = ws
		end
		strip.preview(drag.generation, ws, offset, 0)
	end

	for _, id in ipairs(drag.ids) do
		preview(id, drag.travel)
	end
	for _, nb in ipairs(drag.neighbours) do
		local offset = stripNeighbourOffset(drag, nb)
		if offset then preview(nb.id, offset) end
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

local function stripPrepare(drag)
	if not strip then return end

	for _, move in ipairs(stripMoves(drag)) do
		local ws = drag.participants[move.id]
		local owner = ws and ws.monitor
		if owner and owner.name ~= move.monitor and drag.prepared[move.id] ~= move.monitor then
			if strip.prepare_layout(drag.generation, ws, move.monitor) then
				drag.prepared[move.id] = move.monitor
			end
		end
	end
end

local function stripRestore(drag)
	if not strip then return end

	for id in pairs(drag.prepared) do
		local ws = drag.participants[id]
		local owner = ws and ws.monitor
		if owner then strip.prepare_layout(drag.generation, ws, owner) end
		drag.prepared[id] = nil
	end
end

local function stripRelease(drag, committed)
	if not strip then return end
	if not next(drag.participants) then
		strip.finish(drag.generation)
		return
	end
	if not committed then stripRestore(drag) end

	for _, id in ipairs(drag.ids) do
		local ws = drag.participants[id]
		if ws then strip.settle(drag.generation, ws, 0, 0, committed) end
	end
	for _, nb in ipairs(drag.neighbours) do
		local ws = drag.participants[nb.id]
		if ws then
			local incoming = committed and nb.side == drag.step
			local goal = incoming and 0 or stripNeighbourOffset(drag, nb, 0) or 0
			strip.settle(drag.generation, ws, goal, 0, incoming)
		end
	end
end

hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = {
		start = function(event)
			stripDrag = nil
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
				origin = reference,
				-- The monitor objects, in position order: the edges of
				-- the band are read from them.
				monitorList = mons,
				neighbours = neighbours,
				generation = strip and strip.begin(),
				participants = {},
				prepared = {},
				units = units,
				-- The width of one workspace of the strip.
				width = width,
				limit = width,
				travel = 0,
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
			if strip and strip.active() ~= drag.generation then
				stripDrag = nil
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
			local step = 0
			if math.abs(travel) > 4 then
				step = travel < 0 and 1 or -1
				if not stripCanSlide(step) then
					travel = 0
					step = 0
				end
			end
			if drag.step ~= step then
				stripRestore(drag)
				drag.samples = { { time = event.time_ms, delta = 0 } }
			end
			drag.step = step
			drag.travel = travel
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
			if -drag.step * stripProjection(drag) >= STRIP_COMMIT_RATIO then
				stripPrepare(drag)
			else
				stripRestore(drag)
			end
		end,
		finish = function(event)
			local drag = stripDrag
			stripDrag = nil
			if not drag or (strip and strip.active() ~= drag.generation) then
				return
			end

			local commit = not event.cancelled and drag.step ~= 0
				and -drag.step * stripProjection(drag) >= STRIP_COMMIT_RATIO
				and stripCanSlide(drag.step)
			if commit then
				commit = slideStrip(drag.step, drag.origin)
			end
			stripRelease(drag, commit)
		end,
	},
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
			if ws and ws.id and ws.id > 0 then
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
	-- Games already have a dedicated workspace outside the numbered strip.
	if game_workspace(w.workspace) then
		return
	end
	local mode = w.fullscreen
	local origin = fullscreenOrigins[w.address]
	if mode == 2 and not origin then
		local monitor = w.monitor and w.monitor.name or nil
		local id = w.workspace and w.workspace.id
		if not id or id <= 0 then return end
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
	local seen = {}
	for _, ws in ipairs(hl.get_workspaces()) do
		if ws.id and ws.id > 0 then seen[ws.id] = true end
	end
	-- Keep a slot for each fullscreen return. Close the other gaps.
	for _, origin in pairs(fullscreenOrigins) do
		if origin.shifted and seen[origin.workspace] == nil then
			seen[origin.workspace] = false
		end
	end

	local ids = {}
	for id in pairs(seen) do table.insert(ids, id) end
	table.sort(ids)

	local targets = {}
	for target, id in ipairs(ids) do
		if seen[id] and id ~= target then
			local result = hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(id), id = target }))
			if not result.ok then break end
			tiled_workspaces[target] = tiled_workspaces[id]
			tiled_workspaces[id] = nil
			if float_dir then os.remove(float_dir .. "/" .. id) end
			sync_float_marker(hl.get_workspace(tostring(target)))
		end
		targets[id] = target
	end
	for _, origin in pairs(fullscreenOrigins) do
		origin.workspace = targets[origin.workspace] or origin.workspace
	end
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
		compactWorkspaces()
	end, { timeout = delay, type = "oneshot" })
end

local function onWorkspaceChanged()
	scheduleCompact(300)
end

hl.on("workspace.removed", onWorkspaceChanged)
hl.on("workspace.active", onWorkspaceChanged)
hl.on("window.close", onWorkspaceChanged)
hl.on("window.move_to_workspace", onWorkspaceChanged)

-- Normalize the workspaces that already exist, e.g. after a reload.
-- On a fresh start the list is empty or already packed.
scheduleCompact(300)
