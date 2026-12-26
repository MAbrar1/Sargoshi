//! @summary Backup destination trait and real local (SAF directory), S3-compatible, WebDAV, Sargoshi cloud and Google Drive destinations (SG:ENG-33).
use crate::SgResult;
use futures_util::TryStreamExt;
use object_store::aws::AmazonS3Builder;
use object_store::memory::InMemory;
use object_store::path::Path as ObjectPath;
use object_store::{ObjectStore, ObjectStoreExt, PutPayload};
use sg_proto::SgError;
use std::collections::BTreeSet;
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::Arc;
use std::time::Duration;

/// Backup destination family.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DestinationKind {
    /// Local directory backed by Android SAF tree mirror or app storage.
    LocalSaf,
    /// S3-compatible object storage (AWS, MinIO, R2).
    S3,
    /// WebDAV server.
    WebDav,
    /// Sargoshi cloud backup endpoint.
    SargoshiCloud,
    /// Google Drive app data folder.
    GoogleDrive,
}

/// Synchronous backup object storage abstraction used by snapshots and GC.
pub trait BackupDestination: Send + Sync {
    /// Destination family.
    fn kind(&self) -> DestinationKind;
    /// Lists relative object keys in stable sorted order.
    fn list(&self) -> SgResult<Vec<String>>;
    /// Reads one object or `None` when it does not exist.
    fn get(&self, key: &str) -> SgResult<Option<Vec<u8>>>;
    /// Writes one object atomically or overwrites it.
    fn put(&self, key: &str, data: &[u8]) -> SgResult<()>;
    /// Deletes one object; missing objects are ignored.
    fn delete(&self, key: &str) -> SgResult<()>;
}

/// Validates relative object keys and rejects traversal or absolute paths.
///
/// # Errors
/// Returns [`SgError::InvalidParameters`] for an unsafe key.
pub fn validate_key(key: &str) -> SgResult<()> {
    if key.is_empty() || key.len() > 512 || key.starts_with('/') || key.ends_with('/') {
        return Err(SgError::InvalidParameters);
    }
    for segment in key.split('/') {
        if segment.is_empty()
            || segment == "."
            || segment == ".."
            || segment.contains('\\')
            || segment.chars().any(|c| c.is_control())
        {
            return Err(SgError::InvalidParameters);
        }
    }
    Ok(())
}

/// Local filesystem directory destination. On Android, SAF tree access is
/// bridged to a local directory path by the host.
#[derive(Debug, Clone)]
pub struct LocalDestination {
    root: PathBuf,
}

impl LocalDestination {
    /// Creates a destination rooted at `root`, creating the directory if needed.
    ///
    /// # Errors
    /// Returns [`SgError::Io`] if the directory cannot be created.
    pub fn new(root: impl Into<PathBuf>) -> SgResult<Self> {
        let root = root.into();
        fs::create_dir_all(&root).map_err(|_| SgError::Io)?;
        Ok(Self { root })
    }

    fn path(&self, key: &str) -> SgResult<PathBuf> {
        validate_key(key)?;
        Ok(self.root.join(key))
    }
}

impl BackupDestination for LocalDestination {
    fn kind(&self) -> DestinationKind {
        DestinationKind::LocalSaf
    }

    fn list(&self) -> SgResult<Vec<String>> {
        let mut out = Vec::new();
        collect_files(&self.root, &self.root, &mut out)?;
        out.sort();
        Ok(out)
    }

    fn get(&self, key: &str) -> SgResult<Option<Vec<u8>>> {
        let path = self.path(key)?;
        match fs::read(&path) {
            Ok(data) => Ok(Some(data)),
            Err(error) if error.kind() == std::io::ErrorKind::NotFound => Ok(None),
            Err(_) => Err(SgError::Io),
        }
    }

    fn put(&self, key: &str, data: &[u8]) -> SgResult<()> {
        let path = self.path(key)?;
        if let Some(parent) = path.parent() {
            fs::create_dir_all(parent).map_err(|_| SgError::Io)?;
        }
        let temp = path.with_extension("sgpart");
        fs::write(&temp, data).map_err(|_| SgError::Io)?;
        fs::rename(&temp, &path).map_err(|_| SgError::Io)?;
        Ok(())
    }

    fn delete(&self, key: &str) -> SgResult<()> {
        let path = self.path(key)?;
        match fs::remove_file(&path) {
            Ok(()) => Ok(()),
            Err(error) if error.kind() == std::io::ErrorKind::NotFound => Ok(()),
            Err(_) => Err(SgError::Io),
        }
    }
}

