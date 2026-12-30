class_name DevAuthorization
extends RefCounted

const GRANT_AMOUNT: int = 5000
const HASH_SALT: String = "AC_DEV_GRANT_V1253_SALT::rk7tts"
const HASH_ROUNDS: int = 2000

# Somente o hash SHA-256 com salt permanece no codigo; nenhuma senha em texto puro e armazenada no repositorio.
const EXPECTED_PASSWORD_HASH: String = "6ff24a0418adf6fdf7acdfe1c41aac451f5b74dd2a296f660e81ff1ba991a313"


static func compute_password_hash(raw_password: String, salt: String = HASH_SALT, rounds: int = HASH_ROUNDS) -> String:
	var data: PackedByteArray = ("%s|%s" % [salt, raw_password]).to_utf8_buffer()
	var hc := HashingContext.new()
	for _i in range(maxi(1, rounds)):
		hc.start(HashingContext.HASH_SHA256)
		hc.update(data)
		data = hc.finish()
	return data.hex_encode().to_lower()


static func _constant_time_equals(a: String, b: String) -> bool:
	if a.length() != b.length():
		return false
	var diff := 0
	for i in range(a.length()):
		diff |= a.unicode_at(i) ^ b.unicode_at(i)
	return diff == 0


static func verify_password(raw_password: String, override_expected_hash: String = "") -> Dictionary:
	var candidate := raw_password.strip_edges()
	if candidate.is_empty():
		return {"valid": false, "reason": "empty", "error": "SENHA INCORRETA."}

	var target_hash := override_expected_hash.strip_edges().to_lower() if not override_expected_hash.is_empty() else EXPECTED_PASSWORD_HASH
	var computed := compute_password_hash(candidate)
	if not _constant_time_equals(computed, target_hash):
		return {"valid": false, "reason": "wrong_password", "error": "SENHA INCORRETA."}

	return {
		"valid": true,
		"reason": "ok",
		"amount": GRANT_AMOUNT,
		"message": "SENHA CORRETA! +5.000 MOEDAS CREDITADAS.",
	}
