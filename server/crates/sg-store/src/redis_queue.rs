//! @summary Redis Streams per-device queue, blocking reader and atomic rate limit counters plus token buckets (SG:ENG-17, SG:ENG-18, SG:ENG-20, SG:ENG-21).
use std::fmt;

use redis::aio::{ConnectionManager, MultiplexedConnection};
use redis::streams::{StreamRangeReply, StreamReadOptions, StreamReadReply};

use crate::error::StoreError;

/// One queued encrypted envelope and its stream entry id.
#[derive(Clone, PartialEq, Eq)]
pub struct QueuedEnvelope {
    /// Redis Stream entry id (`<milliseconds>-<sequence>`).
    pub entry_id: String,
    /// Opaque ciphertext bytes; the gateway never interprets them.
    pub envelope: Vec<u8>,
}

impl fmt::Debug for QueuedEnvelope {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("QueuedEnvelope")
            .field("entry_id", &self.entry_id)
            .field("envelope_bytes", &self.envelope.len())
            .finish()
    }
}

/// Result of one fixed-window rate limit hit.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RateLimitHit {
    /// True when the caller is inside the limit.
    pub allowed: bool,
    /// Number of requests counted in the current window.
    pub count: u64,
    /// Seconds until the current window expires.
    pub retry_after_secs: u64,
}

/// Result of one token-bucket request.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TokenBucketHit {
    /// True when a token was available and consumed.
    pub allowed: bool,
    /// Whole tokens left after the request.
    pub remaining: u64,
    /// Seconds until the next token is expected when rejected.
    pub retry_after_secs: u64,
}

/// Redis Streams client for per-device queues named `q:{device_id}`.
#[derive(Clone)]
pub struct RedisQueues {
    client: redis::Client,
    connection: ConnectionManager,
}

/// Result of one blocking stream read.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ReadBatch {
    /// Entries returned in stream order; may be empty on timeout.
    pub entries: Vec<QueuedEnvelope>,
}

/// Dedicated connection for blocking `XREAD` calls so one live socket never
/// blocks the shared command connection.
pub struct RedisStreamReader {
    connection: MultiplexedConnection,
}

impl RedisQueues {
    /// Connects using a Redis URL.
    pub async fn connect(redis_url: &str) -> Result<Self, StoreError> {
        let client = redis::Client::open(redis_url)?;
        let connection = client.get_connection_manager().await?;
        Ok(Self { client, connection })
    }

    /// Runs a Redis `PING` readiness check.
    pub async fn ping(&self) -> Result<(), StoreError> {
        let mut connection = self.connection.clone();
        let response: String = redis::cmd("PING").query_async(&mut connection).await?;
        if response == "PONG" {
            Ok(())
        } else {
            Err(StoreError::InvalidData("unexpected redis ping response"))
        }
    }

    /// Appends one opaque envelope to the device queue and returns its entry id.
    pub async fn append(&self, device_id: &str, envelope: &[u8]) -> Result<String, StoreError> {
        validate_device_id(device_id)?;
        let mut connection = self.connection.clone();
        let entry_id: String = redis::cmd("XADD")
            .arg(stream_key(device_id))
            .arg("*")
            .arg("e")
            .arg(envelope)
            .query_async(&mut connection)
            .await?;
        Ok(entry_id)
    }

    /// Appends one opaque envelope and trims entries older than `min_id_ms`
    /// (milliseconds since the Unix epoch). It returns the new stream entry id.
    pub async fn append_trimmed(
        &self,
        device_id: &str,
        envelope: &[u8],
        min_id_ms: u64,
    ) -> Result<String, StoreError> {
        validate_device_id(device_id)?;
        if min_id_ms == 0 {
            return Err(StoreError::InvalidData("invalid stream trim threshold"));
        }
        let mut connection = self.connection.clone();
        let (entry_id, _trimmed): (String, i64) = redis::pipe()
            .cmd("XADD")
            .arg(stream_key(device_id))
            .arg("MINID")
            .arg("~")
            .arg(min_id_ms)
            .arg("*")
            .arg("e")
            .arg(envelope)
            .cmd("XTRIM")
            .arg(stream_key(device_id))
            .arg("MINID")
            .arg("=")
            .arg(min_id_ms)
            .query_async(&mut connection)
            .await?;
        Ok(entry_id)
    }

