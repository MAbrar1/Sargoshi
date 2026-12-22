//! @summary Ignored release-mode benchmark for the authenticated GET /v1/keys/count read endpoint against real services (SG:ENG-19).
use std::net::Ipv4Addr;
use std::time::Instant;

use axum::http::{Method, StatusCode};

mod common;

use common::{register_account, request, test_env};

#[tokio::test]
#[ignore = "run explicitly with SG_TEST_* set: cargo test --release -p sg-gateway --test gateway_read_bench_test -- --ignored --nocapture"]
async fn gateway_keys_count_p95_benchmark() {
    let Some(env) = test_env().await else {
        eprintln!("gateway read benchmark skipped: SG_TEST_* is not set");
        return;
    };
    let account = match register_account(&env, "bench").await {
        Ok(account) => account,
        Err(error) => {
            eprintln!("gateway read benchmark skipped: {error}");
            return;
        }
    };
    let mut timings = Vec::with_capacity(100);
    for _ in 0..100 {
        let started = Instant::now();
        let (status, _) = request(
            &env,
            Method::GET,
            "/v1/keys/count",
            Some(&account.access_token),
            Ipv4Addr::new(127, 0, 0, 1),
            None,
            None,
        )
        .await;
        assert_eq!(status, StatusCode::OK, "keys count must pass");
        timings.push(started.elapsed().as_micros());
    }
    timings.sort_unstable();
    let p95_index = (timings.len() * 95).div_ceil(100).saturating_sub(1);
    let p95 = timings.get(p95_index).copied().unwrap_or(0);
    println!("gateway_keys_count_p95_us={p95}");
    assert!(
        p95 <= 80_000,
        "gateway keys count p95 {p95} us exceeds 80 ms budget"
    );
}
