## Repro 1: no where clause. A handler with a tag that is not in `err`.
A :: [].{
	M(err) :: {}.{
		on : A.M(err), ({} -> Try(U64, err)) -> Str
		on = |_m, _f| "ok"
	}

	m : A.M([StillOpen])
	m = A.M.{}

	x : Str
	x = m.on(handler)
}

handler = |{}| Err(Busy)
