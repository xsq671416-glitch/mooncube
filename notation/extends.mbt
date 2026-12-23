// Trait methods that can be called with a dot, such as `alg.to_string()`.

///|
pub extend Grip with Show::{to_string}

///|
pub extend Grip with Eq::{equal}

///|
pub extend Node with Eq::{equal}

///|
pub extend Alg with Show::{to_string}

///|
pub extend Alg with Eq::{equal}

///|
pub extend Alg with Add::{add}

///|
pub extend Turn with Show::{to_string}

///|
pub extend Turn with Eq::{equal}

///|
pub extend Hold with Eq::{equal}

///|
pub extend ParseError with Show::{to_string}