fn collect_files(root: &Path, dir: &Path, out: &mut Vec<String>) -> SgResult<()> {
    let entries = fs::read_dir(dir).map_err(|_| SgError::Io)?;
    for entry in entries {
        let entry = entry.map_err(|_| SgError::Io)?;
        let path = entry.path();
        let file_type = entry.file_type().map_err(|_| SgError::Io)?;
        if file_type.is_dir() {
            collect_files(root, &path, out)?;
        } else if file_type.is_file() {
            let rel = path.strip_prefix(root).map_err(|_| SgError::Io)?;
            let mut parts = Vec::new();
            for part in rel.components() {
                parts.push(part.as_os_str().to_string_lossy().into_owned());
            }
            let key = parts.join("/");
            if !key.ends_with(".sgpart") {
                out.push(key);
            }
        }
    }
    Ok(())
}

/// S3-compatible object storage destination.
pub struct S3Destination {
    store: Arc<dyn ObjectStore>,
    prefix: String,
    runtime: tokio::runtime::Runtime,
}

impl S3Destination {
    /// Creates an S3 destination from an existing object store.
    ///
    /// # Errors
    /// Returns [`SgError::Io`] when the async runtime cannot start.
    pub fn new(store: Arc<dyn ObjectStore>, prefix: &str) -> SgResult<Self> {
        let runtime = tokio::runtime::Builder::new_multi_thread()
            .worker_threads(1)
            .enable_all()
            .build()
            .map_err(|_| SgError::Io)?;
        Ok(Self {
            store,
            prefix: prefix.trim_matches('/').to_owned(),
            runtime,
        })
    }

    /// Creates an S3 destination from environment variables:
    /// `SG_S3_BUCKET`, `SG_S3_REGION`, `SG_S3_ACCESS_KEY`, `SG_S3_SECRET_KEY`
    /// and optional `SG_S3_ENDPOINT` / `SG_S3_PREFIX`.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] when required variables are
    /// missing and [`SgError::Io`] when the store cannot be built.
    pub fn from_env() -> SgResult<Self> {
        let bucket = std::env::var("SG_S3_BUCKET").map_err(|_| SgError::InvalidParameters)?;
        let region = std::env::var("SG_S3_REGION").map_err(|_| SgError::InvalidParameters)?;
        let access = std::env::var("SG_S3_ACCESS_KEY").map_err(|_| SgError::InvalidParameters)?;
        let secret = std::env::var("SG_S3_SECRET_KEY").map_err(|_| SgError::InvalidParameters)?;
        let mut builder = AmazonS3Builder::new()
            .with_bucket_name(bucket)
            .with_region(region)
            .with_access_key_id(access)
            .with_secret_access_key(secret);
        if let Ok(endpoint) = std::env::var("SG_S3_ENDPOINT") {
            builder = builder
                .with_endpoint(&endpoint)
                .with_allow_http(endpoint.starts_with("http://"));
        }
        let store = builder.build().map_err(|_| SgError::Io)?;
        let prefix = std::env::var("SG_S3_PREFIX").unwrap_or_default();
        Self::new(Arc::new(store), &prefix)
    }

    fn path(&self, key: &str) -> SgResult<ObjectPath> {
        validate_key(key)?;
        let full = if self.prefix.is_empty() {
            key.to_owned()
        } else {
            format!("{}/{key}", self.prefix)
        };
        ObjectPath::parse(full).map_err(|_| SgError::InvalidParameters)
    }
}

impl BackupDestination for S3Destination {
    fn kind(&self) -> DestinationKind {
        DestinationKind::S3
    }

    fn list(&self) -> SgResult<Vec<String>> {
        let store = Arc::clone(&self.store);
        let prefix = if self.prefix.is_empty() {
            None
        } else {
            Some(
                ObjectPath::parse(format!("{}/", self.prefix))
                    .map_err(|_| SgError::InvalidParameters)?,
            )
        };
        self.runtime.block_on(async move {
            let mut stream = store.list(prefix.as_ref());
            let mut out = BTreeSet::new();
            while let Some(meta) = stream.try_next().await.map_err(|_| SgError::Io)? {
                let full = meta.location.as_ref().trim_start_matches('/');
                let rel = if let Some(prefix) = prefix.as_ref() {
                    full.strip_prefix(&format!("{}/", prefix.as_ref()))
                        .map(ToOwned::to_owned)
                } else {
                    Some(full.to_owned())
                };
                if let Some(key) = rel {
                    out.insert(key);
                }
            }
            Ok(out.into_iter().collect())
        })
    }