    /// Returns pending envelopes in stream order without removing them.
    pub async fn pending(&self, device_id: &str) -> Result<Vec<QueuedEnvelope>, StoreError> {
        validate_device_id(device_id)?;
        let mut connection = self.connection.clone();
        let reply: StreamRangeReply = redis::cmd("XRANGE")
            .arg(stream_key(device_id))
            .arg("-")
            .arg("+")
            .query_async(&mut connection)
            .await?;
        let mut output = Vec::with_capacity(reply.ids.len());
        for entry in reply.ids {
            let mut envelope = None;
            for (field, value) in entry.map {
                if field == "e" {
                    envelope = Some(redis_string_bytes(value)?);
                }
            }
            let Some(envelope) = envelope else {
                return Err(StoreError::InvalidData(
                    "queued entry without envelope field",
                ));
            };
            output.push(QueuedEnvelope {
                entry_id: entry.id,
                envelope,
            });
        }
        Ok(output)
    }

    /// Acknowledges and removes one stream entry; returns true when an entry was removed.
    pub async fn ack(&self, device_id: &str, entry_id: &str) -> Result<bool, StoreError> {
        validate_device_id(device_id)?;
        validate_entry_id(entry_id)?;
        let mut connection = self.connection.clone();
        let removed: i64 = redis::cmd("XDEL")
            .arg(stream_key(device_id))
            .arg(entry_id)
            .query_async(&mut connection)
            .await?;
        Ok(removed > 0)
    }

    /// Reads at most `count` new entries for later WebSocket replay work.
    pub async fn read_new(
        &self,
        device_id: &str,
        last_id: &str,
        count: usize,
    ) -> Result<Vec<QueuedEnvelope>, StoreError> {
        validate_device_id(device_id)?;
        validate_entry_id(last_id)?;
        if count == 0 || count > 1_000 {
            return Err(StoreError::InvalidData("invalid stream read count"));
        }
        let mut connection = self.connection.clone();
        let options = StreamReadOptions::default().count(count);
        let reply: StreamReadReply = redis::cmd("XREAD")
            .arg(options)
            .arg("STREAMS")
            .arg(stream_key(device_id))
            .arg(last_id)
            .query_async(&mut connection)
            .await?;
        let mut output = Vec::new();
        for stream in reply.keys {
            for entry in stream.ids {
                let mut envelope = None;
                for (field, value) in entry.map {
                    if field == "e" {
                        envelope = Some(redis_string_bytes(value)?);
                    }
                }
                let Some(envelope) = envelope else {
                    return Err(StoreError::InvalidData(
                        "queued entry without envelope field",
                    ));
                };
                output.push(QueuedEnvelope {
                    entry_id: entry.id,
                    envelope,
                });
            }
        }
        Ok(output)
    }

    /// Opens a dedicated connection for blocking stream reads.
    pub async fn open_stream_reader(&self) -> Result<RedisStreamReader, StoreError> {
        let connection = self.client.get_multiplexed_async_connection().await?;
        Ok(RedisStreamReader { connection })
    }

    /// Counts one hit in a fixed window and returns whether it is allowed.
    ///
    /// The counter and its expiry are set atomically in Redis so parallel
    /// requests cannot bypass the limit.
    pub async fn check_rate_limit(
        &self,
        key: &str,
        limit: u64,
        window_secs: u64,
    ) -> Result<RateLimitHit, StoreError> {
        validate_rate_key(key)?;
        if limit == 0 || window_secs == 0 || window_secs > 86_400 {
            return Err(StoreError::InvalidData("invalid rate limit parameters"));
        }
        static SCRIPT: &str = "local n = redis.call('INCR', KEYS[1]) \
            if n == 1 then redis.call('EXPIRE', KEYS[1], ARGV[1]) end \
            local ttl = redis.call('TTL', KEYS[1]) \
            if ttl < 0 then redis.call('EXPIRE', KEYS[1], ARGV[1]); ttl = tonumber(ARGV[1]) end \
            return {n, ttl}";
        let mut connection = self.connection.clone();
        let (count, ttl): (u64, i64) = redis::Script::new(SCRIPT)
            .key(key)
            .arg(window_secs)
            .invoke_async(&mut connection)
            .await?;
        let retry_after_secs = u64::try_from(ttl.max(0)).unwrap_or(0);
        Ok(RateLimitHit {
            allowed: count <= limit,
            count,
            retry_after_secs,
        })
    }

