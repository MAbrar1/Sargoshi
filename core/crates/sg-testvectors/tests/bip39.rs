//! The recovery phrase against the official BIP-39 test vectors (English, 24 words).
use sg_crypto::recovery::RecoveryEntropy;
use sg_testvectors::{field, hex, load};

type TestResult = Result<(), String>;

#[test]
fn official_bip39_vectors() -> TestResult {
    let records = load("bip39_24.txt")?;
    assert_eq!(records.len(), 8);
    for r in &records {
        let id = field(r, 0)?;
        let entropy: [u8; 32] = hex(field(r, 1)?)?
            .as_slice()
            .try_into()
            .map_err(|_| format!("tc {id}: entropy length"))?;
        let expected = field(r, 2)?.replace(',', " ");
        let from_entropy = RecoveryEntropy::from_bytes(entropy)
            .to_phrase()
            .map_err(|e| e.to_string())?;
        assert_eq!(
            from_entropy.as_str(),
            expected,
            "tc {id}: entropy to phrase"
        );
        let parsed =
            RecoveryEntropy::from_phrase(&expected).map_err(|e| format!("tc {id}: {e}"))?;
        assert_eq!(parsed.expose(), &entropy, "tc {id}: phrase to entropy");
        // The same phrase typed in capitals with irregular spacing parses to the same entropy.
        let sloppy = format!("  {}\n", expected.to_uppercase().replace(' ', "   "));
        assert_eq!(
            RecoveryEntropy::from_phrase(&sloppy)
                .map_err(|e| e.to_string())?
                .expose(),
            &entropy
        );
    }
    Ok(())
}
