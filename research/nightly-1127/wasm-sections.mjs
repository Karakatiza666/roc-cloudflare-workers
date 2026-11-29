// The sections of a relocatable wasm object: id, size, custom name, and for `linking` the symbol kinds and flags.
// Usage: node research/nightly-1127/wasm-sections.mjs <file.wasm>
import { readFileSync } from 'node:fs';
const b = readFileSync(process.argv[2]);
let p = 8;
const leb = () => { let r = 0, s = 0, x; do { x = b[p++]; r |= (x & 0x7f) << s; s += 7; } while (x & 0x80); return r >>> 0; };
const str = () => { const n = leb(); const t = b.subarray(p, p + n).toString(); p += n; return t; };
const names = ['custom', 'type', 'import', 'function', 'table', 'memory', 'global', 'export', 'start', 'element', 'code', 'data', 'datacount', 'tag'];
while (p < b.length) {
  const id = b[p++]; const size = leb(); const end = p + size;
  let line = `${names[id] ?? id} ${size}`;
  if (id === 0) {
    const name = str(); line += ` "${name}"`;
    if (name === 'linking') {
      const ver = leb(); line += ` v${ver}`;
      while (p < end) {
        const sub = b[p++]; const len = leb(); const sEnd = p + len;
        if (sub === 8) {
          const n = leb(); const kinds = {}; const flags = {};
          for (let i = 0; i < n; i++) {
            const kind = b[p++]; const fl = leb();
            const k = ['func', 'data', 'global', 'section', 'event', 'table'][kind] ?? kind;
            kinds[k] = (kinds[k] ?? 0) + 1;
            for (const [bit, nm] of [[1, 'weak'], [2, 'local'], [4, 'hidden'], [0x10, 'undef'], [0x20, 'exported'], [0x40, 'explicit_name'], [0x80, 'no_strip'], [0x100, 'tls'], [0x200, 'absolute']]) if (fl & bit) flags[nm] = (flags[nm] ?? 0) + 1;
            if (kind === 0 || kind === 2 || kind === 5 || kind === 4) { leb(); if (!(fl & 0x10) || (fl & 0x40)) str(); }
            else if (kind === 1) { str(); if (!(fl & 0x10)) { leb(); leb(); leb(); } }
            else if (kind === 3) leb();
          }
          line += `\n  symtab ${n}: ${JSON.stringify(kinds)} flags ${JSON.stringify(flags)}`;
        } else line += `\n  sub ${({ 5: 'segment_info', 6: 'init_funcs', 7: 'comdat_info', 8: 'symtab' })[sub] ?? sub} ${len}`;
        p = sEnd;
      }
    } else if (name.startsWith('reloc.')) {
      const sec = leb(); const n = leb(); const types = {};
      for (let i = 0; i < n; i++) { const t = b[p++]; leb(); leb(); if ([3, 4, 5, 8, 9, 11, 14, 16, 17, 21].includes(t)) leb(); types[t] = (types[t] ?? 0) + 1; }
      line += ` section ${sec} relocs ${n} types ${JSON.stringify(types)}`;
    }
  } else if (id === 2) {
    const n = leb(); const kinds = {};
    for (let i = 0; i < n; i++) { const m = str(); const f = str(); const k = b[p++]; kinds[`${k}`] = (kinds[`${k}`] ?? 0) + 1; if (k === 0) leb(); else if (k === 1) { p++; const fl = leb(); leb(); if (fl & 1) leb(); } else if (k === 2) { const fl = leb(); leb(); if (fl & 1) leb(); } else if (k === 3) p += 2; void m; void f; }
    line += ` ${n} imports by kind ${JSON.stringify(kinds)}`;
  }
  console.log(line);
  p = end;
}
