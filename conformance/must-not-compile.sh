#!/usr/bin/env bash
# Must-not-compile checks (MODULES.md 10, PLAN.md 8c): a `Secret` in the fields of a `Log` line, and in a CBOR encode. Also `Id64` (MODULES.md 5.1).
# Typed namespaces: see the block `pair_all` below. PLAN.md 8h: an Rpc handler with a tag that is not in `err`, a `Worker.new` field of the wrong handler type, and the
# files that must compile (one error type for each handler). SQL parameters (MODULES.md 5.1).
# Each `*_bad.roc` must fail `roc check` with an error that names `Secret`, and its `*_ok.roc` (the same file with
# `s.reveal()`) must pass, so the error is the secret and not another fault. The CBOR files import `pf.Cbor` (the platform module that
# wraps `roc-cbor`, MC5) and have no `cbor` entry. Env: ROC (default: bench/get-roc.sh). Exit 1 on a failure.
set -uo pipefail
# Known gaps: bad files that compile with the nightly of CI. Each one prints KNOWN, not FAIL, and does not change the exit
# code. When the compiler rejects it again, the script prints NOTE: then remove the name here.
# rpc_tag_bad.roc, rpc_infra_flat_bad.roc: with nightly 2026-11-27, `method.on(handler!)` does not check the error type of a
# handler that has no annotation (research/nightly-1127/rpc-handler-err.md).
KNOWN_GAPS=(rpc_tag_bad.roc rpc_infra_flat_bad.roc)
known_gap() { local g; for g in "${KNOWN_GAPS[@]}"; do [ "$g" = "$1" ] && return 0; done; return 1; }
cd "$(dirname "$0")/.."
ROC=${ROC:-$(bench/get-roc.sh)}
export ROC_CACHE_DIR=$PWD/.cache/roc XDG_CACHE_HOME=$PWD/.cache
dir=conformance/must-not-compile
rc=0
for kind in log cbor; do
  out=$("$ROC" check "$dir/secret_${kind}_bad.roc" 2>&1)
  if [ $? -eq 1 ] && grep -q 'Secret' <<< "$out"; then echo "PASS secret_${kind}_bad.roc does not compile (an error names Secret)"
  else echo "FAIL secret_${kind}_bad.roc: it compiles, or the error does not name Secret"; echo "$out" | head -20; rc=1; fi
  out=$("$ROC" check "$dir/secret_${kind}_ok.roc" 2>&1)
  if [ $? -eq 0 ]; then echo "PASS secret_${kind}_ok.roc compiles"
  else echo "FAIL secret_${kind}_ok.roc: the control does not compile"; echo "$out" | head -20; rc=1; fi
done

