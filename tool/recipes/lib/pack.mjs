// Compact binary + LZ77 encoder for generated Dart recipe tables.
// Mirrors the pure-Dart decoder in packages/raft_theme/lib/recipes/recipe_runtime.dart.

function utf8Bytes(str) {
  const out = [];
  for (let i = 0; i < str.length; i++) {
    let cp = str.codePointAt(i);
    if (cp > 0xffff) i++;
    if (cp < 0x80) {
      out.push(cp);
    } else if (cp < 0x800) {
      out.push(0xc0 | (cp >> 6), 0x80 | (cp & 0x3f));
    } else if (cp < 0x10000) {
      out.push(0xe0 | (cp >> 12), 0x80 | ((cp >> 6) & 0x3f), 0x80 | (cp & 0x3f));
    } else {
      out.push(
        0xf0 | (cp >> 18),
        0x80 | ((cp >> 12) & 0x3f),
        0x80 | ((cp >> 6) & 0x3f),
        0x80 | (cp & 0x3f),
      );
    }
  }
  return out;
}

const B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
function toBase64(bytes) {
  let out = '';
  for (let i = 0; i < bytes.length; i += 3) {
    const a = bytes[i];
    const b = i + 1 < bytes.length ? bytes[i + 1] : 0;
    const c = i + 2 < bytes.length ? bytes[i + 2] : 0;
    const n = (a << 16) | (b << 8) | c;
    out += B64[(n >> 18) & 63];
    out += B64[(n >> 12) & 63];
    out += i + 1 < bytes.length ? B64[(n >> 6) & 63] : '=';
    out += i + 2 < bytes.length ? B64[n & 63] : '=';
  }
  return out;
}

function writeU(buf, n) {
  if (!Number.isInteger(n) || n < 0) throw new Error(`Invalid uvarint: ${n}`);
  let v = n;
  while (v >= 0x80) {
    buf.push((v & 0x7f) | 0x80);
    v = Math.floor(v / 128);
  }
  buf.push(v);
}

function writeS(buf, n) {
  writeU(buf, n >= 0 ? n * 2 : -n * 2 - 1);
}

const f64Buf = new ArrayBuffer(8);
const f64View = new DataView(f64Buf);
const f64Bytes = new Uint8Array(f64Buf);

function writeU32(buf, n) {
  f64View.setUint32(0, n >>> 0, false);
  for (let i = 0; i < 4; i++) buf.push(f64Bytes[i]);
}

function writeF64(buf, n) {
  f64View.setFloat64(0, n, false);
  for (let i = 0; i < 8; i++) buf.push(f64Bytes[i]);
}

function writeStr(buf, s) {
  const b = utf8Bytes(s);
  writeU(buf, b.length);
  for (let i = 0; i < b.length; i++) buf.push(b[i]);
}

function lzEncode(raw) {
  const n = raw.length;
  const out = [];
  writeU(out, n);
  const head = new Map();
  const prevPos = new Int32Array(n).fill(-1);
  let lits = [];

  const flushLits = () => {
    for (let i = 0; i < lits.length; i += 128) {
      const end = Math.min(i + 128, lits.length);
      out.push(end - i - 1);
      for (let j = i; j < end; j++) out.push(lits[j]);
    }
    lits = [];
  };

  let i = 0;
  while (i < n) {
    let bestLen = 0;
    let bestDist = 0;
    if (i + 3 <= n) {
      const key = (raw[i] << 16) | (raw[i + 1] << 8) | raw[i + 2];
      let p = head.has(key) ? head.get(key) : -1;
      let steps = 0;
      while (p >= 0 && i - p <= 65536 && steps < 64) {
        const dist = i - p;
        let ml = 0;
        const maxMl = n - i;
        while (ml < maxMl && raw[p + ml] === raw[i + ml]) ml++;
        if (ml > bestLen) {
          bestLen = ml;
          bestDist = dist;
          if (bestLen >= 128) break;
        }
        p = prevPos[p];
        steps++;
      }
    }
    const useMatch =
      (bestLen >= 3 && bestDist <= 2048 && bestLen <= 10) || bestLen >= 4;
    if (useMatch) {
      flushLits();
      const d = bestDist - 1;
      if (bestDist <= 2048 && bestLen <= 10) {
        out.push(0x80 | ((bestLen - 3) << 3) | (d >> 8));
        out.push(d & 0xff);
      } else {
        if (bestLen < 66) {
          out.push(0xc0 | (bestLen - 3));
        } else {
          out.push(0xff);
          writeU(out, bestLen - 66);
        }
        out.push((d >> 8) & 0xff, d & 0xff);
      }
      for (let k = 0; k < bestLen; k++) {
        const pos = i + k;
        if (pos + 3 <= n) {
          const kk = (raw[pos] << 16) | (raw[pos + 1] << 8) | raw[pos + 2];
          prevPos[pos] = head.has(kk) ? head.get(kk) : -1;
          head.set(kk, pos);
        }
      }
      i += bestLen;
    } else {
      if (i + 3 <= n) {
        const kk = (raw[i] << 16) | (raw[i + 1] << 8) | raw[i + 2];
        prevPos[i] = head.has(kk) ? head.get(kk) : -1;
        head.set(kk, i);
      }
      lits.push(raw[i]);
      i++;
    }
  }
  flushLits();
  return out;
}

