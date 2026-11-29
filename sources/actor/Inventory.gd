extends RefCounted
class_name ActorInventory

var actor : Actor					= null
var items : Array[Item]				= []
var equipment : Array[Item]			= []
var itemCount : int					= 0

signal items_changed

enum ExchangeResult
{
	OK = 0,
	MISSING_ITEMS,
	NO_SPACE,
	INVALID,
}

#
func GetEquipmentCell(slot : int) -> ItemCell:
	if slot >= ActorCommons.Slot.FIRST_EQUIPMENT and slot < ActorCommons.Slot.LAST_MODIFIER:
		var item : Item = equipment[slot]
		if item:
			return DB.GetItem(item.cellID, item.cellCustomfield)
	return null

func IsItemEquipped(item : Item) -> bool:
	return equipment.find(item) != -1

func GetItem(cell : ItemCell) -> Item:
	if not cell:
		return null
	for item in items:
		if CellCommons.IsSameItem(cell, item):
			return item
	return null

func FindItemIndex(cell : ItemCell) -> int:
	var cachedIdx : int = -1
	var itemIdx : int = 0
	for item in items:
		if CellCommons.IsSameItem(cell, item):
			if not IsItemEquipped(item):
				return itemIdx
			elif cachedIdx == -1:
				cachedIdx = itemIdx
		itemIdx += 1
	return cachedIdx

#
func PushItem(cell : ItemCell, count : int) -> bool:
	if count <= 0 or not cell:
		return false

	if cell.stackable:
		var item : Item = GetItem(cell)
		if item:
			item.count += count
			return true

		if itemCount >= ActorCommons.InventorySize:
			return false

		itemCount += 1
		items.append(Item.new(cell, count))
	else:
		if itemCount + count > ActorCommons.InventorySize:
			return false
		for _i in count:
			if itemCount >= ActorCommons.InventorySize:
				return false

			itemCount += 1
			items.append(Item.new(cell))

	return true

func PopItem(cell : ItemCell, count : int, itemIndex : int) -> bool:
	if count <= 0 or not cell:
		return false

	var item : Item = null
	if cell.stackable:
		item = GetItem(cell)
		if not item or item.count < count:
			return false
		item.count -= count
		if item.count <= 0:
			items.erase(item)
			itemCount -= 1
	else:
		if itemIndex < 0 or itemIndex >= itemCount or not CellCommons.IsSameItem(cell, items[itemIndex]):
			return false
		item = items[itemIndex]
		if IsItemEquipped(item):
			UnequipItem(cell)
		items.erase(item)
		itemCount -= 1
	return true

func GetItemCount(cell : ItemCell) -> int:
	var totalCount : int = 0
	for item in items:
		if CellCommons.IsSameItem(cell, item):
			totalCount += item.count
	return totalCount

func HasItem(cell : ItemCell, count : int) -> bool:
	if count <= 0 or not cell:
		return false

	var totalCount : int = 0
	for item in items:
		if CellCommons.IsSameItem(cell, item):
			if cell.stackable:
				return item.count >= count
			else:
				totalCount += 1
				if totalCount >= count:
					return true
	return false

func HasSpace(count : int) -> bool:
	var inventoryCount : int = 0
	for item in items:
		if item:
			var cell : ItemCell = DB.GetItem(item.cellID)
			if cell:
				inventoryCount += 1 if cell.stackable else item.count
	return inventoryCount + count <= ActorCommons.InventorySize

#
func GetWeight() -> float:
	var weight : float = 0.0
	for item in items:
		if item:
			var cell : ItemCell = DB.GetItem(item.cellID)
			if cell:
				weight += cell.weight * item.count
	return weight / 1000.0