# Id64 (MODULES.md 5.1, "Ids: Id64"): one line of Roc after a header. A bad case must fail `roc check` with the expected text in the
# error. The controls must pass, so the failure is the line and not the header.
tmp=$dir/_id64_case.roc
trap 'rm -f "$tmp"' EXIT
header='app [event!] { pf: platform "../../bench/platform/main.roc" }
import pf.Worker
import pf.Cbor
import pf.Id64
import pf.Sql
worker = Worker.new({ fetch!: |_req| crash "unused" })
event! = |e| worker.event!(e)
id = Id64.from_u64(5)'
# name | line | expected error text ("-" for a control, which must compile)
cases=(
  'control: to_u64 math is allowed|x = id.to_u64() + 1|-'
  'control: Id64.Web in JSON (write)|x = Encoding.Json.to_str({ id: id.to_web() })|-'
  'control: Id64.Web in JSON (read)|x : Try({ id : Id64.Web }, _)\nx = Encoding.Json.parse("{}")|-'
  'control: Id64 in CBOR (write)|x = Cbor.encode({ id })|-'
  'control: Id64 in CBOR (read)|x : Try({ id : Id64 }, _)\nx = Cbor.parse([])|-'
  'control: Id64 in a SQL parameter tuple|x = Sql.stmt("SELECT ?, ?", (id, 1.I64))|-'
  'id + 1|x = id + 1|MISSING METHOD'
  'id + id|x = id + id|MISSING METHOD'
  'id.plus(1)|x = id.plus(1)|MISSING METHOD'
  'id < id (no order)|x = id < id|MISSING METHOD'
  'id.bits (hidden field)|x = id.bits|TYPE MISMATCH'
  'literal as Id64|x : Id64\nx = 5|TYPE MISMATCH'
  'U64 compared to Id64|x = id.to_u64() + 1 == id|TYPE MISMATCH'
  'record literal as Id64|x : Id64\nx = { bits: 5 }|TYPE MISMATCH'
  'Id64 in JSON (write)|x = Encoding.Json.to_str({ id })|encode_bytes'
  'Id64 in JSON (write), bare|x = Encoding.Json.to_str(id)|encode_bytes'
  'Id64 in JSON (read)|x : Try({ id : Id64 }, _)\nx = Encoding.Json.parse("{}")|parse_bytes'
  'Id64.{ bits }|x = Id64.{ bits: 5 }|opaque'
  'control: Sql.blob to_list is a List(U8)|x : List(U8)\nx = Sql.blob([1]).to_list()|-'
  'control: Sql.blob in a parameter tuple|x = Sql.stmt("SELECT ?", Sql.blob([1]))|-'
  'Sql.blob as a List(U8) (Sql.Blob is its own type)|x : List(U8)\nx = Sql.blob([1])|TYPE MISMATCH'
  'Sql.blob has no List methods|x = Sql.blob([1]).len()|MISSING METHOD'
)
for c in "${cases[@]}"; do
  IFS='|' read -r name line want <<< "$c"
  printf '%s\n%b\n' "$header" "$line" > "$tmp"
  out=$("$ROC" check "$tmp" 2>&1); code=$?
  if [ "$want" = "-" ]; then
    if [ $code -eq 0 ]; then echo "PASS Id64 $name"; else echo "FAIL Id64 $name: the control does not compile"; echo "$out" | head -12; rc=1; fi
  elif [ $code -eq 1 ] && grep -qi "$want" <<< "$out"; then echo "PASS Id64 $name does not compile ($want)"
  else echo "FAIL Id64 $name: it compiles, or the error has no '$want'"; echo "$out" | head -12; rc=1; fi
