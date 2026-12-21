//! @summary Gateway binary: reads environment config, connects real stores and serves the axum router (SG:ENG-17).
#![forbid(unsafe_code)]

use std::error::Error;
use std::net::SocketAddr;

use sg_gateway::{GatewayState, bind_addr_from_env, build_router};
use sg_store::StoreConfig;
use tokio::net::TcpListener;

#[tokio::main]
async fn main() -> Result<(), Box<dyn Error>> {
    tracing_subscriber::fmt()
        .with_ansi(false)
        .try_init()
        .map_err(|_| "failed to initialise tracing subscriber")?;
    let config = StoreConfig::from_env()?;
    tracing::info!(?config, "gateway configuration loaded");
    let address = bind_addr_from_env()?;
    let state = GatewayState::connect(&config).await?;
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
