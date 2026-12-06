extends RefCounted
class_name SelectionFactory


static func create(mode: int) -> SelectionStrategy:
	match mode:
		RoomState.Mode.HOST_PICK:
			return HostPickStrategy.new()
		RoomState.Mode.NATIONAL_BATTLE:
			return NationalBattleStrategy.new()
		RoomState.Mode.PARTY_RANDOM:
			return PartyRandomStrategy.new()
		_:
			return HostPickStrategy.new()
