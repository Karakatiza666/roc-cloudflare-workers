## The entry types (API.md 10.1) and the `Worker` wrapper (MODULES.md 3): `Worker.new` takes a record of handlers, all
## optional, each with the result type of its kind and its own error type. It turns each `Err(e)` into text
## (`Str.inspect(e)`), so the `Worker` has no type parameter. `rpc`, `entrypoints` and `objects` (PLAN.md 8f) erase their
## types the same way.
import Io
import Rpc
import Js
import Request
import Response
import Queue
import Email
import Object
import Service
import D1
import Kv
import cbor.Cbor
import http.Header

## `handlers`: the handlers of the default export that the app gives (the manifest). `own!`: runs the events of those
## handlers (`Fetch`, `Scheduled`, `Queue`, `Email`, `Tail`, `Other`). `bindings`, `crons` and `traps`: for the manifest
## only. `traps`: the fixed responses of `on_trap` (MODULES.md 3), with the name of each cause, `default` first.
Worker :: {
	handlers : List(Str),
	own! : Worker.Event => Worker.Outcome,
	rpc : List(Rpc.Handler({})),
	entrypoints : List(Rpc.Entrypoint),
	objects : List(Object.AnyClass),
	bindings : List(Worker.Binding),
	crons : List(Str),
	traps : Try(List((Str, Worker.Fixed)), [NoTraps]),
}.{

	## The handlers of the app. A function, not a record literal: each handler keeps its own error type until here.
	## `on_trap`: the fixed responses of `fetch` for a trap and other failures (MODULES.md 3). Write the record literal in
	## the call (`on_trap: { default: internal, crashed: internal }`): the compiler accepts a record with optional fields
	## that are absent only as a literal there.
	new : {
		fetch! ?: Request => Try(Response, e1),
		scheduled! ?: Worker.Scheduled => Try({}, e2),
		queue! ?: Queue.Batch => Try({}, e3),
		email! ?: Email.Mail => Try({}, e4),
		tail! ?: List(Worker.TraceItem) => Try({}, e5),
		other! ?: Str, Js => Try(Js, e6),
		rpc ?: List(Rpc.Serves(iface, {})),
		entrypoints ?: List(Rpc.Entrypoint),
		objects ?: List(Object.AnyClass),
		bindings ?: List(Worker.Binding),
		crons ?: List(Worker.Cron),
		on_trap ?: Worker.OnTrap,
	} -> Worker
	new = |h| {
		crons = h.?crons ?? []
		given = [("fetch", h.?fetch!.is_ok()), ("scheduled", h.?scheduled!.is_ok()), ("queue", h.?queue!.is_ok()), ("email", h.?email!.is_ok()), ("tail", h.?tail!.is_ok()), ("other", h.?other!.is_ok())]
		Worker.{
			handlers: given.keep_oks(|(name, on)| if (on) Ok(name) else Err(NotGiven)),
			own!: |ev| match ev {
				Fetch(req) => match h.?fetch! {
					Ok(f!) => match f!(req) {
						Ok(res) => Respond(res)
						Err(e) => Failed(Str.inspect(e))
					}
					Err(MissingField) => Unhandled
				}
				# The handler of the cron first, then `scheduled!` (MODULES.md 3).
				Scheduled(s) => match crons.find_first(|c| c.cron == s.cron) {
					Ok(c) => {
						run! = c.run!
						run!(s)
					}
					Err(_) => match h.?scheduled! {
						Ok(f!) => done(f!(s))
						Err(MissingField) => Unhandled
					}
				}
				Queue(batch) => match h.?queue! {
					Ok(f!) => done(f!(batch))
					Err(MissingField) => Unhandled
				}
				Email(mail) => match h.?email! {
					Ok(f!) => done(f!(mail))
					Err(MissingField) => Unhandled
				}
				Tail(items) => match h.?tail! {
					Ok(f!) => done(f!(items))
					Err(MissingField) => Unhandled
				}
				Other({ kind, payload }) => match h.?other! {
					Ok(f!) => match f!(kind, payload) {
						Ok(v) => Reply(v)
						Err(e) => Failed(Str.inspect(e))
					}
					Err(MissingField) => Unhandled
				}
				_ => Unhandled
			},
			rpc: (h.?rpc ?? []).map(|m| m.erase()),
			entrypoints: h.?entrypoints ?? [],
			objects: h.?objects ?? [],
			bindings: h.?bindings ?? [],
			crons: crons.map(|c| c.cron),
			traps: match h.?on_trap {
				Ok(t) => Ok(traps_of(t))
				Err(_) => Err(NoTraps)
			},
		}
	}

	## A fixed response (MODULES.md 3, `on_trap`): the shim sends a new copy of it with no Roc code. The shim checks it at
	## load: `status` 400 to 599, at most 16 headers, a header value of at most 1,024 bytes, a body of at most 4,096 bytes.
	Fixed : { status : U16, headers : List(Header), body : List(U8) }

	## The fixed responses of `fetch` for a trap and other failures (MODULES.md 3). `default`: each cause that has no
	## field. A new cause later is a new optional field (API.md 10.1).
	OnTrap : {
		default : Worker.Fixed,

		## A Roc `crash` or another clean trap. The manifest name of the cause is `crash` (`crash` is a keyword of Roc).
		crashed ?: Worker.Fixed,
		alarm ?: Worker.Fixed,
		cpu ?: Worker.Fixed,
		oom ?: Worker.Fixed,
		shed ?: Worker.Fixed,
		deadline ?: Worker.Fixed,
		cancelled ?: Worker.Fixed,
		event ?: Worker.Fixed,
		failed ?: Worker.Fixed,
	}

	## A handler for one cron expression (`triggers.crons` of the Wrangler config). A run of another cron goes to
	## `scheduled!`. The expression is in the manifest, so `roc-cloudflare-workers sync` checks the config.
	cron : Str, (Worker.Scheduled => Try({}, e)) -> Worker.Cron
	cron = |expr, f!| { cron: expr, run!: |s| done(f!(s)) }

	## A cron handler with its error type erased.
	Cron : { cron : Str, run! : Worker.Scheduled => Worker.Outcome }

	## A binding that the app uses (`db.declare()`, `rooms.declare()`, ...), for the manifest: the name in `env`, the
	## kind, and the settings of the kind (`class` and `script` of an object namespace, `service` and `entrypoint` of a
	## service). The shim checks at load that `env` has each one with its kind.
	Binding : { name : Str, kind : Str, props : List((Str, Str)) }

	## One event of Workers (API.md 10.1). Phase A has all tags. The shim sends `Fetch`, `Scheduled`, `Other`, and since
	## PLAN.md 8f `Rpc`, `EntrypointFetch`, `Object` and `Manifest`.
	Event : [
		Fetch(Request),
		Scheduled(Worker.Scheduled),
		Queue(Queue.Batch),
		Email(Email.Mail),
		Rpc({ entrypoint : Str, method : Str, arg : List(U8) }),
		EntrypointFetch({ entrypoint : Str, request : Request }),
		Object({ class : Str, id : Str, event : Object.Event }),
		Tail(List(Worker.TraceItem)),
		Other({ kind : Str, payload : Js }),
		Manifest,
	]

	## What the app gives back for an event (API.md 10.1).
	Outcome : [
		Respond(Response),
		Reply(Js),
		Done,
		Failed(Str),
		Unhandled,
	]

	## The payload of a cron run (MODULES.md 3). `time_ms` is `controller.scheduledTime`, the planned time.
	Scheduled : WorkerScheduled

	## One item of the batch of a Tail Worker (MODULES.md 3): plain data, read as CBOR (MC5, PLAN.md 8f).
	## `parser_for : _`: a nominal type opts in to the derived parser (MODULES.md 15). The request headers are records of
	## `name` and `value`, not `Header` of `roc-lang/http`: that type has no `parser_for` (PLAN.md 8b O1).
	TraceItem :: {
		script_name : Try(Str, [Missing]),
		outcome : Str,
		event_timestamp_ms : Try(U64, [Missing]),
		event : Try({ request : { method : Str, url : Str, headers : List({ name : Str, value : Str }), cf : Try(Request.Cf, [Missing]) }, response : Try({ status : U16 }, [Missing]) }, [Missing]),
		logs : List({ timestamp_ms : U64, level : Str, message : Str }),
		exceptions : List({ timestamp_ms : U64, name : Str, message : Str }),
	}.{

		## A parser by hand: the derived parser of `Request.Cf` (17 `Try` fields) does not finish in the lambda-set
		## solver of nightly 2026-11-27 (`roc build --opt=speed` runs for more than 10 minutes, research/nightly-1127/README.md).
		## It reads the item with `cf` as a `Cbor.Value`, then makes `Request.Cf` from the map. The bytes do not change.
		parser_for : Cbor -> (Cbor.Reader -> Try({ value : Worker.TraceItem, rest : Cbor.Reader }, Cbor.Error))
		parser_for = |enc| |state| {
			wire : { value : TraceWire, rest : Cbor.Reader }
			wire = Cbor.parse_item(enc, state)?
			w = wire.value
			ev = match w.event {
				Ok(e) => {
					cf = match e.request.cf {
						Ok(v) => Ok(cf_of_value(v)?)
						Err(Missing) => Err(Missing)
					}
					Ok({ request: { method: e.request.method, url: e.request.url, headers: e.request.headers, cf }, response: e.response })
				}
				Err(Missing) => Err(Missing)
			}
			Ok({ value: Worker.TraceItem.{ script_name: w.script_name, outcome: w.outcome, event_timestamp_ms: w.event_timestamp_ms, event: ev, logs: w.logs, exceptions: w.exceptions }, rest: wire.rest })
		}

		script_name : Worker.TraceItem -> Try(Str, [Missing])
		script_name = |x| x.script_name

		outcome : Worker.TraceItem -> Str
		outcome = |x| x.outcome

		event_timestamp_ms : Worker.TraceItem -> Try(U64, [Missing])
		event_timestamp_ms = |x| x.event_timestamp_ms

		event : Worker.TraceItem -> Try({ request : { method : Str, url : Str, headers : List({ name : Str, value : Str }), cf : Try(Request.Cf, [Missing]) }, response : Try({ status : U16 }, [Missing]) }, [Missing])
		event = |x| x.event

		logs : Worker.TraceItem -> List({ timestamp_ms : U64, level : Str, message : Str })
		logs = |x| x.logs

		exceptions : Worker.TraceItem -> List({ timestamp_ms : U64, name : Str, message : Str })
		exceptions = |x| x.exceptions
	}

	## The one entry, made from the handlers that the app gives (`event! = |e| worker.event!(e)`).
	## A missing handler gives `Unhandled`. An `Err(e)` gives `Failed` with `Str.inspect(e)`.
	event! : Worker, Worker.Event => Worker.Outcome
	event! = |w, ev| match ev {
		# RPC of the default entry point ("default") or of a named one: the handler of the method (MODULES.md 8).
		Rpc({ entrypoint, method, arg }) => {
			handlers = if (entrypoint == "default") w.rpc else match w.entrypoints.find_first(|ep| ep.name == entrypoint) {
				Ok(ep) => ep.rpc
				Err(_) => []
			}
			match handlers.find_first(|h| h.name == method) {
				Ok(h) => {
					run! = h.run!
					match run!({}, arg) {
						Ok(bytes) => Reply(Packed(bytes))
						Err(text) => Failed(text)
					}
				}
				Err(_) => Unhandled
			}
		}
		EntrypointFetch({ entrypoint, request }) => match w.entrypoints.find_first(|ep| ep.name == entrypoint) {
			Ok(ep) => {
				f! = ep.fetch!
				match f!(request) {
					Respond(res) => Respond(res)
					Failed(text) => Failed(text)
					Unhandled => Unhandled
				}
			}
			Err(_) => Unhandled
		}
		Object({ class, id, event }) => match w.objects.find_first(|c| c.name == class) {
			Ok(c) => {
				run! = c.run!
				run!(id, event)
			}
			Err(_) => Unhandled
		}
		Manifest => Reply(manifest(w))
		# Fetch, Scheduled, Queue, Email, Tail and Other. Not an or-pattern: the compiler writes the body of an
		# or-pattern arm once for each alternative, so the whole own! path of the app was in roc_event 6 times
		# (1.2 MB of wasm in the Talon registry, 27 ms of V8 compile at the first event; roc#12903).
		_ => {
			own! = w.own!
			own!(ev)
		}
	}
}

