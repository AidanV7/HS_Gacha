extends Label

var timer=0

func _process(_delta):
	timer-=1
	if timer==0:
		text=""

func override(string, time=120):
	text=string
	timer=time
