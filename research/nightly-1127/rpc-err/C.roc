## Repro 3: a plain function, no nominal type.
C :: [].{
	on : ({} -> Try(U64, [StillOpen])) -> Str
	on = |_f| "ok"

	x : Str
	x = on(handler)
}

handler = |{}| Err(Busy)