# A nested type of `Worker`, at the top level so that its members can have the names of the members of
# `Worker` (nightly 2026-11-27 warns "duplicate definition" in a nested block, research/dup-def/).
WorkerScheduled :: { cron : Str, time_ms : U64 }.{

	## Plain data (MC13): a test can make one.
	new : { cron : Str, time_ms : U64 } -> Worker.Scheduled
	new = |r| WorkerScheduled.{ cron: r.cron, time_ms: r.time_ms }

	cron : Worker.Scheduled -> Str
	cron = |x| x.cron

	time_ms : Worker.Scheduled -> U64
	time_ms = |x| x.time_ms

	## `controller.noRetry()`, one `call!` with no wait. The shim never calls it by itself (MODULES.md 3).
	## A throw is dropped: only a `Worker.Scheduled` of a `Scheduled` event has a controller.
	no_retry! : Worker.Scheduled => {}
	no_retry! = |_s| {
		_ = Js.call!([Call(Root("event"), "noRetry", [])])
		{}
	}
}

## The causes that the app gives, in a fixed order, `default` first.
traps_of : Worker.OnTrap -> List((Str, Worker.Fixed))
traps_of = |t| {
	given = [("crash", t.?crashed), ("alarm", t.?alarm), ("cpu", t.?cpu), ("oom", t.?oom), ("shed", t.?shed), ("deadline", t.?deadline), ("cancelled", t.?cancelled), ("event", t.?event), ("failed", t.?failed)]
	[("default", t.default)].concat(given.keep_oks(|(name, f)| f.map_ok(|x| (name, x))))
}

