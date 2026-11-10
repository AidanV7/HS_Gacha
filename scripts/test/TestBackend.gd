extends Node

@onready var db_client = get_node("/root/DBClient")

@export var existing_username: String = "test_837259"
@export var existing_password: String = "TemporaryTestPassword123!"
@export var character_instance_id: int = 0

const TEST_PASSWORD := "TemporaryTestPassword123!"


func _ready() -> void:
    await run_tests()


func run_tests() -> void:
    print("\n========== BACKEND TESTS ==========\n")

    # 1. Health check
    var health = await db_client._request_json(
        HTTPClient.METHOD_GET,
        "/health",
        {},
        false)
    report("GET /health", health)

    # 2. Register a new test account
    var test_username = "test_%d" % Time.get_ticks_usec()

    var registration = await db_client.register_account(
        test_username,
        TEST_PASSWORD
    )
    report("POST /auth/register", registration)

    # 3. Log in using the newly registered account
    if not registration.get("ok", false):
        print("Registration failed. Remaining tests skipped.")
        return

    var test_login = await db_client.login(
        test_username,
        TEST_PASSWORD
    )
    report("POST /auth/login (test account)", test_login)

    if not test_login.get("ok", false):
        print("Login failed. Authenticated tests skipped.")
        return

    # 4. Retrieve the authenticated user's profile
    var profile = await db_client.get_profile()
    report("GET /users/me", profile)

    # 5. Retrieve the user's characters
    var characters = await db_client.get_characters()
    report("GET /characters", characters)

    # 6. Log out
    var logout = await db_client.logout()
    report("POST /auth/logout", logout)

    # 7. Test character endpoints using an existing account.
    # A newly registered account normally has no characters.
    if existing_username.is_empty() or existing_password.is_empty():
        print("\nCharacter detail and experience tests skipped.")
        print("Configure existing_username and existing_password.")
        print("==================================\n")
        return

    var existing_login = await db_client.login(
        existing_username,
        existing_password
    )
    report("POST /auth/login (existing account)", existing_login)

    if not existing_login.get("ok", false):
        print("Existing account login failed.")
        return

    # Retrieve characters again using the existing account.
    var existing_characters = await db_client.get_characters()
    report("GET /characters (existing account)", existing_characters)

    # 8. Retrieve one specific character
    if character_instance_id <= 0:
        print("GET /characters/{instance_id} skipped: no ID configured.")
        print("POST /characters/{instance_id}/experience skipped.")
        return

    var character = await db_client.get_character(
        character_instance_id
    )
    report("GET /characters/{instance_id}", character)

    if not character.get("ok", false):
        print("Character retrieval failed. Experience test skipped.")
        return

    # 9. Add experience to the character
    var experience = await db_client.add_character_experience(
        character_instance_id,
        1
    )
    report("POST /characters/{instance_id}/experience", experience)

    # 10. Log out
    var final_logout = await db_client.logout()
    report("POST /auth/logout (existing account)", final_logout)

    print("\n========== TESTS FINISHED ==========\n")


func report(endpoint: String, result: Dictionary) -> void:
    if result.get("ok", false):
        print("[PASS] ", endpoint)
        print("       HTTP ", result.get("status", "?"))
    else:
        print("[FAIL] ", endpoint)
        print("       HTTP ", result.get("status", "?"))
        print("       Response: ", result.get("data", "No response"))