func UseItem(cell : ItemCell):
	if not cell or cell.type != CellCommons.Type.ITEM or not cell.usable or not actor:
		return
	var itemIndex : int = FindItemIndex(cell)
	if itemIndex >= 0 and RemoveItem(cell, 1, itemIndex):
		if cell.modifiers:
			cell.modifiers.Apply(actor)
			if cell.buffTime != 0.0:
				actor.stat.buffs.ApplyCell(cell, cell.buffTime)
		if cell.cellScript:
			var script : CellScript = cell.cellScript.new()
			if script:
				script.Execute(actor, cell)

func DropItem(cell : ItemCell, count : int, itemIndex : int):
	var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(actor)
	if inst and inst.map and not inst.map.HasFlags(WorldMap.Flags.NO_DROP):
		if RemoveItem(cell, count, itemIndex):
			var item : Item = Item.new(cell, count)
			WorldDrop.PushDrop(item, actor)

func UnequipMismatchedHand(cell : ItemCell):
	var otherHandCell : ItemCell = GetEquipmentCell(ActorCommons.GetOtherHandSlot(cell.slot))
	if otherHandCell and otherHandCell.attackStyle != cell.attackStyle:
		UnequipItem(otherHandCell)

func SetCellModifiers(cell : ItemCell, isActive : bool):
	if cell and cell.modifiers and ActorCommons.HasMatchingHand(actor, cell):
		if isActive:
			cell.modifiers.Equip(actor)
		else:
			cell.modifiers.Unequip(actor)

func SetSlotModifiers(slot : ActorCommons.Slot, isActive : bool):
	# A hand item is muted without its matching hand
	SetCellModifiers(GetEquipmentCell(slot), isActive)
	# So a change in one hand re-evaluates the other
	SetCellModifiers(GetEquipmentCell(ActorCommons.GetOtherHandSlot(slot)), isActive)

func EquipItem(cell : ItemCell, itemIndex : int):
	if not cell or cell.type != CellCommons.Type.ITEM or cell.slot == ActorCommons.Slot.NONE or not actor:
		return

	var targetItem : Item = null
	if itemIndex >= 0 and itemIndex < itemCount and CellCommons.IsSameItem(cell, items[itemIndex]):
		targetItem = items[itemIndex]
	else:
		targetItem = Item.new(cell)
	if equipment[cell.slot] == targetItem:
		return

	UnequipMismatchedHand(cell)

	SetSlotModifiers(cell.slot, false)
	equipment[cell.slot] = targetItem
	SetSlotModifiers(cell.slot, true)
	actor.stat.RefreshEntityStats()

	if actor is PlayerAgent and actor.peerID != NetworkCommons.PeerUnknownID:
		var charID : int = Peers.GetCharacter(actor.peerID)
		if charID != NetworkCommons.PeerUnknownID:
			Launcher.SQL.UpdateEquipment(charID, ExportEquipment())
		var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(actor)
		if inst:
			Network.NotifyInstance(inst, "ItemEquiped", [actor.get_rid().get_id(), cell.id, cell.customfield, true, itemIndex])
		items_changed.emit()

func UnequipItem(cell : ItemCell):
	if not actor or not cell or cell.type != CellCommons.Type.ITEM or cell.slot == ActorCommons.Slot.NONE:
		return
	var equippedItem : Item = equipment[cell.slot]
	if not equippedItem or not CellCommons.IsSameItem(cell, equippedItem):
		return

	SetSlotModifiers(cell.slot, false)
	equipment[cell.slot] = null
	SetSlotModifiers(cell.slot, true)
	actor.stat.RefreshEntityStats()

	if actor is PlayerAgent and actor.peerID != NetworkCommons.PeerUnknownID:
		var charID : int = Peers.GetCharacter(actor.peerID)
		if charID != NetworkCommons.PeerUnknownID:
			Launcher.SQL.UpdateEquipment(charID, ExportEquipment())
		var inst : WorldInstance = WorldAgent.GetInstanceFromAgent(actor)
		if inst:
			Network.NotifyInstance(inst, "ItemEquiped", [actor.get_rid().get_id(), cell.id, cell.customfield, false, -1])