const STATUS_ID = { resolved: 0, descendant: 1, marker: 2, 'no-css': 3 };

function canonicalJson(v) {
  if (v === null || typeof v !== 'object') return JSON.stringify(v);
  if (Array.isArray(v)) return `[${v.map(canonicalJson).join(',')}]`;
  const keys = Object.keys(v).sort();
  return `{${keys.map((k) => `${JSON.stringify(k)}:${canonicalJson(v[k])}`).join(',')}}`;
}

function colorMeta(node, literalFits) {
  const src = node.src && !/^#/.test(node.src) && node.src.length < 60 ? node.src : null;
  if (node.paint) return { src, paint: node.paint };
  const fit = src ? literalFits[src] : null;
  if (!fit) return { src, paint: null };
  return {
    src,
    paint: {
      alpha: Number(fit.alpha.toFixed(6)),
      red: Number(fit.rgb[0].toFixed(6)),
      green: Number(fit.rgb[1].toFixed(6)),
      blue: Number(fit.rgb[2].toFixed(6)),
    },
  };
}

export function encodeUtilityTable(utilities, registered = {}, literalFits = {}) {
  const freq = new Map([['', 0]]);
  const bump = (s) => freq.set(s, (freq.get(s) ?? 0) + 1);

  const collectVal = (v) => {
    if (!v) return;
    switch (v.t) {
      case 'num': bump(v.u ?? ''); break;
      case 'kw':
      case 'str': bump(v.v); break;
      case 'color': {
        const { src } = colorMeta(v, literalFits);
        if (src) bump(src);
        break;
      }
      case 'var':
        bump(v.name);
        if (v.token) bump(v.token);
        if (v.fb) collectVal(v.fb);
        break;
      case 'fn':
        bump(v.name);
        for (const a of v.args) collectVal(a);
        break;
      case 'calc': collectVal(v.e); break;
      case 'op':
        bump(v.op);
        collectVal(v.a);
        collectVal(v.b);
        break;
      case 'seq':
      case 'list':
        for (const a of v.items) collectVal(a);
        break;
      default: break;
    }
  };

  for (const u of utilities) {
    for (const l of u.layers) {
      bump(l.target);
      for (const a of l.atoms) bump(a);
      for (const d of l.decls) {
        bump(d.prop);
        collectVal(d.value);
      }
    }
  }
  for (const [k, v] of Object.entries(registered)) {
    bump(k);
    collectVal(v);
  }

  // Sort by descending frequency, tie-breaking lexicographically for determinism.
  const strs = [...freq.keys()].sort((a, b) => (freq.get(b) - freq.get(a)) || (a < b ? -1 : a > b ? 1 : 0));
  const strId = new Map(strs.map((s, i) => [s, i]));

  const vals = [];
  const valMap = new Map();
  const internVal = (v) => {
    const key = canonicalJson(v);
    if (valMap.has(key)) return valMap.get(key);
    let entry;
    switch (v.t) {
      case 'num': {
        const uIdx = strId.get(v.u ?? '');
        if (Number.isInteger(v.v) && Math.abs(v.v) < 0x40000000 && !Object.is(v.v, -0)) {
          entry = ['num_i', v.v, uIdx];
        } else {
          entry = ['num_f', v.v, uIdx];
        }
        break;
      }
      case 'kw': entry = ['kw', strId.get(v.v)]; break;
      case 'str': entry = ['str', strId.get(v.v)]; break;
      case 'color': {
        const { src, paint } = colorMeta(v, literalFits);
        entry = ['color', v.argb >>> 0, src ? strId.get(src) + 1 : 0, paint];
        break;
      }
      case 'var':
        entry = ['var', strId.get(v.name), v.fb ? internVal(v.fb) + 1 : 0, v.token ? strId.get(v.token) + 1 : 0];
        break;
      case 'fn': entry = ['fn', strId.get(v.name), v.args.map(internVal)]; break;
      case 'calc': entry = ['calc', internVal(v.e)]; break;
      case 'op': entry = ['op', strId.get(v.op), internVal(v.a), internVal(v.b)]; break;
      case 'seq': entry = ['seq', v.items.map(internVal)]; break;
      case 'list': entry = ['list', v.items.map(internVal)]; break;
      case 'slash': entry = ['slash']; break;
      case 'unset': entry = ['unset']; break;
      default: throw new Error(`Unknown CssValue node: ${JSON.stringify(v)}`);
    }
    const idx = vals.length;
    vals.push(entry);
    valMap.set(key, idx);
    return idx;
  };

  const uEnc = utilities.map((u) => ({
    name: u.name,
    order: u.order,
    status: STATUS_ID[u.status],
    layers: u.layers.map((l) => {
      const spec = Array.isArray(l.spec) ? l.spec[0] * 1000000 + l.spec[1] * 1000 + l.spec[2] : l.spec;
      return {
        target: strId.get(l.target),
        spec,
        atoms: l.atoms.map((a) => strId.get(a)),
        decls: l.decls.map((d) => [strId.get(d.prop), internVal(d.value) * 2 + (d.important ? 1 : 0)]),
      };
    }),
  }));

  const regEnc = Object.entries(registered).map(([k, v]) => [strId.get(k), v ? internVal(v) + 1 : 0]);

  const buf = [];
  writeU(buf, strs.length);
  for (const s of strs) writeStr(buf, s);

  writeU(buf, vals.length);
  for (const e of vals) {
    switch (e[0]) {
      case 'num_i': buf.push(0); writeS(buf, e[1]); writeU(buf, e[2]); break;
      case 'num_f': buf.push(1); writeF64(buf, e[1]); writeU(buf, e[2]); break;
      case 'kw': buf.push(2); writeU(buf, e[1]); break;
      case 'str': buf.push(3); writeU(buf, e[1]); break;
      case 'color':
        buf.push(4);
        writeU32(buf, e[1]);
        writeU(buf, e[2]);
        if (e[3]) {
          buf.push(1);
          writeF64(buf, e[3].alpha);
          writeF64(buf, e[3].red);
          writeF64(buf, e[3].green);
          writeF64(buf, e[3].blue);
        } else {
          buf.push(0);
        }
        break;
      case 'var': buf.push(5); writeU(buf, e[1]); writeU(buf, e[2]); writeU(buf, e[3]); break;
      case 'fn':
        buf.push(6); writeU(buf, e[1]); writeU(buf, e[2].length);
        for (const x of e[2]) writeU(buf, x);
        break;
      case 'calc': buf.push(7); writeU(buf, e[1]); break;
      case 'op': buf.push(8); writeU(buf, e[1]); writeU(buf, e[2]); writeU(buf, e[3]); break;
      case 'seq':
        buf.push(9); writeU(buf, e[1].length);
        for (const x of e[1]) writeU(buf, x);
        break;
      case 'list':
        buf.push(10); writeU(buf, e[1].length);
        for (const x of e[1]) writeU(buf, x);
        break;
      case 'slash': buf.push(11); break;
      case 'unset': buf.push(12); break;
    }
  }

  writeU(buf, uEnc.length);
  let prevName = [];
  for (const u of uEnc) {
    const nb = utf8Bytes(u.name);
    let pref = 0;
    const lim = Math.min(prevName.length, nb.length);
    while (pref < lim && prevName[pref] === nb[pref]) pref++;
    writeU(buf, pref);
    writeU(buf, nb.length - pref);
    for (let i = pref; i < nb.length; i++) buf.push(nb[i]);
    prevName = nb;

    writeS(buf, u.order);
    writeU(buf, u.layers.length * 4 + u.status);
    for (const l of u.layers) {
      writeU(buf, l.target);
      writeU(buf, l.spec);
      writeU(buf, l.atoms.length);
      for (const a of l.atoms) writeU(buf, a);
      writeU(buf, l.decls.length);
      for (const [p, vi] of l.decls) {
        writeU(buf, p);
        writeU(buf, vi);
      }
    }
  }

  writeU(buf, regEnc.length);
  for (const [k, v] of regEnc) {
    writeU(buf, k);
    writeU(buf, v);
  }

  return toBase64(lzEncode(buf));
}

