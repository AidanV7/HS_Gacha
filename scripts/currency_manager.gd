extends Node

#bwaaaaaaaaaaaa
enum {BUILD, SHALE, QUARTZ} #the three types of currency

var grist_storage = {BUILD: 0, SHALE: 0, QUARTZ: 0}

func add_currency(amount: int, type: int)->bool:
	match type:
		BUILD:
			grist_storage[BUILD]+=amount
			return true
		SHALE:
			grist_storage[SHALE]+=amount
			return true
		QUARTZ:
			grist_storage[QUARTZ]+=amount
			return true
		_:
			push_error("invalid currency type "+str(type))
			return false

func get_currency(type: int)-> int:
	match type:
		BUILD:
			return grist_storage[BUILD]
		SHALE:
			return grist_storage[SHALE]
		QUARTZ:
			return grist_storage[QUARTZ]
		_:
			push_error("invalid currency type "+str(type))
			return -1

func deduct_currency(amount: int, type: int)->bool:
	if get_currency(type)!=-1:
			if get_currency(type)>=amount:
				grist_storage[type]-=amount
				return true
			else:
				return false
	else:
		push_error("invalid currency type "+str(type))
		return false
	
