//! Argon2id against the reference implementation's own test suite (version 1.3, 32-byte tags),
//! using the unchecked entry point because the published vectors use small memory costs and
//! 8-byte salts that the production policy refuses.
use sg_crypto::argon::{Argon2Params, KdfBlob, argon2id_unchecked, derive_pin_key};
use sg_testvectors::{field, hex, load};

type TestResult = Result<(), String>;

#[test]
fn reference_argon2id_vectors() -> TestResult {
    let records = load("argon2id.txt")?;
    assert_eq!(
        records.len(),
        8,
        "the reference suite has eight Argon2id vectors"
    );
    for r in &records {
        let id = field(r, 0)?;
        let parse = |i: usize| -> Result<u32, String> {
            field(r, i)?.parse().map_err(|e| format!("tc {id}: {e}"))
        };
        let (t, m, p) = (parse(1)?, parse(2)?, parse(3)?);
        let (password, salt, tag) = (hex(field(r, 4)?)?, hex(field(r, 5)?)?, hex(field(r, 6)?)?);
        let derived =
            argon2id_unchecked(&password, &salt, m, t, p).map_err(|e| format!("tc {id}: {e}"))?;
        assert_eq!(
            derived.expose().as_slice(),
            tag.as_slice(),
            "tc {id} (m={m} t={t} p={p})"
        );
    }
    Ok(())
}

#[test]
fn the_checked_path_adds_nothing_but_normalization_and_the_stored_parameters() -> TestResult {
    // For plain ASCII the production derivation equals the raw algorithm on the same inputs.
    let kdf = KdfBlob::new(Argon2Params::OWASP_MINIMUM, [0x5a; 16]);
    let checked = derive_pin_key("correct horse", &kdf).map_err(|e| e.to_string())?;
    let raw = argon2id_unchecked(b"correct horse", kdf.salt(), 19_456, 2, 1)
        .map_err(|e| e.to_string())?;
    assert_eq!(checked, raw);
    Ok(())
}
