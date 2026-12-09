@tool
class_name UUID
extends RefCounted
## UUID representation according to RFC 9562.
## 
## This class allows you to create and use UUIDs. There are two generators
## available for each of versions 4 and 7, and a name-based v5 generator. With
## given strings in the correct format, you can generate UUIDs for versions 1
## through 8, except for version 2. You can also generate Nil and Max UUIDs.
## Further information is available on the respective methods.

## Standard namespaces according to RFC 9562 for Version 5 UUIDs.
const NAMESPACE_DNS: String = "6ba7b810-9dad-11d1-80b4-00c04fd430c8"

## Standard namespaces according to RFC 9562 for Version 5 UUIDs.
const NAMESPACE_URL: String = "6ba7b811-9dad-11d1-80b4-00c04fd430c8"

## Standard namespaces according to RFC 9562 for Version 5 UUIDs.
const NAMESPACE_OID: String = "6ba7b812-9dad-11d1-80b4-00c04fd430c8"

## Standard namespaces according to RFC 9562 for Version 5 UUIDs.
const NAMESPACE_X500: String = "6ba7b814-9dad-11d1-80b4-00c04fd430c8"

## A UUID consists of 16 bytes (128 bits).
const _UUID_SIZE: int = 16

## Used to validate the UUID. Represents the correct format for versions 1
## through 8, excluding version 2.[br][br]
## RFC 9562: UUIDv2 is for DCE Security UUIDs (see [C309] and [C311]). As such,
## the definition of these UUIDs is outside the scope of this specification.
const _VALIDATION: String = r"(?i)\A[0-9a-f]{8}-[0-9a-f]{4}-[13-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z"

## Used to validate the UUID.
static var _validation_regex: RegEx = RegEx.create_from_string(_VALIDATION, false)

## Used to access Godot's cryptographic functions.
static var _crypto: Crypto = Crypto.new()

## Used to access Godot's hashing functions.
static var _hashing: HashingContext = HashingContext.new()

## Don't mess with this variable directly.
var _uuid: PackedByteArray = PackedByteArray()


## Creates a UUIDv4 using pseudo-random numbers. If speed is a priority, this
## method should be used. If cryptographic security is more important,
## [method UUID.v4_secure] should be used.[br][br]
## RFC 9562: UUIDv4 is meant for generating UUIDs from truly random or
## pseudorandom numbers.
static func v4() -> UUID:
    var uuid: UUID = UUID.new()
    uuid._uuid.encode_u32(0, randi())
    uuid._uuid.encode_u32(4, randi())
    uuid._uuid.encode_u32(8, randi())
    uuid._uuid.encode_u32(12, randi())
    uuid._uuid[6] = (uuid._uuid[6] & 0x0f) | 0x40
    uuid._uuid[8] = (uuid._uuid[8] & 0x3f) | 0x80
    return uuid


## Creates a UUIDv4 using Godot's cryptographic functionalities. If
## cryptographic security is important, this method should be preferred. If
## speed is more important, [method UUID.v4] should be used.[br][br]
## RFC 9562: UUIDv4 is meant for generating UUIDs from truly random or
## pseudorandom numbers.
static func v4_secure() -> UUID:
    var uuid: UUID = UUID.new()
    uuid._uuid = _crypto.generate_random_bytes(_UUID_SIZE)
    uuid._uuid[6] = (uuid._uuid[6] & 0x0f) | 0x40
    uuid._uuid[8] = (uuid._uuid[8] & 0x3f) | 0x80
    return uuid


## Creates a deterministic UUIDv5 using a namespace in UUID format and a name as
## a string. The default UUIDs for DNS, URL, OID, and X.500 can be used with the
## constants [constant NAMESPACE_DNS], [constant NAMESPACE_URL],
## [constant NAMESPACE_OID], and [constant NAMESPACE_X500]. If an error occurs
## during generation, a Nil UUID is returned.
## [codeblock lang=gdscript]
## UUID.v5(UUID.from_string(NAMESPACE_DNS), "www.example.com")
## [/codeblock]
static func v5(namespace_uuid: UUID, name: String) -> UUID:
    if namespace_uuid == null or name.is_empty():
        return UUID.nil()
    if _hashing.start(HashingContext.HASH_SHA1) != OK:
        return UUID.nil()
    if _hashing.update(namespace_uuid._uuid) != OK:
        return UUID.nil()
    if _hashing.update(name.to_utf8_buffer()) != OK:
        return UUID.nil()
    var uuid: UUID = UUID.new()
    uuid._uuid = _hashing.finish().slice(0, _UUID_SIZE)
    uuid._uuid[6] = (uuid._uuid[6] & 0x0f) | 0x50
    uuid._uuid[8] = (uuid._uuid[8] & 0x3f) | 0x80
    return uuid


## Creates a UUIDv7 using pseudo-random numbers. If speed is a priority, this
## method should be used. If cryptographic security is more important,
## [method UUID.v7_secure] should be used.[br][br]
## RFC 9562: UUUIDv7 features a time-ordered value field derived from the widely
## implemented and well-known Unix Epoch timestamp source, the number of
## milliseconds since midnight 1 Jan 1970 UTC, leap seconds excluded.
static func v7() -> UUID:
    var unix_ms: int = int(floor(Time.get_unix_time_from_system() * 1000.0))
    var uuid: UUID = UUID.new()
    uuid._uuid[0] = (unix_ms >> 40) & 0xff
    uuid._uuid[1] = (unix_ms >> 32) & 0xff
    uuid._uuid[2] = (unix_ms >> 24) & 0xff
    uuid._uuid[3] = (unix_ms >> 16) & 0xff
    uuid._uuid[4] = (unix_ms >> 8) & 0xff
    uuid._uuid[5] = unix_ms & 0xff
    uuid._uuid.encode_u16(6, randi() & 0xffff)
    uuid._uuid.encode_u32(8, randi())
    uuid._uuid.encode_u32(12, randi())
    uuid._uuid[6] = (uuid._uuid[6] & 0x0f) | 0x70
    uuid._uuid[8] = (uuid._uuid[8] & 0x3f) | 0x80
    return uuid


