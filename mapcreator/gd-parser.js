/*
 * GDScript parser, formatter, patcher & level.gd topology helpers.
 * Mirrors is_dark_map, platform_runs, edge_openings, match_edge_openings,
 * and derive_links verbatim from scripts/level.gd.
 */
(function (global) {
  'use strict';

  const COLS = 16;
  const ROWS = 9;

  const KNOWN_CHARS = new Set([
    '#', '~', '.', ' ', 'H', 'A', 'S', '=', '-', 'O', 'o',
    '^', 'v', 'K', 'L', 'B', 'b', 'V', '*', 'p', '<', '>', 'T', 'a', 'i', 'l'
  ]);

  // scripts/blackout_style.gd :: is_blackout_level
  function isBlackoutLevel(id) {
    return typeof id === 'string' && id.endsWith('_dark');
  }

  // scripts/waterfall_layer.gd :: waterfall_starts
  function waterfallStarts(rows) {
    const starts = [];
    for (let c = 0; c < COLS; c++) {
      for (let r = 0; r < rows.length; r++) {
        const row = rows[r] || '';
        if (c < row.length && row[c] === 'a') {
          starts.push({ c, r });
          break;
        }
      }
    }
    return starts;
  }

  // scripts/waterfall_layer.gd :: splash_surfaces
  function waterfallSplashSurfaces(rows) {
    const surfaces = [];
    const starts = waterfallStarts(rows);
    for (let i = 0; i < starts.length; i++) {
      const { c, r: startR } = starts[i];
      for (let r = startR + 1; r < rows.length; r++) {
        const row = rows[r] || '';
        if (c >= row.length) continue;
        const cell = row[c];
        if (cell !== '#' && cell !== '=') continue;
        const aboveRow = rows[r - 1] || '';
        const above = c < aboveRow.length ? aboveRow[c] : '';
        if (above !== '#' && above !== '=') {
          surfaces.push({ c, r });
        }
      }
    }
    return surfaces;
  }

  // scripts/lighting_layer.gd :: candle_cells / firefly_cells
  function candleCells(rows) {
    const cells = [];
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      for (let c = 0; c < row.length; c++) {
        if (row[c] === 'i') cells.push({ c, r });
      }
    }
    return cells;
  }

  function fireflyCells(rows) {
    const cells = [];
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      for (let c = 0; c < row.length; c++) {
        if (row[c] === 'l') cells.push({ c, r });
      }
    }
    return cells;
  }

  function normalizeRow(row, fillChar) {
    const pad = fillChar !== undefined ? fillChar : '.';
    let s = typeof row === 'string' ? row : '';
    if (s.length < COLS) {
      s = s + pad.repeat(COLS - s.length);
    } else if (s.length > COLS) {
      s = s.slice(0, COLS);
    }
    return s;
  }

  function normalizeRows(rows) {
    const isDark = isDarkMap(rows || []);
    const pad = isDark ? ' ' : '.';
    const out = [];
    for (let r = 0; r < ROWS; r++) {
      out.push(normalizeRow(rows && rows[r] !== undefined ? rows[r] : '', pad));
    }
    return out;
  }

  function createEmptyRoom(dark) {
    const ch = dark ? ' ' : '.';
    const rows = [];
    for (let r = 0; r < ROWS; r++) {
      if (r === ROWS - 1) {
        rows.push('#'.repeat(COLS));
      } else {
        rows.push('#' + ch.repeat(COLS - 2) + '#');
      }
    }
    return rows;
  }

  // scripts/level.gd :: is_dark_map
  function isDarkMap(rows) {
    let hasSpace = false;
    let hasDot = false;
    for (let r = 0; r < rows.length; r++) {
      const text = rows[r] || '';
      if (text.includes(' ')) hasSpace = true;
      if (text.includes('.')) hasDot = true;
    }
    return hasSpace && !hasDot;
  }

  // Convert a room between light ('.') and dark (' ') empty cells
  function setRoomDark(rows, makeDark) {
    const from = makeDark ? '.' : ' ';
    const to = makeDark ? ' ' : '.';
    return rows.map(row => row.split(from).join(to));
  }

  // scripts/level.gd :: platform_runs
  function platformRuns(rows) {
    const runs = [];
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      let c = 0;
      while (c < row.length) {
        if (row[c] !== '-') {
          c++;
          continue;
        }
        const start = c;
        while (c < row.length && row[c] === '-') {
          c++;
        }
        runs.push({ start, row: r, length: c - start });
      }
    }
    return runs;
  }

  // scripts/level.gd :: edge_openings
  function edgeOpenings(rows, side) {
    const bands = [];
    const col = side === 'left' ? 0 : 15;
    let start = -1;
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      const isOpen = col < row.length && row[col] !== '#';
      if (isOpen && start < 0) {
        start = r;
      } else if (!isOpen && start >= 0) {
        bands.push({ start, end: r - 1 });
        start = -1;
      }
    }
    if (start >= 0) {
      bands.push({ start, end: rows.length - 1 });
    }
    return bands;
  }

  // scripts/level.gd :: match_edge_openings
  function matchEdgeOpenings(aBands, bBands) {
    const raw = [];
    for (let i = 0; i < aBands.length; i++) {
      const a = aBands[i];
      for (let j = 0; j < bBands.length; j++) {
        const b = bBands[j];
        if (a.end < b.start || b.end < a.start) continue;
        raw.push({
          start: Math.min(a.start, b.start),
          end: Math.max(a.end, b.end)
        });
      }
    }
    raw.sort((p, q) => p.start - q.start);
    const merged = [];
    for (let i = 0; i < raw.length; i++) {
      const band = raw[i];
      if (merged.length > 0 && band.start <= merged[merged.length - 1].end + 1) {
        const last = merged[merged.length - 1];
        merged[merged.length - 1] = {
          start: last.start,
          end: Math.max(last.end, band.end)
        };
      } else {
        merged.push({ start: band.start, end: band.end });
      }
    }
    return merged;
  }

  // scripts/level.gd :: derive_links
  // mapsList is [{ id, rows }, ...] preserving dictionary order
  function deriveLinks(mapsList) {
    const links = [];
    for (let i = 0; i < mapsList.length; i++) {
      const cur = mapsList[i];
      const rightBands = edgeOpenings(cur.rows, 'right');
      let matched = [];
      if (i + 1 < mapsList.length) {
        const next = mapsList[i + 1];
        const nextLeft = edgeOpenings(next.rows, 'left');
        matched = matchEdgeOpenings(rightBands, nextLeft);
        for (let m = 0; m < matched.length; m++) {
          links.push({
            a: cur.id,
            aSide: 'right',
            b: next.id,
            bSide: 'left',
            start: matched[m].start,
            end: matched[m].end
          });
        }
      }
      for (let b = 0; b < rightBands.length; b++) {
        const band = rightBands[b];
        const covered = matched.some(m => band.start >= m.start && band.end <= m.end);
        if (!covered) {
          links.push({
            a: cur.id,
            aSide: 'right',
            b: '',
            bSide: 'left',
            start: band.start,
            end: band.end
          });
        }
      }
    }
    return links;
  }

  function getExitInfoForRoom(mapsList, index) {
    const cur = mapsList[index];
    if (!cur) return { left: [], right: [] };
    const links = deriveLinks(mapsList);

    const leftOpenings = edgeOpenings(cur.rows, 'left').map(band => {
      const linked = links.some(
        l => l.b === cur.id && l.bSide === 'left' && band.start >= l.start && band.end <= l.end
      );
      return { start: band.start, end: band.end, linked, toEnd: false };
    });

    const rightOpenings = edgeOpenings(cur.rows, 'right').map(band => {
      const matching = links.find(
        l => l.a === cur.id && l.aSide === 'right' && band.start >= l.start && band.end <= l.end
      );
      const linked = Boolean(matching && matching.b !== '');
      const toEnd = Boolean(matching && matching.b === '');
      return { start: band.start, end: band.end, linked, toEnd, target: matching ? matching.b : '' };
    });

    return { left: leftOpenings, right: rightOpenings };
  }

  function analyzeRoom(rows, roomIndex, mapsList) {
    const roomObj = mapsList && roomIndex >= 0 ? mapsList[roomIndex] : null;
    const isBlackout = roomObj ? isBlackoutLevel(roomObj.id) : false;
    const warnings = [];
    let hasSpace = false;
    let hasDot = false;
    let starts = 0;
    let batsRed = 0;
    let batsPurple = 0;
    let wasps = 0;
    let hedgehogs = 0;
    let fish = 0;
    let totems = 0;
    let rocks = 0;
    let keys = 0;
    let locks = 0;
    let axes = 0;
    let candles = 0;
    let fireflies = 0;
    let waterfalls = 0;
    const unknown = new Set();

    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      if (row.length !== COLS) {
        warnings.push(`Fila ${r} tiene ${row.length} caracteres (esperado ${COLS}).`);
      }
      for (let c = 0; c < row.length; c++) {
        const ch = row[c];
        if (ch === ' ') hasSpace = true;
        else if (ch === '.') hasDot = true;
        else if (ch === 'S') starts++;
        else if (ch === 'B') batsRed++;
        else if (ch === 'b') batsPurple++;
        else if (ch === 'V') wasps++;
        else if (ch === '*') hedgehogs++;
        else if (ch === 'p') fish++;
        else if (ch === '<' || ch === '>') totems++;
        else if (ch === 'o') rocks++;
        else if (ch === 'K') keys++;
        else if (ch === 'L') locks++;
        else if (ch === 'A') axes++;
        else if (ch === 'i') candles++;
        else if (ch === 'l') fireflies++;
        else if (ch === 'a') waterfalls++;
        if (!KNOWN_CHARS.has(ch)) unknown.add(ch);
      }
    }

    if (hasSpace && hasDot) {
      warnings.push('Mezcla de puntos (.) y espacios ( ). En el juego NO se oscurecerá.');
    }
    if (isBlackout && (candles > 0 || fireflies > 0)) {
      warnings.push('En salas _dark las velas (i) y luciérnagas (l) se ocultan y no iluminan.');
    }
    if (starts > 1) {
      warnings.push(`Hay ${starts} posiciones iniciales (S); solo se usará la última.`);
    }
    if (unknown.size > 0) {
      warnings.push(`Símbolos sin implementar en el juego: ${Array.from(unknown).join(', ')}`);
    }

    const exitInfo = mapsList ? getExitInfoForRoom(mapsList, roomIndex) : null;
    if (exitInfo) {
      const endCount = exitInfo.right.filter(e => e.toEnd).length;
      const isLast = roomIndex === mapsList.length - 1;
      if (endCount > 0 && !isLast) {
        warnings.push('Salida derecha sin coincidencia con la siguiente sala (lleva a FIN).');
      }
    }

    return {
      isDark: hasSpace && !hasDot,
      isBlackout,
      mixedEmpty: hasSpace && hasDot,
      stats: { starts, batsRed, batsPurple, totems, rocks, keys, locks, axes, candles, fireflies, waterfalls },
      warnings,
      exitInfo
    };
  }

  /**
   * Find the character span [start, end] of `const MAPS := { ... }` in a GDScript file.
   */
  function findMapsBlock(source) {
    const headerRe = /const\s+MAPS\s*(?::[^=]*)?=\s*\{/;
    const match = headerRe.exec(source);
    if (!match) return null;

    const braceOpen = match.index + match[0].length - 1;
    let depth = 0;
    let inString = false;
    let quoteChar = '';
    let escaped = false;
    let inComment = false;

    for (let i = braceOpen; i < source.length; i++) {
      const ch = source[i];
      if (inComment) {
        if (ch === '\n') inComment = false;
        continue;
      }
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch === '\\') {
          escaped = true;
        } else if (ch === quoteChar) {
          inString = false;
        }
        continue;
      }
      if (ch === '#') {
        inComment = true;
        continue;
      }
      if (ch === '"' || ch === "'") {
        inString = true;
        quoteChar = ch;
        continue;
      }
      if (ch === '{') depth++;
      else if (ch === '}') {
        depth--;
        if (depth === 0) {
          return {
            start: match.index,
            bodyStart: braceOpen + 1,
            bodyEnd: i,
            end: i + 1
          };
        }
      }
    }
    return null;
  }

  function unescapeGdString(raw) {
    return raw
      .replace(/\\"/g, '"')
      .replace(/\\'/g, "'")
      .replace(/\\\\/g, '\\');
  }

  /**
   * Parse either a full level.gd file, a `const MAPS := { ... }` block,
   * or a single `"pX": [ ... ]` entry.
   * Returns { maps: [{ id, rows }], fullFile: boolean }
   */
  function parseMapsTxt(source) {
    const lines = source.replace(/\r\n/g, '\n').replace(/\r/g, '\n').split('\n');
    const maps = [];
    let currentId = null;
    let currentRows = [];
    const flush = () => {
      if (currentId !== null && currentRows.length > 0) {
        maps.push({ id: currentId, rows: normalizeRows(currentRows) });
      }
    };
    for (let i = 0; i < lines.length; i++) {
      const line = lines[i];
      const trimmed = line.trim();
      if (trimmed.startsWith(';') || trimmed.startsWith('//')) continue;
      if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
        flush();
        currentId = trimmed.slice(1, -1).trim();
        currentRows = [];
        continue;
      }
      if (currentId === null || trimmed === '') continue;
      currentRows.push(line);
    }
    flush();
    if (maps.length === 0) {
      throw new Error('No se encontraron mapas con el formato [id] seguido de sus filas.');
    }
    return maps;
  }

  function isMapsTxtSource(source) {
    return /^\s*\[[^\]\r\n]+\]\s*$/m.test(source);
  }

  function parseMapsSource(source) {
    if (typeof source !== 'string' || !source.trim()) {
      throw new Error('El texto está vacío.');
    }

    if (isMapsTxtSource(source) && !findMapsBlock(source)) {
      return {
        maps: parseMapsTxt(source),
        fullFile: false,
        rawSource: source,
        txtFile: true
      };
    }

    const block = findMapsBlock(source);
    const snippet = block ? source.slice(block.bodyStart, block.bodyEnd) : source;
    const isFullFile = Boolean(block && /extends\s+\w+/.test(source));

    const maps = [];
    const entryRe = /"([^"]+)"\s*:\s*\[([\s\S]*?)\]/g;
    let m;
    while ((m = entryRe.exec(snippet)) !== null) {
      const id = m[1];
      const arrText = m[2];
      const rows = [];
      const strRe = /"((?:\\.|[^"\\])*)"|'((?:\\.|[^'\\])*)'/g;
      let sm;
      while ((sm = strRe.exec(arrText)) !== null) {
        const val = sm[1] !== undefined ? sm[1] : sm[2];
        rows.push(unescapeGdString(val));
      }
      if (rows.length > 0) {
        maps.push({ id, rows: normalizeRows(rows) });
      }
    }

    if (maps.length === 0) {
      throw new Error('No se encontraron mapas con el formato "id": [ "...", ... ].');
    }

    return {
      maps,
      fullFile: isFullFile,
      rawSource: isFullFile ? source : null,
      txtFile: false
    };
  }

  function escapeGdString(str) {
    return str.replace(/\\/g, '\\\\').replace(/"/g, '\\"');
  }

  function formatRoom(id, rows, indent) {
    const pad = indent !== undefined ? indent : '\t';
    const rowPad = pad + '\t';
    const lines = [`${pad}"${escapeGdString(id)}": [`];
    for (let r = 0; r < rows.length; r++) {
      lines.push(`${rowPad}"${escapeGdString(rows[r])}",`);
    }
    lines.push(`${pad}],`);
    return lines.join('\n');
  }

  function formatMapsBlock(mapsList) {
    const lines = ['const MAPS := {', ''];
    for (let i = 0; i < mapsList.length; i++) {
      lines.push(formatRoom(mapsList[i].id, mapsList[i].rows, '\t'));
    }
    lines.push('}');
    return lines.join('\n');
  }

  function formatRoomTxt(id, rows) {
    const lines = [`[${id}]`];
    for (let r = 0; r < rows.length; r++) lines.push(rows[r]);
    return lines.join('\n');
  }

  function formatMapsTxt(mapsList) {
    const lines = [
      '; Mapas de SAPO',
      ';',
      '; Cada mapa empieza por una cabecera [id] (por ejemplo [p0]) y debajo van',
      '; sus 9 filas de texto, de arriba a abajo y exactamente como se ven en el juego.',
      '; Las líneas que empiezan por ";" son comentarios y se ignoran.',
      '; El orden de las cabeceras es el orden de la mazmorra.',
      ''
    ];
    for (let i = 0; i < mapsList.length; i++) {
      lines.push(formatRoomTxt(mapsList[i].id, mapsList[i].rows));
      lines.push('');
    }
    return lines.join('\n');
  }

  function patchMapsTxt(originalSource, mapsList) {
    const match = /^\s*\[[^\]\r\n]+\]\s*$/m.exec(originalSource);
    const prefix = match ? originalSource.slice(0, match.index) : '';
    return prefix + formatMapsTxt(mapsList);
  }

  function patchLevelGd(originalSource, mapsList) {
    const block = findMapsBlock(originalSource);
    if (!block) {
      throw new Error('No se encontró el bloque const MAPS := { ... } en el fichero original.');
    }
    const replacement = formatMapsBlock(mapsList);
    return originalSource.slice(0, block.start) + replacement + originalSource.slice(block.end);
  }

  global.MapParser = {
    COLS,
    ROWS,
    KNOWN_CHARS,
    normalizeRows,
    createEmptyRoom,
    isDarkMap,
    isBlackoutLevel,
    setRoomDark,
    platformRuns,
    waterfallStarts,
    waterfallSplashSurfaces,
    candleCells,
    fireflyCells,
    edgeOpenings,
    matchEdgeOpenings,
    deriveLinks,
    getExitInfoForRoom,
    analyzeRoom,
    parseMapsSource,
    parseMapsTxt,
    formatRoom,
    formatMapsBlock,
    formatRoomTxt,
    formatMapsTxt,
    patchMapsTxt,
    patchLevelGd
  };
})(window);