done
# A control only: a record with an `F64` field is JSON-encodable (the open error of `Json.Encodable(enc)`).
out=$("$ROC" check "$dir/f64_json_ok.roc" 2>&1)
if [ $? -eq 0 ]; then echo "PASS f64_json_ok.roc compiles"
else echo "FAIL f64_json_ok.roc: a record with an F64 field does not compile as JSON"; echo "$out" | head -20; rc=1; fi
# PLAN.md 8h item 3: SQL parameters. A bare `[]` fails with "type not determined" for `encoder_for`. The `_ok` file is the
# same call with an allowed type (`Sql.none`). A U128 parameter compiles since roc-cbor 0.5.0 (`sql_u128_ok.roc`, below).
for pair in 'empty:encoder_for'; do
  kind=${pair%%:*}; word=${pair#*:}
  out=$("$ROC" check "$dir/sql_${kind}_bad.roc" 2>&1)
  if [ $? -eq 1 ] && grep -q "$word" <<< "$out"; then echo "PASS sql_${kind}_bad.roc does not compile (an error names $word)"
  else echo "FAIL sql_${kind}_bad.roc: it compiles, or the error does not name $word"; echo "$out" | head -20; rc=1; fi
  out=$("$ROC" check "$dir/sql_${kind}_ok.roc" 2>&1)
  if [ $? -eq 0 ]; then echo "PASS sql_${kind}_ok.roc compiles"
  else echo "FAIL sql_${kind}_ok.roc: the control does not compile"; echo "$out" | head -20; rc=1; fi
done
out=$("$ROC" check "$dir/sql_u128_ok.roc" 2>&1)
if [ $? -eq 0 ]; then echo "PASS sql_u128_ok.roc compiles (roc-cbor 0.5.0 encodes a U128)"
else echo "FAIL sql_u128_ok.roc: a U128 SQL parameter does not compile"; echo "$out" | head -20; rc=1; fi
# 8h: a `set!` of a typed socket attachment with a value of another type (attachment_bad.roc).
# 8h: `<name>_bad.roc` must fail with an error that has the text `want`; `control` must compile.
pair() {
  local bad=$1 want=$2 control=$3
  out=$("$ROC" check "$dir/$bad" 2>&1)
  # The compiler wraps a long type over lines: the text is matched with each run of spaces and line ends as one space.
  if [ $? -eq 1 ] && tr -s ' \n' '  ' <<< "$out" | grep -qF -- "$want"; then
    echo "PASS $bad does not compile (an error has \"$want\")"
    if known_gap "$bad"; then echo "NOTE $bad: the known gap is closed. Remove it from KNOWN_GAPS."; fi
  elif known_gap "$bad"; then echo "KNOWN $bad compiles: a known gap of nightly 2026-11-27 (research/nightly-1127/rpc-handler-err.md), not a failure"
  else echo "FAIL $bad: it compiles, or the error does not have \"$want\""; echo "$out" | head -20; rc=1; fi
  out=$("$ROC" check "$dir/$control" 2>&1)
  if [ $? -eq 0 ]; then echo "PASS $control compiles"
  else echo "FAIL $control: the control does not compile"; echo "$out" | head -20; rc=1; fi
}
pair rpc_tag_bad.roc 'Err([Busy])' rpc_tag_ok.roc
pair worker_field_bad.roc 'fetch! ?: Str => Try(Response, [])' worker_errs_ok.roc
pair attachment_bad.roc 'slot.set!(socket, { name: 5 })' attachment_ok.roc
# 8h wave N (MODULES.md 5.2, 7, 12.1): `find!` has no `NotFound` in the outer error (the closed error type of the control compiles, the
# `get!` of the bad file does not); `Object.namespace` takes the class value, not its name; `broadcast!` gives `{}`, not a count.
pair find_object_bad.roc 'This expression produces the tag NotFound but the annotated tag union does not list it' find_object_ok.roc
pair find_kv_bad.roc 'This expression produces the tag NotFound but the annotated tag union does not list it' find_kv_ok.roc
pair namespace_str_bad.roc 'string literal is being used where a non-string type is needed' namespace_str_ok.roc
pair broadcast_count_bad.roc 'But the annotation says it should be: U64' broadcast_count_ok.roc
# roc-cbor 0.2.0: a wrapper around `D1.all!` with the old long `Parseable([InvalidCbor(U64), ..errs])` form is a type mismatch (D1 reads with `Readable`, which adds `MissingRequiredField(Str)`).
pair cbor_parseable_long_bad.roc 'Cbor.Error' cbor_readable_ok.roc
# 8h wave B (MODULES.md 4, 5.4): `cache.put!` gives the response to send, so a statement that drops it does not compile, and
# `Ctx.wait_until!` takes `Io({}, e)`, not the `Io(Response, e)` of `cache.put`. `Response.after` gives a `Response`, so a cron
# handler (its result is `Try({}, e)`) cannot give it. One body (or one handler) after a header; the controls must compile.
fetch_header='app [event!] { pf: platform "../../bench/platform/main.roc" }
import pf.Worker
import pf.Request
import pf.Response
import pf.Cache
import pf.Ctx
fetch! : Request => Try(Response, _)
fetch! = |req| {
	res = Response.from_body(200, "text/plain", req.body())
	cache = Cache.default'
fetch_footer='	Ok(res)
}
worker = Worker.new({ fetch!: fetch! })
event! = |e| worker.event!(e)'
cron_header='app [event!] { pf: platform "../../bench/platform/main.roc" }
import pf.Worker
import pf.Response'
cron_footer='worker = Worker.new({ scheduled!: scheduled! })
event! = |e| worker.event!(e)'
tmp=$dir/_after_case.roc
trap 'rm -f "$tmp" "$dir/_id64_case.roc"' EXIT
# name | kind | lines | expected error text ("-" for a control)
cases=(
  'control: put! result kept|fetch|\t_ = cache.put!("https://x/a", res)?|-'
  'control: wait_until! of an Io({}, e)|fetch|\tCtx.wait_until!(cache.delete("https://x/b"))|-'
  'control: after in a fetch! handler|fetch|\t_ = cache\n\t_ = res.after(|| Ok({}))|-'
  'control: a cron handler that gives {}|cron|scheduled! = |_s| Ok({})|-'
  'put! as a statement|fetch|\tcache.put!("https://x/a", res)?|must evaluate to {}'
  'wait_until! of cache.put|fetch|\tCtx.wait_until!(cache.put("https://x/b", res))|Io(Response, [Infra([CacheErr(Io.Thrown)])])'
  'after in a cron handler|cron|scheduled! = |_s| Ok(Response.from_text(200, "x").after(|| Ok({})))|Ok(Response)'
)
for c in "${cases[@]}"; do
  IFS='|' read -r name kind rest <<< "$c"
  want=${rest##*|}; line=${rest%|*}
  if [ "$kind" = fetch ]; then printf '%s\n%b\n%s\n' "$fetch_header" "$line" "$fetch_footer" > "$tmp"
  else printf '%s\n%b\n%s\n' "$cron_header" "$line" "$cron_footer" > "$tmp"; fi
  out=$("$ROC" check "$tmp" 2>&1); code=$?
  if [ "$want" = "-" ]; then
    if [ $code -eq 0 ]; then echo "PASS after/put $name"; else echo "FAIL after/put $name: the control does not compile"; echo "$out" | head -12; rc=1; fi
  elif [ $code -eq 1 ] && grep -qF -- "$want" <<< "$out"; then echo "PASS after/put $name does not compile ($want)"
  else echo "FAIL after/put $name: it compiles, or the error has no '$want'"; echo "$out" | head -12; rc=1; fi
done
# 8h wave C (MODULES.md MC14, MC15): `Request`, `Response` and the handler payloads are opaque, read through methods; a function with
# no argument takes `()`; `Io.await!` is `Js.await!`. Each bad case is one line in a body, with its control (the allowed line) first.
wc_header='app [event!] { pf: platform "../../bench/platform/main.roc" }
import pf.Worker
import pf.Request
import pf.Response
import pf.Time
import pf.Io
import pf.Js
import pf.Memo'
tmp=$dir/_wavec_case.roc
trap 'rm -f "$tmp" "$dir/_id64_case.roc" "$dir/_after_case.roc"' EXIT
# name | kind (fetch, sched, top) | lines | expected error text ("-" for a control)
cases=(
  'control: req.method() on an annotated request|fetch|\tm = req.method()\n\t_ = m|-'
  'req.method as a field|fetch|\tm = req.method\n\t_ = m|need a record'
  'control: Request.new|fetch|\tx = Request.new(GET, "http://x")\n\t_ = x|-'
  'Request.{ ... } literal|fetch|\tx = Request.{ method: GET, url: "http://x" }\n\t_ = x|opaque'
  'control: Response.from_status|fetch|\tx = Response.from_status(200)\n\t_ = x|-'
  'Response.{ ... } literal|fetch|\tx = Response.{ status: 200 }\n\t_ = x|opaque'
  'control: res.with_status|fetch|\tx = Response.from_status(200).with_status(404)\n\t_ = x|-'
  'record update of a Response|fetch|\tx = { ..Response.from_status(200), status: 404 }\n\t_ = x|does not have any fields to update'
  'control: Time.now_ms!()|fetch|\tx = Time.now_ms!()\n\t_ = x|-'
  'Time.now_ms!({})|fetch|\tx = Time.now_ms!({})\n\t_ = x|too many args'
  'control: after with no argument|fetch|\t_ = Response.from_status(200).after(|| Ok({}))|-'
  'after with an argument|fetch|\t_ = Response.from_status(200).after(|_| Ok({}))|TYPE MISMATCH'
  'control: s.cron()|sched|scheduled! : Worker.Scheduled => Try({}, [])\nscheduled! = |s| if (s.cron() == "") Ok({}) else Ok({})|-'
  's.cron as a field|sched|scheduled! : Worker.Scheduled => Try({}, [])\nscheduled! = |s| if (s.cron == "") Ok({}) else Ok({})|need a record'
  'control: Js.await!|fetch|\t_ = Js.await!([])|-'
  'Io.await! (moved to Js)|fetch|\t_ = Io.await!([])|await!'
  # Memo (6c0f7a0, research/memo-error-join/DESIGN-NOTE.md): the loader is an argument of `get!`, not a field of `Memo.new`.
  'control: Memo.get! with a () loader|fetch|\tv = Memo.new("k", { max_age_ms: 5 }).get!(|| Ok("v"))\n\t_ = v|-'
  'Memo.get! with a {} loader|fetch|\tv = Memo.new("k", { max_age_ms: 5 }).get!(|{}| Ok("v"))\n\t_ = v|expects 0 arguments but got 1'
)
for c in "${cases[@]}"; do
  IFS='|' read -r name kind rest <<< "$c"
  want=${rest##*|}; line=${rest%|*}
  case $kind in
    fetch) printf '%s\nfetch! : Request => Try(Response, _)\nfetch! = |req| {\n\t_ = req\n%b\n\tOk(Response.from_status(200))\n}\nworker = Worker.new({ fetch!: fetch! })\nevent! = |e| worker.event!(e)\n' "$wc_header" "$line" > "$tmp" ;;
    sched) printf '%s\n%b\nworker = Worker.new({ scheduled!: scheduled! })\nevent! = |e| worker.event!(e)\n' "$wc_header" "$line" > "$tmp" ;;
    top) printf '%s\n%b\nfetch! = |_req| Ok(Response.from_status(200))\nworker = Worker.new({ fetch!: fetch! })\nevent! = |e| worker.event!(e)\n' "$wc_header" "$line" > "$tmp" ;;
  esac
  out=$("$ROC" check "$tmp" 2>&1); code=$?
  if [ "$want" = "-" ]; then
    if [ $code -eq 0 ]; then echo "PASS wave C $name"; else echo "FAIL wave C $name: the control does not compile"; echo "$out" | head -12; rc=1; fi
  elif [ $code -eq 1 ] && grep -qiF -- "$want" <<< "$out"; then echo "PASS wave C $name does not compile ($want)"
  else echo "FAIL wave C $name: it compiles, or the error has no '$want'"; echo "$out" | head -12; rc=1; fi
