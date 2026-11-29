//! Conformance of the safety number to its written definition (Prompt B, section 19.2). The
//! definition is re-implemented here with plain integer arithmetic and the SHA-512 crate, and a
//! golden value computed independently with Python's `hashlib` pins the exact output.
use sg_crypto::rng::random_array;
use sg_crypto::safety_number::{SafetyIdentity, SafetyNumber};
use sha2::{Digest, Sha512};

type TestResult = Result<(), String>;

fn spec_half(public: &[u8; 32], account: &[u8]) -> Result<[u8; 30], String> {
    let mut input = vec![1u8]; // version
    input.extend_from_slice(public);
    input.extend_from_slice(
        &u16::try_from(account.len())
            .map_err(|e| e.to_string())?
            .to_be_bytes(),
    );
    input.extend_from_slice(account);
    let mut h = Sha512::digest(&input).to_vec();
    for _ in 1..5_200 {
        let mut next = h.clone();
        next.extend_from_slice(public);
        h = Sha512::digest(&next).to_vec();
    }
    h.get(..30)
        .ok_or("short hash")?
        .try_into()
        .map_err(|_| "length".to_owned())
}

fn spec_digits(half: &[u8; 30]) -> String {
    half.chunks(5)
        .map(|c| {
            format!(
                "{:05}",
                c.iter().fold(0u64, |acc, b| (acc << 8) | u64::from(*b)) % 100_000
            )
        })
        .collect()
}

fn spec_number(a: (&[u8; 32], &[u8]), b: (&[u8; 32], &[u8])) -> Result<String, String> {
    let (ha, hb) = (spec_half(a.0, a.1)?, spec_half(b.0, b.1)?);
    let (low, high) = if ha <= hb { (ha, hb) } else { (hb, ha) };
    Ok(spec_digits(&low) + &spec_digits(&high))
}

#[test]
fn the_sha512_implementation_matches_the_fips_180_examples() {
    let hex = |d: &[u8]| d.iter().map(|b| format!("{b:02x}")).collect::<String>();
    assert_eq!(
        hex(&Sha512::digest(b"")),
        "cf83e1357eefb8bdf1542850d66d8007d620e4050b5715dc83f4a921d36ce9ce47d0d13c5d85f2b0ff8318d2877eec2f63b931bd47417a81a538327af927da3e"
    );
    assert_eq!(
        hex(&Sha512::digest(b"abc")),
        "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f"
    );
}

#[test]
fn the_golden_value_computed_independently_with_python_matches() -> TestResult {
    let (ka, kb) = ([0x11u8; 32], [0x22u8; 32]);
    let number = SafetyNumber::compute(
        &SafetyIdentity {
            identity_public: &ka,
            account_id: b"alice",
        },
        &SafetyIdentity {
            identity_public: &kb,
            account_id: b"bob",
        },
    )
    .map_err(|e| e.to_string())?;
    let golden = "397387748771078564513995424814362727314552127329260859927187";
    assert_eq!(number.digits(), golden);
    assert_eq!(spec_number((&ka, b"alice"), (&kb, b"bob"))?, golden);
    let qr = "0132f6fb763ac2eac72e4fe0ddc0bfe63aea9e75630ffb563392c9ddb183ae7722a65cb0063cb7a9396d77fdb9bf663b5d46de3b70bb8797d4fdb90273";
    let shown: String = number
        .qr_payload()
        .iter()
        .map(|b| format!("{b:02x}"))
        .collect();
    assert_eq!(shown, qr);
    Ok(())
}

#[test]
fn random_identities_match_the_written_definition_from_both_sides() -> TestResult {
    for round in 0..6 {
        let ka: [u8; 32] = random_array().map_err(|e| e.to_string())?;
        let kb: [u8; 32] = random_array().map_err(|e| e.to_string())?;
        let (ia, ib) = (
            format!("account-a-{round}"),
            format!("account-{round}-b-with-a-longer-identifier"),
        );
        let (a, b) = ((&ka, ia.as_bytes()), (&kb, ib.as_bytes()));
        let expected = spec_number(a, b)?;
        let (sa, sb) = (
            SafetyIdentity {
                identity_public: a.0,
                account_id: a.1,
            },
            SafetyIdentity {
                identity_public: b.0,
                account_id: b.1,
            },
        );
        assert_eq!(
            SafetyNumber::compute(&sa, &sb)
                .map_err(|e| e.to_string())?
                .digits(),
            expected
        );
        assert_eq!(
            SafetyNumber::compute(&sb, &sa)
                .map_err(|e| e.to_string())?
                .digits(),
            expected
        );
    }
    Ok(())
}
