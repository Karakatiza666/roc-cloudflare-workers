UrlPart :: { p : Str }.{
	make : Str -> UrlPart
	make = |p| { p: p }

	to_str : UrlPart -> Str
	to_str = |x| x.p
}
