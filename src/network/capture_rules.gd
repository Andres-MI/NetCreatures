class_name CaptureRules
extends RefCounted
## Pure check of a creature's capture_requirement against a CaptureNetwork.

const CLASS_RANK: Dictionary = {"C": 0, "B": 1, "A": 2}


## Class of a network by its address (RFC 1918 blocks), "" if none.
static func network_class(address: String) -> String:
	var ip: int = IPv4.parse(address)
	if ip < 0:
		return ""
	if (ip & 0xFF000000) == 0x0A000000:
		return "A"
	if (ip & 0xFFF00000) == 0xAC100000:
		return "B"
	if (ip & 0xFFFF0000) == 0xC0A80000:
		return "C"
	return ""


static func can_capture(requirement: Dictionary, network: CaptureNetwork) -> bool:
	match requirement.get("kind", ""):
		"class":
			var need: String = str(requirement.get("min_class", ""))
			var have: String = network_class(network.address)
			if not CLASS_RANK.has(need) or not CLASS_RANK.has(have):
				return false
			return int(CLASS_RANK[have]) >= int(CLASS_RANK[need])
		"subnet":
			var want: int = IPv4.parse(requirement.get("network", ""))
			var mine: int = IPv4.parse(network.address)
			return want >= 0 and mine >= 0 \
				and int(requirement.get("prefix", -1)) == network.prefix \
				and want == IPv4.network_address(mine, network.prefix)
		"min_hosts":
			return IPv4.host_count(network.prefix) >= int(requirement.get("min_hosts", 1 << 40))
	return false
