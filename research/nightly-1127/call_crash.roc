app [event!] { pf: platform "../../bench/platform/main.roc" }

## Nightly 2026-11-27: `roc build --opt=speed` has SIGSEGV in post-check monotype for any `call!` of an `Rpc`.
import pf.Worker
import pf.Request
import pf.Response
import pf.Service
import pf.Rpc

Api := []

boom : Rpc(Api, { n : I64 }, I64, [Nope(I64)])
boom = Rpc.iface("Api").method("boom")

svc : Service(Api)
svc = Service.binding("SVC", Rpc.iface("Api"))

fetch! : Request => Try(Response, _)
fetch! = |_req| {
	a = svc.call!(boom, { n: 3 })
	Ok(Response.from_text(200, if a.is_ok() "y" else "n"))
}

worker = Worker.new({ fetch!: fetch! })

event! = |e| worker.event!(e)
