app [] { pkg: "/home/george/dev/Karakatiza666/talon/cloudflare-workers/.claude/worktrees/rel-0.0.11/.cache/roc/packages/BWQX6N63JpXQjThcHNgnRmiYp93ch2QTckFTxF98KAus/main.roc" }

import pkg.Cbor

expect {
	r : Try([Ok(Str), Err(Str)], Cbor.Error)
	r = Cbor.parse(Cbor.encode(Ok("hi")))
	r == Ok(Ok("hi"))
}