done : Try({}, e) -> Worker.Outcome
done = |r| match r {
	Ok({}) => Done
	Err(e) => Failed(Str.inspect(e))
}

## The bytes of `Worker.TraceItem` with `cf` as a `Cbor.Value` (the parser of `TraceItem`).
TraceWire : {
	script_name : Try(Str, [Missing]),
	outcome : Str,
	event_timestamp_ms : Try(U64, [Missing]),
	event : Try({ request : { method : Str, url : Str, headers : List({ name : Str, value : Str }), cf : Try(Cbor.Value, [Missing]) }, response : Try({ status : U16 }, [Missing]) }, [Missing]),
	logs : List({ timestamp_ms : U64, level : Str, message : Str }),
	exceptions : List({ timestamp_ms : U64, name : Str, message : Str }),
}

## `Request.Cf` from the map that `js/events.js` writes (`cfPlain`): a missing value is a missing key. The same rules as
## the derived parser: a value of the wrong type is `InvalidCbor(0)`, a missing `is_eu_country` is `MissingRequiredField`.
cf_of_value : Cbor.Value -> Try(Request.Cf, Cbor.Error)
cf_of_value = |v| {
	m = match v {
		Map(map) => map
		_ => return Err(InvalidCbor(0))
	}
	is_eu_country = match m.get(Text("is_eu_country")) {
		Ok(Bool(b)) => b
		Ok(_) => return Err(InvalidCbor(0))
		Err(KeyNotFound) => return Err(MissingRequiredField("is_eu_country"))
	}
	Ok({
		asn: cf_field(m, "asn")?,
		as_organization: cf_field(m, "as_organization")?,
		colo: cf_field(m, "colo")?,
		country: cf_field(m, "country")?,
		is_eu_country,
		city: cf_field(m, "city")?,
		continent: cf_field(m, "continent")?,
		region: cf_field(m, "region")?,
		region_code: cf_field(m, "region_code")?,
		postal_code: cf_field(m, "postal_code")?,
		metro_code: cf_field(m, "metro_code")?,
		latitude: cf_field(m, "latitude")?,
		longitude: cf_field(m, "longitude")?,
		timezone: cf_field(m, "timezone")?,
		http_protocol: cf_field(m, "http_protocol")?,
		tls_version: cf_field(m, "tls_version")?,
		tls_cipher: cf_field(m, "tls_cipher")?,
		client_tcp_rtt_ms: cf_field(m, "client_tcp_rtt_ms")?,
	})
}

