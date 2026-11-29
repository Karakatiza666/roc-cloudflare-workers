## Repro 4 (the smallest): `err` comes from the first argument, and the lambda gives a tag that is not in it.
D :: [].{
	same : List(err), ({} -> Try(U64, err)) -> Str
	same = |_l, _f| "ok"

	tags : List([StillOpen])
	tags = []

	x : Str
	x = same(tags, |{}| Err(Busy))
}