    fn get(&self, key: &str) -> SgResult<Option<Vec<u8>>> {
        let path = self.path(key)?;
        let store = Arc::clone(&self.store);
        self.runtime.block_on(async move {
            match store.get(&path).await {
                Ok(result) => {
                    let bytes = result.bytes().await.map_err(|_| SgError::Io)?;
                    Ok(Some(bytes.to_vec()))
                }
                Err(object_store::Error::NotFound { .. }) => Ok(None),
                Err(_) => Err(SgError::Io),
            }
        })
    }

    fn put(&self, key: &str, data: &[u8]) -> SgResult<()> {
        let path = self.path(key)?;
        let store = Arc::clone(&self.store);
        let payload = PutPayload::from(data.to_vec());
        self.runtime.block_on(async move {
            store.put(&path, payload).await.map_err(|_| SgError::Io)?;
            Ok(())
        })
    }

    fn delete(&self, key: &str) -> SgResult<()> {
        let path = self.path(key)?;
        let store = Arc::clone(&self.store);
        self.runtime.block_on(async move {
            match store.delete(&path).await {
                Ok(()) | Err(object_store::Error::NotFound { .. }) => Ok(()),
                Err(_) => Err(SgError::Io),
            }
        })
    }
}

fn http_client() -> SgResult<reqwest::blocking::Client> {
    reqwest::blocking::Client::builder()
        .timeout(Duration::from_secs(60))
        .build()
        .map_err(|_| SgError::Io)
}

fn with_query(base: &str, pairs: &[(&str, &str)]) -> String {
    let Ok(mut url) = reqwest::Url::parse(base) else {
        return base.to_owned();
    };
    {
        let mut query = url.query_pairs_mut();
        for (key, value) in pairs {
            query.append_pair(key, value);
        }
    }
    url.into()
}

fn join_url(base: &str, path: &str) -> String {
    format!(
        "{}/{}",
        base.trim_end_matches('/'),
        path.trim_start_matches('/')
    )
}

/// WebDAV destination using HTTP PROPFIND, GET, PUT and DELETE.
pub struct WebDavDestination {
    base_url: String,
    username: Option<String>,
    password: Option<String>,
    client: reqwest::blocking::Client,
}

impl WebDavDestination {
    /// Creates a WebDAV destination rooted at `base_url`.
    ///
    /// # Errors
    /// Returns [`SgError::Io`] when the HTTP client cannot be built and
    /// [`SgError::InvalidParameters`] for an empty URL.
    pub fn new(
        base_url: &str,
        username: Option<String>,
        password: Option<String>,
    ) -> SgResult<Self> {
        if base_url.trim().is_empty() {
            return Err(SgError::InvalidParameters);
        }
        Ok(Self {
            base_url: base_url.trim_end_matches('/').to_owned(),
            username,
            password,
            client: http_client()?,
        })
    }

    fn request(
        &self,
        method: reqwest::Method,
        key: Option<&str>,
    ) -> SgResult<reqwest::blocking::RequestBuilder> {
        let url = match key {
            Some(key) => {
                validate_key(key)?;
                join_url(&self.base_url, key)
            }
            None => format!("{}/", self.base_url),
        };
        let mut builder = self.client.request(method, url);
        if let Some(username) = &self.username {
            builder = builder.basic_auth(username, self.password.clone());
        }
        Ok(builder)
    }
}

impl BackupDestination for WebDavDestination {
    fn kind(&self) -> DestinationKind {
        DestinationKind::WebDav
    }

    fn list(&self) -> SgResult<Vec<String>> {
        let body = r#"<?xml version="1.0"?><d:propfind xmlns:d="DAV:"><d:prop><d:resourcetype/></d:prop></d:propfind>"#;
        let response = self
            .request(
                reqwest::Method::from_bytes(b"PROPFIND").map_err(|_| SgError::Io)?,
                None,
            )?
            .header("Depth", "infinity")
            .header("Content-Type", "application/xml")
            .body(body)
            .send()
            .map_err(|_| SgError::Io)?;
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        let text = response.text().map_err(|_| SgError::Io)?;
        let base_path = match self.base_url.find("://") {
            Some(scheme_end) => {
                let rest = &self.base_url[scheme_end + 3..];
                match rest.find('/') {
                    Some(index) => rest[index..].trim_end_matches('/').to_owned(),
                    None => String::new(),
                }
            }
            None => String::new(),
        };
        let mut out = BTreeSet::new();
        for fragment in text.split('<').filter_map(|part| {
            part.strip_prefix("href>")
                .or_else(|| part.strip_prefix("d:href>"))
                .or_else(|| part.strip_prefix("D:href>"))
        }) {
            let href = fragment.split('<').next().unwrap_or_default().trim();
            let decoded = percent_decode(href);
            let path = reqwest::Url::parse(&decoded)
                .map(|url| url.path().to_owned())
                .unwrap_or(decoded);
            let path = path.trim_end_matches('/').replace("//", "/");
            if let Some(rest) = path.strip_prefix(&format!("{base_path}/"))
                && !rest.is_empty()
                && validate_key(rest).is_ok()
            {
                out.insert(rest.to_owned());
            }
        }
        Ok(out.into_iter().collect())
    }

