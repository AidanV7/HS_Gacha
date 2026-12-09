extends Node2D

var root=get_parent()
@onready var floor: TileMapLayer=get_node("../Floor")

func rebuild():
    $WallsLeft.clear()
    $WallsRight.clear()
    var to_add_left = []
    var to_add_right = []
    
    for cell in floor.get_used_cells():
        if  not (cell+Vector2i(0, -1) in floor.get_used_cells()):
            to_add_left.append(cell+Vector2i(0, -1))
        if  not (cell+Vector2i(1, 0) in floor.get_used_cells()):
            to_add_right.append(cell+Vector2i(1, 0))
    for cell in to_add_left:
        if not (cell+Vector2i(1, 0) in to_add_left and cell+Vector2i(-1, 0) in to_add_left):
            $WallsLeft.set_cell(cell, 0, Vector2i(2, 0))
        if cell+Vector2i(1, 0) in to_add_left and not cell+Vector2i(-1, 0) in to_add_left:
            $WallsLeft.set_cell(cell, 0, Vector2i(14, 0))
        if cell+Vector2i(-1, 0) in to_add_left and not cell+Vector2i(1, 0) in to_add_left:
            $WallsLeft.set_cell(cell, 0, Vector2i(10, 0))
        if (cell+Vector2i(1, 0) in to_add_left and cell+Vector2i(-1, 0) in to_add_left):
            $WallsLeft.set_cell(cell, 0, Vector2i(6, 0))
            
    for cell in to_add_right:
        if not (cell+Vector2i(0, 1) in to_add_right and cell+Vector2i(0, -1) in to_add_right):
            $WallsRight.set_cell(cell, 0, Vector2i(0, 0))
        if cell+Vector2i(0, 1) in to_add_right and not cell+Vector2i(0, -1) in to_add_right:
            $WallsRight.set_cell(cell, 0, Vector2i(8, 0))
        if not cell+Vector2i(0, 1) in to_add_right and cell+Vector2i(0, -1) in to_add_right:
            $WallsRight.set_cell(cell, 0, Vector2i(12, 0))
        if cell+Vector2i(0, 1) in to_add_right and cell+Vector2i(0, 1) in to_add_right:
            $WallsRight.set_cell(cell, 0, Vector2i(4, 0))
    
