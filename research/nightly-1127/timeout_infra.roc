app [event!] { pf: platform "../../bench/platform/main.roc" }

## Nightly 2026-11-27: `roc check` with the safe build panics ("substitution changed the payload of a repeated tag"),
## `roc build` with the plain build has SIGSEGV in post-check monotype. `Io.timeout` adds `Infra([TimedOut])` to an
## error type that has `Infra(...)` already (`Kv.get`): the tag `Infra` is in the union two times.
import pf.Worker
import pf.Request
import pf.Response
import pf.Kv

plain : Kv(Str)
plain = Kv.text("KV")

fetch! : Request => Try(Response, _)
fetch! = |_req| {
	got = plain.get("k").timeout(5_000).run!()
	Ok(Response.from_text(200, Str.inspect(got)))
}

worker = Worker.new({ fetch!: fetch! })

event! = |e| worker.event!(e)
