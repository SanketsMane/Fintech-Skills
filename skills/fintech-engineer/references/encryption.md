# Encryption

## Purpose
Protect financial and personal data in transit and at rest, using primitives correctly, with keys that can be rotated.

## Principles
- Use vetted, high-level libraries. Never assemble your own construction from primitives.
- Encryption without key management is theatre.
- Encrypt what you must store; **do not store what you do not need**. Deletion beats encryption.
- Hashing, encryption and encoding are three different things. Base64 is not security.

## Rules

1. **In transit**: TLS 1.2+ everywhere, including service-to-service and to the database. Verify certificates; never disable verification "temporarily".
2. **At rest**: full-disk/volume encryption is table stakes and is *not* field-level protection. Encrypt sensitive fields individually where the threat model includes DB access.
3. **Symmetric encryption**: AES-256-GCM or ChaCha20-Poly1305 — authenticated encryption only. Never ECB. Never CBC without a separate MAC (and prefer AEAD anyway).
4. **Unique nonce/IV per encryption**, generated from a CSPRNG, never reused with the same key.
5. **Envelope encryption**: a KMS-held master key encrypts per-record or per-tenant data keys. Store the encrypted data key alongside the ciphertext plus a key version.
6. **Passwords are hashed, never encrypted**: Argon2id/scrypt/bcrypt. -> `authentication.md`
7. **Integrity checks use HMAC-SHA-256+**, compared in constant time.
8. **Card data**: do not store PAN/CVV unless you are certified to. Use provider tokenization. CVV must never be stored after authorization. -> `pii-protection.md`
9. **Searchable encrypted fields** need a deterministic blind index (HMAC of a normalized value with a separate key) — never reuse the encryption key, and understand it leaks equality.
10. **Key rotation** is designed in: version every ciphertext, support decrypting with old keys while encrypting with the new one, and have a re-encryption job.
11. **Randomness** from a CSPRNG (`crypto.randomBytes`, `SecureRandom`, `secrets`), never `Math.random()`/`Random()` for anything security- or money-related (tokens, OTPs, ids, salts).

## What to encrypt at field level
Typically: bank account numbers, tokenized card references you own, government ids (Aadhaar/PAN/SSN), KYC document contents, full addresses, date of birth, and any free-text field that may contain the above.

Store a masked, non-sensitive copy for display (`•••• 4321`) so the encrypted value is rarely decrypted.

## Implementation guidance

```ts
import { randomBytes, createCipheriv, createDecipheriv } from 'crypto';

export function encryptField(plaintext: string, dataKey: Buffer, keyVersion: number) {
  const iv = randomBytes(12);
  const cipher = createCipheriv('aes-256-gcm', dataKey, iv);
  const ct = Buffer.concat([cipher.update(plaintext, 'utf8'), cipher.final()]);
  const tag = cipher.getAuthTag();
  return { v: keyVersion, iv: iv.toString('base64'), ct: ct.toString('base64'), tag: tag.toString('base64') };
}

export function decryptField(blob: EncryptedBlob, dataKeyForVersion: (v: number) => Buffer) {
  const d = createDecipheriv('aes-256-gcm', dataKeyForVersion(blob.v), Buffer.from(blob.iv, 'base64'));
  d.setAuthTag(Buffer.from(blob.tag, 'base64'));
  return Buffer.concat([d.update(Buffer.from(blob.ct, 'base64')), d.final()]).toString('utf8');
}
```

Blind index for lookup:
```ts
const index = hmacSha256(normalize(accountNumber), BLIND_INDEX_KEY);  // separate key, stored for equality search
```

## Hashing vs encryption vs tokenization

| Need | Use |
| --- | --- |
| Verify a password | Argon2id hash |
| Verify a webhook payload | HMAC-SHA-256 |
| Store data you must read back | AES-256-GCM + KMS |
| Avoid storing card data at all | Provider tokenization |
| Deduplicate without storing the value | Keyed hash (HMAC), with the key protected |
| Deidentify for analytics | Irreversible hash + salt per dataset, or aggregation |

## Common mistakes
- AES-CBC with a fixed IV, or an IV derived from the record id.
- Encrypting but keeping the key in the same database, in the same repo, or in the same env var forever.
- `Math.random()` for OTPs, reset tokens or transaction references.
- Storing the CVV "for retries".
- Decrypting an entire table into memory for a search because no blind index exists.
- Comparing HMACs with `==`, enabling timing attacks.
- Assuming disk encryption protects against SQL injection or a leaked backup credential — it does not.
- No key version in the ciphertext, making rotation impossible without downtime.

## Review checklist
- [ ] TLS enforced end to end, certificate verification on
- [ ] AEAD cipher, unique nonce per operation
- [ ] Keys in a KMS/vault, envelope encryption, versioned ciphertext
- [ ] Rotation path and re-encryption job exist
- [ ] Passwords hashed with a modern KDF
- [ ] No prohibited card data stored; tokenization used
- [ ] Blind index (separate key) for any searchable encrypted field
- [ ] CSPRNG for all security-relevant randomness
- [ ] Constant-time comparison for MACs and tokens
- [ ] Masked display values stored to minimise decryption
