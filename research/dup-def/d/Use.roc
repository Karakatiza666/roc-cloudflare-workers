import Url

Use :: [].{
	both : Str -> Str
	both = |s| Url.make(s).part("x").to_str()

	typed : Url.Part -> Str
	typed = |p| p.to_str()
}

expect Use.both("h") == "h/x"
expect Use.typed(Url.make("k").part("y")) == "k/y"
