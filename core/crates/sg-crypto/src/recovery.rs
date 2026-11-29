//! The 24-word recovery phrase (BIP-39 English list, 256 bits of entropy plus an 8-bit
//! checksum). The `bip39` crate is used for word-list encoding and checksum validation only: the
//! phrase is never turned into a BIP-39 seed. Key derivation uses the 32 entropy bytes directly
//! (see `derive`).

use core::fmt;

use bip39::{Language, Mnemonic};
use sg_common::constants::RECOVERY_ENTROPY_LEN;
use zeroize::{Zeroize, Zeroizing};

use crate::error::CryptoError;
use crate::rng::random_secret;
use crate::secret::SecretBytes;

const WORDS: usize = 24;

/// The 256 bits behind a recovery phrase. Zeroized on drop; `Debug` is redacted.
pub struct RecoveryEntropy(SecretBytes<RECOVERY_ENTROPY_LEN>);

impl RecoveryEntropy {
    /// Generate fresh entropy from the operating system RNG.
    ///
    /// # Errors
    /// [`CryptoError::RandomFailure`] if randomness is unavailable.
    pub fn generate() -> Result<Self, CryptoError> {
        random_secret().map(Self)
    }

    /// Wrap existing entropy bytes.
    #[must_use]
    pub const fn from_bytes(bytes: [u8; RECOVERY_ENTROPY_LEN]) -> Self {
        Self(SecretBytes::new(bytes))
    }

    /// The 32 entropy bytes.
    #[must_use]
    pub const fn expose(&self) -> &[u8; RECOVERY_ENTROPY_LEN] {
        self.0.expose()
    }

    /// The 24 words separated by single spaces, in a zeroizing string.
    ///
    /// # Errors
    /// [`CryptoError::InvalidRecoveryPhrase`] only if the word-list library fails (it does not
    /// for 32 bytes of entropy).
    pub fn to_phrase(&self) -> Result<Zeroizing<String>, CryptoError> {
        let mnemonic = Mnemonic::from_entropy_in(Language::English, self.0.expose())
            .map_err(|_| CryptoError::InvalidRecoveryPhrase)?;
        // Size the buffer exactly first so that the secret is never copied by a reallocation.
        let size = mnemonic.words().map(str::len).sum::<usize>() + WORDS - 1;
        let mut phrase = Zeroizing::new(String::with_capacity(size));
        for (i, word) in mnemonic.words().enumerate() {
            if i > 0 {
                phrase.push(' ');
            }
            phrase.push_str(word);
        }
        Ok(phrase)
    }

    /// Parse a phrase typed or pasted by a person: case-insensitive, any whitespace between
    /// words, exactly 24 words from the BIP-39 English list with a valid checksum.
    ///
    /// # Errors
    /// [`CryptoError::InvalidRecoveryPhrase`] for anything else.
    pub fn from_phrase(input: &str) -> Result<Self, CryptoError> {
        let lowered = Zeroizing::new(input.to_lowercase());
        let mut joined = Zeroizing::new(String::with_capacity(lowered.len()));
        let mut count = 0usize;
        for word in lowered.split_whitespace() {
            if count > 0 {
                joined.push(' ');
            }
            joined.push_str(word);
            count += 1;
        }
        if count != WORDS {
            return Err(CryptoError::InvalidRecoveryPhrase);
        }
        let mnemonic = Mnemonic::parse_in_normalized(Language::English, &joined)
            .map_err(|_| CryptoError::InvalidRecoveryPhrase)?;
        let (mut array, len) = mnemonic.to_entropy_array();
        let result = array
            .get(..len)
            .filter(|bytes| bytes.len() == RECOVERY_ENTROPY_LEN)
            .and_then(|bytes| <[u8; RECOVERY_ENTROPY_LEN]>::try_from(bytes).ok())
            .map(|mut bytes| {
                let entropy = Self(SecretBytes::new(bytes));
                bytes.zeroize();
                entropy
            })
            .ok_or(CryptoError::InvalidRecoveryPhrase);
        array.zeroize();
        result
    }
}

impl PartialEq for RecoveryEntropy {
    fn eq(&self, other: &Self) -> bool {
        self.0 == other.0
    }
}

impl Eq for RecoveryEntropy {}

impl fmt::Debug for RecoveryEntropy {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str("RecoveryEntropy(redacted)")
    }
}
