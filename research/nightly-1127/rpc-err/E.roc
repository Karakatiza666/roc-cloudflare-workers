## Repro 5: the same with a tag union value, not a Try.
E :: [].{
	same : List(err), ({} -> err) -> Str
	same = |_l, _f| "ok"

	tags : List([StillOpen])
	tags = []

	x : Str
	x = same(tags, |{}| Busy)
}
