use std::collections::{BTreeMap, HashMap};

use rusqlite::{params, Connection};

use crate::database::seed::{app_id_to_db_id, db_id_to_app_id};
use crate::database::session_store::row_to_session_record;
use crate::database::DbError;
use crate::events::{AppId, Classification};
use crate::sessions::SessionRecord;

const MS_PER_DAY: i64 = 86_400_000;
const MS_PER_MINUTE: i64 = 60_000;

#[derive(Copy, Clone, Debug, PartialEq, Eq)]
pub enum AnalyticsRange {
    Day,
    Week,
    Month,
    Lifetime,
}

impl AnalyticsRange {
    pub fn parse(raw: &str) -> Result<Self, DbError> {
        match raw.trim().to_ascii_lowercase().as_str() {
            "day" | "today" => Ok(Self::Day),
            "week" => Ok(Self::Week),
            "month" => Ok(Self::Month),
            "lifetime" | "all" => Ok(Self::Lifetime),
            _ => Err(DbError::Validation(format!(
                "Unsupported analytics range '{raw}' (expected day, week, month, or lifetime)"
            ))),
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Day => "day",
            Self::Week => "week",
            Self::Month => "month",
            Self::Lifetime => "lifetime",
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct DailySessionSlice {
    pub local_date: String,
    pub app_id: AppId,
    pub feed_ms: u64,
    pub doomscroll_ms: u64,
    pub session_count: u32,
    pub estimated_transitions: u32,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct AppBreakdown {
    pub app_id: AppId,
    pub package_name: String,
    pub display_name: String,
    pub feed_ms: u64,
    pub doomscroll_ms: u64,
    pub session_count: u32,
    pub estimated_transitions: u32,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct DailyTrendPoint {
    pub local_date: String,
    pub feed_ms: u64,
    pub doomscroll_ms: u64,
    pub session_count: u32,
    pub estimated_transitions: u32,
}

#[derive(Clone, Debug, PartialEq)]
pub struct DayOverDayComparison {
    pub today_feed_ms: u64,
    pub yesterday_feed_ms: u64,
    pub feed_delta_ms: i64,
    pub feed_delta_percent: Option<f64>,
    pub today_doomscroll_ms: u64,
    pub yesterday_doomscroll_ms: u64,
    pub doomscroll_delta_ms: i64,
}

#[derive(Clone, Debug, PartialEq)]
pub struct AnalyticsSummary {
    pub range: AnalyticsRange,
    pub start_date: String,
    pub end_date: String,
    pub total_feed_ms: u64,
    pub total_doomscroll_ms: u64,
    pub session_count: u32,
    pub longest_session_ms: u64,
    pub average_session_ms: u64,
    pub total_estimated_transitions: u32,
    pub transitions_per_minute: f64,
    pub has_uncertain_sessions: bool,
    pub per_app: Vec<AppBreakdown>,
    pub daily_series: Vec<DailyTrendPoint>,
    pub day_over_day: DayOverDayComparison,
    pub lifetime_feed_ms: u64,
    pub lifetime_doomscroll_ms: u64,
}

/// Converts UTC epoch milliseconds + local timezone offset (minutes) into whole days since 1970-01-01.
pub fn local_days_from_epoch_ms(epoch_ms: i64, tz_offset_minutes: i32) -> i64 {
    let shifted = epoch_ms.saturating_add(i64::from(tz_offset_minutes) * MS_PER_MINUTE);
    shifted.div_euclid(MS_PER_DAY)
}

/// Returns the local calendar date (`YYYY-MM-DD`) for `epoch_ms` at `tz_offset_minutes`.
pub fn local_date_from_epoch_ms(epoch_ms: i64, tz_offset_minutes: i32) -> String {
    format_local_days(local_days_from_epoch_ms(epoch_ms, tz_offset_minutes))
}

/// Returns the UTC epoch milliseconds corresponding to 00:00:00.000 of `local_days`.
pub fn local_midnight_epoch_ms(local_days: i64, tz_offset_minutes: i32) -> i64 {
    local_days
        .saturating_mul(MS_PER_DAY)
        .saturating_sub(i64::from(tz_offset_minutes) * MS_PER_MINUTE)
}

/// Formats days since 1970-01-01 as `YYYY-MM-DD` using Howard Hinnant's civil calendar algorithm.
pub fn format_local_days(local_days: i64) -> String {
    let z = local_days + 719_468;
    let era = if z >= 0 { z } else { z - 146_096 } / 146_097;
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1_460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = doy - (153 * mp + 2) / 5 + 1;
    let m = mp + if mp < 10 { 3 } else { -9 };
    let year = y + if m <= 2 { 1 } else { 0 };
    format!("{year:04}-{m:02}-{d:02}")
}

pub fn shift_local_days(local_days: i64, delta: i64) -> String {
    format_local_days(local_days.saturating_add(delta))
}

/// Splits a session across local-day boundaries proportionally by wall-clock overlap,
/// preserving exact sums for `active_ms` and `estimated_transitions`.
pub fn split_session_by_local_day(
    session: &SessionRecord,
    tz_offset_minutes: i32,
) -> Vec<DailySessionSlice> {
    let end_wall = session.end_wall_ms.unwrap_or(session.last_reliable_wall_ms);
    let start_day = local_days_from_epoch_ms(session.start_wall_ms, tz_offset_minutes);
    let end_day = local_days_from_epoch_ms(end_wall, tz_offset_minutes);
    let is_doomscroll = matches!(
        session.classification,
        Classification::Doomscrolling | Classification::Extreme
    );
    let total_transitions = session.estimated_transitions.unwrap_or(0);

    if start_day >= end_day || end_wall <= session.start_wall_ms {
        return vec![DailySessionSlice {
            local_date: format_local_days(start_day),
            app_id: session.app_id,
            feed_ms: session.active_ms,
            doomscroll_ms: if is_doomscroll { session.active_ms } else { 0 },
            session_count: 1,
            estimated_transitions: total_transitions,
        }];
    }

    let mut weights: Vec<(i64, u128)> = Vec::new();
    for day in start_day..=end_day {
        let day_start_ms = local_midnight_epoch_ms(day, tz_offset_minutes);
        let day_end_ms = local_midnight_epoch_ms(day + 1, tz_offset_minutes);
        let seg_start = session.start_wall_ms.max(day_start_ms);
        let seg_end = end_wall.min(day_end_ms);
        if seg_end > seg_start {
            weights.push((day, (seg_end - seg_start) as u128));
        }
    }

    if weights.is_empty() {
        return vec![DailySessionSlice {
            local_date: format_local_days(start_day),
            app_id: session.app_id,
            feed_ms: session.active_ms,
            doomscroll_ms: if is_doomscroll { session.active_ms } else { 0 },
            session_count: 1,
            estimated_transitions: total_transitions,
        }];
    }

    let raw_weights: Vec<u128> = weights.iter().map(|(_, w)| *w).collect();
    let allocated_ms = allocate_proportional_u64(session.active_ms, &raw_weights);
    let allocated_transitions =
        allocate_proportional_u32(total_transitions, &raw_weights);

    weights
        .into_iter()
        .enumerate()
        .map(|(idx, (day, _))| {
            let feed_ms = allocated_ms[idx];
            let count = if session.active_ms == 0 {
                u32::from(idx == 0)
            } else {
                u32::from(feed_ms > 0)
            };
            DailySessionSlice {
                local_date: format_local_days(day),
                app_id: session.app_id,
                feed_ms,
                doomscroll_ms: if is_doomscroll { feed_ms } else { 0 },
                session_count: count,
                estimated_transitions: allocated_transitions[idx],
            }
        })
        .collect()
}

/// Rebuilds `daily_stats` from scratch from all closed rows in `sessions` inside a transaction.
pub fn rebuild_daily_stats(
    conn: &mut Connection,
    tz_offset_minutes: i32,
) -> Result<(), DbError> {
    let tx = conn.transaction()?;
    tx.execute("DELETE FROM daily_stats", [])?;

    let mut sessions = Vec::new();
    {
        let mut stmt = tx.prepare(
            "SELECT id, app_id, package_name, app_version, start_at, end_at,
                    start_elapsed_ms, last_reliable_elapsed_ms, last_reliable_wall_ms,
                    active_ms, estimated_transitions, classification,
                    is_classification_uncertain, confidence, launch_origin, status, end_reason
             FROM sessions
             WHERE status = 'Closed'
             ORDER BY start_at ASC, id ASC",
        )?;
        let rows = stmt.query_map([], row_to_session_record)?;
        for row in rows {
            sessions.push(row?);
        }
    }

    let mut aggregated: BTreeMap<(String, i64), (u64, u64, u32, u32)> = BTreeMap::new();
    for session in &sessions {
        for slice in split_session_by_local_day(session, tz_offset_minutes) {
            let key = (slice.local_date, app_id_to_db_id(slice.app_id));
            let entry = aggregated.entry(key).or_insert((0, 0, 0, 0));
            entry.0 += slice.feed_ms;
            entry.1 += slice.doomscroll_ms;
            entry.2 += slice.session_count;
            entry.3 += slice.estimated_transitions;
        }
    }

    {
        let mut insert_stmt = tx.prepare(
            "INSERT INTO daily_stats (
                local_date, app_id, feed_ms, doomscroll_ms, session_count, estimated_transitions
             ) VALUES (?1, ?2, ?3, ?4, ?5, ?6)",
        )?;
        for ((local_date, app_db_id), (feed_ms, doomscroll_ms, count, transitions)) in aggregated
        {
            insert_stmt.execute(params![
                local_date,
                app_db_id,
                feed_ms as i64,
                doomscroll_ms as i64,
                i64::from(count),
                i64::from(transitions),
            ])?;
        }
    }

    tx.commit()?;
    Ok(())
}

/// Computes dashboard analytics for the requested range from `daily_stats` and `sessions`.
pub fn query_analytics(
    conn: &Connection,
    range: AnalyticsRange,
    now_wall_ms: i64,
    tz_offset_minutes: i32,
) -> Result<AnalyticsSummary, DbError> {
    let today_days = local_days_from_epoch_ms(now_wall_ms, tz_offset_minutes);
    let today_date = format_local_days(today_days);
    let yesterday_date = shift_local_days(today_days, -1);

    let (start_days, end_days) = match range {
        AnalyticsRange::Day => (Some(today_days), Some(today_days)),
        AnalyticsRange::Week => (Some(today_days - 6), Some(today_days)),
        AnalyticsRange::Month => (Some(today_days - 29), Some(today_days)),
        AnalyticsRange::Lifetime => (None, None),
    };

    let mut per_app_map: HashMap<AppId, (u64, u64, u32, u32)> = HashMap::new();
    let mut daily_map: BTreeMap<String, (u64, u64, u32, u32)> = BTreeMap::new();

    if let (Some(s_days), Some(e_days)) = (start_days, end_days) {
        let start_str = format_local_days(s_days);
        let end_str = format_local_days(e_days);
        let mut stmt = conn.prepare(
            "SELECT local_date, app_id, feed_ms, doomscroll_ms, session_count, estimated_transitions
             FROM daily_stats
             WHERE local_date >= ?1 AND local_date <= ?2
             ORDER BY local_date ASC, app_id ASC",
        )?;
        let rows = stmt.query_map(params![start_str, end_str], |row| {
            Ok((
                row.get::<_, String>(0)?,
                row.get::<_, i64>(1)?,
                row.get::<_, i64>(2)? as u64,
                row.get::<_, i64>(3)? as u64,
                row.get::<_, i64>(4)? as u32,
                row.get::<_, i64>(5)? as u32,
            ))
        })?;
        for row in rows {
            let (date, app_db_id, feed_ms, doom_ms, count, transitions) = row?;
            if let Some(app_id) = db_id_to_app_id(app_db_id) {
                let app_entry = per_app_map.entry(app_id).or_insert((0, 0, 0, 0));
                app_entry.0 += feed_ms;
                app_entry.1 += doom_ms;
                app_entry.2 += count;
                app_entry.3 += transitions;
            }
            let day_entry = daily_map.entry(date).or_insert((0, 0, 0, 0));
            day_entry.0 += feed_ms;
            day_entry.1 += doom_ms;
            day_entry.2 += count;
            day_entry.3 += transitions;
        }
    } else {
        let mut stmt = conn.prepare(
            "SELECT local_date, app_id, feed_ms, doomscroll_ms, session_count, estimated_transitions
             FROM daily_stats
             ORDER BY local_date ASC, app_id ASC",
        )?;
        let rows = stmt.query_map([], |row| {
            Ok((
                row.get::<_, String>(0)?,
                row.get::<_, i64>(1)?,
                row.get::<_, i64>(2)? as u64,
                row.get::<_, i64>(3)? as u64,
                row.get::<_, i64>(4)? as u32,
                row.get::<_, i64>(5)? as u32,
            ))
        })?;
        for row in rows {
            let (date, app_db_id, feed_ms, doom_ms, count, transitions) = row?;
            if let Some(app_id) = db_id_to_app_id(app_db_id) {
                let app_entry = per_app_map.entry(app_id).or_insert((0, 0, 0, 0));
                app_entry.0 += feed_ms;
                app_entry.1 += doom_ms;
                app_entry.2 += count;
                app_entry.3 += transitions;
            }
            let day_entry = daily_map.entry(date).or_insert((0, 0, 0, 0));
            day_entry.0 += feed_ms;
            day_entry.1 += doom_ms;
            day_entry.2 += count;
            day_entry.3 += transitions;
        }
    }

    let mut total_feed_ms = 0u64;
    let mut total_doomscroll_ms = 0u64;
    let mut total_estimated_transitions = 0u32;

    let per_app = [AppId::TikTok, AppId::Instagram, AppId::Facebook]
        .into_iter()
        .map(|app_id| {
            let (feed_ms, doomscroll_ms, session_count, estimated_transitions) =
                per_app_map.get(&app_id).copied().unwrap_or((0, 0, 0, 0));
            total_feed_ms += feed_ms;
            total_doomscroll_ms += doomscroll_ms;
            total_estimated_transitions += estimated_transitions;
            AppBreakdown {
                app_id,
                package_name: app_id.canonical_package().to_string(),
                display_name: app_id.display_name().to_string(),
                feed_ms,
                doomscroll_ms,
                session_count,
                estimated_transitions,
            }
        })
        .collect();

    let (start_date, end_date, daily_series) = match (start_days, end_days) {
        (Some(s_days), Some(e_days)) => {
            let mut series = Vec::with_capacity((e_days - s_days + 1) as usize);
            for day in s_days..=e_days {
                let date = format_local_days(day);
                let (feed_ms, doomscroll_ms, session_count, estimated_transitions) =
                    daily_map.get(&date).copied().unwrap_or((0, 0, 0, 0));
                series.push(DailyTrendPoint {
                    local_date: date,
                    feed_ms,
                    doomscroll_ms,
                    session_count,
                    estimated_transitions,
                });
            }
            (format_local_days(s_days), format_local_days(e_days), series)
        }
        _ => {
            let first = daily_map
                .keys()
                .next()
                .cloned()
                .unwrap_or_else(|| today_date.clone());
            let last = daily_map
                .keys()
                .next_back()
                .cloned()
                .unwrap_or_else(|| today_date.clone());
            let series = daily_map
                .into_iter()
                .map(
                    |(local_date, (feed_ms, doomscroll_ms, session_count, estimated_transitions))| {
                        DailyTrendPoint {
                            local_date,
                            feed_ms,
                            doomscroll_ms,
                            session_count,
                            estimated_transitions,
                        }
                    },
                )
                .collect();
            (first, last, series)
        }
    };

    // Session-level metrics (distinct session count, longest, average, uncertainty).
    let (session_count, longest_session_ms, sum_session_ms, has_uncertain_sessions) =
        match (start_days, end_days) {
            (Some(s_days), Some(e_days)) => {
                let window_start = local_midnight_epoch_ms(s_days, tz_offset_minutes);
                let window_end = local_midnight_epoch_ms(e_days + 1, tz_offset_minutes);
                conn.query_row(
                    "SELECT COUNT(*),
                            COALESCE(MAX(active_ms), 0),
                            COALESCE(SUM(active_ms), 0),
                            COALESCE(MAX(is_classification_uncertain), 0)
                     FROM sessions
                     WHERE status = 'Closed'
                       AND COALESCE(end_at, last_reliable_wall_ms) >= ?1
                       AND start_at < ?2",
                    params![window_start, window_end],
                    |row| {
                        Ok((
                            row.get::<_, i64>(0)? as u32,
                            row.get::<_, i64>(1)? as u64,
                            row.get::<_, i64>(2)? as u64,
                            row.get::<_, i64>(3)? != 0,
                        ))
                    },
                )?
            }
            _ => conn.query_row(
                "SELECT COUNT(*),
                        COALESCE(MAX(active_ms), 0),
                        COALESCE(SUM(active_ms), 0),
                        COALESCE(MAX(is_classification_uncertain), 0)
                 FROM sessions
                 WHERE status = 'Closed'",
                [],
                |row| {
                    Ok((
                        row.get::<_, i64>(0)? as u32,
                        row.get::<_, i64>(1)? as u64,
                        row.get::<_, i64>(2)? as u64,
                        row.get::<_, i64>(3)? != 0,
                    ))
                },
            )?,
        };

    let average_session_ms = if session_count > 0 {
        sum_session_ms / u64::from(session_count)
    } else {
        0
    };

    let transitions_per_minute = if total_feed_ms > 0 {
        (f64::from(total_estimated_transitions)) / (total_feed_ms as f64 / 60_000.0)
    } else {
        0.0
    };

    let (today_feed_ms, today_doomscroll_ms) = query_day_totals(conn, &today_date)?;
    let (yesterday_feed_ms, yesterday_doomscroll_ms) = query_day_totals(conn, &yesterday_date)?;
    let feed_delta_ms = (today_feed_ms as i64) - (yesterday_feed_ms as i64);
    let doomscroll_delta_ms = (today_doomscroll_ms as i64) - (yesterday_doomscroll_ms as i64);
    let feed_delta_percent = if yesterday_feed_ms > 0 {
        Some((feed_delta_ms as f64 / yesterday_feed_ms as f64) * 100.0)
    } else {
        None
    };

    let (lifetime_feed_ms, lifetime_doomscroll_ms): (u64, u64) = conn.query_row(
        "SELECT COALESCE(SUM(feed_ms), 0), COALESCE(SUM(doomscroll_ms), 0) FROM daily_stats",
        [],
        |row| Ok((row.get::<_, i64>(0)? as u64, row.get::<_, i64>(1)? as u64)),
    )?;

    Ok(AnalyticsSummary {
        range,
        start_date,
        end_date,
        total_feed_ms,
        total_doomscroll_ms,
        session_count,
        longest_session_ms,
        average_session_ms,
        total_estimated_transitions,
        transitions_per_minute,
        has_uncertain_sessions,
        per_app,
        daily_series,
        day_over_day: DayOverDayComparison {
            today_feed_ms,
            yesterday_feed_ms,
            feed_delta_ms,
            feed_delta_percent,
            today_doomscroll_ms,
            yesterday_doomscroll_ms,
            doomscroll_delta_ms,
        },
        lifetime_feed_ms,
        lifetime_doomscroll_ms,
    })
}

fn query_day_totals(conn: &Connection, local_date: &str) -> Result<(u64, u64), DbError> {
    conn.query_row(
        "SELECT COALESCE(SUM(feed_ms), 0), COALESCE(SUM(doomscroll_ms), 0)
         FROM daily_stats
         WHERE local_date = ?1",
        params![local_date],
        |row| Ok((row.get::<_, i64>(0)? as u64, row.get::<_, i64>(1)? as u64)),
    )
    .map_err(DbError::from)
}

fn allocate_proportional_u64(total: u64, weights: &[u128]) -> Vec<u64> {
    let sum_weights: u128 = weights.iter().sum();
    if sum_weights == 0 || total == 0 {
        return vec![0; weights.len()];
    }

    let total_u128 = u128::from(total);
    let mut parts: Vec<u64> = Vec::with_capacity(weights.len());
    let mut remainders: Vec<(usize, u128)> = Vec::with_capacity(weights.len());
    let mut allocated = 0u64;

    for (idx, w) in weights.iter().enumerate() {
        let num = total_u128 * *w;
        let floor = (num / sum_weights) as u64;
        let rem = num % sum_weights;
        parts.push(floor);
        remainders.push((idx, rem));
        allocated += floor;
    }

    let mut leftover = total - allocated;
    remainders.sort_by(|a, b| b.1.cmp(&a.1).then_with(|| a.0.cmp(&b.0)));
    for (idx, _) in remainders {
        if leftover == 0 {
            break;
        }
        parts[idx] += 1;
        leftover -= 1;
    }

    parts
}

fn allocate_proportional_u32(total: u32, weights: &[u128]) -> Vec<u32> {
    allocate_proportional_u64(u64::from(total), weights)
        .into_iter()
        .map(|v| v as u32)
        .collect()
}