    /// Sets a string key with a millisecond expiry only when it does not exist;
    /// returns true when the key was set. Used for push coalescing windows.
    pub async fn set_if_absent(
        &self,
        key: &str,
        ttl_ms: u64,
        value: &str,
    ) -> Result<bool, StoreError> {
        validate_rate_key(key)?;
        if ttl_ms == 0 || ttl_ms > 86_400_000 {
            return Err(StoreError::InvalidData("invalid set expiry"));
        }
        let mut connection = self.connection.clone();
        let reply: Option<String> = redis::cmd("SET")
            .arg(key)
            .arg(value)
            .arg("NX")
            .arg("PX")
            .arg(ttl_ms)
            .query_async(&mut connection)
            .await?;
        Ok(reply.is_some())
    }

    /// Sets a string key with a second expiry, replacing any earlier value.
    pub async fn set_with_expiry(
        &self,
        key: &str,
        ttl_secs: u64,
        value: &str,
    ) -> Result<(), StoreError> {
        validate_rate_key(key)?;
        if ttl_secs == 0 || ttl_secs > 86_400 {
            return Err(StoreError::InvalidData("invalid set expiry"));
        }
        let mut connection = self.connection.clone();
        let _: () = redis::cmd("SET")
            .arg(key)
            .arg(value)
            .arg("EX")
            .arg(ttl_secs)
            .query_async(&mut connection)
            .await?;
        Ok(())
    }

    /// Returns true when a key exists.
    pub async fn exists(&self, key: &str) -> Result<bool, StoreError> {
        validate_rate_key(key)?;
        let mut connection = self.connection.clone();
        let count: i64 = redis::cmd("EXISTS")
            .arg(key)
            .query_async(&mut connection)
            .await?;
        Ok(count > 0)
    }

    /// Reads a string key; returns `None` when the key is missing.
    pub async fn get(&self, key: &str) -> Result<Option<String>, StoreError> {
        validate_rate_key(key)?;
        let mut connection = self.connection.clone();
        let value: Option<String> = redis::cmd("GET")
            .arg(key)
            .query_async(&mut connection)
            .await?;
        Ok(value)
    }

    /// Deletes a key; deleting a missing key succeeds.
    pub async fn delete_key(&self, key: &str) -> Result<(), StoreError> {
        validate_rate_key(key)?;
        let mut connection = self.connection.clone();
        let _: i64 = redis::cmd("DEL")
            .arg(key)
            .query_async(&mut connection)
            .await?;
        Ok(())
    }

    /// Consumes one token from a token bucket stored in Redis and returns
    /// whether the request is allowed. Refill and consumption happen in one
    /// Lua script using the Redis server clock.
    pub async fn check_token_bucket(
        &self,
        key: &str,
        capacity: f64,
        refill_per_sec: f64,
    ) -> Result<TokenBucketHit, StoreError> {
        validate_rate_key(key)?;
        if !capacity.is_finite()
            || !refill_per_sec.is_finite()
            || capacity < 1.0
            || capacity > 1_000_000.0
            || refill_per_sec <= 0.0
            || refill_per_sec > 1_000_000.0
        {
            return Err(StoreError::InvalidData("invalid token bucket parameters"));
        }
        let ttl_ms = ((capacity / refill_per_sec) * 1_000.0)
            .ceil()
            .clamp(1_000.0, 86_400_000.0) as u64;
        static SCRIPT: &str = "local now = redis.call('TIME') \
            local now_ms = now[1] * 1000 + math.floor(now[2] / 1000) \
            local data = redis.call('HMGET', KEYS[1], 'tokens', 'ts') \
            local capacity = tonumber(ARGV[1]) \
            local refill = tonumber(ARGV[2]) \
            local cost = tonumber(ARGV[3]) \
            local tokens = tonumber(data[1]) \
            local ts = tonumber(data[2]) \
            if tokens == nil or ts == nil then tokens = capacity; ts = now_ms end \
            local elapsed = now_ms - ts \
            if elapsed < 0 then elapsed = 0 end \
            tokens = math.min(capacity, tokens + (elapsed / 1000.0) * refill) \
            local allowed = 0 \
            if tokens >= cost then tokens = tokens - cost; allowed = 1 end \
            redis.call('HSET', KEYS[1], 'tokens', tostring(tokens), 'ts', now_ms) \
            redis.call('PEXPIRE', KEYS[1], ARGV[4]) \
            local retry_ms = 0 \
            if allowed == 0 then retry_ms = math.ceil((cost - tokens) / refill * 1000) end \
            return {allowed, math.floor(tokens), retry_ms}";
        let mut connection = self.connection.clone();
        let (allowed, remaining, retry_ms): (i64, i64, i64) = redis::Script::new(SCRIPT)
            .key(key)
            .arg(capacity)
            .arg(refill_per_sec)
            .arg(1)
            .arg(ttl_ms)
            .invoke_async(&mut connection)
            .await?;
        let retry_after_secs = if allowed == 1 {
            0
        } else {
            u64::try_from((retry_ms.max(0) + 999) / 1000).unwrap_or(1)
        };
        Ok(TokenBucketHit {
            allowed: allowed == 1,
            remaining: u64::try_from(remaining.max(0)).unwrap_or(0),
            retry_after_secs,
        })
    }
}

