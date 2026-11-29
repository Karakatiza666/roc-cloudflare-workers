## Probe: a second top-level type in the file, aliased in the block of the module type.
Url :: { self : Str }.{
	Part : UrlPart

	part : Url, Str -> Url.Part
	part = |url, p| UrlPart.{ url, p }

	to_str : Url -> Str
	to_str = |url| url.self

	make : Str -> Url
	make = |s| Url.{ self: s }
}

UrlPart :: { url : Url, p : Str }.{
	to_str : UrlPart -> Str
	to_str = |x| "${x.url.to_str()}/${x.p}"
}

expect Url.make("h").part("a").to_str() == "h/a"
