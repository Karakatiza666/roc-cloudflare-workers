app [event!] { pf: platform "../../platform/main.roc" }

## The memory cost of a body read (research/body-limit/README.md). Each route fetches `url` with `Http.send_with!`
## and the limit `max`, then:
##
## | Route | Then |
## | --- | --- |
## | `/bytes` | nothing: the bytes of the response only |
## | `/text` | `Str.from_utf8` of the bytes |
## | `/json` | `Json.parse` of the text into `List(Release)` (a GitHub release list, 3 fields kept) |
import pf.Worker
import pf.Request
import pf.Response
import pf.Http

Asset : { name : Str, size : U64, browser_download_url : Str }

Release : { tag_name : Str, assets : List(Asset) }

fetch! : Request => Try(Response, _)
fetch! = |req| {
	url = req.query("url") ?? ""
	max = U64.from_str(req.query("max") ?? "") ?? 1_048_576
	res = match Http.send_with!(Request.get(url), { max_bytes: max }) {
		Ok(r) => r
		Err(e) => return Ok(Response.from_text(502, "Err ${Str.inspect(e)}"))
	}
	bytes = match res.body() {
		Bytes(b) => b
		_ => []
	}
	out = match req.segments() {
		["bytes"] => "bytes ${bytes.len().to_str()}"
		["text"] => match Str.from_utf8(bytes) {
			Ok(s) => "text ${s.count_utf8_bytes().to_str()}"
			Err(_) => "not utf-8"
		}
		["json"] => match Str.from_utf8(bytes) {
			Ok(s) => {
				parsed : Try(List(Release), _)
				parsed = Json.parse(s)
				match parsed {
					Ok(list) => "json ${list.len().to_str()} releases, ${list.map(|r| r.assets.len()).sum().to_str()} assets"
					Err(e) => "bad json ${Str.inspect(e)}"
				}
			}
			Err(_) => "not utf-8"
		}
		_ => "no route"
	}
	Ok(Response.from_text(200, out))
}

worker = Worker.new({ fetch!: fetch! })

event! = |e| worker.event!(e)
