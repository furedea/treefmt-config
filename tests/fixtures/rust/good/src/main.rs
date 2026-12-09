// A let chain parses only in edition 2024, so this file shows that rustfmt gets the edition.
fn main() {
    let value = Some(2);
    if let Some(number) = value
        && number > 1
    {
        println!("{number}");
    }
}
