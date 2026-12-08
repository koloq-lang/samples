# Vault — Secure Secrets & Password Manager

`Vault` is a Koloq application and library (`module vault`) demonstrating advanced, end-to-end integration of standard library modules: cryptography, relational persistence, interchange formats, and terminal user ergonomics.

It provides a standalone Zero-Knowledge vault combining:
- Key derivation with **Argon2id** (memory-hard, ASIC/GPU resistant).
- Authenticated encryption **AEAD** (**AES-256-GCM** or **ChaCha20-Poly1305**) with random CSPRNG nonces and associated data (AAD).
- Asymmetric **Ed25519** digital signatures for backup authentication and integrity.
- High-entropy password and mnemonic **Diceware** passphrase generation.
- Password rotation history and traceability.
- Automated security audit with weak password and duplicate detection.
- Enriched terminal user interface with aligned tables and ANSI formatting.

---

## 1. Key Features

### Cryptographic Security (Zero-Knowledge)
* **Argon2id KDF**: Memory-hard master key derivation (configurable time, memory KiB, and parallelism).
* **HKDF Subkey Derivation**: Strict separation between Data Encryption Key (DEK) and unlock verification token.
* **AEAD Authenticated Encryption**: AES-256-GCM or ChaCha20-Poly1305 with unique 12-byte nonces and AAD validation (UUID and bound metadata).
* **Ed25519 Digital Signatures**: Keypair generated at initialization; exported backup archives are automatically signed.
* **Constant-Time Comparisons**: Protection against timing attacks.

### Generation & Entropy
* **Uniform CSPRNG**: Modulo bias elimination via rejection sampling.
* **Diceware Passphrase Generation**: Mnemonic passphrases made from random words chosen from a standardized dictionary (> 2000 words).
* **Tokens & API Keys**: Random token generation with hexadecimal or base64 encoding.
* **Entropy Evaluation**: Shannon theoretical entropy calculation in bits ($E = L \times \log_2(R)$) with visual tier classification.

### Relational Storage & Secret Management
* **Local SQLite Database (`db`)**: Relational tables for metadata, hierarchical folders, encrypted entries, and password history.
* **Password Rotation & History**: Automatic encrypted archiving of earlier versions when updating a secret.
* **Universal Identifiers (`uuid`)**: Random UUID v4 and sortable time-ordered UUID v7.
* **Folders & Favorites**: Tree-structured organization and favorite entry markers (`*`).

### Vault Security Audit
* Global security assessment of vault secrets:
  * Detection of weak passwords (< 50 bits of entropy).
  * Detection of reused passwords (duplicates).
  * Average entropy calculation and health score out of 100.
  * Targeted filtering via `--weak` and `--duplicates`.

---

## 2. Standard Koloq Modules Used

| Module | Usage |
|---|---|
| `crypto` | CSPRNG random numbers `random_bytes()`, constant-time comparison `constant_time_equals()` |
| `crypto.kdf` | Memory-hard derivation `argon2id()`, subkey derivation `hkdf()` |
| `crypto.cipher` | AEAD encryption and sealing `seal()` / `open()` (AES-256-GCM & ChaCha20-Poly1305) |
| `crypto.sign` | Asymmetric keypairs `ed25519_keypair()`, signing `ed25519_sign()`, verification `ed25519_verify()` |
| `db` | SQLite relational persistence via FFI (tables, prepared statements, BLOB values, cursors) |
| `uuid` | Universal identifiers `uuid.v4()` and time-ordered `uuid.v7()` |
| `cli` | Option parser, subcommands, and flags |
| `term` | Secure silent input (`read_password`), ANSI styles and colors |
| `encoding.json` | JSON serialization and parsing for payloads and backup archives |
| `encoding.codecs` | Hexadecimal and base64 encoding / decoding |
| `io.file` / `fs` | File manipulation and verification |
| `math` | Logarithmic calculations `log2()` for entropy evaluation |

---

## 3. CLI Command Guide

### Initialization & Status
```bash
# Initialize a new vault with interactive master password prompt
vault init --vault my.vault --cipher aes

# Initialize with ChaCha20-Poly1305
vault init --vault my.vault --cipher chacha

# Check vault status and cryptographic configuration
vault status --vault my.vault
```

