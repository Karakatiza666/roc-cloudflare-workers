## `Http` (MODULES.md 4, PLAN.md 8c, 8d). `?url=` is the URL to fetch (the local server of `run.mjs`, or a URL that fails).
## Each route answers the status and the body of the response, or the error as `<Tag> <name>: <message>`.
import pf.Request
import pf.Response
import pf.Http
import pf.Io
import pf.Time
import Q

HttpRoutes :: [].{
	route! : Request, List(Str) => Response
	route! = |req, path| {
		url = Q.text(req, "url")
		match path {
			["send"] => show!(Http.send!(Request.get(url)))
			["send_io"] => show!(Io.run!(Http.send(Request.get(url))))
			["send_with"] => show!(Http.send_with!(Request.get(url), { max_bytes: Q.num(req, "max") }))
			["send_with_io"] => show!(Io.run!(Http.send_with(Request.get(url), { max_bytes: Q.num(req, "max") })))
			["timeout"] => show!(Http.send_with!(Request.get(url), { timeout_ms: Q.num(req, "ms") }))
			["post"] => {
				out = Request.post(url, Bytes("a body".to_utf8())).with_header("x-test", "yes")
				show!(Http.send!(out))
			}
			# `Request.post_json` is a `Try`: a `NaN` is `BadData` and nothing is sent.
			["post_json"] => match Request.post_json(url, { name: Q.text(req, "v"), r: if (Q.text(req, "v") == "nan") 0.0.F64 / 0.0.F64 else 0.5.F64 }) {
				Ok(out) => show!(Http.send!(out))
				Err(BadData(m)) => Response.from_text(200, "BadData ${m}")
			}
			["open"] => show_open!(Http.open!(Request.get(url)))
			["open_io"] => show_open!(Io.run!(Http.open(Request.get(url))))
			# `Http.cloudflare_error` of the response of `send!` (a body of bytes), or of `open!` (a stream, `open=1`).
			["cf_error"] => {
				got = if (Q.text(req, "open") == "1") Http.open!(Request.get(url)).map_err(|_| Failed) else Http.send!(Request.get(url)).map_err(|_| Failed)
				match got {
					Ok(res) => Response.from_text(200, Str.inspect(Http.cloudflare_error(res)))
					Err(Failed) => Response.from_text(200, "request failed")
				}
			}
			# A body of text, built here: `Text` is the other body that `cloudflare_error` reads.
			["cf_error_text"] => Response.from_text(200, Str.inspect(Http.cloudflare_error(Response.from_status(Q.num(req, "status").to_u16_try() ?? 0).with_body(Text(Q.text(req, "body"))))))
			# Wave C builders of the opaque `Request` and `Response`: each result is read back through the methods (no network).
			["builders"] => {
				out = Request.new(POST, "http://x/y").with_body(Text("hi")).with_method(PUT).with_url("http://x/z")
				res = Response.from_text(200, "a").with_status(418).with_body(Text("teapot"))
				Response.from_text(200, "${Str.inspect(out.method())} ${out.url()} ${Str.inspect(out.body())} ${res.status().to_str()} ${Str.inspect(res.body())}")
			}
			# MC11 (0.0.12): `send!` and the reads of its `Response` take `Body.default_max_upstream` (8 MiB). The
			# answer is the size, not the body.
			["send_len"] => match Http.send!(Request.get(url)) {
				Ok(res) => match res.bytes!() {
					Ok(b) => Response.from_text(200, "${res.status().to_str()} len=${b.len().to_str()}")
					Err(e) => Response.from_text(200, "body ${Str.inspect(e)}")
				}
				Err(Infra(e)) => Response.from_text(200, error(e))
			}
			["send_json"] => match Http.send!(Request.get(url)) {
				Ok(res) => Response.from_text(200, items(res.json!()))
				Err(Infra(e)) => Response.from_text(200, error(e))
			}
			# `send_with!` with a larger `max_bytes`: `json!` keeps its own limit (8 MiB), `json_with!` and `text_with!`
			# take the same `max_bytes`.
			["send_with_json"] => match Http.send_with!(Request.get(url), { max_bytes: Q.num(req, "max") }) {
				Ok(res) => {
					text_len = res.text_with!({ max_bytes: Q.num(req, "max") }).map_ok(|s| s.count_utf8_bytes())
					Response.from_text(200, "json=${items(res.json!())} json_with=${items(res.json_with!({ max_bytes: Q.num(req, "max") }))} text_with=${Str.inspect(text_len)}")
				}
				Err(Infra(e)) => Response.from_text(200, error(e))
			}
			# The reads of the request: `Body.default_max` (1 MiB, data of a client), or the `_with` limit.
			["req_json"] => Response.from_text(200, items(req.json!()))
			["req_json_with"] => Response.from_text(200, items(req.json_with!({ max_bytes: Q.num(req, "max") })))
			["req_text_with"] => Response.from_text(200, Str.inspect(req.text_with!({ max_bytes: Q.num(req, "max") }).map_ok(|s| s.count_utf8_bytes())))
			["get"] => show!(Http.get!(url))
			["get_io"] => show!(Io.run!(Http.get(url)))
			# The errors of `Http` join the errors of another module in one crossing (API.md 6.5).
			["both"] => match Io.both!(Http.get(url), Time.sleep(10)) {
				Ok((res, {})) => show!(Ok(res))
				Err(e) => show!(Err(e))
			}
			_ => Response.from_text(404, "no route")
		}
	}
}

## `send!` read the body in its crossing: `text!` here has no wait.
show! : Try(Response, [Infra([Network(Io.Thrown), HttpErr(Io.Thrown), TooLarge])]) => Response
show! = |r| match r {
	Ok(res) => match res.text!() {
		Ok(text) => Response.from_text(200, "${res.status().to_str()} ${text}")
		Err(e) => Response.from_text(200, "body ${Str.inspect(e)}")
	}
	Err(Infra(e)) => Response.from_text(200, error(e))
}

## `open!` keeps a stream: `text!` is one more wait.
show_open! : Try(Response, [Infra([Network(Io.Thrown), HttpErr(Io.Thrown)])]) => Response
show_open! = |r| match r {
	Ok(res) => {
		kind = match res.body() {
			Stream(_) => "stream"
			_ => "not a stream"
		}
		match res.text!() {
			Ok(text) => Response.from_text(200, "${res.status().to_str()} ${kind} ${text}")
			Err(e) => Response.from_text(200, "body ${Str.inspect(e)}")
		}
	}
	Err(Infra(Network(t))) => Response.from_text(200, error(Network(t)))
	Err(Infra(HttpErr(t))) => Response.from_text(200, error(HttpErr(t)))
}

error : [Network(Io.Thrown), HttpErr(Io.Thrown), TooLarge] -> Str
error = |e| match e {
	Network(t) => "Network ${t.name}: ${t.message}"
	HttpErr(t) => "HttpErr ${t.name}: ${t.message}"
	TooLarge => "TooLarge"
}

## A JSON list of texts: the number of items and their bytes, or the error.
items : Try(List(Str), e) -> Str
items = |r| match r {
	Ok(list) => "Ok items=${list.len().to_str()} bytes=${list.map(|s| s.count_utf8_bytes()).sum().to_str()}"
	Err(e) => "Err ${Str.inspect(e)}"
}