## One field of the map: no key is `Err(Missing)`, else the value read as the type `a` (one small derived parser).
cf_field : Cbor.ValueMap, Str -> Try(Try(a, [Missing]), Cbor.Error) where [a.Cbor.Readable]
cf_field = |m, name| match m.get(Text(name)) {
	Ok(value) => {
		parsed : Try(a, Cbor.Error)
		parsed = Cbor.parse(Cbor.encode(value))
		Ok(Ok(parsed?))
	}
	Err(KeyNotFound) => Ok(Err(Missing))
}

## The CBOR that `js/events.js` writes for two trace items (`research/f2-queue/trace_bytes.mjs`): a fetch that threw, and a cron
## run. The derived parser reads a `Try` field as the value, and as `Err(Missing)` when the key is absent.
trace_bytes : List(U8)
trace_bytes = [0x82, 0xa6, 0x6b, 0x73, 0x63, 0x72, 0x69, 0x70, 0x74, 0x5f, 0x6e, 0x61, 0x6d, 0x65, 0x61, 0x77, 0x67, 0x6f, 0x75, 0x74, 0x63, 0x6f, 0x6d, 0x65, 0x69, 0x65, 0x78, 0x63, 0x65, 0x70, 0x74, 0x69, 0x6f, 0x6e, 0x72, 0x65, 0x76, 0x65, 0x6e, 0x74, 0x5f, 0x74, 0x69, 0x6d, 0x65, 0x73, 0x74, 0x61, 0x6d, 0x70, 0x5f, 0x6d, 0x73, 0x1b, 0x00, 0x00, 0x01, 0x8b, 0xcf, 0xe5, 0x68, 0x00, 0x65, 0x65, 0x76, 0x65, 0x6e, 0x74, 0xa2, 0x67, 0x72, 0x65, 0x71, 0x75, 0x65, 0x73, 0x74, 0xa3, 0x66, 0x6d, 0x65, 0x74, 0x68, 0x6f, 0x64, 0x63, 0x47, 0x45, 0x54, 0x63, 0x75, 0x72, 0x6c, 0x69, 0x68, 0x74, 0x74, 0x70, 0x3a, 0x2f, 0x2f, 0x78, 0x2f, 0x67, 0x68, 0x65, 0x61, 0x64, 0x65, 0x72, 0x73, 0x81, 0xa2, 0x64, 0x6e, 0x61, 0x6d, 0x65, 0x61, 0x61, 0x65, 0x76, 0x61, 0x6c, 0x75, 0x65, 0x61, 0x62, 0x68, 0x72, 0x65, 0x73, 0x70, 0x6f, 0x6e, 0x73, 0x65, 0xa1, 0x66, 0x73, 0x74, 0x61, 0x74, 0x75, 0x73, 0x19, 0x01, 0xf4, 0x64, 0x6c, 0x6f, 0x67, 0x73, 0x81, 0xa3, 0x6c, 0x74, 0x69, 0x6d, 0x65, 0x73, 0x74, 0x61, 0x6d, 0x70, 0x5f, 0x6d, 0x73, 0x05, 0x65, 0x6c, 0x65, 0x76, 0x65, 0x6c, 0x63, 0x6c, 0x6f, 0x67, 0x67, 0x6d, 0x65, 0x73, 0x73, 0x61, 0x67, 0x65, 0x67, 0x5b, 0x22, 0x61, 0x22, 0x2c, 0x31, 0x5d, 0x6a, 0x65, 0x78, 0x63, 0x65, 0x70, 0x74, 0x69, 0x6f, 0x6e, 0x73, 0x81, 0xa3, 0x6c, 0x74, 0x69, 0x6d, 0x65, 0x73, 0x74, 0x61, 0x6d, 0x70, 0x5f, 0x6d, 0x73, 0x06, 0x64, 0x6e, 0x61, 0x6d, 0x65, 0x65, 0x45, 0x72, 0x72, 0x6f, 0x72, 0x67, 0x6d, 0x65, 0x73, 0x73, 0x61, 0x67, 0x65, 0x64, 0x62, 0x6f, 0x6f, 0x6d, 0xa4, 0x67, 0x6f, 0x75, 0x74, 0x63, 0x6f, 0x6d, 0x65, 0x62, 0x6f, 0x6b, 0x72, 0x65, 0x76, 0x65, 0x6e, 0x74, 0x5f, 0x74, 0x69, 0x6d, 0x65, 0x73, 0x74, 0x61, 0x6d, 0x70, 0x5f, 0x6d, 0x73, 0x1b, 0x00, 0x00, 0x01, 0x8b, 0xcf, 0xe5, 0x68, 0x01, 0x64, 0x6c, 0x6f, 0x67, 0x73, 0x80, 0x6a, 0x65, 0x78, 0x63, 0x65, 0x70, 0x74, 0x69, 0x6f, 0x6e, 0x73, 0x80]

