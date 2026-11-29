## Repro 6: the closed type comes from an argument, not from a top-level constant. Nightly 11-27 rejects this one.
F :: [].{
	same : List(err), ({} -> err) -> Str
	same = |_l, _f| "ok"

	check : List([StillOpen]) -> Str
	check = |tags| same(tags, |{}| Busy)
}
