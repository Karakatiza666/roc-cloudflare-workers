## `Kv` and `Kv.Cell` (MODULES.md 5.2, 9, PLAN.md 8f). The binding `KV` is in `checks/kv.mjs`, which also writes the big value.
## Each route answers `Ok <text>` or `Err <the error>`. `?k=` is the key, `?v=` the value, `?max=` the limit, `?ttl=` and
## `?expires=` times in ms. The twin of a route is `<name>_io`.
import pf.Request
import pf.Response
import pf.Kv
import pf.Io
import pf.Cbor
import Q

Prefs : { theme : Str, n : U64, big : U64 }

Meta : { tag : Str, n : U64 }

Ratio : { name : Str, ratio : F64 }

prefs : Kv(Prefs)
prefs = Kv.json("KV")

plain : Kv(Str)
plain = Kv.text("KV")

ratios : Kv(Ratio)
ratios = Kv.json("KV")

ratio_cell : Kv.Cell(Ratio)
ratio_cell = ratios.cell("cell-ratio")

raw : Kv(List(U8))
raw = Kv.bytes("KV")

cell : Kv.Cell(Prefs)
cell = prefs.cell("cell-prefs")

KvRoutes :: [].{
	route! : Request, List(Str) => Response
	route! = |req, path| {
		k = Q.text(req, "k")
		v = Q.text(req, "v")
		max = Q.num(req, "max")
		ttl = Q.num(req, "ttl")
		expires = Q.num(req, "expires")
		meta = Kv.Metadata.of({ tag: v, n: 9.U64 })
		value = { theme: v, n: 3, big: 1_152_921_504_606_846_976 }
		match path {
			["get"] => show(plain.get!(k))
			["get_io"] => show(Io.run!(plain.get(k)))
			# N6: `find!` gives a missing key as `Ok(Err(NotFound))`.
			["find"] => show(plain.find!(k))
			["find_io"] => show(Io.run!(plain.find(k)))
			["find_json"] => show(prefs.find!(k))
			["get_or"] => show(plain.get_or!(k, "default"))
			["get_or_io"] => show(Io.run!(plain.get_or(k, "default")))
			# A record with an `F64` field is JSON-encodable (MODULES.md 15). `?v=nan` is a `NaN`: `BadData`, nothing is sent.
			["f64_put"] => show(ratios.put!(k, { name: v, ratio: if (v == "nan") 0.0 / 0.0 else 0.5 }))
			["f64_put_io"] => show(Io.run!(ratios.put(k, { name: v, ratio: if (v == "nan") 0.0 / 0.0 else 0.5 })))
			["f64_put_with"] => show(ratios.put_with!(k, { name: v, ratio: if (v == "nan") 0.0 / 0.0 else 0.5 }, { ttl_ms: 60_000 }))
			["f64_cell_set"] => show(ratio_cell.set!({ name: v, ratio: if (v == "nan") 0.0 / 0.0 else 0.5 }))
			["f64_cell_get"] => show(ratio_cell.get!())
			# `get_or!` gives `NotFound` the default only: a value that does not parse stays `BadData`.
			["get_or_bad"] => show(prefs.get_or!(k, { theme: "default", n: 0, big: 0 }))
			# `Io.recover`: `NotFound` is a value, a `BadData` goes to the new error `Other`, a value stays.
			["recover"] => ok(
				match plain.get(k).recover(
					|e| match e {
						NotFound => Ok("recovered")
						_ => Err(Other)
					},
				).run!() {
					Ok(s) => "Ok ${Str.inspect(s)}"
					Err(Other) => "Err Other"
				},
			)
			["recover_bad"] => ok(
				match prefs.get(k).recover(
					|e| match e {
						NotFound => Ok({ theme: "recovered", n: 0, big: 0 })
						# `BadData` is in `Infra(..)` (MODULES.md 1, "Nested and flat errors"): this arm takes it.
						_ => Err(Other)
					},
				).run!() {
					Ok(p) => "Ok ${p.theme}"
					Err(Other) => "Err Other"
				},
			)
			# `Io.timeout` keeps the error of the operation: `NotFound` is not `TimedOut` (which is `Infra(TimedOut)`, in the
			# last arm: an arm for it fails a check of the safe build of nightly 2026-11-27, research/nightly-1127/).
			["timeout_get"] => ok(
				match plain.get(k).timeout(5_000).run!() {
					Ok(s) => "Ok ${Str.inspect(s)}"
					Err(NotFound) => "NotFound"
					Err(_) => "other"
				},
			)
			["f64_get"] => show(ratios.get!(k))
			["f64_response"] => Response.from_json(200, { name: v, ratio: if (v == "nan") 0.0.F64 / 0.0.F64 else 0.5.F64 })
			["len"] => len(plain.get!(k))
			["len_with"] => len(plain.get_with!(k, { max_bytes: max }))
			["len_with_io"] => len(Io.run!(plain.get_with(k, { max_bytes: max })))
			["get_cache"] => show(plain.get_with!(k, { cache_ttl_ms: ttl }))
			["get_cache_io"] => show(Io.run!(plain.get_with(k, { cache_ttl_ms: ttl })))
			["get_meta_cache"] => meta_of(plain.get_with_metadata_with!(k, { cache_ttl_ms: ttl }))
			["put"] => show(plain.put!(k, v))
			["put_io"] => show(Io.run!(plain.put(k, v)))
			["put_ttl"] => show(plain.put_with!(k, v, { ttl_ms: ttl }))
			["put_ttl_io"] => show(Io.run!(plain.put_with(k, v, { ttl_ms: ttl })))
			["put_expires"] => show(plain.put_with!(k, v, { expires_ms: expires }))
			["put_meta"] => show(plain.put_with!(k, v, { metadata: meta }))
			# pf.plain: KV stores the metadata as JSON. A U64 of 2^60 and a U128 of 2^100 are decimal text, a List(U8) base64.
			["put_meta_wide"] => show(plain.put_with!(k, v, { metadata: Kv.Metadata.of({ big: 1_152_921_504_606_846_976.U64, wide: 1_267_650_600_228_229_401_496_703_205_376.U128, data: [1.U8, 2, 255] }) }))
			["put_meta_wide_io"] => show(Io.run!(plain.put_with(k, v, { ttl_ms: 120_000, metadata: Kv.Metadata.of({ big: 1_152_921_504_606_846_976.U64, wide: 1_267_650_600_228_229_401_496_703_205_376.U128, data: [1.U8, 2, 255] }) })))
			["put_meta_rt"] => show(plain.put_with!(k, v, { metadata: Kv.Metadata.of({ data: [1.U8, 2, 255], bytes: Cbor.bytes([0, 128, 254]), wide: 1_267_650_600_228_229_401_496_703_205_376.U128, low: -170_141_183_460_469_231_731_687_303_715_884_105_728.I128 }) }))
			["get_meta_rt"] => {
				r : Try({ value : Str, metadata : Try({ data : List(U8), bytes : Cbor.Bytes, wide : U128, low : I128 }, [Missing]) }, _)
				r = plain.get_with_metadata!(k)
				show(r.map_ok(|x| { value: x.value, metadata: x.metadata.map_ok(|m| { data: m.data, bytes: m.bytes.to_list(), wide: m.wide, low: m.low }) }))
			}
			["parse_meta_rt"] => match plain.list!({ prefix: k }) {
				Ok(page) => {
					each = page.keys.map(
						|key| match key.metadata {
							Ok(m) => {
								p : Try({ data : List(U8), bytes : Cbor.Bytes, wide : U128, low : I128 }, _)
								p = m.parse()
								q = p.map_ok(|x| { data: x.data, bytes: x.bytes.to_list(), wide: x.wide, low: x.low })
								"${key.name}: ${Str.inspect(q)}"
							}
							Err(Missing) => "${key.name}: none"
						},
					)
					ok(Str.join_with(each, "; "))
				}
				Err(e) => Response.from_text(200, "Err ${Str.inspect(e)}")
			}
			["get_meta_big"] => {
				r : Try({ value : Str, metadata : Try({ big : U64 }, [Missing]) }, _)
				r = plain.get_with_metadata!(k)
				show(r)
			}
			["get_meta_wide"] => {
				r : Try({ value : Str, metadata : Try({ big : U64, wide : U128 }, [Missing]) }, _)
				r = plain.get_with_metadata!(k)
				show(r)
			}
			# Metadata of platform 0.0.9 (a List(U8) as a JSON array): parse_legacy reads it, parse does not.
			["list_legacy"] => match plain.list!({ prefix: k }) {
				Ok(page) => {
					each = page.keys.map(
						|key| match key.metadata {
							Ok(m) => {
								old : Try({ data : List(U8), n : I64 }, _)
								old = m.parse_legacy()
								now : Try({ data : List(U8), n : I64 }, _)
								now = m.parse()
								"${key.name}: legacy=${Str.inspect(old)} strict=${Str.inspect(now.is_ok())}"
							}
							Err(Missing) => "${key.name}: none"
						},
					)
					ok(Str.join_with(each, "; "))
				}
				Err(e) => Response.from_text(200, "Err ${Str.inspect(e)}")
			}
			["delete"] => show(plain.delete!(k))
			["delete_io"] => show(Io.run!(plain.delete(k)))
			["json_put"] => show(prefs.put!(k, value))
			["json_get"] => show(prefs.get!(k))
			["bytes_put"] => show(raw.put!(k, [0, 1, 254, 255]))
			["bytes_get"] => show(raw.get!(k))
			["get_meta"] => meta_of(plain.get_with_metadata!(k))
			["get_meta_io"] => meta_of(Io.run!(plain.get_with_metadata(k)))
			["get_meta_with"] => meta_of(plain.get_with_metadata_with!(k, { max_bytes: max }))
			["get_meta_with_io"] => meta_of(Io.run!(plain.get_with_metadata_with(k, { max_bytes: max })))
			["list"] => list(plain.list!({ prefix: k }))
			["list_page"] => list(plain.list!({ prefix: k, limit: 2, cursor: v }))
			["list_io"] => list(Io.run!(plain.list({ prefix: k })))
			["list_all"] => list(plain.list!({}))
			# The Cell: one key as a value.
			["cell_set"] => show(cell.set!(value))
			["cell_set_io"] => show(Io.run!(cell.set(value)))
			["cell_set_ttl"] => show(cell.set_with!(value, { ttl_ms: ttl }))
			["cell_set_ttl_io"] => show(Io.run!(cell.set_with(value, { ttl_ms: ttl })))
			["cell_get"] => show(cell.get!())
			["cell_get_or"] => show(cell.get_or!({ theme: "none", n: 0, big: 0 }))
			["cell_get_or_io"] => show(Io.run!(cell.get_or({ theme: "none", n: 0, big: 0 })))
			["cell_find"] => show(cell.find!())
			["cell_find_io"] => show(Io.run!(cell.find()))
			# N7: the binding of a cell for the manifest.
			["cell_declare"] => ok(Str.inspect(cell.declare()))
			["cell_get_io"] => show(Io.run!(cell.get()))
			["cell_delete"] => show(cell.delete!())
			["cell_delete_io"] => show(Io.run!(cell.delete()))
			_ => Response.from_text(404, "no route")
		}
	}
}