expect {
	items : Try(List(Worker.TraceItem), _)
	items = Cbor.parse(trace_bytes)
	match items {
		Ok([fetched, _cron]) => {
			request_ok = match fetched.event {
				Ok(e) => e.request.method == "GET" and e.request.url == "http://x/" and e.request.headers == [{ name: "a", value: "b" }] and e.request.cf == Err(Missing) and e.response == Ok({ status: 500 })
				Err(Missing) => Bool.False
			}
			request_ok and fetched.script_name == Ok("w") and fetched.outcome == "exception" and fetched.event_timestamp_ms == Ok(1_700_000_000_000) and fetched.logs == [{ timestamp_ms: 5, level: "log", message: "[\"a\",1]" }] and fetched.exceptions == [{ timestamp_ms: 6, name: "Error", message: "boom" }]
		}
		_ => Bool.False
	}
}

## A cron run has no `event` (MODULES.md 3): `Err(Missing)`, as a missing `script_name`.
expect {
	items : Try(List(Worker.TraceItem), _)
	items = Cbor.parse(trace_bytes)
	match items {
		Ok([_, cron]) => cron.event == Err(Missing) and cron.script_name == Err(Missing) and cron.outcome == "ok" and cron.logs == []
		_ => Bool.False
	}
}

## `cf` with some fields (the hand parser of `TraceItem`): a key is `Ok`, no key is `Err(Missing)`, a text where a number
## goes is an error, and `is_eu_country` must be there.
cf_item : cf -> List(U8) where [cf.Cbor.Encodable([])]
cf_item = |cf| {
	logs : List({ timestamp_ms : U64, level : Str, message : Str })
	logs = []
	exceptions : List({ timestamp_ms : U64, name : Str, message : Str })
	exceptions = []
	headers : List({ name : Str, value : Str })
	headers = []
	Cbor.encode([{ outcome: "ok", logs, exceptions, event: { request: { method: "GET", url: "http://x/", headers, cf }, response: { status: 200.U16 } } }])
}

