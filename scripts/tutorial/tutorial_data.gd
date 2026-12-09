extends RefCounted
class_name TutorialData

# Tutorial text used by TutorialManager.

const TUTORIALS := {
    "home_base": {
        "title": "HOME BASE // GETTING STARTED",
        "steps": [
            {
                "heading": "WELCOME HOME",
                "body": "This is your Home Base. You can build up the room, get new weapons, and choose your next stage from here."
            },
            {
                "heading": "CLICK TO INTERACT",
                "body": "Click the icons or objects around the room to interact with them. Each one has a different use, from managing your furniture to opening the Strife Deck and selecting stages."
            },
            {
                "heading": "PLACE FURNITURE",
                "body": "Click the red button in the top-right corner to open your furniture inventory. Pick an item, move its preview to an open spot, and click to place it. You need enough Build Grist to pay for it."
            },
            {
                "heading": "MOVE FURNITURE",
                "body": "Click the green button in the top-left of the two buttons to move furniture. Then click a piece of furniture and drag it to a new spot. Confirm the move when you are happy with the location. Press Escape to cancel."
            },
            {
                "heading": "THREE TYPES OF GRIST",
                "body": "You earn and spend three kinds of Grist. Build Grist pays for furniture. Blueprint Grist pays for weapon rolls. Crafting Grist pays for making weapons from blueprints. Each type has its own use, so make sure you have the right one."
            },
            {
                "heading": "ROLL FOR WEAPONS",
                "body": "Click the Alchemiter to open the Strife Deck. Choose John to roll for hammers or Rose to roll for wands. A roll gives you a blueprint, not the finished weapon. It costs Blueprint Grist."
            },
            {
                "heading": "CRAFT AND START A STAGE",
                "body": "Use the Weapon Forge to craft a weapon from one of your blueprints. It costs Crafting Grist. You can check your weapons in the Weapon Cache. When you are ready, click the door to choose a stage. Battles are where you earn more Grist."
            }
        ]
    },
    "combat": {
        "title": "BATTLE BASICS",
        "steps": [
            {"heading": "YOUR TURN", "body": "Battles take place on a grid. Check the battlefield before you make a move."},
            {"heading": "MOVE", "body": "Select your character and choose a tile within the movement range. The highlighted tiles show where you can go."},
            {"heading": "ATTACK", "body": "Select an enemy and attack when it is in range. Your weapon affects your stats and abilities."},
            {"heading": "ENEMY TURN", "body": "When you are done with your actions, end your turn. The enemies will take their turn next."},
            {"heading": "BATTLE REWARDS", "body": "Complete stages and defeat enemies to earn Grist. Build Grist is for furniture, Blueprint Grist is for rolls, and Crafting Grist is for weapons."}
        ]
    },
    "rolling": {
        "title": "STRIFE DECK // BLUEPRINTS",
        "steps": [
            {"heading": "CHOOSE A CHARACTER", "body": "Choose John for hammer blueprints or Rose for wand blueprints."},
            {"heading": "BLUEPRINT GRIST", "body": "Weapon rolls cost Blueprint Grist. Build Grist and Crafting Grist cannot be used for rolls."},
            {"heading": "ROLL", "body": "Roll to find a weapon blueprint. The rarity tells you how hard it is to get."},
            {"heading": "BLUEPRINTS ARE NOT WEAPONS", "body": "The roll gives you a blueprint. Open the Weapon Forge and spend Crafting Grist to make the weapon."}
        ]
    },
    "crafting": {
        "title": "WEAPON FORGE",
        "steps": [
            {"heading": "CHOOSE A CHARACTER", "body": "Choose John or Rose to see that character's weapon blueprints."},
            {"heading": "PICK A BLUEPRINT", "body": "Select a blueprint to see its stats and crafting cost."},
            {"heading": "CRAFTING GRIST", "body": "Crafting Grist is used to make weapons. Blueprint Grist is only for rolls."},
            {"heading": "MAKE YOUR WEAPON", "body": "Press the craft button to add the weapon to your collection. You can equip it from Weapon Storage."}
        ]
    },
    "furniture": {
        "title": "HOME BASE // FURNITURE",
        "steps": [
            {"heading": "BUILD GRIST", "body": "Build Grist is used to buy and place furniture. The other Grist types are for weapon rolls and crafting."},
            {"heading": "OPEN YOUR FURNITURE", "body": "Click the red button in the top-right corner to open the furniture inventory."},
            {"heading": "PLACE AN ITEM", "body": "Choose an item, move the preview to an open spot, and click to place it. You need enough Build Grist."},
            {"heading": "MOVE AN ITEM", "body": "Click Revise, select a piece of furniture, and drag it to a new spot. Confirm the move or press Escape to cancel."}
        ]
    }
}


static func get_tutorial(tutorial_id: String) -> Dictionary:
    if not TUTORIALS.has(tutorial_id):
        return {}
    return TUTORIALS[tutorial_id].duplicate(true)