    fn get(&self, key: &str) -> SgResult<Option<Vec<u8>>> {
        let response = self
            .request(reqwest::Method::GET, Some(key))?
            .send()
            .map_err(|_| SgError::Io)?;
        if response.status().as_u16() == 404 {
            return Ok(None);
        }
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        Ok(Some(response.bytes().map_err(|_| SgError::Io)?.to_vec()))
    }

    fn put(&self, key: &str, data: &[u8]) -> SgResult<()> {
        let response = self
            .request(reqwest::Method::PUT, Some(key))?
            .body(data.to_vec())
            .send()
            .map_err(|_| SgError::Io)?;
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        Ok(())
    }

    fn delete(&self, key: &str) -> SgResult<()> {
        let response = self
            .request(reqwest::Method::DELETE, Some(key))?
            .send()
            .map_err(|_| SgError::Io)?;
        if response.status().is_success() || response.status().as_u16() == 404 {
            Ok(())
        } else {
            Err(SgError::Io)
        }
    }
}

fn percent_decode(input: &str) -> String {
    let bytes = input.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut index = 0;
    while index < bytes.len() {
        if bytes[index] == b'%'
            && index + 2 < bytes.len()
            && let (Some(high), Some(low)) =
                (hex_value(bytes[index + 1]), hex_value(bytes[index + 2]))
        {
            out.push((high << 4) | low);
            index += 3;
            continue;
        }
        out.push(bytes[index]);
        index += 1;
    }
    String::from_utf8_lossy(&out).into_owned()
}

fn hex_value(byte: u8) -> Option<u8> {
    match byte {
        b'0'..=b'9' => Some(byte - b'0'),
        b'a'..=b'f' => Some(byte - b'a' + 10),
        b'A'..=b'F' => Some(byte - b'A' + 10),
        _ => None,
    }
}

/// Sargoshi cloud backup endpoint destination (bearer authenticated REST).
pub struct SargoshiCloudDestination {
    base_url: String,
    token: String,
    prefix: String,
    client: reqwest::blocking::Client,
}

impl SargoshiCloudDestination {
    /// Creates a cloud destination for `base_url` with a bearer token.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] for empty input and
    /// [`SgError::Io`] when the HTTP client cannot be built.
    pub fn new(base_url: &str, token: &str, prefix: &str) -> SgResult<Self> {
        if base_url.trim().is_empty() || token.is_empty() {
            return Err(SgError::InvalidParameters);
        }
        Ok(Self {
            base_url: base_url.trim_end_matches('/').to_owned(),
            token: token.to_owned(),
            prefix: prefix.trim_matches('/').to_owned(),
            client: http_client()?,
        })
    }

    fn full_key(&self, key: &str) -> SgResult<String> {
        validate_key(key)?;
        Ok(if self.prefix.is_empty() {
            key.to_owned()
        } else {
            format!("{}/{key}", self.prefix)
        })
    }
}

impl BackupDestination for SargoshiCloudDestination {
    fn kind(&self) -> DestinationKind {
        DestinationKind::SargoshiCloud
    }

    fn list(&self) -> SgResult<Vec<String>> {
        let response = self
            .client
            .get(with_query(
                &format!("{}/v1/backups", self.base_url),
                &[("prefix", self.prefix.as_str())],
            ))
            .bearer_auth(&self.token)
            .send()
            .map_err(|_| SgError::Io)?;
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        let value: serde_json::Value = response.json().map_err(|_| SgError::Io)?;
        let keys = value
            .get("keys")
            .and_then(serde_json::Value::as_array)
            .ok_or(SgError::Io)?;
        let mut out = Vec::new();
        for key in keys {
            let Some(key) = key.as_str() else {
                continue;
            };
            let relative = if self.prefix.is_empty() {
                Some(key)
            } else {
                key.strip_prefix(&format!("{}/", self.prefix))
            };
            if let Some(relative) = relative
                && validate_key(relative).is_ok()
            {
                out.push(relative.to_owned());
            }
        }
        out.sort();
        Ok(out)
    }