const BINDING_KIND_ID = { number: 0, color: 1, shadow: 2 };

export function projectRecipeSlots(slots, axes, combos) {
  const optCounts = axes.map((a) => a.values.length + (a.allowsUnset ? 1 : 0));
  const nAxes = axes.length;
  const strides = new Array(nAxes).fill(1);
  for (let k = nAxes - 2; k >= 0; k--) strides[k] = strides[k + 1] * optCounts[k + 1];
  const nCombos = combos.length;
  const slotMasks = [];
  const slotTables = [];

  for (let s = 0; s < slots.length; s++) {
    let mask = 0;
    for (let k = 0; k < nAxes; k++) {
      if (optCounts[k] <= 1) continue;
      const stride = strides[k];
      const block = stride * optCounts[k];
      let varies = false;
      for (let base = 0; base < nCombos && !varies; base += block) {
        for (let off = 0; off < stride && !varies; off++) {
          const v0 = combos[base + off][s];
          for (let o = 1; o < optCounts[k]; o++) {
            if (combos[base + o * stride + off][s] !== v0) {
              varies = true;
              break;
            }
          }
        }
      }
      if (varies) mask |= 1 << k;
    }
    slotMasks.push(mask);
    const depAxes = [];
    for (let k = 0; k < nAxes; k++) if ((mask >> k) & 1) depAxes.push(k);
    const table = [];
    const emitProj = (ai, comboIdx) => {
      if (ai === depAxes.length) {
        table.push(combos[comboIdx][s]);
        return;
      }
      const k = depAxes[ai];
      for (let o = 0; o < optCounts[k]; o++) emitProj(ai + 1, comboIdx + o * strides[k]);
    };
    emitProj(0, 0);
    slotTables.push(table);
  }
  return { slotMasks, slotTables };
}