### Managing Secrets & Folders
```bash
# Create a folder
vault folder --vault my.vault -a add -n "Projects"

# List folders
vault folder --vault my.vault -a list

# Add a secret
vault add --vault my.vault -t "GitHub" -u "alice" -p "StrongP@ss999!" -U "https://github.com" -f "Projects"

# Retrieve a secret (password masked by default)
vault get --vault my.vault -i "GitHub"

# Reveal plaintext password
vault get --vault my.vault -i "GitHub" -s

# Edit a secret and archive former password (rotation)
vault edit --vault my.vault -i "GitHub" -p "NewSuperRotatedPass#2026" -u "alice-lead"

# View password history for a secret
vault history --vault my.vault -i "GitHub" -s

# Toggle favorite
vault favorite --vault my.vault -i "GitHub"

# List and filter secrets
vault list --vault my.vault
vault list --vault my.vault -q "Git"

# Delete a secret
vault rm --vault my.vault -i "GitHub"
```

### Password & Token Generation
```bash
# Complex alphanumeric password generator (length 24)
vault generate -l 24

# Generator without symbols and excluding ambiguous characters
vault generate -l 16 --avoid-ambiguous --no-symbols

# Diceware passphrase generator (5 words)
vault generate --passphrase --words 5 --separator "-" --capitalize

# Random API token generator (hex or base64)
vault generate --token --token-bytes 32 --token-format hex
vault generate --token --token-bytes 24 --token-format base64
```

### Vault Security Audit
```bash
# Full vault audit
vault audit --vault my.vault

# Filter only weak passwords (< 50 bits)
vault audit --vault my.vault --weak

# Filter only reused duplicate passwords
vault audit --vault my.vault --duplicates
```

### Ed25519 Signed Backups
```bash
# Export a digitally signed backup
vault export --vault my.vault -o backup.vault.bak

# Restore a backup with signature verification
vault import --vault restore.vault -f backup.vault.bak
```

---

## 4. Usage as a Library (`module vault`)

`Vault` is built as a reusable modular library (`.kqs`). It can be imported by other Koloq projects:

```koloq
import vault

// 1. AEAD encryption and decryption
var salt : array<uint8, 0> = vault.CryptoEngine.random_salt()
var mk : array<uint8, 0> = vault.CryptoEngine.derive_master_key("Secret123!", salt, 2, 16384, 1)
var keys : vault.VaultKeys = vault.CryptoEngine.derive_vault_keys(mk, salt)

var enc : vault.EncryptedData = vault.CryptoEngine.seal_secret(keys.data_key, "my-secret", "my-aad", false)
var clear : string = vault.CryptoEngine.open_secret(keys.data_key, enc.nonce, enc.ciphertext, "my-aad", false)

// 2. Diceware generation
var phrase : string = vault.DicewareGenerator.generate_passphrase(6, "-", true, [])
var ent : float64 = vault.DicewareGenerator.evaluate_passphrase_entropy(6, 256)

// 3. Formatted terminal tables
var table : vault.UiTable = vault.UiTable(["Key", "Value"], [15, 25])
table.add_row(["Status", "Active"])
io.print(table.render())
```

---

## 5. Build and Test Validation

From the workspace root:

```bash
# Build: the library (vault.kqs) and executable (vault.kqx)
koloq build -p vault
koloq run -p vault -- --help

# Run automated tests
cd Vault && koloq test
```

Results: **5 automated test suites 100% passing (19 test cases)**:
1. `crypto_test`: Argon2id, HKDF, AES-256-GCM, ChaCha20-Poly1305, Ed25519.
2. `generator_test`: Alphanumeric generator, Diceware, entropy calculation, token generation.
3. `ui_test`: ANSI styling, string masking, table rendering.
4. `vault_test`: Domain models, JSON serialization, SQLite CRUD operations, password history archiving.
5. `commands_test`: End-to-end command integration flow (init, status, add, get, edit, history, list, audit, signed export/import, rm).