expect {
	items : Try(List(Worker.TraceItem), _)
	items = Cbor.parse(cf_item({ asn: 13335.U32, colo: "AMS", is_eu_country: Bool.True, client_tcp_rtt_ms: 7.U64 }))
	match items {
		Ok([item]) => match item.event {
			Ok(e) => match e.request.cf {
				Ok(cf) => cf.asn == Ok(13335) and cf.colo == Ok("AMS") and cf.is_eu_country and cf.client_tcp_rtt_ms == Ok(7) and cf.country == Err(Missing) and cf.tls_cipher == Err(Missing)
				Err(Missing) => Bool.False
			}
			Err(Missing) => Bool.False
		}
		_ => Bool.False
	}
}
expect {
	a : Try(List(Worker.TraceItem), _)
	a = Cbor.parse(cf_item({ asn: "x", is_eu_country: Bool.False }))
	b : Try(List(Worker.TraceItem), _)
	b = Cbor.parse(cf_item({ colo: "AMS" }))
	no_eu = match b {
		Err(MissingRequiredField("is_eu_country")) => Bool.True
		_ => Bool.False
	}
	a.is_err() and no_eu
}

## The names of classes and methods (API.md AQ10): `{ default: { handlers, methods, ifaces }, objects: { Name: { handlers,
## methods, ifaces } }, entrypoints: { Name: { handlers, methods, ifaces } }, bindings: [{ name, kind, ... }], crons: [...],
## traps?: { default: { status, headers, body }, crash: ..., ... } }`. `traps` only for an app with `on_trap` (TR1).
## `ifaces`: the distinct interface names of the methods (none: `[]`). `checkManifest` refuses two names. The shim
## defines a JS method only for a name in it (MODULES.md 3). The handlers of the default export: the fields that the app
## gives (QO5 of PLAN.md 8f, part 2). `other` is in the list when `other!` is given: no JS method belongs to it, and
## `roc-cloudflare-workers sync` reads the list to find an `other!` that the app defines and does not list.
manifest : Worker -> Js
manifest = |w| {
	texts = |names| Arr(names.map(|n| Text(n)))
	class_of = |handlers, methods, ifaces| Obj([("handlers", texts(handlers)), ("methods", texts(methods)), ("ifaces", texts(ifaces))])
	binding_of = |b| Obj([("name", Text(b.name)), ("kind", Text(b.kind))].concat(b.props.map(|(k, v)| (k, Text(v)))))
	traps = match w.traps {
		Ok(list) => [("traps", Obj(list.map(|(name, f)| (name, fixed_of(f)))))]
		Err(NoTraps) => []
	}
	Obj(
		[
			("default", class_of(w.handlers, w.rpc.map(|h| h.name), Rpc.iface_names(w.rpc))),
			("objects", Obj(w.objects.map(|c| (c.name, class_of(c.handlers, c.methods, c.iface_names))))),
			("entrypoints", Obj(w.entrypoints.map(|ep| (ep.name, class_of(ep.handlers, ep.rpc.map(|h| h.name), ep.iface_names))))),
			("bindings", Arr(w.bindings.map(binding_of))),
			("crons", texts(w.crons)),
		].concat(traps),
	)
}

## A fixed response for the manifest: `{ status, headers: [[name, value], ...], body }`, the body as `Bytes` (API.md J2).
fixed_of : Worker.Fixed -> Js
fixed_of = |f| Obj([("status", Int(f.status.to_i64())), ("headers", Arr(f.headers.map(|h| Arr([Text(h.name), Text(h.value)])))), ("body", Bytes(f.body))])

## `other!` is in the handlers of the default export (for `sync`, which warns of an `other!` that Worker.new does not list).
expect {
	w = Worker.new({ other!: |_kind, payload| Ok(payload) })
	manifest(w) == Obj([("default", Obj([("handlers", Arr([Text("other")])), ("methods", Arr([])), ("ifaces", Arr([]))])), ("objects", Obj([])), ("entrypoints", Obj([])), ("bindings", Arr([])), ("crons", Arr([]))])
}

## QO5: the handlers of the default export are the fields that the app gives, so the shim defines `queue` only here.
expect {
	consume! = |_batch| Ok({})
	w = Worker.new({ queue!: consume! })
	manifest(w) == Obj([("default", Obj([("handlers", Arr([Text("queue")])), ("methods", Arr([])), ("ifaces", Arr([]))])), ("objects", Obj([])), ("entrypoints", Obj([])), ("bindings", Arr([])), ("crons", Arr([]))])
}

