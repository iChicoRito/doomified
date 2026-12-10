mod frb_generated; /* AUTO INJECTED BY flutter_rust_bridge. This line may not be accurate, and you can change it according to your needs. */
pub mod analytics;
pub mod api;
pub mod bridge_kotlin;
pub mod classifier;
pub mod database;
pub mod detectors;
pub mod engine;
pub mod events;
pub mod reality_check;
pub mod sessions;

uniffi::setup_scaffolding!();

#[cfg(test)]
mod tests {
    use rusqlite::Connection;
    use serde::{Deserialize, Serialize};

    #[derive(Debug, PartialEq, Serialize, Deserialize)]
    struct ScaffoldStatus {
        core_ready: bool,
        sqlite_version: String,
    }

    #[test]
    fn bundled_sqlite_and_serde_smoke_test() {
        let conn = Connection::open_in_memory().expect("in-memory sqlite should open");
        let version: String = conn
            .query_row("SELECT sqlite_version()", [], |row| row.get(0))
            .expect("sqlite_version query should succeed");
        assert!(!version.is_empty());

        let payload = ScaffoldStatus {
            core_ready: crate::bridge_kotlin::kotlin_bridge_ready(),
            sqlite_version: version,
        };
        let encoded = serde_json::to_string(&payload).expect("serialize should succeed");
        let decoded: ScaffoldStatus =
            serde_json::from_str(&encoded).expect("deserialize should succeed");
        assert_eq!(decoded, payload);
        assert!(decoded.core_ready);
    }
}
