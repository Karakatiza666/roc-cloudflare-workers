# Gap: the error type of an Rpc handler is not checked (nightly 2026-11-27)

## Effect on the platform

| Item | Value |
|---|---|
| Nightly | nightly-2026-11-27-f79ae91 (also the `-safe` build). nightly-2026-11-26-890d6c8 and older reject the code. |
| Platform code | `close_out : Rpc(Room, {}, U64, [StillOpen])` (a top-level constant), then `close_out.on(close_out!)` with `close_out! = \|{}, {}\| Err(Busy)`. |
| Before | type mismatch: `Busy` is not in `[StillOpen]` (conformance/must-not-compile/rpc_tag_bad.roc). |
| Now | It compiles. At run time the callee encodes `Busy`, and the caller reads a tag that its `err` type does not have. |
| Also | rpc_infra_flat_bad.roc (a flat `StorageErr` in `err`, a handler that gives `Infra(..)`). |
| Work-around | Annotate the handler: `close_out! : Object.Self, {} => Try(U64, [StillOpen])`. Then the compiler rejects `Err(Busy)` again. |
| CI | conformance/must-not-compile.sh lists both files in `KNOWN_GAPS`: it prints `KNOWN`, not `FAIL`. When a nightly rejects them again, it prints `NOTE`: remove them from `KNOWN_GAPS`. |

## Repro (no platform)

`roc check research/nightly-1127/rpc-err/<file>.roc`, from the repository root:

| File | Code | 11-26 | 11-27 |
|---|---|---|---|
| D.roc | the type variable `err` comes from a top-level constant `tags : List([StillOpen])`; the lambda gives `Err(Busy)` | exit 1 (type mismatch) | exit 0 (wrong) |
| E.roc | the same, the lambda gives `Busy` (no `Try`) | exit 1 | exit 0 (wrong) |
| A.roc | the shape of `Rpc.on`: a method of a nominal type with a phantom `err` | exit 1 | exit 0 (wrong) |
| F.roc | control: the closed type comes from an argument, not from a constant | exit 1 | exit 1 |
| C.roc | control: the closed type is in the signature of the function | exit 1 | exit 1 |

So the annotation of a top-level constant does not constrain the type variables at a use of the constant. The
compare 890d6c8...f79ae91 has the "polymorphic constants" work (for example b9aaefb7b "Evaluate each closed instance
of a polymorphic constant at compile time", 9f3ca3577, 59002ff25): a probable cause.

## Issue text (not filed)

> **Title:** The annotation of a top-level constant does not constrain a call (regression in nightly-2026-11-27-f79ae91)
>
> With nightly-2026-11-27-f79ae91, this module type-checks. nightly-2026-11-26-890d6c8 reports a type mismatch
> (correct).
>
> ```roc
> D :: [].{
> 	same : List(err), ({} -> Try(U64, err)) -> Str
> 	same = |_l, _f| "ok"
>
> 	tags : List([StillOpen])
> 	tags = []
>
> 	x : Str
> 	x = same(tags, |{}| Err(Busy))
> }
> ```
>
> `tags` has the closed type `List([StillOpen])`, so `err` is `[StillOpen]`, and the lambda gives `Busy`, which is not
> in it. If `tags` is an argument of a function (`check : List([StillOpen]) -> Str`, `check = |tags| same(tags, ...)`),
> the compiler still reports the mismatch. The same code with `({} -> err)` and `|{}| Busy` also type-checks.
>
> Effect: a typed API that gets its type from an annotated constant (an RPC method declared as
> `close_out : Rpc(Room, {}, U64, [StillOpen])`) no longer checks the handler that the user gives for it.
> The commits between the two nightlies have the polymorphic-constants work (b9aaefb7b, 9f3ca3577, 59002ff25).
