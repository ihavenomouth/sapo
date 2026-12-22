/*
 * Interactive mouse-driven level editor for Frog Dungeon Escape.
 * Zero external dependencies, works directly via file:// or local HTTP.
 */
(function () {
  'use strict';

  const { COLS, ROWS, TILE, SCREEN_WIDTH, SCREEN_HEIGHT } = window.MapRenderer;
  const R = window.MapRenderer;
  const P = window.MapParser;

  const MAX_HISTORY = 80;

  const PALETTE_GROUPS = [
    {
      title: 'Estructura',
      items: [
        { ch: '#', name: 'Muro', key: '1' },
        { ch: '=', name: 'Plataforma', key: '2' },
        { ch: '-', name: 'Plat. móvil', key: '3' },
        { ch: 'T', name: 'Bloque frágil', key: '4' },
        { ch: 'H', name: 'Puerta', key: '5' },
        { ch: '__EMPTY__', name: 'Vacío', key: '0' }
      ]
    },
    {
      title: 'Mecánicas y objetos',
      items: [
        { ch: 'S', name: 'Inicio sapo', key: '6' },
        { ch: 'o', name: 'Roca', key: '7' },
        { ch: '~', name: 'Helecho', key: '8' },
        { ch: 'O', name: 'Burbuja', key: '9' },
        { ch: 'A', name: 'Hacha' },
        { ch: 'K', name: 'Llave' },
        { ch: 'L', name: 'Cancela' }
      ]
    },
    {
      title: 'Peligros y enemigos',
      items: [
        { ch: '^', name: 'Pincho suelo' },
        { ch: 'v', name: 'Pincho techo' },
        { ch: 'B', name: 'Murciélago rojo' },
        { ch: 'b', name: 'Murciélago morado' },
        { ch: 'V', name: 'Avispa' },
        { ch: '*', name: 'Erizo' },
        { ch: 'p', name: 'Pez' },
        { ch: '<', name: 'Tótem izq.' },
        { ch: '>', name: 'Tótem der.' }
      ]
    },
    {
      title: 'Ambiente y efectos',
      items: [
        { ch: 'a', name: 'Cascada' },
        { ch: 'i', name: 'Vela (luz 1,5)' },
        { ch: 'l', name: 'Luciérnaga (0,5)' }
      ]
    }
  ];

  const TILE_LABELS = {
    '#': 'Muro',
    '=': 'Plataforma',
    '-': 'Plataforma móvil',
    'T': 'Bloque frágil',
    'H': 'Puerta / salida',
    '.': 'Vacío (normal)',
    ' ': 'Vacío (oscuro)',
    'S': 'Inicio del sapo',
    'o': 'Roca empujable',
    '~': 'Helecho cortable',
    'O': 'Burbuja rebote',
    'A': 'Hacha',
    'K': 'Llave',
    'L': 'Cancela cerrada',
    '^': 'Pincho suelo',
    'v': 'Pincho techo',
    'B': 'Murciélago rojo',
    'b': 'Murciélago morado',
    'V': 'Avispa lanzadera',
    '*': 'Erizo patrullero',
    'p': 'Pez saltarín',
    '<': 'Tótem fuego izq.',
    '>': 'Tótem fuego der.',
    'a': 'Cascada de agua',
    'i': 'Vela (luz cálida 1,5 tiles)',
    'l': 'Luciérnaga (luz fría 0,5 tile)'
  };

  // Application state
  const state = {
    maps: [],                // [{ id, rows }]
    activeIndex: -1,
    activeTool: 'brush',     // brush | eraser | line | rect | fill | pick
    activeTile: '#',         // char or '__EMPTY__'
    zoom: 'auto',
    showGrid: true,
    showDarkOverlay: true,
    showEffects: true,
    showBlackout: true,
    animate: !window.matchMedia('(prefers-reduced-motion: reduce)').matches,
    showNeighbors: true,
    showExits: true,
    importedFileSource: null,
    importedFileIsTxt: false,
    sourceLabel: 'Sin fichero cargado',
    history: {},             // roomId -> { undo: [rows[]], redo: [rows[]] }
    hoverCell: null,         // { c, r } | null
    dragState: null,         // active pointer stroke info
    exportTab: 'all',
    roomNameMode: 'rename',  // 'rename' | 'new'
    dragRoomIndex: null
  };

  // DOM refs
  const els = {
    brandIcon: document.getElementById('brand-icon'),
    sourceBadge: document.getElementById('source-badge'),
    importFileInput: document.getElementById('import-file-input'),
    btnImportFile: document.getElementById('btn-import-file'),
    btnImportPaste: document.getElementById('btn-import-paste'),
    btnClearAll: document.getElementById('btn-clear-all'),
    btnHelp: document.getElementById('btn-help'),
    btnExport: document.getElementById('btn-export'),

    emptyState: document.getElementById('empty-state'),
    canvasCluster: document.getElementById('canvas-cluster'),
    btnEmptyImport: document.getElementById('btn-empty-import'),
    btnEmptyPaste: document.getElementById('btn-empty-paste'),
    btnEmptyNew: document.getElementById('btn-empty-new'),

    roomCount: document.getElementById('room-count'),
    roomList: document.getElementById('room-list'),
    btnAddRoom: document.getElementById('btn-add-room'),
    btnDupRoom: document.getElementById('btn-dup-room'),
    btnRenameRoom: document.getElementById('btn-rename-room'),
    btnDelRoom: document.getElementById('btn-del-room'),

    activeRoomLabel: document.getElementById('active-room-label'),
    btnToggleDark: document.getElementById('btn-toggle-dark'),
    btnToggleBlackout: document.getElementById('btn-toggle-blackout'),
    btnUndo: document.getElementById('btn-undo'),
    btnRedo: document.getElementById('btn-redo'),
    btnFrameRoom: document.getElementById('btn-frame-room'),
    btnClearRoom: document.getElementById('btn-clear-room'),
    zoomSelect: document.getElementById('zoom-select'),

    canvasViewport: document.getElementById('canvas-viewport'),
    canvas: document.getElementById('editor-canvas'),
    neighborLeftWrap: document.getElementById('neighbor-left-wrap'),
    neighborRightWrap: document.getElementById('neighbor-right-wrap'),
    neighborLeftLabel: document.getElementById('neighbor-left-label'),
    neighborRightLabel: document.getElementById('neighbor-right-label'),
    neighborLeft: document.getElementById('neighbor-left'),
    neighborRight: document.getElementById('neighbor-right'),

    warningsBar: document.getElementById('warnings-bar'),
    chkGrid: document.getElementById('chk-grid'),
    chkDarkOverlay: document.getElementById('chk-dark-overlay'),
    chkEffects: document.getElementById('chk-effects'),
    chkBlackout: document.getElementById('chk-blackout'),
    chkAnimate: document.getElementById('chk-animate'),
    chkNeighbors: document.getElementById('chk-neighbors'),
    chkExits: document.getElementById('chk-exits'),
    cursorStatus: document.getElementById('cursor-status'),

    toolsGrid: document.getElementById('tools-grid'),
    paletteContainer: document.getElementById('palette-container'),
    asciiPreview: document.getElementById('ascii-preview'),
    btnCopyRoom: document.getElementById('btn-copy-room'),

    modalExport: document.getElementById('modal-export'),
    exportTextarea: document.getElementById('export-textarea'),
    exportHint: document.getElementById('export-hint'),
    tabExportFile: document.getElementById('tab-export-file'),
    btnCopyExport: document.getElementById('btn-copy-export'),
    btnDownloadExport: document.getElementById('btn-download-export'),

    modalImport: document.getElementById('modal-import'),
    importTextarea: document.getElementById('import-textarea'),
    importError: document.getElementById('import-error'),
    btnConfirmImport: document.getElementById('btn-confirm-import'),

    modalRoomName: document.getElementById('modal-room-name'),
    roomNameTitle: document.getElementById('room-name-title'),
    roomNameInput: document.getElementById('room-name-input'),
    roomNameError: document.getElementById('room-name-error'),
    btnConfirmRoomName: document.getElementById('btn-confirm-room-name'),

    modalHelp: document.getElementById('modal-help'),
    dropOverlay: document.getElementById('drop-overlay'),
    toastRegion: document.getElementById('toast-region')
  };

  const mainCtx = els.canvas.getContext('2d');
  const leftCtx = els.neighborLeft.getContext('2d');
  const rightCtx = els.neighborRight.getContext('2d');
  const paletteCanvases = new Map();

  let animTime = 0;
  let lastFrame = performance.now();
  let thumbDirty = true;

  // ---------- Helpers ----------
  function cloneRows(rows) {
    return rows.slice();
  }

  function currentRoom() {
    return state.maps[state.activeIndex] || null;
  }

  function emptyCharFor(room) {
    return P.isDarkMap(room.rows) ? ' ' : '.';
  }

  function resolvedTileChar(room) {
    return state.activeTile === '__EMPTY__' ? emptyCharFor(room) : state.activeTile;
  }

  function setCell(rows, c, r, ch) {
    if (r < 0 || r >= ROWS || c < 0 || c >= COLS) return false;
    const row = rows[r];
    if (row[c] === ch) return false;
    rows[r] = row.slice(0, c) + ch + row.slice(c + 1);
    return true;
  }

  function getCell(rows, c, r) {
    if (r < 0 || r >= ROWS || c < 0 || c >= COLS) return null;
    return rows[r][c];
  }

  function getHistory(roomId) {
    if (!state.history[roomId]) {
      state.history[roomId] = { undo: [], redo: [] };
    }
    return state.history[roomId];
  }

  function pushUndo(room) {
    const h = getHistory(room.id);
    h.undo.push(cloneRows(room.rows));
    if (h.undo.length > MAX_HISTORY) h.undo.shift();
    h.redo = [];
    updateUndoRedoButtons();
  }

  function updateUndoRedoButtons() {
    const room = currentRoom();
    if (!room) {
      els.btnUndo.disabled = true;
      els.btnRedo.disabled = true;
      return;
    }
    const h = getHistory(room.id);
    els.btnUndo.disabled = h.undo.length === 0;
    els.btnRedo.disabled = h.redo.length === 0;
  }

  function toast(message, isError) {
    const el = document.createElement('div');
    el.className = 'toast' + (isError ? ' error' : '');
    el.textContent = message;
    els.toastRegion.appendChild(el);
    setTimeout(() => {
      el.remove();
    }, 2400);
  }

  function saveState() {
    // Intencionalmente no persiste en localStorage: el editor siempre arranca
    // vacío para obligar a importar la versión más reciente de level.gd.
  }

  function clearAllMaps(showToast) {
    state.maps = [];
    state.activeIndex = -1;
    state.history = {};
    state.importedFileSource = null;
    state.importedFileIsTxt = false;
    state.sourceLabel = 'Sin fichero cargado';
    state.hoverCell = null;
    state.dragState = null;
    fullRefresh();
    if (showToast) toast('Sesión vaciada');
  }

  // ---------- Geometry algorithms ----------
  function lineCells(c0, r0, c1, r1) {
    const pts = [];
    let dx = Math.abs(c1 - c0);
    let dy = Math.abs(r1 - r0);
    const sx = c0 < c1 ? 1 : -1;
    const sy = r0 < r1 ? 1 : -1;
    let err = dx - dy;
    let x = c0;
    let y = r0;
    while (true) {
      pts.push({ c: x, r: y });
      if (x === c1 && y === r1) break;
      const e2 = err * 2;
      if (e2 > -dy) { err -= dy; x += sx; }
      if (e2 < dx) { err += dx; y += sy; }
    }
    return pts;
  }

  function rectCells(c0, r0, c1, r1) {
    const pts = [];
    const minC = Math.min(c0, c1);
    const maxC = Math.max(c0, c1);
    const minR = Math.min(r0, r1);
    const maxR = Math.max(r0, r1);
    for (let r = minR; r <= maxR; r++) {
      for (let c = minC; c <= maxC; c++) {
        pts.push({ c, r });
      }
    }
    return pts;
  }

  function floodFill(rows, startC, startR, newChar) {
    const target = getCell(rows, startC, startR);
    if (target === null || target === newChar) return false;
    const stack = [{ c: startC, r: startR }];
    const visited = new Set();
    let changed = false;
    while (stack.length > 0) {
      const { c, r } = stack.pop();
      const key = `${c},${r}`;
      if (visited.has(key)) continue;
      if (c < 0 || c >= COLS || r < 0 || r >= ROWS) continue;
      if (rows[r][c] !== target) continue;
      visited.add(key);
      if (setCell(rows, c, r, newChar)) changed = true;
      stack.push({ c: c + 1, r }, { c: c - 1, r }, { c, r: r + 1 }, { c, r: r - 1 });
    }
    return changed;
  }

  // ---------- Rendering ----------
  function updateCanvasDisplaySize() {
    let scale;
    if (state.zoom === 'auto') {
      const vpW = els.canvasViewport.clientWidth - 40;
      const vpH = els.canvasViewport.clientHeight - 40;
      const neighborExtra = state.showNeighbors ? (TILE * 2 + 24) : 0;
      const availW = Math.max(SCREEN_WIDTH, vpW - neighborExtra);
      const availH = Math.max(SCREEN_HEIGHT, vpH - 20);
      const fit = Math.min(availW / SCREEN_WIDTH, availH / SCREEN_HEIGHT);
      scale = Math.max(1, Math.min(4, Math.floor(fit * 2) / 2));
    } else {
      scale = parseFloat(state.zoom) || 2;
    }

    const w = Math.round(SCREEN_WIDTH * scale);
    const h = Math.round(SCREEN_HEIGHT * scale);
    els.canvas.style.width = `${w}px`;
    els.canvas.style.height = `${h}px`;

    const nw = Math.round(TILE * scale);
    els.neighborLeft.style.width = `${nw}px`;
    els.neighborLeft.style.height = `${h}px`;
    els.neighborRight.style.width = `${nw}px`;
    els.neighborRight.style.height = `${h}px`;
  }

  function renderMainCanvas() {
    const room = currentRoom();
    if (!room) return;

    const exitInfo = state.showExits
      ? P.getExitInfoForRoom(state.maps, state.activeIndex)
      : null;
    const blackoutActive = state.showBlackout && P.isBlackoutLevel(room.id);

    R.renderRoom(mainCtx, room.rows, {
      time: animTime,
      animate: state.animate,
      showGrid: state.showGrid,
      showDarkOverlay: state.showDarkOverlay,
      showEffects: state.showEffects,
      blackout: blackoutActive,
      showExitMarkers: state.showExits,
      exitInfo
    });

    // Shape preview for line / rect drag
    if (state.dragState && (state.dragState.tool === 'line' || state.dragState.tool === 'rect')) {
      const d = state.dragState;
      const cells = d.tool === 'line'
        ? lineCells(d.startC, d.startR, d.curC, d.curR)
        : rectCells(d.startC, d.startR, d.curC, d.curR);
      mainCtx.save();
      mainCtx.globalAlpha = 0.72;
      for (let i = 0; i < cells.length; i++) {
        const pt = cells[i];
        R.drawSingleTile(mainCtx, d.paintChar, pt.c * TILE, pt.r * TILE, {
          c: pt.c,
          r: pt.r,
          time: animTime,
          animate: false
        });
      }
      mainCtx.restore();
      // Outline
      mainCtx.strokeStyle = 'rgba(242, 201, 76, 0.85)';
      mainCtx.lineWidth = 1;
      for (let i = 0; i < cells.length; i++) {
        const pt = cells[i];
        mainCtx.strokeRect(pt.c * TILE + 0.5, pt.r * TILE + 0.5, TILE - 1, TILE - 1);
      }
    } else if (state.hoverCell && !state.dragState) {
      // Hover ghost tile preview
      const { c, r } = state.hoverCell;
      const px = c * TILE;
      const py = r * TILE;

      if (state.activeTool === 'eraser') {
        mainCtx.fillStyle = 'rgba(192, 74, 92, 0.28)';
        mainCtx.fillRect(px, py, TILE, TILE);
        mainCtx.strokeStyle = '#e07a88';
        mainCtx.lineWidth = 1;
        mainCtx.strokeRect(px + 0.5, py + 0.5, TILE - 1, TILE - 1);
      } else if (state.activeTool === 'pick') {
        mainCtx.strokeStyle = '#f2c94c';
        mainCtx.lineWidth = 2;
        mainCtx.strokeRect(px + 1, py + 1, TILE - 2, TILE - 2);
      } else {
        const ch = resolvedTileChar(room);
        mainCtx.save();
        mainCtx.globalAlpha = 0.55;
        R.drawSingleTile(mainCtx, ch, px, py, { c, r, time: animTime, animate: false });
        mainCtx.restore();
        mainCtx.strokeStyle = 'rgba(242, 201, 76, 0.9)';
        mainCtx.lineWidth = 1;
        mainCtx.strokeRect(px + 0.5, py + 0.5, TILE - 1, TILE - 1);
      }
    }
  }

  function renderNeighbors() {
    els.neighborLeftWrap.style.display = state.showNeighbors ? '' : 'none';
    els.neighborRightWrap.style.display = state.showNeighbors ? '' : 'none';
    if (!state.showNeighbors) return;

    const prev = state.maps[state.activeIndex - 1] || null;
    const next = state.maps[state.activeIndex + 1] || null;

    if (prev) {
      R.renderEdgeStrip(leftCtx, prev.rows, 'right', state.showBlackout && P.isBlackoutLevel(prev.id));
      els.neighborLeftLabel.textContent = prev.id;
      els.neighborLeftWrap.classList.remove('is-empty');
      els.neighborLeftWrap.title = `Ir a ${prev.id} (borde derecho)`;
    } else {
      R.renderEdgeStrip(leftCtx, null, 'right', false);
      els.neighborLeftLabel.textContent = 'inicio';
      els.neighborLeftWrap.classList.add('is-empty');
      els.neighborLeftWrap.title = 'Primera sala';
    }

    if (next) {
      R.renderEdgeStrip(rightCtx, next.rows, 'left', state.showBlackout && P.isBlackoutLevel(next.id));
      els.neighborRightLabel.textContent = next.id;
      els.neighborRightWrap.classList.remove('is-empty');
      els.neighborRightWrap.title = `Ir a ${next.id} (borde izquierdo)`;
    } else {
      R.renderEdgeStrip(rightCtx, null, 'left', false);
      els.neighborRightLabel.textContent = 'FIN';
      els.neighborRightWrap.classList.add('is-empty');
      els.neighborRightWrap.title = 'Última sala (las salidas derechas van al final)';
    }
  }

  function renderRoomList() {
    els.roomCount.textContent = String(state.maps.length);
    if (state.maps.length === 0) {
      els.roomList.innerHTML = '<div class="room-list-empty">Importa <code>level.gd</code> o pulsa <strong>+ Nueva</strong> para empezar.</div>';
      thumbDirty = false;
      return;
    }
    const links = P.deriveLinks(state.maps);
    const frag = document.createDocumentFragment();

    state.maps.forEach((room, idx) => {
      const analysis = P.analyzeRoom(room.rows, idx, state.maps);
      const item = document.createElement('div');
      item.className = 'room-item' + (idx === state.activeIndex ? ' active' : '');
      item.setAttribute('role', 'option');
      item.setAttribute('aria-selected', idx === state.activeIndex ? 'true' : 'false');
      item.draggable = true;
      item.dataset.index = String(idx);

      const thumb = document.createElement('canvas');
      thumb.className = 'room-thumb';
      thumb.width = SCREEN_WIDTH;
      thumb.height = SCREEN_HEIGHT;
      const tctx = thumb.getContext('2d');
      R.renderRoom(tctx, room.rows, {
        showDarkOverlay: state.showDarkOverlay,
        showEffects: state.showEffects,
        blackout: state.showBlackout && analysis.isBlackout,
        showGrid: false,
        animate: false
      });

      const meta = document.createElement('div');
      meta.className = 'room-meta';
      const idEl = document.createElement('div');
      idEl.className = 'room-id';
      idEl.textContent = room.id;
      meta.appendChild(idEl);

      const tags = document.createElement('div');
      tags.className = 'room-tags';
      if (analysis.isBlackout) {
        const tag = document.createElement('span');
        tag.className = 'room-tag blackout';
        tag.textContent = '_dark';
        tag.title = 'Estilo silueta negra';
        tags.appendChild(tag);
      } else if (analysis.isDark) {
        const tag = document.createElement('span');
        tag.className = 'room-tag dark';
        tag.textContent = 'oscura';
        tags.appendChild(tag);
      }
      if (analysis.stats.starts > 0) {
        const tag = document.createElement('span');
        tag.className = 'room-tag';
        tag.textContent = 'S';
        tag.title = 'Contiene inicio del sapo';
        tags.appendChild(tag);
      }
      if (analysis.stats.keys > 0) {
        const tag = document.createElement('span');
        tag.className = 'room-tag';
        tag.textContent = 'K';
        tag.title = 'Contiene llave';
        tags.appendChild(tag);
      }
      if (analysis.stats.axes > 0) {
        const tag = document.createElement('span');
        tag.className = 'room-tag';
        tag.textContent = 'A';
        tag.title = 'Contiene hacha';
        tags.appendChild(tag);
      }
      if (analysis.warnings.length > 0) {
        const tag = document.createElement('span');
        tag.className = 'room-tag warn';
        tag.textContent = '!';
        tag.title = analysis.warnings.join(' · ');
        tags.appendChild(tag);
      }
      meta.appendChild(tags);

      const moves = document.createElement('div');
      moves.className = 'room-move';
      const upBtn = document.createElement('button');
      upBtn.type = 'button';
      upBtn.className = 'move-btn';
      upBtn.textContent = '▲';
      upBtn.title = 'Subir en el orden de MAPS';
      upBtn.disabled = idx === 0;
      upBtn.addEventListener('click', ev => {
        ev.stopPropagation();
        moveRoom(idx, idx - 1);
      });

      const downBtn = document.createElement('button');
      downBtn.type = 'button';
      downBtn.className = 'move-btn';
      downBtn.textContent = '▼';
      downBtn.title = 'Bajar en el orden de MAPS';
      downBtn.disabled = idx === state.maps.length - 1;
      downBtn.addEventListener('click', ev => {
        ev.stopPropagation();
        moveRoom(idx, idx + 1);
      });
      moves.appendChild(upBtn);
      moves.appendChild(downBtn);

      item.appendChild(thumb);
      item.appendChild(meta);
      item.appendChild(moves);

      item.addEventListener('click', () => selectRoom(idx));

      // Drag and drop reordering
      item.addEventListener('dragstart', ev => {
        state.dragRoomIndex = idx;
        ev.dataTransfer.effectAllowed = 'move';
        ev.dataTransfer.setData('text/plain', String(idx));
      });
      item.addEventListener('dragover', ev => {
        if (state.dragRoomIndex === null || state.dragRoomIndex === idx) return;
        ev.preventDefault();
        item.classList.add('drag-over');
      });
      item.addEventListener('dragleave', () => {
        item.classList.remove('drag-over');
      });
      item.addEventListener('drop', ev => {
        ev.preventDefault();
        item.classList.remove('drag-over');
        if (state.dragRoomIndex !== null && state.dragRoomIndex !== idx) {
          moveRoom(state.dragRoomIndex, idx);
        }
        state.dragRoomIndex = null;
      });
      item.addEventListener('dragend', () => {
        state.dragRoomIndex = null;
        els.roomList.querySelectorAll('.drag-over').forEach(el => el.classList.remove('drag-over'));
      });

      frag.appendChild(item);

      // Connector indicator to next room
      if (idx < state.maps.length - 1) {
        const nextRoom = state.maps[idx + 1];
        const linkCount = links.filter(l => l.a === room.id && l.b === nextRoom.id).length;
        const endCount = links.filter(l => l.a === room.id && l.b === '').length;
        const conn = document.createElement('div');
        conn.className = 'room-link-connector ' + (linkCount > 0 && endCount === 0 ? 'linked' : 'unlinked');
        const dot = document.createElement('span');
        dot.className = 'link-dot';
        const txt = document.createElement('span');
        if (linkCount > 0 && endCount === 0) {
          txt.textContent = `${linkCount} ${linkCount === 1 ? 'enlace alineado' : 'enlaces alineados'}`;
        } else if (linkCount > 0 && endCount > 0) {
          txt.textContent = `${linkCount} enlace · ${endCount} salida a FIN`;
        } else {
          txt.textContent = 'Sin enlaces alineados';
        }
        conn.appendChild(dot);
        conn.appendChild(txt);
        frag.appendChild(conn);
      }
    });

    els.roomList.innerHTML = '';
    els.roomList.appendChild(frag);
    thumbDirty = false;
  }

  function renderPalette() {
    const room = currentRoom();
    const isDark = room ? P.isDarkMap(room.rows) : false;

    els.paletteContainer.innerHTML = '';
    paletteCanvases.clear();

    PALETTE_GROUPS.forEach(group => {
      const wrap = document.createElement('div');
      const heading = document.createElement('h3');
      heading.className = 'palette-group-title';
      heading.textContent = group.title;
      wrap.appendChild(heading);

      const grid = document.createElement('div');
      grid.className = 'palette-grid';

      group.items.forEach(item => {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'tile-btn' + (state.activeTile === item.ch ? ' active' : '');
        btn.dataset.tile = item.ch;

        const iconCanvas = document.createElement('canvas');
        iconCanvas.width = TILE;
        iconCanvas.height = TILE;
        const ictx = iconCanvas.getContext('2d');
        const drawChar = item.ch === '__EMPTY__' ? (isDark ? ' ' : '.') : item.ch;
        R.drawSingleTile(ictx, drawChar, 0, 0, { clearBg: true, c: 1, r: 1, time: 0, animate: false });
        paletteCanvases.set(item.ch, iconCanvas);

        const info = document.createElement('div');
        info.className = 'tile-btn-info';

        const nameEl = document.createElement('span');
        nameEl.className = 'tile-btn-name';
        nameEl.textContent = item.name;

        const metaEl = document.createElement('span');
        metaEl.className = 'tile-btn-meta';
        if (item.ch === '__EMPTY__') {
          metaEl.textContent = isDark ? "' ' espacio" : "'.' punto";
        } else {
          metaEl.textContent = `'${item.ch}'`;
        }
        if (item.key) {
          const kbd = document.createElement('kbd');
          kbd.textContent = item.key;
          metaEl.appendChild(kbd);
        }
        if (item.badge) {
          const badge = document.createElement('span');
          badge.className = 'tile-btn-badge';
          badge.textContent = item.badge;
          metaEl.appendChild(badge);
        }

        info.appendChild(nameEl);
        info.appendChild(metaEl);

        btn.appendChild(iconCanvas);
        btn.appendChild(info);

        btn.addEventListener('click', () => {
          selectTile(item.ch);
          if (state.activeTool === 'eraser' || state.activeTool === 'pick') {
            selectTool('brush');
          }
        });

        grid.appendChild(btn);
      });

      wrap.appendChild(grid);
      els.paletteContainer.appendChild(wrap);
    });
  }

  function refreshRoomHeaderAndWarnings() {
    const room = currentRoom();
    const hasRoom = Boolean(room);

    els.sourceBadge.textContent = state.sourceLabel;
    els.emptyState.hidden = hasRoom;
    els.canvasCluster.hidden = !hasRoom;

    els.btnExport.disabled = !hasRoom;
    els.btnClearAll.disabled = !hasRoom;
    els.btnDupRoom.disabled = !hasRoom;
    els.btnRenameRoom.disabled = !hasRoom;
    els.btnDelRoom.disabled = state.maps.length <= 1;
    els.btnToggleDark.disabled = !hasRoom;
    els.btnToggleBlackout.disabled = !hasRoom;
    els.btnFrameRoom.disabled = !hasRoom;
    els.btnClearRoom.disabled = !hasRoom;
    els.btnCopyRoom.disabled = !hasRoom;

    if (!hasRoom) {
      els.activeRoomLabel.textContent = '—';
      els.btnToggleDark.textContent = 'Sala normal';
      els.btnToggleDark.classList.remove('is-dark');
      els.btnToggleBlackout.textContent = '_dark';
      els.btnToggleBlackout.classList.remove('is-blackout');
      els.warningsBar.hidden = true;
      els.asciiPreview.textContent = '// Importa level.gd o crea una sala';
      updateUndoRedoButtons();
      return;
    }

    els.activeRoomLabel.textContent = room.id;

    const analysis = P.analyzeRoom(room.rows, state.activeIndex, state.maps);
    els.btnToggleDark.textContent = analysis.isDark ? 'Sala oscura' : 'Sala normal';
    els.btnToggleDark.classList.toggle('is-dark', analysis.isDark);
    els.btnToggleBlackout.textContent = analysis.isBlackout ? '_dark ✓' : '_dark';
    els.btnToggleBlackout.classList.toggle('is-blackout', analysis.isBlackout);

    if (analysis.warnings.length > 0) {
      els.warningsBar.hidden = false;
      els.warningsBar.innerHTML = '';
      analysis.warnings.forEach(msg => {
        const s = document.createElement('span');
        s.textContent = msg;
        els.warningsBar.appendChild(s);
      });
    } else {
      els.warningsBar.hidden = true;
    }

    els.asciiPreview.textContent = P.formatRoom(room.id, room.rows, '');
    updateUndoRedoButtons();
  }

  function refreshCursorStatus() {
    const room = currentRoom();
    if (!room || !state.hoverCell) {
      els.cursorStatus.innerHTML = '<span>Pos: —</span><span>Tile: —</span>';
      return;
    }
    const { c, r } = state.hoverCell;
    const ch = getCell(room.rows, c, r);
    const label = TILE_LABELS[ch] || `Desconocido ('${ch}')`;
    els.cursorStatus.innerHTML =
      `<span>Pos: col ${c}, fila ${r}</span><span>Tile: '${ch}' ${label}</span>`;
  }

  function fullRefresh() {
    refreshRoomHeaderAndWarnings();
    renderPalette();
    renderRoomList();
    renderNeighbors();
    updateCanvasDisplaySize();
    renderMainCanvas();
    refreshCursorStatus();
  }

  function afterRoomEdit() {
    saveState();
    refreshRoomHeaderAndWarnings();
    renderRoomList();
    renderNeighbors();
    renderMainCanvas();
    refreshCursorStatus();
  }

  // ---------- Selection & Tools ----------
  function selectRoom(index) {
    if (index < 0 || index >= state.maps.length) return;
    state.activeIndex = index;
    saveState();
    refreshRoomHeaderAndWarnings();
    renderPalette();
    renderRoomList();
    renderNeighbors();
    renderMainCanvas();
    refreshCursorStatus();
    const activeItem = els.roomList.querySelector('.room-item.active');
    if (activeItem) activeItem.scrollIntoView({ block: 'nearest' });
  }

  function selectTool(tool) {
    state.activeTool = tool;
    els.toolsGrid.querySelectorAll('.tool-btn').forEach(btn => {
      btn.classList.toggle('active', btn.dataset.tool === tool);
    });
    renderMainCanvas();
  }

  function selectTile(ch) {
    state.activeTile = ch;
    els.paletteContainer.querySelectorAll('.tile-btn').forEach(btn => {
      btn.classList.toggle('active', btn.dataset.tile === ch);
    });
    renderMainCanvas();
  }

  // ---------- Room operations ----------
  function suggestNextRoomId() {
    const used = new Set(state.maps.map(m => m.id));
    let n = 0;
    while (used.has(`p${n}`)) n++;
    return `p${n}`;
  }

  function openRoomNameModal(mode) {
    state.roomNameMode = mode;
    els.roomNameError.hidden = true;
    if (mode === 'rename') {
      const room = currentRoom();
      if (!room) return;
      els.roomNameTitle.textContent = 'Renombrar sala';
      els.roomNameInput.value = room.id;
    } else {
      els.roomNameTitle.textContent = 'Nueva sala';
      els.roomNameInput.value = suggestNextRoomId();
    }
    els.modalRoomName.hidden = false;
    els.roomNameInput.focus();
    els.roomNameInput.select();
  }

  function confirmRoomName() {
    const name = els.roomNameInput.value.trim();
    if (!name) {
      els.roomNameError.textContent = 'Escribe un identificador para la sala.';
      els.roomNameError.hidden = false;
      return;
    }
    const existingIdx = state.maps.findIndex(m => m.id === name);
    if (state.roomNameMode === 'rename') {
      const room = currentRoom();
      if (!room) return;
      if (existingIdx !== -1 && existingIdx !== state.activeIndex) {
        els.roomNameError.textContent = `Ya existe una sala llamada "${name}".`;
        els.roomNameError.hidden = false;
        return;
      }
      const oldId = room.id;
      room.id = name;
      if (oldId !== name && state.history[oldId]) {
        state.history[name] = state.history[oldId];
        delete state.history[oldId];
      }
      closeModal('modal-room-name');
      afterRoomEdit();
      toast(`Sala renombrada a ${name}`);
    } else {
      if (existingIdx !== -1) {
        els.roomNameError.textContent = `Ya existe una sala llamada "${name}".`;
        els.roomNameError.hidden = false;
        return;
      }
      const isDark = currentRoom() ? P.isDarkMap(currentRoom().rows) : false;
      const newRoom = { id: name, rows: P.createEmptyRoom(isDark) };
      state.maps.splice(state.activeIndex + 1, 0, newRoom);
      state.activeIndex = state.activeIndex + 1;
      closeModal('modal-room-name');
      afterRoomEdit();
      renderPalette();
      toast(`Sala ${name} creada`);
    }
  }

  function duplicateCurrentRoom() {
    const room = currentRoom();
    if (!room) return;
    const used = new Set(state.maps.map(m => m.id));
    let candidate = `${room.id}_copia`;
    let n = 2;
    while (used.has(candidate)) {
      candidate = `${room.id}_copia${n++}`;
    }
    state.maps.splice(state.activeIndex + 1, 0, {
      id: candidate,
      rows: cloneRows(room.rows)
    });
    state.activeIndex++;
    afterRoomEdit();
    toast(`Duplicada como ${candidate}`);
  }

  function deleteCurrentRoom() {
    if (state.maps.length <= 1) return;
    const room = currentRoom();
    if (!confirm(`¿Eliminar la sala "${room.id}"?`)) return;
    delete state.history[room.id];
    state.maps.splice(state.activeIndex, 1);
    if (state.activeIndex >= state.maps.length) {
      state.activeIndex = state.maps.length - 1;
    }
    afterRoomEdit();
    renderPalette();
    toast(`Sala ${room.id} eliminada`);
  }

  function moveRoom(fromIdx, toIdx) {
    if (toIdx < 0 || toIdx >= state.maps.length || fromIdx === toIdx) return;
    const [moved] = state.maps.splice(fromIdx, 1);
    state.maps.splice(toIdx, 0, moved);
    if (state.activeIndex === fromIdx) {
      state.activeIndex = toIdx;
    } else if (fromIdx < state.activeIndex && toIdx >= state.activeIndex) {
      state.activeIndex--;
    } else if (fromIdx > state.activeIndex && toIdx <= state.activeIndex) {
      state.activeIndex++;
    }
    afterRoomEdit();
  }

  function toggleDarkMode() {
    const room = currentRoom();
    if (!room) return;
    pushUndo(room);
    const makeDark = !P.isDarkMap(room.rows);
    room.rows = P.setRoomDark(room.rows, makeDark);
    renderPalette();
    afterRoomEdit();
    toast(makeDark ? 'Convertida a sala oscura (espacios)' : 'Convertida a sala normal (puntos)');
  }

  function toggleBlackoutSuffix() {
    const room = currentRoom();
    if (!room) return;
    const oldId = room.id;
    const isNow = P.isBlackoutLevel(oldId);
    const newId = isNow ? oldId.slice(0, -5) : `${oldId}_dark`;
    if (!newId) {
      toast('El identificador no puede quedar vacío', true);
      return;
    }
    const existingIdx = state.maps.findIndex(m => m.id === newId);
    if (existingIdx !== -1 && existingIdx !== state.activeIndex) {
      toast(`Ya existe una sala llamada "${newId}"`, true);
      return;
    }
    room.id = newId;
    if (state.history[oldId]) {
      state.history[newId] = state.history[oldId];
      delete state.history[oldId];
    }
    afterRoomEdit();
    toast(isNow ? `Quitado _dark (${newId})` : `Activado modo _dark (${newId})`);
  }

  function frameRoom() {
    const room = currentRoom();
    if (!room) return;
    pushUndo(room);
    for (let r = 0; r < ROWS; r++) {
      for (let c = 0; c < COLS; c++) {
        const isTop = r === 0;
        const isBottom = r === ROWS - 1;
        const isSide = c === 0 || c === COLS - 1;
        if (isTop || isBottom) {
          setCell(room.rows, c, r, '#');
        } else if (isSide && room.rows[r][c] !== 'H') {
          setCell(room.rows, c, r, '#');
        }
      }
    }
    afterRoomEdit();
    toast('Marco # añadido');
  }

  function clearRoom() {
    const room = currentRoom();
    if (!room) return;
    pushUndo(room);
    const empty = emptyCharFor(room);
    for (let r = 0; r < ROWS; r++) {
      room.rows[r] = empty.repeat(COLS);
    }
    afterRoomEdit();
    toast('Sala vaciada');
  }

  function undo() {
    const room = currentRoom();
    if (!room) return;
    const h = getHistory(room.id);
    if (h.undo.length === 0) return;
    h.redo.push(cloneRows(room.rows));
    room.rows = h.undo.pop();
    renderPalette();
    afterRoomEdit();
  }

  function redo() {
    const room = currentRoom();
    if (!room) return;
    const h = getHistory(room.id);
    if (h.redo.length === 0) return;
    h.undo.push(cloneRows(room.rows));
    room.rows = h.redo.pop();
    renderPalette();
    afterRoomEdit();
  }

  // ---------- Pointer / Mouse Drawing ----------
  function pointerToCell(ev) {
    const rect = els.canvas.getBoundingClientRect();
    const x = (ev.clientX - rect.left) * (SCREEN_WIDTH / rect.width);
    const y = (ev.clientY - rect.top) * (SCREEN_HEIGHT / rect.height);
    const c = Math.floor(x / TILE);
    const r = Math.floor(y / TILE);
    if (c < 0 || c >= COLS || r < 0 || r >= ROWS) return null;
    return { c, r };
  }

  function pickTileAt(c, r) {
    const room = currentRoom();
    if (!room) return;
    const ch = getCell(room.rows, c, r);
    if (ch === null) return;
    if (ch === '.' || ch === ' ') {
      selectTile('__EMPTY__');
    } else {
      selectTile(ch);
    }
    selectTool('brush');
    toast(`Tile copiado: '${ch}' ${TILE_LABELS[ch] || ''}`);
  }

  function onCanvasPointerDown(ev) {
    const room = currentRoom();
    if (!room) return;
    const cell = pointerToCell(ev);
    if (!cell) return;

    els.canvas.focus();

    // Middle click or Alt+click => eyedropper
    if (ev.button === 1 || ev.altKey || (ev.button === 0 && state.activeTool === 'pick')) {
      ev.preventDefault();
      pickTileAt(cell.c, cell.r);
      return;
    }

    const isEraseButton = ev.button === 2;
    const tool = isEraseButton ? 'eraser' : state.activeTool;
    const paintChar = (isEraseButton || tool === 'eraser')
      ? emptyCharFor(room)
      : resolvedTileChar(room);

    if (tool === 'fill') {
      ev.preventDefault();
      pushUndo(room);
      const changed = floodFill(room.rows, cell.c, cell.r, paintChar);
      if (changed) afterRoomEdit();
      else {
        // Pop unused snapshot
        getHistory(room.id).undo.pop();
        updateUndoRedoButtons();
      }
      return;
    }

    ev.preventDefault();
    els.canvas.setPointerCapture(ev.pointerId);

    const beforeRows = cloneRows(room.rows);
    state.dragState = {
      pointerId: ev.pointerId,
      tool,
      paintChar,
      startC: cell.c,
      startR: cell.r,
      curC: cell.c,
      curR: cell.r,
      lockAxis: null,
      beforeRows,
      changed: false
    };

    if (tool === 'brush' || tool === 'eraser') {
      if (setCell(room.rows, cell.c, cell.r, paintChar)) {
        state.dragState.changed = true;
        refreshRoomHeaderAndWarnings();
        renderMainCanvas();
      }
    } else {
      renderMainCanvas();
    }
  }

  function onCanvasPointerMove(ev) {
    const cell = pointerToCell(ev);
    state.hoverCell = cell;
    refreshCursorStatus();

    const room = currentRoom();
    const d = state.dragState;
    if (!d || !room || ev.pointerId !== d.pointerId) {
      renderMainCanvas();
      return;
    }

    if (!cell) {
      renderMainCanvas();
      return;
    }

    let targetC = cell.c;
    let targetR = cell.r;

    if (d.tool === 'brush' || d.tool === 'eraser') {
      if (ev.shiftKey) {
        if (!d.lockAxis && (targetC !== d.startC || targetR !== d.startR)) {
          d.lockAxis = Math.abs(targetC - d.startC) >= Math.abs(targetR - d.startR) ? 'h' : 'v';
        }
        if (d.lockAxis === 'h') targetR = d.startR;
        else if (d.lockAxis === 'v') targetC = d.startC;
      } else {
        d.lockAxis = null;
      }
      const pts = lineCells(d.curC, d.curR, targetC, targetR);
      let any = false;
      for (let i = 0; i < pts.length; i++) {
        if (setCell(room.rows, pts[i].c, pts[i].r, d.paintChar)) any = true;
      }
      d.curC = targetC;
      d.curR = targetR;
      if (any) {
        d.changed = true;
        refreshRoomHeaderAndWarnings();
      }
    } else {
      d.curC = targetC;
      d.curR = targetR;
    }

    renderMainCanvas();
  }

  function onCanvasPointerUp(ev) {
    const d = state.dragState;
    const room = currentRoom();
    if (!d || ev.pointerId !== d.pointerId) return;

    state.dragState = null;
    if (els.canvas.hasPointerCapture(ev.pointerId)) {
      els.canvas.releasePointerCapture(ev.pointerId);
    }

    if (!room) return;

    if (d.tool === 'line' || d.tool === 'rect') {
      const pts = d.tool === 'line'
        ? lineCells(d.startC, d.startR, d.curC, d.curR)
        : rectCells(d.startC, d.startR, d.curC, d.curR);
      let any = false;
      for (let i = 0; i < pts.length; i++) {
        if (setCell(room.rows, pts[i].c, pts[i].r, d.paintChar)) any = true;
      }
      if (any) {
        const h = getHistory(room.id);
        h.undo.push(d.beforeRows);
        if (h.undo.length > MAX_HISTORY) h.undo.shift();
        h.redo = [];
        afterRoomEdit();
        return;
      }
    } else if (d.changed) {
      const h = getHistory(room.id);
      h.undo.push(d.beforeRows);
      if (h.undo.length > MAX_HISTORY) h.undo.shift();
      h.redo = [];
      afterRoomEdit();
      return;
    }

    renderMainCanvas();
  }

  // ---------- Import / Export ----------
  function closeModal(id) {
    const el = document.getElementById(id);
    if (el) el.hidden = true;
  }

  function openExportModal() {
    els.tabExportFile.hidden = !state.importedFileSource;
    if (state.exportTab === 'file' && !state.importedFileSource) {
      state.exportTab = 'all';
    }
    updateExportContent();
    els.modalExport.hidden = false;
    els.exportTextarea.focus();
  }

  function updateExportContent() {
    const room = currentRoom();
    document.querySelectorAll('[data-export-tab]').forEach(btn => {
      btn.classList.toggle('active', btn.dataset.exportTab === state.exportTab);
    });

    if (state.exportTab === 'room' && room) {
      if (state.importedFileIsTxt) {
        els.exportTextarea.value = P.formatRoomTxt(room.id, room.rows);
        els.exportHint.innerHTML =
          `Copia este bloque y sustituye la sección <code>[${room.id}]</code> en <code>maps.txt</code>.`;
      } else {
        els.exportTextarea.value = P.formatRoom(room.id, room.rows, '\t');
        els.exportHint.innerHTML =
          `Copia este bloque y sustituye la entrada <code>"${room.id}"</code> dentro de <code>const MAPS</code> en <code>scripts/level.gd</code>.`;
      }
    } else if (state.exportTab === 'file' && state.importedFileSource) {
      try {
        if (state.importedFileIsTxt) {
          els.exportTextarea.value = P.patchMapsTxt(state.importedFileSource, state.maps);
          els.exportHint.innerHTML =
            'Copia completa de tu <code>maps.txt</code> importado con las salas actualizadas.';
        } else {
          els.exportTextarea.value = P.patchLevelGd(state.importedFileSource, state.maps);
          els.exportHint.innerHTML =
            'Copia completa de tu <code>level.gd</code> importado con solo <code>const MAPS</code> actualizado.';
        }
      } catch (err) {
        els.exportTextarea.value = state.importedFileIsTxt ? P.formatMapsTxt(state.maps) : P.formatMapsBlock(state.maps);
        els.exportHint.textContent = err.message;
      }
    } else if (state.importedFileIsTxt) {
      els.exportTextarea.value = P.formatMapsTxt(state.maps);
      els.exportHint.innerHTML =
        'Copia este <code>maps.txt</code> completo o descárgalo como <code>maps.txt</code>.';
    } else {
      els.exportTextarea.value = P.formatMapsBlock(state.maps);
      els.exportHint.innerHTML =
        'Copia este bloque y sustituye <code>const MAPS := { ... }</code> en <code>scripts/level.gd</code>.';
    }
  }

  async function copyText(text, successMsg) {
    try {
      await navigator.clipboard.writeText(text);
      toast(successMsg);
    } catch (_) {
      const ta = document.createElement('textarea');
      ta.value = text;
      ta.style.position = 'fixed';
      ta.style.left = '-9999px';
      document.body.appendChild(ta);
      ta.select();
      try {
        document.execCommand('copy');
        toast(successMsg);
      } catch (__) {
        toast('No se pudo copiar automáticamente', true);
      }
      ta.remove();
    }
  }

  function downloadText(filename, content) {
    const blob = new Blob([content], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    URL.revokeObjectURL(url);
    toast(`Descargado ${filename}`);
  }

  function importSource(text, label) {
    const result = P.parseMapsSource(text);
    // If user pasted a single room entry and we already have rooms, merge/append or replace
    if (!result.fullFile && !result.txtFile && result.maps.length === 1 && !/const\s+MAPS/.test(text)) {
      const incoming = result.maps[0];
      const existingIdx = state.maps.findIndex(m => m.id === incoming.id);
      if (existingIdx !== -1) {
        pushUndo(state.maps[existingIdx]);
        state.maps[existingIdx].rows = incoming.rows;
        state.activeIndex = existingIdx;
        toast(`Sala ${incoming.id} actualizada`);
      } else {
        state.maps.push(incoming);
        state.activeIndex = state.maps.length - 1;
        toast(`Sala ${incoming.id} añadida`);
      }
    } else {
      state.maps = result.maps;
      state.activeIndex = 0;
      state.history = {};
      if (result.rawSource) {
        state.importedFileSource = result.rawSource;
        state.importedFileIsTxt = Boolean(result.txtFile);
      } else {
        state.importedFileIsTxt = false;
      }
      state.sourceLabel = label || (result.txtFile ? 'Importado de maps.txt' : (result.fullFile ? 'Importado de level.gd' : 'Código importado'));
      toast(`${result.maps.length} salas importadas`);
    }
    saveState();
    fullRefresh();
  }

  function handleImportFile(file) {
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      try {
        importSource(String(reader.result || ''), `Fichero: ${file.name}`);
      } catch (err) {
        toast(err.message, true);
      }
    };
    reader.readAsText(file, 'UTF-8');
  }

  // ---------- Keyboard shortcuts ----------
  function onKeyDown(ev) {
    const tag = (ev.target && ev.target.tagName) || '';
    const inField = tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT';

    if (ev.key === 'Escape') {
      ['modal-export', 'modal-import', 'modal-room-name', 'modal-help'].forEach(closeModal);
      return;
    }

    if (inField) return;

    const ctrl = ev.ctrlKey || ev.metaKey;
    if (ctrl && ev.key.toLowerCase() === 'z') {
      ev.preventDefault();
      if (ev.shiftKey) redo();
      else undo();
      return;
    }
    if (ctrl && ev.key.toLowerCase() === 'y') {
      ev.preventDefault();
      redo();
      return;
    }
    if (ctrl && ev.key.toLowerCase() === 'e') {
      ev.preventDefault();
      if (state.maps.length > 0) openExportModal();
      return;
    }

    if (ev.key === 'PageUp') {
      ev.preventDefault();
      selectRoom(state.activeIndex - 1);
      return;
    }
    if (ev.key === 'PageDown') {
      ev.preventDefault();
      selectRoom(state.activeIndex + 1);
      return;
    }
    if (ev.key === '?') {
      els.modalHelp.hidden = false;
      return;
    }

    const lower = ev.key.toLowerCase();
    const toolMap = { p: 'brush', e: 'eraser', l: 'line', r: 'rect', g: 'fill', i: 'pick' };
    if (toolMap[lower]) {
      selectTool(toolMap[lower]);
      return;
    }

    // Number keys select quick palette tiles
    const keyToTile = {
      '1': '#', '2': '=', '3': '-', '4': 'T', '5': 'H',
      '6': 'S', '7': 'o', '8': '~', '9': 'O', '0': '__EMPTY__'
    };
    if (keyToTile[ev.key]) {
      selectTile(keyToTile[ev.key]);
      if (state.activeTool === 'eraser' || state.activeTool === 'pick') {
        selectTool('brush');
      }
    }
  }

  // ---------- Event wiring ----------
  function bindEvents() {
    // Topbar
    els.btnImportFile.addEventListener('click', () => els.importFileInput.click());
    els.importFileInput.addEventListener('change', () => {
      if (els.importFileInput.files[0]) {
        handleImportFile(els.importFileInput.files[0]);
      }
      els.importFileInput.value = '';
    });
    els.btnImportPaste.addEventListener('click', () => {
      els.importError.hidden = true;
      els.importTextarea.value = '';
      els.modalImport.hidden = false;
      els.importTextarea.focus();
    });
    els.btnConfirmImport.addEventListener('click', () => {
      try {
        importSource(els.importTextarea.value, 'Código pegado');
        closeModal('modal-import');
      } catch (err) {
        els.importError.textContent = err.message;
        els.importError.hidden = false;
      }
    });
    els.btnClearAll.addEventListener('click', () => {
      if (state.maps.length === 0) return;
      if (confirm('¿Cerrar todas las salas cargadas? Asegúrate de haber exportado tus cambios si quieres conservarlos.')) {
        clearAllMaps(true);
      }
    });
    els.btnEmptyImport.addEventListener('click', () => els.importFileInput.click());
    els.btnEmptyPaste.addEventListener('click', () => {
      els.importError.hidden = true;
      els.importTextarea.value = '';
      els.modalImport.hidden = false;
      els.importTextarea.focus();
    });
    els.btnEmptyNew.addEventListener('click', () => openRoomNameModal('new'));
    els.btnHelp.addEventListener('click', () => {
      els.modalHelp.hidden = false;
    });
    els.btnExport.addEventListener('click', openExportModal);

    // Room buttons
    els.btnAddRoom.addEventListener('click', () => openRoomNameModal('new'));
    els.btnDupRoom.addEventListener('click', duplicateCurrentRoom);
    els.btnRenameRoom.addEventListener('click', () => openRoomNameModal('rename'));
    els.btnDelRoom.addEventListener('click', deleteCurrentRoom);
    els.btnConfirmRoomName.addEventListener('click', confirmRoomName);
    els.roomNameInput.addEventListener('keydown', ev => {
      if (ev.key === 'Enter') confirmRoomName();
    });

    // Stage toolbar
    els.btnToggleDark.addEventListener('click', toggleDarkMode);
    els.btnToggleBlackout.addEventListener('click', toggleBlackoutSuffix);
    els.btnUndo.addEventListener('click', undo);
    els.btnRedo.addEventListener('click', redo);
    els.btnFrameRoom.addEventListener('click', frameRoom);
    els.btnClearRoom.addEventListener('click', clearRoom);
    els.zoomSelect.addEventListener('change', () => {
      state.zoom = els.zoomSelect.value;
      updateCanvasDisplaySize();
    });

    // Neighbor strip click navigation
    els.neighborLeftWrap.addEventListener('click', () => {
      if (state.activeIndex > 0) selectRoom(state.activeIndex - 1);
    });
    els.neighborRightWrap.addEventListener('click', () => {
      if (state.activeIndex < state.maps.length - 1) selectRoom(state.activeIndex + 1);
    });

    // View toggles
    els.chkGrid.addEventListener('change', () => {
      state.showGrid = els.chkGrid.checked;
      renderMainCanvas();
    });
    els.chkDarkOverlay.addEventListener('change', () => {
      state.showDarkOverlay = els.chkDarkOverlay.checked;
      renderMainCanvas();
      renderRoomList();
    });
    els.chkEffects.addEventListener('change', () => {
      state.showEffects = els.chkEffects.checked;
      renderMainCanvas();
      renderRoomList();
    });
    els.chkBlackout.addEventListener('change', () => {
      state.showBlackout = els.chkBlackout.checked;
      renderMainCanvas();
      renderRoomList();
      renderNeighbors();
    });
    els.chkAnimate.checked = state.animate;
    els.chkAnimate.addEventListener('change', () => {
      state.animate = els.chkAnimate.checked;
      renderMainCanvas();
    });
    els.chkNeighbors.addEventListener('change', () => {
      state.showNeighbors = els.chkNeighbors.checked;
      renderNeighbors();
      updateCanvasDisplaySize();
    });
    els.chkExits.addEventListener('change', () => {
      state.showExits = els.chkExits.checked;
      renderMainCanvas();
    });

    // Tool buttons
    els.toolsGrid.querySelectorAll('.tool-btn').forEach(btn => {
      btn.addEventListener('click', () => selectTool(btn.dataset.tool));
    });

    // Copy current room button
    els.btnCopyRoom.addEventListener('click', () => {
      const room = currentRoom();
      if (!room) return;
      copyText(P.formatRoom(room.id, room.rows, '\t'), `Sala ${room.id} copiada`);
    });

    // Export modal controls
    document.querySelectorAll('[data-export-tab]').forEach(btn => {
      btn.addEventListener('click', () => {
        state.exportTab = btn.dataset.exportTab;
        updateExportContent();
      });
    });
    els.btnCopyExport.addEventListener('click', () => {
      copyText(els.exportTextarea.value, 'Código copiado al portapapeles');
    });
    els.btnDownloadExport.addEventListener('click', () => {
      const room = currentRoom();
      if (state.exportTab === 'room' && room) {
        downloadText(`${room.id}.txt`, els.exportTextarea.value);
      } else if (state.exportTab === 'file') {
        downloadText(state.importedFileIsTxt ? 'maps.txt' : 'level.gd', els.exportTextarea.value);
      } else {
        downloadText(state.importedFileIsTxt ? 'maps.txt' : 'maps_export.gd', els.exportTextarea.value);
      }
    });

    // Modal close buttons & backdrop click
    document.querySelectorAll('[data-close-modal]').forEach(btn => {
      btn.addEventListener('click', () => closeModal(btn.dataset.closeModal));
    });
    document.querySelectorAll('.modal-backdrop').forEach(backdrop => {
      backdrop.addEventListener('click', ev => {
        if (ev.target === backdrop) backdrop.hidden = true;
      });
    });

    // Canvas pointer events
    els.canvas.addEventListener('contextmenu', ev => ev.preventDefault());
    els.canvas.addEventListener('pointerdown', onCanvasPointerDown);
    els.canvas.addEventListener('pointermove', onCanvasPointerMove);
    els.canvas.addEventListener('pointerup', onCanvasPointerUp);
    els.canvas.addEventListener('pointercancel', onCanvasPointerUp);
    els.canvas.addEventListener('pointerleave', () => {
      if (!state.dragState) {
        state.hoverCell = null;
        refreshCursorStatus();
        renderMainCanvas();
      }
    });

    // Drag & drop level.gd file anywhere onto window
    let dragDepth = 0;
    window.addEventListener('dragenter', ev => {
      if (ev.dataTransfer && Array.from(ev.dataTransfer.types).includes('Files')) {
        ev.preventDefault();
        dragDepth++;
        els.dropOverlay.hidden = false;
      }
    });
    window.addEventListener('dragover', ev => {
      if (ev.dataTransfer && Array.from(ev.dataTransfer.types).includes('Files')) {
        ev.preventDefault();
      }
    });
    window.addEventListener('dragleave', () => {
      if (dragDepth > 0) dragDepth--;
      if (dragDepth === 0) els.dropOverlay.hidden = true;
    });
    window.addEventListener('drop', ev => {
      if (ev.dataTransfer && ev.dataTransfer.files && ev.dataTransfer.files.length > 0) {
        ev.preventDefault();
        dragDepth = 0;
        els.dropOverlay.hidden = true;
        handleImportFile(ev.dataTransfer.files[0]);
      }
    });

    window.addEventListener('keydown', onKeyDown);
    window.addEventListener('resize', updateCanvasDisplaySize);
  }

  function tick(now) {
    const dt = Math.min(0.05, (now - lastFrame) / 1000);
    lastFrame = now;
    if (state.animate) {
      animTime += dt;
      renderMainCanvas();
    } else if (thumbDirty) {
      renderRoomList();
    }
    requestAnimationFrame(tick);
  }

  // ---------- Init ----------
  function init() {
    // Draw frog icon in topbar
    const bctx = els.brandIcon.getContext('2d');
    bctx.imageSmoothingEnabled = false;
    R.drawSingleTile(bctx, 'S', 0, 0, { clearBg: false, time: 0, animate: false });

    bindEvents();
    clearAllMaps(false);
    requestAnimationFrame(tick);
  }

  init();
})();
