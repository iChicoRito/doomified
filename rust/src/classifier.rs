use serde::{Deserialize, Serialize};

use crate::events::{Classification, Confidence};

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct ClassifierThresholds {
    pub doomscroll_min_ms: u64,
    pub doomscroll_min_transitions: u32,
    pub extreme_min_ms: u64,
}

impl Default for ClassifierThresholds {
    fn default() -> Self {
        Self {
            doomscroll_min_ms: 15 * 60_000,
            doomscroll_min_transitions: 20,
            extreme_min_ms: 60 * 60_000,
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct ClassificationOutcome {
    pub classification: Classification,
    pub is_uncertain: bool,
}

/// Rule-based session classification matching docs/glossary.md and Chapter 2.2.3.
pub fn classify_session(
    is_feed: bool,
    active_ms: u64,
    estimated_transitions: Option<u32>,
    confidence: Confidence,
    thresholds: &ClassifierThresholds,
) -> ClassificationOutcome {
    if !is_feed {
        return ClassificationOutcome {
            classification: Classification::Normal,
            is_uncertain: false,
        };
    }

    let is_uncertain = confidence == Confidence::Uncertain || estimated_transitions.is_none();

    let Some(transitions) = estimated_transitions else {
        return ClassificationOutcome {
            classification: Classification::Casual,
            is_uncertain: true,
        };
    };

    let meets_doomscroll = active_ms >= thresholds.doomscroll_min_ms
        && transitions >= thresholds.doomscroll_min_transitions;

    let classification = if meets_doomscroll && active_ms >= thresholds.extreme_min_ms {
        Classification::Extreme
    } else if meets_doomscroll {
        Classification::Doomscrolling
    } else {
        Classification::Casual
    };

    ClassificationOutcome {
        classification,
        is_uncertain,
    }
}