    fn get(&self, key: &str) -> SgResult<Option<Vec<u8>>> {
        let full = self.full_key(key)?;
        let response = self
            .client
            .get(format!("{}/v1/backups/{full}", self.base_url))
            .bearer_auth(&self.token)
            .send()
            .map_err(|_| SgError::Io)?;
        if response.status().as_u16() == 404 {
            return Ok(None);
        }
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        Ok(Some(response.bytes().map_err(|_| SgError::Io)?.to_vec()))
    }

    fn put(&self, key: &str, data: &[u8]) -> SgResult<()> {
        let full = self.full_key(key)?;
        let response = self
            .client
            .put(format!("{}/v1/backups/{full}", self.base_url))
            .bearer_auth(&self.token)
            .body(data.to_vec())
            .send()
            .map_err(|_| SgError::Io)?;
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        Ok(())
    }

    fn delete(&self, key: &str) -> SgResult<()> {
        let full = self.full_key(key)?;
        let response = self
            .client
            .delete(format!("{}/v1/backups/{full}", self.base_url))
            .bearer_auth(&self.token)
            .send()
            .map_err(|_| SgError::Io)?;
        if response.status().is_success() || response.status().as_u16() == 404 {
            Ok(())
        } else {
            Err(SgError::Io)
        }
    }
}

/// Google Drive destination using the app data folder and OAuth bearer token.
pub struct GoogleDriveDestination {
    base_url: String,
    token: String,
    prefix: String,
    client: reqwest::blocking::Client,
}

impl GoogleDriveDestination {
    /// Creates a Google Drive app-data-folder destination.
    ///
    /// # Errors
    /// Returns [`SgError::InvalidParameters`] for an empty token and
    /// [`SgError::Io`] when the HTTP client cannot be built.
    pub fn new(token: &str, prefix: &str) -> SgResult<Self> {
        if token.is_empty() {
            return Err(SgError::InvalidParameters);
        }
        Ok(Self {
            base_url: "https://www.googleapis.com".to_owned(),
            token: token.to_owned(),
            prefix: prefix.trim_matches('/').to_owned(),
            client: http_client()?,
        })
    }

    fn name(&self, key: &str) -> SgResult<String> {
        validate_key(key)?;
        Ok(if self.prefix.is_empty() {
            key.to_owned()
        } else {
            format!("{}/{key}", self.prefix)
        })
    }

    fn find_id(&self, name: &str) -> SgResult<Option<String>> {
        let response = self
            .client
            .get(with_query(
                &format!("{}/drive/v3/files", self.base_url),
                &[
                    ("spaces", "appDataFolder"),
                    ("fields", "files(id,name)"),
                    ("q", "trashed=false"),
                ],
            ))
            .bearer_auth(&self.token)
            .send()
            .map_err(|_| SgError::Io)?;
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        let value: serde_json::Value = response.json().map_err(|_| SgError::Io)?;
        let files = value
            .get("files")
            .and_then(serde_json::Value::as_array)
            .ok_or(SgError::Io)?;
        for file in files {
            if file.get("name").and_then(serde_json::Value::as_str) == Some(name) {
                return Ok(file
                    .get("id")
                    .and_then(serde_json::Value::as_str)
                    .map(ToOwned::to_owned));
            }
        }
        Ok(None)
    }
}

impl BackupDestination for GoogleDriveDestination {
    fn kind(&self) -> DestinationKind {
        DestinationKind::GoogleDrive
    }

    fn list(&self) -> SgResult<Vec<String>> {
        let response = self
            .client
            .get(with_query(
                &format!("{}/drive/v3/files", self.base_url),
                &[
                    ("spaces", "appDataFolder"),
                    ("fields", "files(id,name)"),
                    ("q", "trashed=false"),
                ],
            ))
            .bearer_auth(&self.token)
            .send()
            .map_err(|_| SgError::Io)?;
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        let value: serde_json::Value = response.json().map_err(|_| SgError::Io)?;
        let files = value
            .get("files")
            .and_then(serde_json::Value::as_array)
            .ok_or(SgError::Io)?;
        let mut out = Vec::new();
        for file in files {
            let Some(name) = file.get("name").and_then(serde_json::Value::as_str) else {
                continue;
            };
            let relative = if self.prefix.is_empty() {
                Some(name)
            } else {
                name.strip_prefix(&format!("{}/", self.prefix))
            };
            if let Some(relative) = relative
                && validate_key(relative).is_ok()
            {
                out.push(relative.to_owned());
            }
        }
        out.sort();
        Ok(out)
    }