## Creates a UUIDv7 using Godot's cryptographic functionalities. If
## cryptographic security is important, this method should be preferred. If
## speed is more important, [method UUID.v7] should be used.[br][br]
## RFC 9562: UUUIDv7 features a time-ordered value field derived from the widely
## implemented and well-known Unix Epoch timestamp source, the number of
## milliseconds since midnight 1 Jan 1970 UTC, leap seconds excluded.
static func v7_secure() -> UUID:
    var unix_ms: int = int(floor(Time.get_unix_time_from_system() * 1000.0))
    var uuid: UUID = UUID.new()
    uuid._uuid = _crypto.generate_random_bytes(_UUID_SIZE)
    uuid._uuid[0] = (unix_ms >> 40) & 0xff
    uuid._uuid[1] = (unix_ms >> 32) & 0xff
    uuid._uuid[2] = (unix_ms >> 24) & 0xff
    uuid._uuid[3] = (unix_ms >> 16) & 0xff
    uuid._uuid[4] = (unix_ms >> 8) & 0xff
    uuid._uuid[5] = unix_ms & 0xff
    uuid._uuid[6] = (uuid._uuid[6] & 0x0f) | 0x70
    uuid._uuid[8] = (uuid._uuid[8] & 0x3f) | 0x80
    return uuid


## Creates a UUID from the given string if the format matches one of the
## supported UUID versions (see [constant UUID._VALIDATION]). Returns the UUID
## if the format was correct, otherwise a Nil UUID is returned.[br]
## Nil and Max UUIDs are rejected and, ironically, are created as Nil UUIDs. If
## you want to create one of these, you should use [method UUID.nil] or
## [method UUID.max], respectively.
static func from_string(string: String) -> UUID:
    if _validation_regex.search(string) == null:
        return UUID.nil()
    var uuid: UUID = UUID.new()
    uuid._uuid = string.replace("-", "").hex_decode()
    return uuid


## Creates a Nil UUID (all bits are set to zero).[br]
## It looks like this: [code]00000000-0000-0000-0000-000000000000[/code]
static func nil() -> UUID:
    return UUID.new()


## Creates a Max UUID (all bits are set to one).[br]
## It looks like this: [code]ffffffff-ffff-ffff-ffff-ffffffffffff[/code]
static func max() -> UUID:
    var uuid: UUID = UUID.new()
    uuid._uuid.fill(0xff)
    return uuid


## The given string is checked for its format. If it matches the format of one
## of the supported UUID versions (see [constant UUID._VALIDATION]),
## [code]true[/code] is returned. If the format does not match that of a UUID,
## or if it is a Nil or Max UUID, [code]false[/code] is returned.
static func is_string_valid(string: String) -> bool:
    return _validation_regex.search(string) != null


## Use this method to sort an array of UUIDs.
## [codeblock lang=gdscript]
## var uuid_array: Array[UUID] = [UUID.v4(), UUID.v4()]
## uuid_array.sort_custom(UUID.sort_uuids) # ascending order
## uuid_array.reverse()                    # descending order
## [/codeblock]
static func sort_uuids(a: UUID, b: UUID) -> bool:
    for i: int in range(_UUID_SIZE):
        if a._uuid[i] != b._uuid[i]:
            return a._uuid[i] < b._uuid[i]
    return false


## [code]UUID.new()[/code] should not be used. It creates a Nil UUID. To intentionally create
## a Nil UUID, use [method UUID.nil].
## To create a UUID of a specific version, use only the static methods, such as 
## [method UUID.v4], [method UUID.v5] or [method UUID.v7].
func _init() -> void:
    _uuid.resize(_UUID_SIZE)


## Returns the UUID as a string.
func _to_string() -> String:
    return "%02x%02x%02x%02x-%02x%02x-%02x%02x-%02x%02x-%02x%02x%02x%02x%02x%02x" % Array(_uuid)


## Returns the version of the UUID as an [code]int[/code].[br][br]
## RFC 9562: The version number is in the most significant 4 bits of octet 6
## (bits 48 through 51 of the UUID)
func get_version() -> int:
    return _uuid[6] >> 4


## Checks whether the UUID is in the correct format. If it is valid, it returns
## [code]true[/code], otherwise it returns [code]false[/code]. Normally, only
## valid UUIDs are created, and in the event of an error, a Nil UUID is created.
## However, if the [member UUID._uuid] value is modified directly, this behavior
## is no longer guaranteed.
func is_valid() -> bool:
    return _validation_regex.search(self.to_string()) != null


## Returns [code]true[/code] if the UUID is a Nil UUID, otherwise it returns
## [code]false[/code].
func is_nil() -> bool:
    return self.equals(UUID.nil())


## Returns [code]true[/code] if the UUID is a Max UUID, otherwise it returns
## [code]false[/code].
func is_max() -> bool:
    return self.equals(UUID.max())


## Compares the UUID with the other given UUID to see if they are the same.
## Being the same means that the other UUID is the same as this one or has the
## same internal content. If they are the same, [code]true[/code] is returned.
## If the argument is [code]null[/code] or the content differs,
## [code]false[/code] is returned.
func equals(other: UUID) -> bool:
    return (other == self) or (other != null and _uuid == other._uuid)