# The interface names (MODULES.md 3): the default export, a class and an entry point have the names of the methods that they serve.
# A class with methods of two values with different names has both (`checkManifest` refuses it at load).
expect {
	ping : Rpc(NoRpc, {}, {}, Rpc.NoErr)
	ping = far_iface.method("ping")
	pong : Rpc(NoRpc, {}, {}, Rpc.NoErr)
	pong = Rpc.iface("Other").method("pong")
	w = Worker.new({
		rpc: [ping.on_worker(|_| Ok({}))],
		entrypoints: [Rpc.entrypoint("Ep", { rpc: [ping.on_worker(|_| Ok({}))] })],
		objects: [Object.class("C", { rpc: [ping.on(|_, _| Ok({})), pong.on(|_, _| Ok({}))] }).erase()],
	})
	manifest(w) == Obj([
		("default", Obj([("handlers", Arr([])), ("methods", Arr([Text("ping")])), ("ifaces", Arr([Text("Far")]))])),
		("objects", Obj([("C", Obj([("handlers", Arr([])), ("methods", Arr([Text("ping"), Text("pong")])), ("ifaces", Arr([Text("Far"), Text("Other")]))]))])),
		("entrypoints", Obj([("Ep", Obj([("handlers", Arr([])), ("methods", Arr([Text("ping")])), ("ifaces", Arr([Text("Far")]))]))])),
		("bindings", Arr([])),
		("crons", Arr([])),
	])
}

# A namespace of a class that serves methods has the interface of the class. A class with no method has none.
expect {
	ping : Rpc(NoRpc, {}, {}, Rpc.NoErr)
	ping = far_iface.method("ping")
	c : Object.Class(NoRpc)
	c = Object.class("C", { rpc: [ping.on(|_, _| Ok({}))] })
	w = Worker.new({ objects: [c.erase()], bindings: [Object.namespace("N", { class: c }).declare(), Object.namespace("E", { class: room_class }).declare()] })
	match manifest(w) {
		Obj(fields) => fields.find_first(|(k, _)| k == "bindings") == Ok(("bindings", Arr([Obj([("name", Text("N")), ("kind", Text("object")), ("class", Text("C")), ("iface", Text("Far"))]), Obj([("name", Text("E")), ("kind", Text("object")), ("class", Text("Room"))])])))
		_ => Bool.False
	}
}

# The tests below are for the bindings and crons of Worker.new (MODULES.md 3).
# A binding of the manifest: the name, the kind and the props (`Object.Namespace.declare` and `Service.declare` give the props).
expect {
	w = Worker.new({
		bindings: [
			D1.binding("DB").declare(),
			Kv.text("KV").declare(),
			Object.namespace("ROOMS", { class: room_class }).declare(),
			Object.namespace_remote("FAR", { class: "Far", script: "other" }, far_iface).declare(),
			Object.namespace("FAR2", { class: far2_class, script: "other" }).declare(),
			Kv.text("CFG").cell("c").declare(),
		],
		crons: [Worker.cron("*/5 * * * *", |_s| Ok({})), Worker.cron("0 0 * * *", |_s| Ok({}))],
	})
	manifest(w) == Obj([
		("default", Obj([("handlers", Arr([])), ("methods", Arr([])), ("ifaces", Arr([]))])),
		("objects", Obj([])),
		("entrypoints", Obj([])),
		(
			"bindings",
			Arr([
				Obj([("name", Text("DB")), ("kind", Text("d1"))]),
				Obj([("name", Text("KV")), ("kind", Text("kv"))]),
				Obj([("name", Text("ROOMS")), ("kind", Text("object")), ("class", Text("Room"))]),
				Obj([("name", Text("FAR")), ("kind", Text("object")), ("class", Text("Far")), ("script", Text("other")), ("iface", Text("Far"))]),
				Obj([("name", Text("FAR2")), ("kind", Text("object")), ("class", Text("Far2")), ("script", Text("other"))]),
				Obj([("name", Text("CFG")), ("kind", Text("kv"))]),
			]),
		),
		("crons", Arr([Text("*/5 * * * *"), Text("0 0 * * *")])),
	])
}

# A service binding with `service` and `entrypoint` has them in the manifest. A plain one has only the name and the kind.
expect {
	w = Worker.new({ bindings: [Service.binding("A", far_iface).declare(), Service.binding_with("B", far_iface, { service: "svc", entrypoint: "Admin" }).declare()] })
	manifest(w) == Obj([
		("default", Obj([("handlers", Arr([])), ("methods", Arr([])), ("ifaces", Arr([]))])),
		("objects", Obj([])),
		("entrypoints", Obj([])),
		(
			"bindings",
			Arr([
				Obj([("name", Text("A")), ("kind", Text("service")), ("iface", Text("Far"))]),
				Obj([("name", Text("B")), ("kind", Text("service")), ("service", Text("svc")), ("entrypoint", Text("Admin")), ("iface", Text("Far"))]),
			]),
		),
		("crons", Arr([])),
	])
}