    fn get(&self, key: &str) -> SgResult<Option<Vec<u8>>> {
        let name = self.name(key)?;
        let Some(id) = self.find_id(&name)? else {
            return Ok(None);
        };
        let response = self
            .client
            .get(with_query(
                &format!("{}/drive/v3/files/{id}", self.base_url),
                &[("alt", "media")],
            ))
            .bearer_auth(&self.token)
            .send()
            .map_err(|_| SgError::Io)?;
        if response.status().as_u16() == 404 {
            return Ok(None);
        }
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        Ok(Some(response.bytes().map_err(|_| SgError::Io)?.to_vec()))
    }

    fn put(&self, key: &str, data: &[u8]) -> SgResult<()> {
        let name = self.name(key)?;
        if let Some(id) = self.find_id(&name)? {
            let response = self
                .client
                .patch(format!(
                    "{}/upload/drive/v3/files/{id}?uploadType=media",
                    self.base_url
                ))
                .bearer_auth(&self.token)
                .header("Content-Type", "application/octet-stream")
                .body(data.to_vec())
                .send()
                .map_err(|_| SgError::Io)?;
            if !response.status().is_success() {
                return Err(SgError::Io);
            }
            return Ok(());
        }
        let boundary = "sargoshi_backup_boundary_7f3a";
        let metadata = serde_json::json!({
            "name": name,
            "parents": ["appDataFolder"]
        })
        .to_string();
        let mut body = Vec::new();
        body.extend_from_slice(
            format!(
                "--{boundary}\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n{metadata}\r\n"
            )
            .as_bytes(),
        );
        body.extend_from_slice(
            format!("--{boundary}\r\nContent-Type: application/octet-stream\r\n\r\n").as_bytes(),
        );
        body.extend_from_slice(data);
        body.extend_from_slice(format!("\r\n--{boundary}--\r\n").as_bytes());
        let response = self
            .client
            .post(format!(
                "{}/upload/drive/v3/files?uploadType=multipart",
                self.base_url
            ))
            .bearer_auth(&self.token)
            .header(
                "Content-Type",
                format!("multipart/related; boundary={boundary}"),
            )
            .body(body)
            .send()
            .map_err(|_| SgError::Io)?;
        if !response.status().is_success() {
            return Err(SgError::Io);
        }
        Ok(())
    }

    fn delete(&self, key: &str) -> SgResult<()> {
        let name = self.name(key)?;
        let Some(id) = self.find_id(&name)? else {
            return Ok(());
        };
        let response = self
            .client
            .delete(format!("{}/drive/v3/files/{id}", self.base_url))
            .bearer_auth(&self.token)
            .send()
            .map_err(|_| SgError::Io)?;
        if response.status().is_success() || response.status().as_u16() == 404 {
            Ok(())
        } else {
            Err(SgError::Io)
        }
    }
}

/// Convenience constructor for an in-memory S3 destination used by tests.
///
/// # Errors
/// Returns [`SgError::Io`] when the runtime cannot start.
pub fn in_memory_s3(prefix: &str) -> SgResult<S3Destination> {
    S3Destination::new(Arc::new(InMemory::new()), prefix)
}

#[cfg(test)]
mod tests {
    // SG:ENG-33
    use super::*;
    use std::io::{Read, Write};
    use std::net::TcpListener;
    use std::thread;

    fn temp_root(tag: &str) -> PathBuf {
        std::env::temp_dir().join(format!(
            "sg-backup-test-{tag}-{}-{}",
            std::process::id(),
            std::time::SystemTime::now()
                .duration_since(std::time::UNIX_EPOCH)
                .map(|d| d.as_nanos())
                .unwrap_or(0)
        ))
    }

    #[test]
    fn local_destination_roundtrip_and_traversal_rejected() -> Result<(), String> {
        let root = temp_root("local");
        let dest = LocalDestination::new(&root).map_err(|e| format!("{e:?}"))?;
        assert_eq!(dest.kind(), DestinationKind::LocalSaf);
        dest.put("snapshots/0001.sgb", b"one")
            .map_err(|e| format!("{e:?}"))?;
        dest.put("chunks/aa", b"two")
            .map_err(|e| format!("{e:?}"))?;
        assert_eq!(
            dest.list().map_err(|e| format!("{e:?}"))?,
            vec!["chunks/aa".to_owned(), "snapshots/0001.sgb".to_owned()]
        );
        assert_eq!(
            dest.get("chunks/aa").map_err(|e| format!("{e:?}")),
            Ok(Some(b"two".to_vec()))
        );
        assert_eq!(dest.get("missing").map_err(|e| format!("{e:?}")), Ok(None));
        dest.delete("chunks/aa").map_err(|e| format!("{e:?}"))?;
        dest.delete("chunks/aa").map_err(|e| format!("{e:?}"))?;
        assert_eq!(
            dest.get("chunks/aa").map_err(|e| format!("{e:?}")),
            Ok(None)
        );
        assert!(dest.put("../escape", b"x").is_err());
        assert!(dest.put("/abs", b"x").is_err());
        assert!(dest.put("a//b", b"x").is_err());
        let _ = fs::remove_dir_all(&root);
        Ok(())
    }