impl RedisStreamReader {
    /// Reads new entries, waiting up to `block_ms` milliseconds. A timeout
    /// returns an empty batch.
    pub async fn read_block(
        &mut self,
        device_id: &str,
        last_id: &str,
        count: usize,
        block_ms: u64,
    ) -> Result<ReadBatch, StoreError> {
        validate_device_id(device_id)?;
        validate_entry_id(last_id)?;
        if count == 0 || count > 1_000 || block_ms > 60_000 {
            return Err(StoreError::InvalidData("invalid blocking read parameters"));
        }
        let block_usize = usize::try_from(block_ms)
            .map_err(|_| StoreError::InvalidData("invalid blocking read parameters"))?;
        let options = StreamReadOptions::default().count(count).block(block_usize);
        let reply: Option<StreamReadReply> = redis::cmd("XREAD")
            .arg(options)
            .arg("STREAMS")
            .arg(stream_key(device_id))
            .arg(last_id)
            .query_async(&mut self.connection)
            .await?;
        let mut entries = Vec::new();
        if let Some(reply) = reply {
            for stream in reply.keys {
                for entry in stream.ids {
                    let mut envelope = None;
                    for (field, value) in entry.map {
                        if field == "e" {
                            envelope = Some(redis_string_bytes(value)?);
                        }
                    }
                    let Some(envelope) = envelope else {
                        return Err(StoreError::InvalidData(
                            "queued entry without envelope field",
                        ));
                    };
                    entries.push(QueuedEnvelope {
                        entry_id: entry.id,
                        envelope,
                    });
                }
            }
        }
        Ok(ReadBatch { entries })
    }
}

impl fmt::Debug for RedisQueues {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("RedisQueues")
            .finish_non_exhaustive()
    }
}

impl fmt::Debug for RedisStreamReader {
    fn fmt(&self, formatter: &mut fmt::Formatter<'_>) -> fmt::Result {
        formatter
            .debug_struct("RedisStreamReader")
            .finish_non_exhaustive()
    }
}

fn stream_key(device_id: &str) -> String {
    format!("q:{device_id}")
}

fn validate_device_id(device_id: &str) -> Result<(), StoreError> {
    if device_id.is_empty()
        || device_id.len() > 128
        || !device_id
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || byte == b'-' || byte == b'_')
    {
        return Err(StoreError::InvalidDeviceId);
    }
    Ok(())
}

fn validate_entry_id(entry_id: &str) -> Result<(), StoreError> {
    if entry_id.is_empty()
        || entry_id.len() > 64
        || !entry_id
            .bytes()
            .all(|byte| byte.is_ascii_digit() || byte == b'-')
    {
        return Err(StoreError::InvalidData("invalid stream entry id"));
    }
    Ok(())
}

fn validate_rate_key(key: &str) -> Result<(), StoreError> {
    if key.is_empty()
        || key.len() > 200
        || !key.bytes().all(|byte| {
            byte.is_ascii_alphanumeric() || byte == b':' || byte == b'-' || byte == b'_'
        })
    {
        return Err(StoreError::InvalidData("invalid rate limit key"));
    }
    Ok(())
}

fn redis_string_bytes(value: redis::Value) -> Result<Vec<u8>, StoreError> {
    match value {
        redis::Value::BulkString(bytes) => Ok(bytes),
        _ => Err(StoreError::InvalidData("unexpected redis string value")),
    }
}