done
out=$("$ROC" check "$dir/handler_methods_ok.roc" 2>&1)
if [ $? -eq 0 ]; then echo "PASS handler_methods_ok.roc compiles (an unannotated fetch! with methods)"
else echo "FAIL handler_methods_ok.roc: the control does not compile"; echo "$out" | head -20; rc=1; fi
# N5 G1a (MODULES.md 1, "Nested and flat errors"). The error of an Rpc method has `Infra(Rpc.Infra)`, not a flat infra tag
# (a handler that `?`s a storage call does not fit the flat form). The errors of bad input stay flat (`accept_with!`, `Request.json!`:
# a closed error with `Infra([..])` around them does not fit). Each platform function has its own `Infra([..])` tags (a closed
# `describe` for the error of `Kv.get!` has no arm for a tag of another function).
pair rpc_infra_flat_bad.roc 'I need it to have the type: Object.Self -> Try({}, [NotOpen, StorageErr(Io.Thrown)])' rpc_infra_flat_ok.roc
pair infra_flat_kept_bad.roc 'This expression produces the tag TooLarge but the annotated tag union does not list it' infra_flat_kept_ok.roc
pair infra_flat_body_bad.roc 'This expression produces the tag BadData but the annotated tag union does not list it' infra_flat_body_ok.roc
pair infra_precise_bad.roc 'These can never match' infra_precise_ok.roc
# Typed namespaces (MODULES.md 7, 8; research/typed-do-ns/): `Rpc(iface, ..)`, `Rpc.Serves(iface, self)`, `Object.Class(iface)`,
# `Rpc.Iface(iface)`. A method of another interface is a type mismatch with both `Rpc` types in the text, a list of served methods
# of two interfaces is "incompatible types" with both `Rpc.Serves` types, and a missing `Rpc.Iface` is "too few args" with the
# type of the function. `pair_all bad control want...`: the error of the bad file has each text `want`.
pair_all() {
  local bad=$1 control=$2; shift 2
  out=$("$ROC" check "$dir/$bad" 2>&1); code=$?
  flat=$(tr -s ' \n' '  ' <<< "$out")
  missing=""
  for want in "$@"; do grep -qF -- "$want" <<< "$flat" || missing="$missing [$want]"; done
  if [ $code -eq 1 ] && [ -z "$missing" ]; then echo "PASS $bad does not compile (the error has: $*)"
  else echo "FAIL $bad: it compiles, or the error does not have:$missing"; echo "$out" | head -20; rc=1; fi
  out=$("$ROC" check "$dir/$control" 2>&1)
  if [ $? -eq 0 ]; then echo "PASS $control compiles"
  else echo "FAIL $control: the control does not compile"; echo "$out" | head -20; rc=1; fi
}
# The texts of nightly 2026-11-27: the error names the type of the stub (`Object(Room)`, `Service(Room)`) and the `Rpc`.
# A method of another interface at the caller: `Object.call!` (the namespace has the interface of its class, of its `Rpc.Iface`) and `Service.call!`.
pair_all typed_call_bad.roc typed_call_ok.roc 'type mismatch' 'Rpc(Ledger, {}, U64, Rpc.NoErr)' 'Object(Room)'
pair_all namespace_named_wrong_iface_bad.roc namespace_named_wrong_iface_ok.roc 'type mismatch' 'Rpc(Room, {}, U64, Rpc.NoErr)' 'Object(Ledger)'
pair_all namespace_remote_wrong_iface_bad.roc namespace_remote_wrong_iface_ok.roc 'type mismatch' 'Rpc(Room, {}, U64, Rpc.NoErr)' 'Object(Ledger)'
pair_all service_call_bad.roc service_call_ok.roc 'type mismatch' 'Rpc(Ledger, {}, U64, Rpc.NoErr)' 'Service(Room)'
pair_all worker_serves_service_bad.roc worker_serves_service_ok.roc 'type mismatch' 'Rpc(Room, {}, U64, Rpc.NoErr)' 'Service(Ledger)'
# The interface of a class is the one of the methods that it serves: annotated as another interface, or used by a caller of another one.
pair_all class_serves_other_bad.roc class_serves_other_ok.roc 'type mismatch' 'rpc ?: List(Rpc.Serves(Ledger, _self))' 'rpc ?: List(Rpc.Serves(Room, Object.Self))'
pair_all class_serves_call_bad.roc class_serves_call_ok.roc 'type mismatch' 'Rpc(Room, {}, U64, Rpc.NoErr)' 'Object(Ledger)'
# A class, a Worker and an entry point serve the methods of one interface. An entry point has no interface in its type (`Rpc.Entrypoint`
# is erased), so a Service of another interface that reaches it is not a compile error: only the list of one `rpc` is checked.
pair_all class_mixed_bad.roc class_mixed_ok.roc 'incompatible types' 'Rpc.Serves(Room, Object.Self)' 'Rpc.Serves(Ledger, _self)'
pair_all worker_rpc_mixed_bad.roc worker_rpc_mixed_ok.roc 'incompatible types' 'Rpc.Serves(Room, {})' 'Rpc.Serves(Ledger, {})'
pair_all entrypoint_mixed_bad.roc entrypoint_mixed_ok.roc 'incompatible types' 'Rpc.Serves(Room, {})' 'Rpc.Serves(Ledger, {})'
# No `Rpc.Iface` argument.
pair_all namespace_named_noiface_bad.roc namespace_named_noiface_ok.roc 'too few args' 'Str, Str, Rpc.Iface(iface) -> Object.Namespace(iface)'
pair_all namespace_remote_noiface_bad.roc namespace_remote_noiface_ok.roc 'too few args' 'Rpc.Iface(iface) -> Object.Namespace(iface)'
pair_all service_noiface_bad.roc service_noiface_ok.roc 'too few args' 'Str, Rpc.Iface(iface) -> Service(iface)'
pair_all service_with_noiface_bad.roc service_with_noiface_ok.roc 'too few args' 'Str, Rpc.Iface(iface), {'
exit "$rc"
