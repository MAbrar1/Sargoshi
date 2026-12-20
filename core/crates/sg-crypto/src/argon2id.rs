//! @summary Argon2id secret-to-key wrapper with stored parameters and OWASP minimum checks (SG:ENG-10).

use argon2::{Algorithm, Argon2, Params, Version};
use sg_proto::SgError;

use crate::{KEY_LEN, SgResult};

/// Recommended salt length in bytes (16 bytes).
pub const ARGON2_SALT_LEN: usize = 16;
/// Minimum salt length accepted by Argon2 in bytes.
pub const ARGON2_MIN_SALT_LEN: usize = 8;
/// OWASP minimum memory cost in KiB (19 MiB).
pub const ARGON2_OWASP_MIN_M_COST_KIB: u32 = 19 * 1024;
/// OWASP minimum time cost (iterations).
pub const ARGON2_OWASP_MIN_T_COST: u32 = 2;
/// OWASP minimum parallelism.
pub const ARGON2_OWASP_MIN_P_COST: u32 = 1;

/// Stored Argon2id parameters. They travel with the encrypted blob so they can
/// be raised later.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Argon2idParams {
    m_cost_kib: u32,
    t_cost: u32,
    p_cost: u32,
    output_len: usize,
}

impl Argon2idParams {
    /// Builds a parameter set. [`argon2id_derive`] rejects anything below the
    /// OWASP minimum.
    #[must_use]
    pub const fn new(m_cost_kib: u32, t_cost: u32, p_cost: u32, output_len: usize) -> Self {
        Self {
            m_cost_kib,
            t_cost,
            p_cost,
            output_len,
        }
    }

    /// Returns the OWASP minimum parameter set (19 MiB, 2 iterations, 1 lane)
    /// for the requested output length.
    #[must_use]
    pub const fn owasp_minimum(output_len: usize) -> Self {
        Self {
            m_cost_kib: ARGON2_OWASP_MIN_M_COST_KIB,
            t_cost: ARGON2_OWASP_MIN_T_COST,
            p_cost: ARGON2_OWASP_MIN_P_COST,
            output_len,
        }
    }

    /// Returns the memory cost in KiB.
    #[must_use]
    pub const fn m_cost_kib(&self) -> u32 {
        self.m_cost_kib
    }

    /// Returns the time cost (iterations).
    #[must_use]
    pub const fn t_cost(&self) -> u32 {
        self.t_cost
    }

    /// Returns the parallelism.
    #[must_use]
    pub const fn p_cost(&self) -> u32 {
        self.p_cost
    }

    /// Returns the output length in bytes.
    #[must_use]
    pub const fn output_len(&self) -> usize {
        self.output_len
    }

    /// Checks that the parameters meet the OWASP minimum.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when memory, time or parallelism
    /// is below the OWASP minimum.
    pub fn validate(&self) -> SgResult<()> {
        if self.m_cost_kib < ARGON2_OWASP_MIN_M_COST_KIB
            || self.t_cost < ARGON2_OWASP_MIN_T_COST
            || self.p_cost < ARGON2_OWASP_MIN_P_COST
        {
            return Err(SgError::InvalidParameters);
        }
        Ok(())
    }
}

impl Default for Argon2idParams {
    fn default() -> Self {
        Self::owasp_minimum(KEY_LEN)
    }
}

/// Derives key material from a secret and salt with Argon2id v1.3 (0x13).
///
/// # Errors
/// Returns [`SgError::InvalidOutputLength`] when `out` does not match the
/// parameter output length, [`SgError::InvalidParameters`] when parameters are
/// below the OWASP minimum, and [`SgError::InvalidSaltLength`] when the salt is
/// shorter than [`ARGON2_MIN_SALT_LEN`].
pub fn argon2id_derive(
    secret: &[u8],
    salt: &[u8],
    params: Argon2idParams,
    out: &mut [u8],
) -> SgResult<()> {
    if out.len() != params.output_len {
        return Err(SgError::InvalidOutputLength);
    }
    params.validate()?;
    if salt.len() < ARGON2_MIN_SALT_LEN {
        return Err(SgError::InvalidSaltLength);
    }
    let argon_params = Params::new(
        params.m_cost_kib,
        params.t_cost,
        params.p_cost,
        Some(params.output_len),
    )
    .map_err(|_| SgError::InvalidParameters)?;
    let context = Argon2::new(Algorithm::Argon2id, Version::V0x13, argon_params);
    context
        .hash_password_into(secret, salt, out)
        .map_err(|error| match error {
            argon2::Error::SaltTooShort | argon2::Error::SaltTooLong => SgError::InvalidSaltLength,
            argon2::Error::OutputTooShort | argon2::Error::OutputTooLong => {
                SgError::InvalidOutputLength
            }
            _ => SgError::InvalidParameters,
        })
}
