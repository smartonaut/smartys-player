import CommonCrypto
import CryptoKit
import Foundation

/// Sicherheits-Passwort-Feature: Entschlüsselung der Panel-Lines.
///
/// Vertrag (aus `iptv-backend/app/crypto.py`, Android `SecCrypto.kt`,
/// Desktop `SecCrypto.kt`) — bindend, nicht verhandelbar:
///  - Key: PBKDF2-HMAC-SHA256, 32 Byte, Iterationen aus der API-Antwort
///    (Standard 310.000), Salt = base64-dekodiertes `salt`-Feld.
///  - Cipher: AES-256-GCM. Token = base64(nonce[12] || ciphertext + tag[16]).
///  - AAD = "smartys-iptv-sec:" + Player-ID (UTF-8) — bindet den Ciphertext
///    an genau diesen Player.
///  - Bei falschem Passwort: nil, niemals Absturz.
enum SecCrypto {
    static let aadPrefix = "smartys-iptv-sec:"

    enum CryptoError: LocalizedError {
        case badSalt
        case keyDerivation

        var errorDescription: String? {
            switch self {
            case .badSalt: return "Der Salt des Panels ist beschädigt."
            case .keyDerivation: return "Der Schlüssel konnte nicht berechnet werden."
            }
        }
    }

    static func deriveKey(password: String,
                          saltB64: String,
                          iterations: Int) throws -> SymmetricKey {
        guard let salt = Data(base64Encoded: saltB64), !salt.isEmpty else {
            throw CryptoError.badSalt
        }
        let passwordBytes = Array(password.utf8)
        var derived = [UInt8](repeating: 0, count: 32)
        let rounds = UInt32(max(1, iterations))

        let status: Int32 = passwordBytes.withUnsafeBytes { pwRaw in
            let pwPtr = pwRaw.bindMemory(to: Int8.self).baseAddress
            return salt.withUnsafeBytes { saltRaw in
                let saltPtr = saltRaw.bindMemory(to: UInt8.self).baseAddress
                return CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2),
                                            pwPtr, passwordBytes.count,
                                            saltPtr, salt.count,
                                            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                                            rounds,
                                            &derived, derived.count)
            }
        }
        guard status == kCCSuccess else { throw CryptoError.keyDerivation }
        return SymmetricKey(data: Data(derived))
    }

    static func decrypt(tokenB64: String, key: SymmetricKey, playerId: String) -> String? {
        guard let raw = Data(base64Encoded: tokenB64), raw.count >= 12 + 16 else { return nil }
        let nonceData = raw.prefix(12)
        let body = raw.dropFirst(12)
        let ciphertext = body.dropLast(16)
        let tag = body.suffix(16)

        guard let nonce = try? AES.GCM.Nonce(data: nonceData),
              let box = try? AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertext, tag: tag) else {
            return nil
        }
        let aad = Data("\(aadPrefix)\(playerId)".utf8)
        guard let plain = try? AES.GCM.open(box, using: key, authenticating: aad) else { return nil }
        return String(data: plain, encoding: .utf8)
    }
}
