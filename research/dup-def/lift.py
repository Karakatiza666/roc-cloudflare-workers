"""Lift nested types out of the block of a type module (research/nightly-1127/README.md).

Nightly 2026-11-27 warns "duplicate definition" when a nested type has a member with the name of a member of the
type around it. A second top-level type in the same file, with an alias in the block, has the same public path
(`D1.Session`) and no warning. Usage: python3 research/dup-def/lift.py <file.roc> <Outer> <Nested> <TopName> ...
"""
import re, sys

def lift(path, outer, pairs):
    src = open(path).read().split('\n')
    lifted = []
    for nested, top in pairs:
        pat = re.compile(r'^\t' + re.escape(nested) + r'(\([^)]*\))? (::|:=) (.*)\.\{$')
        idx = next(i for i, l in enumerate(src) if pat.match(l))
        m = pat.match(src[idx])
        params, op, backing = m.group(1) or '', m.group(2), m.group(3)
        end = next(i for i in range(idx + 1, len(src)) if src[i] == '\t}')
        body = [l[1:] if l.startswith('\t') else l for l in src[idx + 1:end + 1]]
        lifted.append([f'{top}{params} {op} {backing}.{{'] + body)
        src[idx:end + 1] = [f'\t{nested}{params} : {top}{params}']
        # Values of the type: build them with the top-level name.
        for i, l in enumerate(src):
            src[i] = l.replace(f'{outer}.{nested}.{{', f'{top}.{{')
        for blk in lifted:
            for i, l in enumerate(blk):
                blk[i] = l.replace(f'{outer}.{nested}.{{', f'{top}.{{')
    # After the block of the module type (the first line that is `}` at column 0).
    end_outer = src.index('}')
    note = [f'', f'# A nested type of `{outer}`, at the top level so that its members can have the names of the members of',
            f'# `{outer}` (nightly 2026-11-27 warns "duplicate definition" in a nested block, research/dup-def/).']
    ins = []
    for blk in lifted:
        ins += note + blk
    src[end_outer + 1:end_outer + 1] = ins
    open(path, 'w').write('\n'.join(src))

if __name__ == '__main__':
    path, outer, rest = sys.argv[1], sys.argv[2], sys.argv[3:]
    lift(path, outer, list(zip(rest[0::2], rest[1::2])))
