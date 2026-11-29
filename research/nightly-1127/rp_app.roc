app [event!] { pf: platform "rp/main.roc" }

import pf.Worker

event! : Worker.Event => Worker.Outcome
event! = |_e| crash "unused"
