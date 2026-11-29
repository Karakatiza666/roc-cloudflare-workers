app [] { pkg: "/home/george/dev/Karakatiza666/talon/cloudflare-workers/.claude/worktrees/rel-0.0.11/.cache/roc/packages/BWQX6N63JpXQjThcHNgnRmiYp93ch2QTckFTxF98KAus/main.roc" }

import pkg.Cbor

Reply := [Ok(Str), Err(Str)].{
	parser_for : _
	encoder_for : _
}

expect {
	r : Try(Reply, Cbor.Error)
	r = Cbor.parse(Cbor.encode(Reply.Ok("hi")))
	match r {
		Ok(Reply.Ok(v)) => v == "hi"
		_ => Bool.False
	}
}