#
func AddItem(cell : ItemCell, count : int = 1) -> bool:
	if PushItem(cell, count):
		if actor is PlayerAgent and actor.peerID != NetworkCommons.PeerUnknownID:
			var charID : int = Peers.GetCharacter(actor.peerID)
			if charID != NetworkCommons.PeerUnknownID:
				Launcher.SQL.SetItem(charID, cell.id, cell.customfield, GetItemCount(cell))
			Network.ItemAdded(cell.id, cell.customfield, count, actor.peerID)
		actor.stat.weight += cell.weight * count / 1000.0
		return true
	return false

func RemoveItem(cell : ItemCell, count : int, itemIndex : int) -> bool:
	if PopItem(cell, count, itemIndex):
		if actor is PlayerAgent and actor.peerID != NetworkCommons.PeerUnknownID:
			var charID : int = Peers.GetCharacter(actor.peerID)
			if charID != NetworkCommons.PeerUnknownID:
				Launcher.SQL.SetItem(charID, cell.id, cell.customfield, GetItemCount(cell))
			Network.ItemRemoved(cell.id, cell.customfield, count, itemIndex, actor.peerID)
			items_changed.emit()
		actor.stat.weight -= cell.weight * count / 1000.0
		return true
	return false

func PurgeItem(itemID : int):
	for itemIdx in range(items.size() - 1, -1, -1):
		var item : Item = items[itemIdx]
		if item.cellID == itemID:
			var cell : ItemCell = DB.GetItem(item.cellID, item.cellCustomfield)
			if cell:
				if IsItemEquipped(item):
					UnequipItem(cell)
				RemoveItem(cell, item.count, itemIdx)

# Exchange
static func GetExchangeCounts(entries : Array, counts : Dictionary[ItemCell, int]) -> bool:
	for entry in entries:
		var itemID : int = 0
		var count : int = 1
		var customfield : String = ""
		if entry is Array and entry.size() >= 2:
			itemID = entry[0] if entry[0] is int else DB.UnknownHash
			count = entry[1] if entry[1] is int else 0
			if entry.size() == 3 and (entry[2] is String or entry[2] is StringName):
				customfield = entry[2]
		elif entry is int:
			itemID = entry
		else:
			return false

		if count <= 0 or not DB.ItemsDB.has(itemID):
			return false

		var cell : ItemCell = DB.GetItem(itemID, customfield)
		for countedCell in counts:
			if CellCommons.IsSameCell(countedCell, cell):
				cell = countedCell
				break
		var totalCount : int = counts.get(cell, 0) + count
		if totalCount <= 0:
			return false
		counts[cell] = totalCount
	return true

func GetAvailableCount(cell : ItemCell, excludeEquipped : bool) -> int:
	var totalCount : int = 0
	for item in items:
		if CellCommons.IsSameItem(cell, item) and not (excludeEquipped and IsItemEquipped(item)):
			totalCount += item.count if cell.stackable else 1
	return totalCount

func ValidateExchange(removeCounts : Dictionary[ItemCell, int], addCounts : Dictionary[ItemCell, int], excludeEquipped : bool = false) -> ExchangeResult:
	# Check the number of freed slots in the inventory
	var slotDelta : int = 0
	for cell in removeCounts:
		var count : int = removeCounts[cell]
		var availableCount : int = GetAvailableCount(cell, excludeEquipped)
		if availableCount < count:
			return ExchangeResult.MISSING_ITEMS
		if not cell.stackable:
			slotDelta -= count
		elif availableCount == count:
			slotDelta -= 1

	# Check the number of newly used slots in the inventory
	for cell in addCounts:
		if not cell.stackable:
			slotDelta += addCounts[cell]
		else:
			var heldItem : Item = GetItem(cell)
			if not heldItem or heldItem.count == removeCounts.get(cell, 0):
				slotDelta += 1

	if itemCount + slotDelta > ActorCommons.InventorySize:
		return ExchangeResult.NO_SPACE
	return ExchangeResult.OK

