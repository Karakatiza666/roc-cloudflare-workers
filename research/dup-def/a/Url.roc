Url :: { self : Str }.{
	to_str : Url -> Str
	to_str = |url| url.self

	Part :: { p : Str }.{
		to_str : Url.Part -> Str
		to_str = |x| x.p
	}
}

expect Url.Part.to_str({ p: "a" }) == "a"
