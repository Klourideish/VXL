local function new(capacity, actors)
    assert(capacity >= 1 and capacity % 1 == 0, "capacity must be a positive integer")
    assert(actors >= 1 and actors % 1 == 0, "loadout count must be a positive integer")
    local loadouts = {}
    for index = 1, actors do loadouts[index] = {} end
    return {capacity = capacity, nextId = 1, items = {}, loadouts = loadouts}
end

local function add(bag, item)
    if #bag.items >= bag.capacity then return nil, "Inventory is full" end
    if type(item.slot) ~= "string" or #item.slot == 0 then return nil, "Item needs an equipment slot" end
    local stored = table.clone(item)
    stored.id = bag.nextId
    bag.items[#bag.items + 1] = stored
    bag.nextId += 1
    return stored
end

local function get(bag, id)
    for _, item in bag.items do
        if item.id == id then return item end
    end
    return nil
end

local function owner(bag, id)
    for actor, loadout in bag.loadouts do
        for _, worn in loadout do
            if worn == id then return actor end
        end
    end
    return nil
end

local function equipped(bag, actor, slot)
    local loadout = bag.loadouts[actor]
    return if loadout then get(bag, loadout[slot]) else nil
end

local function equip(bag, actor, id)
    local loadout, item = bag.loadouts[actor], get(bag, id)
    if not loadout or not item then return false, "Item or loadout is unavailable" end
    local wearer = owner(bag, id)
    if wearer and wearer ~= actor then return false, "This is equipped by another player" end
    loadout[item.slot] = id
    return true
end

local function unequip(bag, actor, slot)
    local loadout = bag.loadouts[actor]
    if not loadout then return nil end
    local item = get(bag, loadout[slot])
    loadout[slot] = nil
    return item
end

local function remove(bag, id)
    if owner(bag, id) then return nil, "Unequip this item first" end
    for index, item in bag.items do
        if item.id == id then
            table.remove(bag.items, index)
            return item
        end
    end
    return nil, "Item is unavailable"
end

return table.freeze({
    new = new, add = add, get = get, owner = owner, equipped = equipped,
    equip = equip, unequip = unequip, remove = remove,
})