# A cron handler is not a handler of the default export: `handlers` does not have `scheduled`.
expect {
	w = Worker.new({ crons: [Worker.cron("* * * * *", |_s| Ok({}))] })
	w.handlers == []
}

# TR1: with no `on_trap` the manifest has no `traps` key (the shim gives the responses of today).
expect {
	w = Worker.new({ fetch!: |_req| Ok(Response.from_text(200, "ok")) })
	match manifest(w) {
		Obj(fields) => fields.find_first(|(k, _)| k == "traps").is_err()
		_ => Bool.False
	}
}

# The registry example (design note trap-response 5.1): problem details for `default` and `crash`, a 503 with
# `retry-after` for `oom`, `shed`, `cpu` and `deadline`. The table has `default` first, then the given causes in the
# order of `Worker.OnTrap`. Each entry: the status as `Int`, the headers as pairs, the body as `Bytes`.
expect {
	problem : U16, Str, List(Header) -> Worker.Fixed
	problem = |status, title, extra| {
		status,
		headers: [Header.{ name: "content-type", value: "application/problem+json" }, Header.{ name: "cache-control", value: "no-store" }].concat(extra),
		body: Str.to_utf8("{\"type\":\"/errors/internal\",\"title\":\"${title}\",\"status\":${status.to_str()}}"),
	}
	internal = problem(500, "Internal error", [])
	busy = problem(503, "Service unavailable", [Header.{ name: "retry-after", value: "1" }])
	w = Worker.new({ fetch!: |_req| Ok(Response.from_text(200, "ok")), on_trap: { default: internal, crashed: internal, oom: busy, shed: busy, cpu: busy, deadline: busy } })
	pairs = |list| Arr(list.map(|(n, v)| Arr([Text(n), Text(v)])))
	internal_js = Obj([("status", Int(500)), ("headers", pairs([("content-type", "application/problem+json"), ("cache-control", "no-store")])), ("body", Bytes(Str.to_utf8("{\"type\":\"/errors/internal\",\"title\":\"Internal error\",\"status\":500}")))])
	busy_js = Obj([("status", Int(503)), ("headers", pairs([("content-type", "application/problem+json"), ("cache-control", "no-store"), ("retry-after", "1")])), ("body", Bytes(Str.to_utf8("{\"type\":\"/errors/internal\",\"title\":\"Service unavailable\",\"status\":503}")))])
	match manifest(w) {
		Obj(fields) => fields.find_first(|(k, _)| k == "traps") == Ok(("traps", Obj([("default", internal_js), ("crash", internal_js), ("cpu", busy_js), ("oom", busy_js), ("shed", busy_js), ("deadline", busy_js)])))
		_ => Bool.False
	}
}

# Each cause has its own entry under its own name: a different body for each field, and all ten names in order.
expect {
	fixed : U16 -> Worker.Fixed
	fixed = |n| { status: 500 + n, headers: [], body: [n.to_u8_wrap()] }
	w = Worker.new({ on_trap: { default: fixed(0), crashed: fixed(1), alarm: fixed(2), cpu: fixed(3), oom: fixed(4), shed: fixed(5), deadline: fixed(6), cancelled: fixed(7), event: fixed(8), failed: fixed(9) } })
	entry : U16 -> Js
	entry = |n| Obj([("status", Int((500 + n).to_i64())), ("headers", Arr([])), ("body", Bytes([n.to_u8_wrap()]))])
	match manifest(w) {
		Obj(fields) => fields.find_first(|(k, _)| k == "traps") == Ok(("traps", Obj([("default", entry(0)), ("crash", entry(1)), ("alarm", entry(2)), ("cpu", entry(3)), ("oom", entry(4)), ("shed", entry(5)), ("deadline", entry(6)), ("cancelled", entry(7)), ("event", entry(8)), ("failed", entry(9))])))
		_ => Bool.False
	}
}

# The order of a cron run (cron first, else scheduled!, else Unhandled) calls `own!`, an effect, so an expect cannot run it:
# conformance/checks/cron.mjs tests it.

NoRpc := []

far_iface : Rpc.Iface(NoRpc)
far_iface = Rpc.iface("Far")

room_class : Object.Class(NoRpc)
room_class = Object.class("Room", {})

far2_class : Object.Class(NoRpc)
far2_class = Object.class("Far2", {})