export function encodeRecipeBundle(entries) {
  const freq = new Map([['', 0]]);
  const bump = (s) => freq.set(s, (freq.get(s) ?? 0) + 1);

  for (const e of entries) {
    bump(e.name);
    for (const s of e.slots) bump(s);
    for (const a of e.axes) {
      bump(a.key);
      for (const v of a.values) bump(v);
      if (a.default != null) bump(a.default);
    }
    for (const b of e.bindings ?? []) {
      bump(b.slot);
      bump(b.property);
      bump(b.token);
      if (b.target && b.target !== 'self') bump(b.target);
      if (b.unit !== undefined && b.unit !== 'px') bump(b.unit);
      for (const [k, v] of Object.entries(b.props ?? {})) {
        bump(k);
        bump(v);
      }
      for (const w of b.when ?? []) bump(w);
      for (const u of b.unless ?? []) bump(u);
    }
  }

  const strs = [...freq.keys()].sort((a, b) => (freq.get(b) - freq.get(a)) || (a < b ? -1 : a > b ? 1 : 0));
  const strId = new Map(strs.map((s, i) => [s, i]));

  const entryBufs = entries.map((e) => {
    const eb = [];
    writeU(eb, e.slots.length);
    for (const s of e.slots) writeU(eb, strId.get(s));

    writeU(eb, e.axes.length);
    for (const a of e.axes) {
      writeU(eb, strId.get(a.key));
      writeU(eb, a.values.length);
      for (const v of a.values) writeU(eb, strId.get(v));
      const hasDefault = a.default != null;
      eb.push((a.allowsUnset ? 1 : 0) | (hasDefault ? 2 : 0));
      if (hasDefault) writeU(eb, strId.get(a.default));
    }

    const bindings = e.bindings ?? [];
    writeU(eb, bindings.length);
    for (const b of bindings) {
      const kindId = BINDING_KIND_ID[b.kind];
      if (kindId === undefined) throw new Error(`Invalid binding kind: ${b.kind}`);
      const target = b.target ?? 'self';
      const unit = b.unit ?? 'px';
      const props = Object.entries(b.props ?? {});
      const when = b.when ?? [];
      const unless = b.unless ?? [];
      const flags =
        kindId |
        (target !== 'self' ? 4 : 0) |
        (unit !== 'px' ? 8 : 0) |
        (props.length ? 16 : 0) |
        (when.length ? 32 : 0) |
        (unless.length ? 64 : 0);
      writeU(eb, strId.get(b.slot));
      writeU(eb, strId.get(b.property));
      eb.push(flags);
      writeU(eb, strId.get(b.token));
      if (target !== 'self') writeU(eb, strId.get(target));
      if (unit !== 'px') writeU(eb, strId.get(unit));
      if (props.length) {
        writeU(eb, props.length);
        for (const [k, v] of props) {
          writeU(eb, strId.get(k));
          writeU(eb, strId.get(v));
        }
      }
      if (when.length) {
        writeU(eb, when.length);
        for (const w of when) writeU(eb, strId.get(w));
      }
      if (unless.length) {
        writeU(eb, unless.length);
        for (const u of unless) writeU(eb, strId.get(u));
      }
    }

    const palette = [...new Set(e.lists.flat())].sort((a, b) => a - b);
    const palIdx = new Map(palette.map((ci, i) => [ci, i]));
    writeU(eb, palette.length);
    let prev = 0;
    for (const ci of palette) {
      writeU(eb, ci - prev);
      prev = ci;
    }

    writeU(eb, e.lists.length);
    for (const lst of e.lists) {
      writeU(eb, lst.length);
      for (const ci of lst) writeU(eb, palIdx.get(ci));
    }

    const { slotMasks, slotTables } = e.slotMasks
      ? { slotMasks: e.slotMasks, slotTables: e.slotTables }
      : projectRecipeSlots(e.slots, e.axes, e.combos);
    for (let s = 0; s < e.slots.length; s++) {
      writeU(eb, slotMasks[s]);
      for (const idx of slotTables[s]) writeU(eb, idx);
    }
    return eb;
  });

  const buf = [];
  writeU(buf, strs.length);
  for (const s of strs) writeStr(buf, s);

  writeU(buf, entries.length);
  for (let i = 0; i < entries.length; i++) {
    writeU(buf, strId.get(entries[i].name));
    writeU(buf, entryBufs[i].length);
  }
  for (const eb of entryBufs) {
    for (let i = 0; i < eb.length; i++) buf.push(eb[i]);
  }
  return toBase64(lzEncode(buf));
}

export function encodeRecipeTables(slots, axes, lists, combos) {
  return encodeRecipeBundle([{ name: '', slots, axes, lists, combos, bindings: [] }]);
}

export function encodeMatrix(matrix, cols) {
  const buf = [];
  const rows = matrix.length;
  writeU(buf, rows);
  for (let c = 0; c < cols; c++) {
    let r = 0;
    while (r < rows) {
      const v = matrix[r][c];
      let run = 1;
      while (r + run < rows && matrix[r + run][c] === v) run++;
      writeU(buf, run);
      writeU(buf, v);
      r += run;
    }
  }
  return toBase64(lzEncode(buf));
}

export function chunkDartString(s, width = 72) {
  if (s.length <= width) return `'${s}'`;
  const parts = [];
  for (let i = 0; i < s.length; i += width) parts.push(`'${s.slice(i, i + width)}'`);
  return parts.join('\n');
}
