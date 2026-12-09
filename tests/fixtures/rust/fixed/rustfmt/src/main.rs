// child.txt is no Rust file to treefmt, so rustfmt must leave it as it is.
#[path = "child.txt"]
mod child;
fn main() {
	child::greet();
}
