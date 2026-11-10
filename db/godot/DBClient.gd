
extends Node

@export var base_url: String = "http://127.0.0.1:8000"

var access_token: String = ""
var current_user: Dictionary = {}


# --------------------------------------------------
# REGISTRATION
# --------------------------------------------------

func register_account(
    username: String,
    password: String
) -> Dictionary:

    return await _request_json(
        HTTPClient.METHOD_POST,
        "/auth/register",
        {
            "username": username,
            "password": password
        },
        false
    )


# --------------------------------------------------
# LOGIN
# --------------------------------------------------

func login(
    username: String,
    password: String
) -> Dictionary:

    var result = await _request_json(
        HTTPClient.METHOD_POST,
        "/auth/login",
        {
            "username": username,
            "password": password
        },
        false
    )

    if result.get("ok", false):

        var data: Dictionary = result["data"]

        var token: String = data.get("access_token", "")
        var user: Variant = data.get("user", {})

        if token.is_empty() or not user is Dictionary:

            return {
                "ok": false,
                "status": result["status"],
                "data": {
                    "detail": "Invalid login response."
                }
            }

        access_token = token
        current_user = user

    return result


# --------------------------------------------------
# LOGOUT
# --------------------------------------------------

func logout() -> Dictionary:

    if access_token.is_empty():

        return {
            "ok": true,
            "status": 204,
            "data": {}
        }

    var result = await _request_json(
        HTTPClient.METHOD_POST,
        "/auth/logout",
        {},
        true
    )

    # Clear local authentication regardless of
    # whether the server received the logout request.

    access_token = ""
    current_user = {}

    return result


# --------------------------------------------------
# USER PROFILE
# --------------------------------------------------

func get_profile() -> Dictionary:

    return await _request_json(
        HTTPClient.METHOD_GET,
        "/users/me"
    )


# --------------------------------------------------
# CHARACTER COLLECTION
# --------------------------------------------------

func get_characters() -> Dictionary:

    return await _request_json(
        HTTPClient.METHOD_GET,
        "/characters"
    )


func get_character(
    instance_id: int
) -> Dictionary:

    return await _request_json(
        HTTPClient.METHOD_GET,
        "/characters/%d" % instance_id
    )


# --------------------------------------------------
# CHARACTER PROGRESSION
# --------------------------------------------------

func add_character_experience(
    instance_id: int,
    amount: int
) -> Dictionary:

    return await _request_json(
        HTTPClient.METHOD_POST,
        "/characters/%d/experience" % instance_id,
        {
            "amount": amount
        }
    )


# --------------------------------------------------
# INTERNAL HTTP REQUEST HANDLER
# --------------------------------------------------

func _request_json(
    method: HTTPClient.Method,
    path: String,
    body: Dictionary = {},
    authenticated: bool = true
) -> Dictionary:

    var http := HTTPRequest.new()

    add_child(http)

    var headers := PackedStringArray([
        "Content-Type: application/json"
    ])

    # Add authentication header.

    if authenticated:

        if access_token.is_empty():

            http.queue_free()

            return {
                "ok": false,
                "status": 0,
                "data": {
                    "detail": "Not logged in."
                }
            }

        headers.append(
            "Authorization: Bearer " + access_token
        )

    # Convert request body to JSON.

    var request_body := ""

    if method != HTTPClient.METHOD_GET:

        request_body = JSON.stringify(body)

    # Send HTTP request.

    var error: Error = http.request(
        base_url + path,
        headers,
        method,
        request_body
    )

    if error != OK:

        http.queue_free()

        return {
            "ok": false,
            "status": 0,
            "data": {
                "detail": "HTTP request error: %s" % error
            }
        }

    # Wait for HTTPRequest to finish.

    var response: Array = await http.request_completed

    var result_code: int = response[0]
    var response_code: int = response[1]
    var response_body: PackedByteArray = response[3]

    http.queue_free()

    # Handle transport errors.

    if result_code != HTTPRequest.RESULT_SUCCESS:

        return {
            "ok": false,
            "status": 0,
            "data": {
                "detail": "HTTP transport failed. Result: %d" % result_code
            }
        }

    # Parse response.

    var parsed: Variant = {}

    if not response_body.is_empty():

        var raw_text := response_body.get_string_from_utf8()

        var json_value: Variant = JSON.parse_string(raw_text)

        if json_value != null:

            parsed = json_value

        else:

            parsed = {
                "raw": raw_text
            }

    # Return standardized result.

    return {
        "ok": response_code >= 200 and response_code < 300,
        "status": response_code,
        "data": parsed
    }
