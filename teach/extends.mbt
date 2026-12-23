// Trait methods that can be called with a dot, such as `stage.to_string()`.

///|
pub extend Stage with Show::{to_string}

///|
pub extend Stage with Eq::{equal}

///|
pub extend Stage with Compare::{compare}

///|
pub extend Case with Eq::{equal}

///|
pub extend Language with Eq::{equal}
