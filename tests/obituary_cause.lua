-- luacheck: globals core bones vector ItemStack
-- Standalone regression: lua tests/obituary_cause.lua (from the mod directory).
local function meta()
	local values = {}
	return {
		set_string = function(_, key, value) values[key] = tostring(value) end,
		get_string = function(_, key) return values[key] or "" end,
		get = function(_, key) return values[key] end,
	}
end

local on_death, obituary, formspec, show_obituary
core = {
	get_translator = function()
		return function(text, value)
			return (text:gsub("@1", function() return value end))
		end
	end,
	registered_nodes = {lava = {description = "Lava;[hot]"}},
	register_craftitem = function(_, def) show_obituary = def.on_use end,
	register_chatcommand = function() end,
	get_modpath = function() end,
	register_on_dieplayer = function(fn) on_death = fn end,
	pos_to_string = function() return "(1,2,3)" end,
	string_to_pos = function() return {x=1,y=2,z=3} end,
	formspec_escape = function(s) return (s:gsub("([;,%[%]])", "\\%1")) end,
	show_formspec = function(_, _, fs) formspec = fs end,
	is_creative_enabled = function() return false end,
	dir_to_facedir = function() return 0 end,
	add_entity = function()
		return {get_luaentity = function() return {create=function() end} end}
	end,
	log = function() end,
}
vector = {
	new = function(x,y,z) return {x=x,y=y,z=z} end,
	add = function(a) return a end,
	round = function(a) return a end,
	multiply = function(a) return a end,
}
function ItemStack()
	local m = meta()
	return {get_meta = function() return m end}
end
bones = {
	obituary = true, mode = "entity",
	has_any_items = function() return true end,
	take_all_items = function() return {} end,
}
local player = {
	get_pos = function() return {x=1,y=2,z=3} end,
	get_look_dir = function() return {x=0,y=0,z=1} end,
	get_player_name = function() return "Tester" end,
	get_meta = function() return meta() end,
	get_inventory = function()
		return {add_item = function(_, _, item) obituary = item end}
	end,
}
dofile("obituary.lua")
dofile("death.lua")

local function check(reason, expected)
	on_death(player, reason)
	assert(obituary:get_meta():get_string("cause") == expected, "incorrect stored death cause: " .. expected)
	show_obituary(obituary, player)
	assert(formspec:find(core.formspec_escape(expected), 1, true), "cause missing in obituary formspec")
end
check({type="fall"}, "Fall damage")
check({type="drown"}, "Drowning")
check({type="punch"}, "Attack")
check({type="punch", object={
	is_player=function() return true end,
	get_player_name=function() return "Opponent" end,
}}, "Attacked by Opponent")
check({type="node_damage", node="lava"}, "Damage from Lava;[hot]")
check({type="node_damage"}, "Node damage")
check(nil, "Unknown")
local old = ItemStack()
show_obituary(old, player)
assert(formspec:find("Unknown", 1, true), "legacy obituary must remain readable")
print("obituary death cause tests passed")