    #[test]
    fn s3_destination_roundtrip_over_memory_store() -> Result<(), String> {
        let dest = in_memory_s3("device-1").map_err(|e| format!("{e:?}"))?;
        assert_eq!(dest.kind(), DestinationKind::S3);
        dest.put("snapshots/0001.sgb", b"archive")
            .map_err(|e| format!("{e:?}"))?;
        assert_eq!(
            dest.list().map_err(|e| format!("{e:?}"))?,
            vec!["snapshots/0001.sgb".to_owned()]
        );
        assert_eq!(
            dest.get("snapshots/0001.sgb").map_err(|e| format!("{e:?}")),
            Ok(Some(b"archive".to_vec()))
        );
        dest.delete("snapshots/0001.sgb")
            .map_err(|e| format!("{e:?}"))?;
        assert_eq!(
            dest.list().map_err(|e| format!("{e:?}"))?,
            Vec::<String>::new()
        );
        Ok(())
    }

    fn serve_requests(
        mut handler: impl FnMut(&str, &str, &[u8]) -> Vec<u8> + Send + 'static,
    ) -> Result<String, String> {
        let listener = TcpListener::bind("127.0.0.1:0").map_err(|e| e.to_string())?;
        let addr = listener.local_addr().map_err(|e| e.to_string())?;
        thread::spawn(move || {
            let Ok((mut stream, _)) = listener.accept() else {
                return;
            };
            let mut buffer = vec![0_u8; 32768];
            while let Ok(n) = stream.read(&mut buffer) {
                if n == 0 {
                    break;
                }
                let request = String::from_utf8_lossy(&buffer[..n]).into_owned();
                let Some(line) = request.lines().next() else {
                    break;
                };
                let mut parts = line.split_whitespace();
                let method = parts.next().unwrap_or_default();
                let target = parts.next().unwrap_or_default();
                let body_start = request
                    .find("\r\n\r\n")
                    .map(|i| i + 4)
                    .unwrap_or(request.len());
                let response = handler(method, target, &request.as_bytes()[body_start..]);
                let header_end = response
                    .windows(4)
                    .position(|w| w == b"\r\n\r\n")
                    .map(|i| i + 4)
                    .unwrap_or(response.len());
                let content_length = response[header_end..].len().to_string();
                let content_type = if response.starts_with(b"HTTP/1.1 207") {
                    "application/xml"
                } else if response.starts_with(b"HTTP/1.1 200")
                    && response[header_end..].starts_with(b"{")
                {
                    "application/json"
                } else {
                    "application/octet-stream"
                };
                let header = format!(
                    "HTTP/1.1 200 OK\r\nContent-Type: {content_type}\r\nContent-Length: {content_length}\r\nConnection: keep-alive\r\n\r\n"
                );
                let status_line = String::from_utf8_lossy(&response)
                    .lines()
                    .next()
                    .unwrap_or("HTTP/1.1 200 OK")
                    .to_owned();
                let full_header = header.replace("HTTP/1.1 200 OK", &status_line);
                if stream.write_all(full_header.as_bytes()).is_err()
                    || stream.write_all(&response[header_end..]).is_err()
                {
                    break;
                }
            }
        });
        Ok(format!("http://{addr}"))
    }

