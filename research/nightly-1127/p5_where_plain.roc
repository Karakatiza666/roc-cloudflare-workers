app [] { pkg: "/home/george/dev/Karakatiza666/talon/cloudflare-workers/.claude/worktrees/rel-0.0.11/.cache/roc/packages/BWQX6N63JpXQjThcHNgnRmiYp93ch2QTckFTxF98KAus/main.roc" }

import pkg.Cbor

reply_of : List(U8) -> Try(ret, [Bad, Remote(err)]) where [ret.Cbor.Readable, err.Cbor.Readable]
reply_of = |raw| {
	r : Try([Ok(ret), Err(err)], Cbor.Error)
	r = Cbor.parse(raw)
	match r {
		Ok(Ok(v)) => Ok(v)
		Ok(Err(e)) => Err(Remote(e))
		Err(_) => Err(Bad)
	}
}

expect {
	got : Try(Str, [Bad, Remote(Str)])
	got = reply_of(Cbor.encode(Ok("hi")))
	got == Ok("hi")
}
