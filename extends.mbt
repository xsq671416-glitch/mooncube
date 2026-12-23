// Trait methods that can be called with a dot, such as `face.to_string()`.

///|
pub extend Face with Show::{to_string}

///|
pub extend Face with Eq::{equal}

///|
pub extend Face with Compare::{compare}

///|
pub extend Face with Hash::{hash}

///|
pub extend Move with Show::{to_string}

///|
pub extend Move with Eq::{equal}

///|
pub extend Move with Compare::{compare}

///|
pub extend Move with Hash::{hash}

///|
pub extend Cube with Show::{to_string}

///|
pub extend Cube with Eq::{equal}

///|
pub extend CubeError with Show::{to_string}
