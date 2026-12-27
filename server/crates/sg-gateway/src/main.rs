//! @summary Gateway binary: reads environment-only config, redacting logs, connects real stores and serves hardened REST/WebSocket routes (SG:ENG-17, SG:ENG-18, SG:ENG-20, SG:ENG-21, SG:ENG-26).
#![forbid(unsafe_code)]

use std::error::Error;
use std::net::SocketAddr;
use std::sync::Arc;

use sg_gateway::logging::RedactingWriter;
use sg_gateway::updates::config_from_env as updates_from_env;
use sg_gateway::{
    AuthConfig, BackupConfig, ConfiguredOtpSender, GatewayState, HardeningConfig, OtpConfig,
    OtpSender, PushConfig, bind_addr_from_env, build_router, spawn_account_lifecycle_job,
    spawn_approval_fallback_job, spawn_media_retention, spawn_release_worker,
};
use sg_store::StoreConfig;
use tokio::net::TcpListener;

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    tracing_subscriber::fmt()
        .with_ansi(false)
        .with_writer(|| RedactingWriter::new(std::io::stderr()))
        .try_init()
        .map_err(|_| "failed to initialise tracing subscriber")?;
    let config = StoreConfig::from_env()?;
    tracing::info!(?config, "gateway store configuration loaded");
    let auth = AuthConfig::from_env()?;
    let otp_config = OtpConfig::from_env()?;
    tracing::info!(?otp_config, "gateway otp configuration loaded");
    let hardening = HardeningConfig::from_env()?;
    tracing::info!(?hardening, "gateway hardening configuration loaded");
    let push_config = PushConfig::from_env()?;
    tracing::info!(?push_config, "gateway push configuration loaded");
    let backup_config = BackupConfig::from_env()?;
    tracing::info!(?backup_config, "gateway backup quota configuration loaded");
    let updates = updates_from_env()?;
    tracing::info!(
        updates_configured = updates.is_some(),
        "gateway signed updates loaded"
    );
    let otp_sender: Arc<dyn OtpSender> = Arc::new(ConfiguredOtpSender::new(&otp_config)?);
    let address = bind_addr_from_env()?;
    let state = GatewayState::connect_with_push(&config, auth, otp_sender, &push_config)
        .await?
        .with_hardening(hardening)
        .with_backup_config(backup_config)
        .with_updates(updates);
    let _retention = spawn_media_retention(state.clone());
    let _approval_fallback = spawn_approval_fallback_job(state.clone());
    let _account_lifecycle = spawn_account_lifecycle_job(state.clone());
    let _release = spawn_release_worker(state.clone());
    let listener = TcpListener::bind(&address).await?;
    tracing::info!(listen = %listener.local_addr()?, "gateway listening");
    axum::serve(
        listener,
        build_router(state).into_make_service_with_connect_info::<SocketAddr>(),
    )
    .with_graceful_shutdown(shutdown_signal())
    .await?;
    Ok(())
}

async fn shutdown_signal() {
    let ctrl_c = async {
        if tokio::signal::ctrl_c().await.is_err() {
            std::future::pending::<()>().await;
        }
    };
    #[cfg(unix)]
    let terminate = async {
        match tokio::signal::unix::signal(tokio::signal::unix::SignalKind::terminate()) {
            Ok(mut signal) => {
                signal.recv().await;
            }
            Err(_) => std::future::pending::<()>().await,
        }
    };
    #[cfg(not(unix))]
    let terminate = std::future::pending::<()>();
    tokio::select! {
        () = ctrl_c => {},
        () = terminate => {},
    }
}
