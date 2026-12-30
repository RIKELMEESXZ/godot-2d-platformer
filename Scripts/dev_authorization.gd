class_name DevAuthorization
extends RefCounted

const TOKEN_PREFIX: String = "ACDEV1"
const GRANT_AMOUNT: int = 5000
const RSA_2048_SIG_BYTES: int = 256

# Somente a CHAVE PUBLICA RSA-2048 permanece no jogo para validacao offline.
# A chave privada e o emissor permanecem estritamente fora do repositorio Git, do APK e da Web.
const PUBLIC_KEY_PEM: String = """-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAyYsHRSmApUmIAhWWWbeQ
nk8V+0VQOGwfmzgQF81l6GuNO803WO6X/qlQKNYeelgo5veu5EN/cjPy9lX5N0Rk
c6LqvXBx5ii0noJJ+byO7CcISSOeyRMzDHHjy6VMVB6io+pK4gkH5irVIu5GPv9W
JGF6DemCLSmiCMcDbRkxepcSkE7Hh81esuf4b80SXlTLa1hpkxi+MYIL5BS9LFu5
e0z08PCfqm5aMIx6+5BcyW1yOzfRq6JpSGcsTlAUYxKVZJT7unZNrgePSljne0bW
1CQVFi+hlTGp3qVVLG9J5+4/T9kU+f4fq6BxTI+CvmXjLl1KGalFZ8dMWszQkD+I
5wIDAQAB
-----END PUBLIC KEY-----"""


static func build_canonical_message(player_id: String, amount: int, nonce: String) -> String:
	return "%s|%s|%d|%s" % [TOKEN_PREFIX, player_id.strip_edges(), amount, nonce.strip_edges()]


static func sha256_bytes(text: String) -> PackedByteArray:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(text.to_utf8_buffer())
	return hc.finish()


static func base64url_encode(raw: PackedByteArray) -> String:
	var b64 := Marshalls.raw_to_base64(raw)
	return b64.replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


static func base64url_decode(b64u: String) -> PackedByteArray:
	var s := b64u.strip_edges().replace("-", "+").replace("_", "/")
	var rem := s.length() % 4
	if rem == 2:
		s += "=="
	elif rem == 3:
		s += "="
	elif rem == 1:
		return PackedByteArray()
	return Marshalls.base64_to_raw(s)


static func _strip_whitespace(text: String) -> String:
	var rx := RegEx.new()
	rx.compile("\\s+")
	return rx.sub(text, "", true)


static func verify_token(raw_token: String, player_id: String, override_pub_pem: String = "") -> Dictionary:
	var clean_pid := player_id.strip_edges()
	if clean_pid.length() < 8:
		return {"valid": false, "reason": "invalid_profile", "error": "ID DE PERFIL INVÁLIDO."}

	var token := _strip_whitespace(raw_token)
	if token.is_empty():
		return {"valid": false, "reason": "empty", "error": "INSIRA UM CÓDIGO DE AUTORIZAÇÃO."}

	var parts := token.split(".", false)
	if parts.size() != 4:
		return {"valid": false, "reason": "malformed", "error": "FORMATO DE CÓDIGO INVÁLIDO."}

	var prefix := parts[0]
	var amount_str := parts[1]
	var nonce := parts[2]
	var sig_b64u := parts[3]

	if prefix != TOKEN_PREFIX:
		return {"valid": false, "reason": "wrong_prefix", "error": "VERSÃO DE AUTORIZAÇÃO NÃO RECONHECIDA."}
	if not amount_str.is_valid_int():
		return {"valid": false, "reason": "bad_amount", "error": "VALOR DE AUTORIZAÇÃO INVÁLIDO."}
	var amount := int(amount_str)
	if amount != GRANT_AMOUNT:
		return {"valid": false, "reason": "wrong_amount", "error": "VALOR DE AUTORIZAÇÃO NÃO PERMITIDO."}

	var nonce_rx := RegEx.new()
	nonce_rx.compile("^[A-Za-z0-9_-]{6,32}$")
	if nonce_rx.search(nonce) == null:
		return {"valid": false, "reason": "bad_nonce", "error": "IDENTIFICADOR DE EMISSÃO INVÁLIDO."}

	var sig_bytes := base64url_decode(sig_b64u)
	if sig_bytes.size() != RSA_2048_SIG_BYTES:
		return {"valid": false, "reason": "bad_sig_len", "error": "ASSINATURA CRIPTOGRÁFICA INVÁLIDA."}

	var pem := override_pub_pem if not override_pub_pem.is_empty() else PUBLIC_KEY_PEM
	var pub_key := CryptoKey.new()
	if pub_key.load_from_string(pem, true) != OK:
		return {"valid": false, "reason": "key_load_error", "error": "FALHA INTERNA NA CHAVE DE VERIFICAÇÃO."}

	var msg := build_canonical_message(clean_pid, amount, nonce)
	var digest := sha256_bytes(msg)
	var crypto := Crypto.new()
	if not crypto.verify(HashingContext.HASH_SHA256, digest, sig_bytes, pub_key):
		return {"valid": false, "reason": "bad_signature", "error": "CÓDIGO INVÁLIDO OU NÃO CORRESPONDE A ESTE PERFIL."}

	return {
		"valid": true,
		"reason": "ok",
		"amount": amount,
		"nonce": nonce,
		"player_id": clean_pid,
	}