func ApplyExchange(removeCounts : Dictionary[ItemCell, int], addCounts : Dictionary[ItemCell, int]):
	for cell in removeCounts:
		if cell.stackable:
			RemoveItem(cell, removeCounts[cell], FindItemIndex(cell))
		else:
			for _i in removeCounts[cell]:
				RemoveItem(cell, 1, FindItemIndex(cell))

	for cell in addCounts:
		var isAdded : bool = AddItem(cell, addCounts[cell])
		assert(isAdded, "Exchange could not add an item despite its space validation")

func ExchangeItems(removeItems : Array, addItems : Array) -> ExchangeResult:
	var removeCounts : Dictionary[ItemCell, int] = {}
	var addCounts : Dictionary[ItemCell, int] = {}
	if not GetExchangeCounts(removeItems, removeCounts) or not GetExchangeCounts(addItems, addCounts):
		return ExchangeResult.INVALID

	var result : ExchangeResult = ValidateExchange(removeCounts, addCounts)
	if result == ExchangeResult.OK:
		ApplyExchange(removeCounts, addCounts)
	return result

#
func ImportInventory(data : Array[Dictionary]):
	for item in data:
		var id : int = item.get("item_id", DB.UnknownHash)
		var customfield : String = item.get("customfield", "")
		var cell : ItemCell = DB.GetItem(id, customfield)
		if cell:
			var count : int = item.get("count", 1)
			PushItem(cell, count)
	actor.stat.weight = Formula.GetWeight(actor.inventory)

	for slot in ActorCommons.SlotEquipmentCount:
		var equippedItem : Item = equipment[slot]
		if not equippedItem or items.has(equippedItem):
			continue
		for item in items:
			if item.cellID == equippedItem.cellID and item.cellCustomfield == equippedItem.cellCustomfield and not IsItemEquipped(item):
				equipment[slot] = item
				break

func ExportInventory() -> Array[Dictionary]:
	var data : Array[Dictionary] = []
	for item in items:
		data.push_back(item.Export())
	return data

#
func ImportEquipment(data : Dictionary):
	for equipmentID in ActorCommons.SlotEquipmentCount:
		var equipmentKey : String = ActorCommons.GetSlotName(equipmentID).to_lower()
		var cellHash = data.get(equipmentKey, DB.UnknownHash)
		if cellHash != null and cellHash != DB.UnknownHash:
			var cellCustomfield = data.get(equipmentKey + "Custom", "")
			var cell : ItemCell = DB.GetItem(cellHash, cellCustomfield)
			if cell:
				EquipItem(cell, FindItemIndex(cell))

func ExportEquipment() -> Dictionary:
	var dic : Dictionary = {}
	for equipmentID in ActorCommons.SlotEquipmentCount:
		var equipmentKey : String = ActorCommons.GetSlotName(equipmentID).to_lower()
		if equipment[equipmentID]:
			dic[equipmentKey] = equipment[equipmentID].cellID
			dic[equipmentKey + "Custom"] = equipment[equipmentID].cellCustomfield
		else:
			dic[equipmentKey] = DB.UnknownHash
			dic[equipmentKey + "Custom"] = ""
	return dic

static func UpdateExportedEquipment(equipmentDic : Dictionary, itemID : int, customfield : StringName, state : bool):
	var cell : ItemCell = DB.GetItem(itemID, customfield)
	if not cell or cell.slot == ActorCommons.Slot.NONE:
		return
	var slotKey : String = ActorCommons.GetSlotName(cell.slot).to_lower()
	if state:
		equipmentDic[slotKey] = itemID
		equipmentDic[slotKey + "Custom"] = customfield
	else:
		equipmentDic[slotKey] = DB.UnknownHash
		equipmentDic[slotKey + "Custom"] = ""

#
func _init(actorNode : Actor):
	actor = actorNode
	equipment.resize(ActorCommons.SlotEquipmentCount)
	for item in actor.data._equipment:
		if item and item is ItemCell:
			AddItem(item)
			EquipItem(item, itemCount - 1)