show : Try(a, e) -> Response
show = |r| Response.from_text(
	200,
	match r {
		Ok(x) => "Ok ${Str.inspect(x)}"
		Err(e) => "Err ${Str.inspect(e)}"
	},
)

## The size of a big value, not the value.
len : Try(Str, e) -> Response
len = |r| Response.from_text(
	200,
	match r {
		Ok(s) => "Ok len=${s.count_utf8_bytes().to_str()}"
		Err(e) => "Err ${Str.inspect(e)}"
	},
)

ok : Str -> Response
ok = |text| Response.from_text(200, text)

## The value and the metadata of `get_with_metadata!`, typed as `Meta` (MC7).
meta_of : Try({ value : Str, metadata : Try(Meta, [Missing]) }, e) -> Response
meta_of = |r| show(r)

list : Try({ keys : List(Kv.Key), next : [More(Str), Done] }, e) -> Response
list = |r| match r {
	Ok(page) => {
		keys = page.keys.map(
			|key| {
				meta_text = match key.metadata {
					Ok(m) => {
						parsed : Try(Meta, _)
						parsed = m.parse()
						Str.inspect(parsed)
					}
					Err(Missing) => "none"
				}
				"${key.name}:${Str.inspect(key.expires_ms)}:${meta_text}"
			},
		)
		Response.from_text(200, "Ok ${Str.inspect(keys)} ${Str.inspect(page.next)}")
	}
	Err(e) => Response.from_text(200, "Err ${Str.inspect(e)}")
}
