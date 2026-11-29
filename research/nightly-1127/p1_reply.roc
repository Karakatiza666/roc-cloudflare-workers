app [] { pkg: "/home/george/dev/Karakatiza666/talon/cloudflare-workers/.claude/worktrees/rel-0.0.11/.cache/roc/packages/BWQX6N63JpXQjThcHNgnRmiYp93ch2QTckFTxF98KAus/main.roc" }

import pkg.Cbor

Reply(ret, err) := [Ok(ret), Err(err)].{
	parser_for : _
	encoder_for : _
}

reply_of : List(U8) -> Try(ret, [Bad, Remote(err)]) where [ret.Cbor.Readable, err.Cbor.Readable]
reply_of = |raw| {
	r : Try(Reply(ret, err), Cbor.Error)
	r = Cbor.parse(raw)
	match r {
		Ok(Reply.Ok(v)) => Ok(v)
		Ok(Reply.Err(e)) => Err(Remote(e))
		Err(_) => Err(Bad)
	}
}

expect {
	got : Try(Str, [Bad, Remote([Nope])])
	got = reply_of(Cbor.encode(Reply.Ok("hi")))
	got == Ok("hi")
}
