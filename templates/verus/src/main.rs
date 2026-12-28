use vstd::prelude::*;

verus! {

/// Returns the larger of two numbers. Verus proves the `ensures` clauses for
/// every possible input.
fn max(a: u64, b: u64) -> (result: u64)
    ensures
        result >= a && result >= b,
        result == a || result == b,
{
    if a >= b {
        a
    } else {
        b
    }
}

} // verus!

// Code outside `verus!` is ordinary Rust and isn't verified.
fn main() {
    println!("max(3, 7) = {}", max(3, 7));
}
