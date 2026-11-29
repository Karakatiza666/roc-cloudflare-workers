import UrlPart

Url :: { self : Str }.{
	Part : UrlPart

	part : Str -> Url.Part
	part = |p| UrlPart.make(p)

	to_str : Url -> Str
	to_str = |url| url.self
}

expect Url.part("a").to_str() == "a"
expect Url.Part.to_str(Url.part("b")) == "b"
