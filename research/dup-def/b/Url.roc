Url :: { self : Str }.{
	Part :: { p : Str }.{
		to_str : Url.Part -> Str
		to_str = |x| x.p
	}

	to_str : Url -> Str
	to_str = |url| url.self
}

expect Url.Part.to_str({ p: "a" }) == "a"