    #[test]
    fn webdav_destination_roundtrip_against_local_server() -> Result<(), String> {
        let mut stored: Vec<(String, Vec<u8>)> = Vec::new();
        let base = serve_requests(move |method, target, body| match method {
            "PUT" => {
                let key = target.trim_start_matches("/dav/").to_owned();
                if let Some(existing) = stored.iter_mut().find(|(k, _)| *k == key) {
                    existing.1 = body.to_vec();
                } else {
                    stored.push((key, body.to_vec()));
                }
                b"HTTP/1.1 201 Created\r\n\r\n".to_vec()
            }
            "GET" => {
                let key = target.trim_start_matches("/dav/");
                match stored.iter().find(|(k, _)| k == key) {
                    Some((_, data)) => {
                        let mut out = b"HTTP/1.1 200 OK\r\n\r\n".to_vec();
                        out.extend_from_slice(data);
                        out
                    }
                    None => b"HTTP/1.1 404 Not Found\r\n\r\n".to_vec(),
                }
            }
            "DELETE" => {
                let key = target.trim_start_matches("/dav/");
                stored.retain(|(k, _)| k != key);
                b"HTTP/1.1 204 No Content\r\n\r\n".to_vec()
            }
            "PROPFIND" => {
                let mut xml =
                    String::from(r#"<?xml version="1.0"?><d:multistatus xmlns:d="DAV:">"#);
                for (key, _) in &stored {
                    xml.push_str(&format!(
                        "<d:response><d:href>/dav/{key}</d:href></d:response>"
                    ));
                }
                xml.push_str("</d:multistatus>");
                let mut out = b"HTTP/1.1 207 Multi-Status\r\n\r\n".to_vec();
                out.extend_from_slice(xml.as_bytes());
                out
            }
            _ => b"HTTP/1.1 405 Method Not Allowed\r\n\r\n".to_vec(),
        })?;
        let dav_base = format!("{base}/dav");
        let dest = WebDavDestination::new(&dav_base, Some("u".to_owned()), Some("p".to_owned()))
            .map_err(|e| format!("{e:?}"))?;
        dest.put("snapshots/a.sgb", b"abc")
            .map_err(|e| format!("{e:?}"))?;
        assert_eq!(
            dest.list().map_err(|e| format!("{e:?}"))?,
            vec!["snapshots/a.sgb".to_owned()]
        );
        assert_eq!(
            dest.get("snapshots/a.sgb").map_err(|e| format!("{e:?}")),
            Ok(Some(b"abc".to_vec()))
        );
        dest.delete("snapshots/a.sgb")
            .map_err(|e| format!("{e:?}"))?;
        assert_eq!(
            dest.get("snapshots/a.sgb").map_err(|e| format!("{e:?}")),
            Ok(None)
        );
        Ok(())
    }

    #[test]
    fn cloud_destination_roundtrip_against_local_server() -> Result<(), String> {
        let mut stored: Vec<(String, Vec<u8>)> = Vec::new();
        let base = serve_requests(move |method, target, body| {
            let path = target.split('?').next().unwrap_or_default();
            if method == "GET" && path == "/v1/backups" {
                let keys: Vec<String> = stored.iter().map(|(k, _)| k.clone()).collect();
                let json = serde_json::json!({"keys": keys}).to_string();
                let mut out = b"HTTP/1.1 200 OK\r\n\r\n".to_vec();
                out.extend_from_slice(json.as_bytes());
                return out;
            }
            if let Some(key) = path.strip_prefix("/v1/backups/") {
                match method {
                    "PUT" => {
                        if let Some(existing) = stored.iter_mut().find(|(k, _)| k == key) {
                            existing.1 = body.to_vec();
                        } else {
                            stored.push((key.to_owned(), body.to_vec()));
                        }
                        b"HTTP/1.1 201 Created\r\n\r\n".to_vec()
                    }
                    "GET" => match stored.iter().find(|(k, _)| k == key) {
                        Some((_, data)) => {
                            let mut out = b"HTTP/1.1 200 OK\r\n\r\n".to_vec();
                            out.extend_from_slice(data);
                            out
                        }
                        None => b"HTTP/1.1 404 Not Found\r\n\r\n".to_vec(),
                    },
                    "DELETE" => {
                        stored.retain(|(k, _)| k != key);
                        b"HTTP/1.1 204 No Content\r\n\r\n".to_vec()
                    }
                    _ => b"HTTP/1.1 405 Method Not Allowed\r\n\r\n".to_vec(),
                }
            } else {
                b"HTTP/1.1 404 Not Found\r\n\r\n".to_vec()
            }
        })?;
        let dest =
            SargoshiCloudDestination::new(&base, "tok", "dev").map_err(|e| format!("{e:?}"))?;
        assert_eq!(dest.kind(), DestinationKind::SargoshiCloud);
        dest.put("snapshots/a.sgb", b"cloud")
            .map_err(|e| format!("{e:?}"))?;
        assert_eq!(
            dest.list().map_err(|e| format!("{e:?}"))?,
            vec!["snapshots/a.sgb".to_owned()]
        );
        assert_eq!(
            dest.get("snapshots/a.sgb").map_err(|e| format!("{e:?}")),
            Ok(Some(b"cloud".to_vec()))
        );
        dest.delete("snapshots/a.sgb")
            .map_err(|e| format!("{e:?}"))?;
        assert_eq!(
            dest.list().map_err(|e| format!("{e:?}"))?,
            Vec::<String>::new()
        );
        Ok(())
    }

    #[test]
    fn google_drive_destination_validates_configuration() {
        assert!(GoogleDriveDestination::new("", "dev").is_err());
        assert!(GoogleDriveDestination::new("token", "dev").is_ok());
    }
}
