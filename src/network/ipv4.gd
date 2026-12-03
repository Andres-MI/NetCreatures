class_name IPv4
extends RefCounted
## Pure IPv4 helpers. Addresses are ints (0..0xFFFFFFFF); -1 means "invalid".
## Parsing is strict: exactly 4 decimal octets of 1-3 ASCII digits, 0-255.
## Leading zeros ("01.2.3.4") are rejected to avoid octal confusion.
## Only prefixes 0..30 have usable hosts (/31 and /32 report 0 hosts).


static func parse(text: Variant) -> int:
	if typeof(text) != TYPE_STRING:
		return -1
	var parts: PackedStringArray = (text as String).split(".")
	if parts.size() != 4:
		return -1
	var v: int = 0
	for p: String in parts:
		var n: int = _parse_octet(p)
		if n < 0:
			return -1
		v = (v << 8) | n
	return v


static func _parse_octet(p: String) -> int:
	if p.is_empty() or p.length() > 3:
		return -1
	if p.length() > 1 and p.begins_with("0"):
		return -1
	for i: int in p.length():
		var code: int = p.unicode_at(i)
		if code < 48 or code > 57:
			return -1
	var n: int = p.to_int()
	return n if n <= 255 else -1


static func to_int(text: String) -> int:
	return parse(text)


static func from_int(value: int) -> String:
	return "%d.%d.%d.%d" % [(value >> 24) & 255, (value >> 16) & 255, (value >> 8) & 255, value & 255]


static func is_valid_prefix(prefix: int) -> bool:
	return prefix >= 0 and prefix <= 32


## Mask as int for a prefix (0..32); -1 if the prefix is out of range.
static func mask_int(prefix: int) -> int:
	if not is_valid_prefix(prefix):
		return -1
	return (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF


static func prefix_to_mask(prefix: int) -> String:
	var m: int = mask_int(prefix)
	return "" if m < 0 else from_int(m)


## Dotted mask to prefix length; -1 if not a valid contiguous mask.
static func mask_to_prefix(mask_text: String) -> int:
	var m: int = parse(mask_text)
	if m < 0:
		return -1
	var inv: int = (~m) & 0xFFFFFFFF
	if (inv & (inv + 1)) != 0:  # inverted mask must be 2^k - 1
		return -1
	var p: int = 32
	while inv > 0:
		inv >>= 1
		p -= 1
	return p


static func is_valid_mask(mask_text: String) -> bool:
	return mask_to_prefix(mask_text) >= 0


static func network_address(ip: int, prefix: int) -> int:
	return ip & mask_int(prefix)


static func broadcast_address(ip: int, prefix: int) -> int:
	return (ip & mask_int(prefix)) | ((~mask_int(prefix)) & 0xFFFFFFFF)


## First usable host, or -1 if the prefix has no hosts (>30).
static func first_host(ip: int, prefix: int) -> int:
	return network_address(ip, prefix) + 1 if prefix <= 30 else -1


static func last_host(ip: int, prefix: int) -> int:
	return broadcast_address(ip, prefix) - 1 if prefix <= 30 else -1


static func host_count(prefix: int) -> int:
	if prefix < 0 or prefix > 30:
		return 0
	return (1 << (32 - prefix)) - 2


static func contains(network: int, prefix: int, ip: int) -> bool:
	var m: int = mask_int(prefix)
	return m >= 0 and (ip & m) == (network & m)


static func is_private_rfc1918(ip: int) -> bool:
	return (ip & 0xFF000000) == 0x0A000000 \
		or (ip & 0xFFF00000) == 0xAC100000 \
		or (ip & 0xFFFF0000) == 0xC0A80000


static func is_loopback(ip: int) -> bool:
	return (ip & 0xFF000000) == 0x7F000000


static func is_apipa(ip: int) -> bool:
	return (ip & 0xFFFF0000) == 0xA9FE0000
