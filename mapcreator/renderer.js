/*
 * Procedural 1:1 renderer for Frog Dungeon Escape.
 * Ports every _draw() routine from scripts/*.gd to HTML5 Canvas
 * at native 24x24 px per tile (384x216 full screen), including:
 * - tile_art.gd (chunky stepped spikes, candle 'i', blackout silhouettes)
 * - parallax_backdrop.gd (arches, pillars, drifting dust motes)
 * - waterfall_layer.gd + terrain_foreground.gd (scrolling lanes, silhouettes, foreground #/=)
 * - firefly.gd ('l')
 * - lighting_layer.gd (dark overlay cutouts + additive warm/cool concentric light zones)
 * - glow_halo.gd (axe, key, bubble, fireball halos)
 * - blackout_style.gd (_dark silhouette mode)
 * - rock.gd even/odd rock variants
 * - frog_art.gd dark room brighter palette
 */
(function (global) {
  'use strict';

  const TILE = 24;
  const COLS = 16;
  const ROWS = 9;
  const SCREEN_WIDTH = COLS * TILE;   // 384
  const SCREEN_HEIGHT = ROWS * TILE;  // 216
  const DARK_OVERLAY_ALPHA = 0.80;

  const BG_COLOR = '#0a0d16';
  const BLACK = '#000000';

  // scripts/tile_art.gd spike constants (Lote 11 chunky pixel art)
  const SPIKE_BODY_COLOR = '#b84758';
  const SPIKE_SHADOW_COLOR = '#843245';
  const SPIKE_BASE_COLOR = '#262b3b';
  const SPIKE_BASE_EDGE = '#3a4058';
  const SPIKE_STEPS = [[2, 2], [4, 2], [4, 2], [6, 2], [6, 2], [6, 2]];

  const FERN = {
    DARK: '#173f22',
    MID: '#2f8a3c',
    LIGHT: '#54b95a',
    HIGHLIGHT: '#8fe07f'
  };

  const LOCK = {
    IRON: '#2b3247',
    IRON_LIGHT: '#4a5470',
    GOLD: '#f2c94c',
    GOLD_DARK: '#9a7a22',
    SHADOW: '#12151f'
  };

  const ICONS = {
    GOLD: '#f2c94c',
    GOLD_LIGHT: '#ffe9a3',
    GOLD_SHADE: '#c79a2e',
    HOLE: '#14121a'
  };

  const FROG = {
    BODY: '#4faa52',
    BODY_DARK: '#2f7134',
    BELLY: '#8fd36a',
    BELLY_PUFF: '#b6ee8c'
  };

  const FROG_DARK_ROOM = {
    BODY: '#6fd473',
    BODY_DARK: '#3f9748',
    BELLY: '#b3ef8b',
    BELLY_PUFF: '#d4fab4'
  };

  const ROCK_ODD = {
    BASE: '#6a6f80',
    TOP: '#9299ad',
    SHADOW: '#444958',
    MARK: '#4f5464'
  };

  const ROCK_EVEN = {
    BASE: '#74717f',
    TOP: '#a29dac',
    SHADOW: '#4b4756',
    MARK: '#57515f',
    CRACK: '#3c3846'
  };

  const BAT_PALETTE = {
    red: { body: '#b23a48', dark: '#5e1f2a', wingTip: '#e0606f' },
    purpleOdd: { body: '#7b4bb2', dark: '#43276b', wingTip: '#a678d8' },
    purpleEven: { body: '#5a2aa8', dark: '#2f175f', wingTip: '#8a5ce6' }
  };

  // scripts/waterfall_layer.gd
  const WATERFALL_SILHOUETTE_COLOR = '#06172f';
  const WATERFALL_LANES = [
    [2.0, 3.0, 112.0, 40.0, 14.0, 0.0, 0.50],
    [7.5, 2.0, 138.0, 34.0, 11.0, 9.0, 0.40],
    [12.0, 4.0, 96.0, 48.0, 18.0, 21.0, 0.44],
    [18.5, 2.0, 124.0, 38.0, 12.0, 5.0, 0.46]
  ];

  // scripts/lighting_layer.gd
  const CANDLE_ZONES = [
    { r: 36, rgb: '255, 128, 41', a: 0.07 },
    { r: 24, rgb: '255, 148, 56', a: 0.11 },
    { r: 12, rgb: '255, 173, 82', a: 0.20 }
  ];
  const FIREFLY_ZONES = [
    { r: 12, rgb: '199, 235, 255', a: 0.08 },
    { r: 8, rgb: '219, 245, 255', a: 0.12 },
    { r: 4, rgb: '242, 252, 255', a: 0.22 }
  ];

  // Reusable offscreen canvas for dark overlay shader mask
  const overlayCanvas = document.createElement('canvas');
  overlayCanvas.width = SCREEN_WIDTH;
  overlayCanvas.height = SCREEN_HEIGHT;
  const overlayCtx = overlayCanvas.getContext('2d');

  // Reusable offscreen canvas for waterfall entity silhouette tinting
  const silCanvas = document.createElement('canvas');
  silCanvas.width = SCREEN_WIDTH;
  silCanvas.height = SCREEN_HEIGHT;
  const silCtx = silCanvas.getContext('2d');

  function rect(ctx, x, y, w, h, color) {
    ctx.fillStyle = color;
    ctx.fillRect(Math.floor(x), Math.floor(y), Math.round(w), Math.round(h));
  }

  function rectFloat(ctx, x, y, w, h, color) {
    ctx.fillStyle = color;
    ctx.fillRect(x, y, w, h);
  }

  function poly(ctx, pts, color) {
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.moveTo(pts[0][0], pts[0][1]);
    for (let i = 1; i < pts.length; i++) {
      ctx.lineTo(pts[i][0], pts[i][1]);
    }
    ctx.closePath();
    ctx.fill();
  }

  function blockBaseColor(c, r) {
    const variant = ((c * 7 + r * 13) % 3 + 3) % 3;
    return variant === 0 ? '#3a4054' : (variant === 1 ? '#343a4c' : '#3f465c');
  }

  // scripts/glow_halo.gd :: _draw
  function drawGlowHalo(ctx, cx, cy, radius, rgb, time, pulseSpeed, pulseAmount, phase, intensity) {
    const pulse = Math.max(0, 1 + Math.sin(time * pulseSpeed + (phase || 0)) * pulseAmount);
    const strength = pulse * (intensity !== undefined ? intensity : 1);
    const ratios = [1.0, 0.66, 0.36];
    const alphas = [0.10, 0.14, 0.20];
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';
    for (let i = 0; i < ratios.length; i++) {
      const zr = radius * ratios[i];
      const za = Math.min(1, alphas[i] * strength);
      ctx.beginPath();
      ctx.arc(cx, cy, zr, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(${rgb}, ${za.toFixed(3)})`;
      ctx.fill();
    }
    ctx.restore();
  }

  // scripts/parallax_backdrop.gd :: _draw
  function drawParallaxBackdrop(ctx, isDark, blackout, time) {
    rect(ctx, 0, 0, SCREEN_WIDTH, SCREEN_HEIGHT, BG_COLOR);
    if (blackout) return;

    // Far arches
    for (let i = -1; i < 6; i++) {
      const x = i * 96;
      rect(ctx, x, 0, 18, SCREEN_HEIGHT, '#0d1320');
      rect(ctx, x - 10, 0, 38, 10, '#0d1320');
      rect(ctx, x - 5, 10, 28, 6, '#0d1320');
      rect(ctx, x + 18, 16, 3, SCREEN_HEIGHT - 16, '#0c111c');
    }

    // Near pillars
    for (let i = -1; i < 4; i++) {
      const x = 36 + i * 144;
      rect(ctx, x, 0, 10, SCREEN_HEIGHT, '#101827');
      rect(ctx, x - 3, 0, 16, 8, '#101827');
      rect(ctx, x - 3, SCREEN_HEIGHT - 14, 16, 14, '#101827');
      for (let row = 24; row < 200; row += 24) {
        rect(ctx, x, row, 10, 1, '#0c131f');
      }
    }

    // Drifting dust motes (24 specks)
    const baseAlpha = isDark ? 0.62 : 0.28;
    for (let i = 0; i < 24; i++) {
      const speed = 3.0 + (i % 5) * 1.1;
      const seedX = (i * 97.0 + 31.0) % SCREEN_WIDTH;
      const seedY = (i * 53.0 + 17.0) % SCREEN_HEIGHT;
      const y = ((seedY - time * speed) % SCREEN_HEIGHT + SCREEN_HEIGHT) % SCREEN_HEIGHT;
      const x = seedX + Math.sin(time * (0.4 + (i % 3) * 0.13) + i) * 6.0;
      const twinkle = 0.65 + 0.35 * Math.sin(time * (1.4 + (i % 4) * 0.3) + i * 1.7);
      const size = i % 4 === 0 ? 3 : 2;
      const px = Math.round(x);
      const py = Math.round(y);
      const alpha = Math.min(1, baseAlpha * twinkle);
      ctx.fillStyle = `rgba(201, 220, 255, ${(alpha * 0.24).toFixed(3)})`;
      ctx.fillRect(px - 1, py - 1, size + 2, size + 2);
      ctx.fillStyle = `rgba(201, 220, 255, ${alpha.toFixed(3)})`;
      ctx.fillRect(px, py, size, size);
    }
  }

  // scripts/tile_art.gd :: draw_block
  function drawBlock(ctx, x, y, c, r, blackout) {
    if (blackout) {
      rect(ctx, x, y, TILE, TILE, BLACK);
      return;
    }
    const base = blockBaseColor(c, r);
    rect(ctx, x, y, TILE, TILE, base);
    rect(ctx, x, y, TILE, 3, '#5b6480');
    rect(ctx, x, y + TILE - 3, TILE, 3, '#222736');
    rect(ctx, x, y + 11, TILE, 2, '#2a2f3f');
    rect(ctx, x + 8, y, 2, 11, '#2a2f3f');
    rect(ctx, x + 16, y + 13, 2, 11, '#2a2f3f');
  }

  // scripts/tile_art.gd :: draw_platform
  function drawPlatformPlank(ctx, x, y, blackout) {
    if (blackout) {
      rect(ctx, x, y, TILE, 11, BLACK);
      return;
    }
    rect(ctx, x, y, TILE, 7, '#c58b4a');
    rect(ctx, x, y, TILE, 2, '#e3b06a');
    rect(ctx, x, y + 7, TILE, 4, '#6b4326');
    rect(ctx, x + 11, y, 2, 7, '#9a6735');
  }

  // scripts/tile_art.gd :: draw_pit (new Lote 11 stepped pixel-art spikes)
  function drawFloorSpike(ctx, x, y, blackout) {
    rect(ctx, x, y + 20, TILE, 4, blackout ? BLACK : SPIKE_BASE_COLOR);
    if (!blackout) {
      rect(ctx, x, y + 20, TILE, 2, SPIKE_BASE_EDGE);
    }
    const body = blackout ? BLACK : SPIKE_BODY_COLOR;
    const shadow = blackout ? BLACK : SPIKE_SHADOW_COLOR;
    for (let i = 0; i < 3; i++) {
      const cx = x + 6 + i * 6;
      let sy = y + 8;
      for (let s = 0; s < SPIKE_STEPS.length; s++) {
        const [w, h] = SPIKE_STEPS[s];
        const sx = cx - w * 0.5;
        rect(ctx, sx, sy, w, h, body);
        rect(ctx, sx + w * 0.5, sy, w * 0.5, h, shadow);
        sy += h;
      }
    }
  }

  // scripts/tile_art.gd :: draw_ceiling_pit
  function drawCeilingSpike(ctx, x, y, blackout) {
    rect(ctx, x, y, TILE, 4, blackout ? BLACK : SPIKE_BASE_COLOR);
    if (!blackout) {
      rect(ctx, x, y + 2, TILE, 2, SPIKE_BASE_EDGE);
    }
    const body = blackout ? BLACK : SPIKE_BODY_COLOR;
    const shadow = blackout ? BLACK : SPIKE_SHADOW_COLOR;
    for (let i = 0; i < 3; i++) {
      const cx = x + 6 + i * 6;
      let sy = y + 16;
      for (let s = 0; s < SPIKE_STEPS.length; s++) {
        const [w, h] = SPIKE_STEPS[s];
        sy -= h;
        const sx = cx - w * 0.5;
        rect(ctx, sx, sy, w, h, body);
        rect(ctx, sx + w * 0.5, sy, w * 0.5, h, shadow);
      }
    }
  }

  // scripts/tile_art.gd :: draw_door
  function drawDoor(ctx, x, y, sideHint, blackout) {
    if (blackout) {
      rect(ctx, x, y, TILE, TILE, BLACK);
      return;
    }
    rect(ctx, x, y, TILE, TILE, '#171b28');
    rect(ctx, x, y, 3, TILE, '#f2c94c');
    rect(ctx, x + 3, y, 2, TILE, '#7a6420');
    if (sideHint === 'right') {
      ctx.fillStyle = 'rgba(242, 201, 76, 0.08)';
      ctx.fillRect(x + 5, y, TILE - 5, TILE);
    }
  }

  // scripts/tile_art.gd :: draw_candle ('i')
  function drawCandle(ctx, x, y, blackout, time, animate) {
    if (blackout) {
      // Hidden in level.gd for _dark maps (shown only as faint silhouette in palette/preview)
      return;
    }
    rect(ctx, x + 6, y + 21, 12, 2, '#241f2e');
    rect(ctx, x + 8, y + 19, 8, 2, '#8a6a2f');
    rect(ctx, x + 8, y + 19, 8, 1, '#d9aa4a');
    rect(ctx, x + 11, y + 14, 2, 5, '#b88a3a');
    rect(ctx, x + 8, y + 13, 8, 2, '#d9aa4a');
    rect(ctx, x + 8, y + 13, 8, 1, '#f0cb6a');
    // Wax body
    rect(ctx, x + 9, y + 6, 6, 7, '#f2e4bc');
    rect(ctx, x + 9, y + 6, 1, 7, '#fff6d6');
    rect(ctx, x + 14, y + 6, 1, 7, '#cdb98a');
    rect(ctx, x + 13, y + 8, 2, 3, '#e6d3a3');
    // Wick and 3-tone flame
    const sway = animate ? (Math.sin(time * 9 + x * 0.2) > 0.65 ? 1 : 0) : 0;
    rect(ctx, x + 11, y + 5, 1, 2, '#3b2a1e');
    rect(ctx, x + 10 + sway * 0.5, y + 2, 4, 3, '#f08a24');
    rect(ctx, x + 11, y + 1, 2, 4, '#ffb838');
    rect(ctx, x + 11, y + 3, 2, 3, '#ffe066');
    rect(ctx, x + 11, y + 4, 1, 2, '#fff6d0');
  }

  // scripts/firefly.gd :: _draw ('l')
  function drawFirefly(ctx, x, y, blackout, time, animate, phase) {
    if (blackout) return;
    const p = phase || 0;
    const flap = animate ? Math.sin(time * 26.0 + p) * 1.6 : 0;
    const bobX = animate ? Math.sin(time * 2.3 + p) * 1.2 : 0;
    const bobY = animate ? Math.sin(time * 3.4 + p) * 1.6 : 0;
    const cx = x + TILE * 0.5 + bobX;
    const cy = y + TILE * 0.5 + bobY;

    const lwx = Math.round(cx - 5);
    const lwy = Math.round(cy - 2 + flap);
    const rwx = Math.round(cx + 2);
    const rwy = Math.round(cy - 2 - flap * 0.7);

    ctx.fillStyle = 'rgba(199, 235, 255, 0.80)';
    ctx.fillRect(lwx, lwy, 3, 2);
    ctx.fillRect(rwx, rwy, 3, 2);
    ctx.fillStyle = 'rgba(240, 252, 255, 0.92)';
    ctx.fillRect(lwx, lwy, 3, 1);
    ctx.fillRect(rwx, rwy, 3, 1);

    rect(ctx, Math.round(cx - 1), Math.round(cy - 2), 2, 4, '#f4fbff');
    rect(ctx, Math.round(cx - 1), Math.round(cy + 2), 2, 1, '#e8ffd6');
    ctx.fillStyle = 'rgba(189, 214, 242, 0.85)';
    ctx.fillRect(Math.round(cx - 1), Math.round(cy - 3), 2, 1);
  }

  // scripts/fern.gd :: _draw_tile
  function drawFrond(ctx, ox, oy, dir, bx, by, steps, palette) {
    for (let i = 0; i < steps; i++) {
      let fx = bx + i * 2 * dir;
      if (dir < 0) fx -= 3;
      const fy = by - 3 - i * 3;
      rect(ctx, ox + fx, oy + fy, 3, 3, palette[i]);
    }
  }

  function drawFern(ctx, x, y, variant, blackout) {
    if (blackout) {
      rect(ctx, x + 3, y, 18, 24, BLACK);
      rect(ctx, x + 1, y + 4, 22, 16, BLACK);
      return;
    }
    rect(ctx, x + 3, y, 18, 24, FERN.DARK);
    rect(ctx, x + 1, y + 4, 22, 16, FERN.DARK);
    drawFrond(ctx, x, y, -1, 12, 23, 5, [FERN.MID, FERN.MID, FERN.LIGHT, FERN.LIGHT, FERN.HIGHLIGHT]);
    drawFrond(ctx, x, y, 1, 12, 23, 5, [FERN.MID, FERN.MID, FERN.LIGHT, FERN.LIGHT, FERN.HIGHLIGHT]);
    const upperShift = (variant % 2 === 0) ? 0 : 1;
    drawFrond(ctx, x, y, -1, 12, 12 - upperShift, 3, [FERN.MID, FERN.LIGHT, FERN.HIGHLIGHT]);
    drawFrond(ctx, x, y, 1, 12, 12 - upperShift, 3, [FERN.MID, FERN.LIGHT, FERN.HIGHLIGHT]);
    rect(ctx, x + 11, y, 2, 24, FERN.MID);
    rect(ctx, x + 11, y, 1, 24, FERN.LIGHT);
  }

  // scripts/rock.gd :: _draw (even/odd variants + blackout)
  function drawRockBand(ctx, x, y, yFrom, yTo, color) {
    ctx.fillStyle = color;
    for (let ry = yFrom; ry < yTo; ry++) {
      if (ry === 0 || ry === 23) ctx.fillRect(x + 3, y + ry, 18, 1);
      else if (ry === 1 || ry === 22) ctx.fillRect(x + 1, y + ry, 22, 1);
      else ctx.fillRect(x, y + ry, 24, 1);
    }
  }

  function drawRock(ctx, x, y, variant, blackout) {
    if (blackout) {
      drawRockBand(ctx, x, y, 0, 24, BLACK);
      return;
    }
    const even = variant === 1;
    const pal = even ? ROCK_EVEN : ROCK_ODD;
    drawRockBand(ctx, x, y, 0, 24, pal.BASE);
    drawRockBand(ctx, x, y, 0, 6, pal.TOP);
    drawRockBand(ctx, x, y, 19, 24, pal.SHADOW);
    rect(ctx, x + 7, y + 10, 3, 6, pal.MARK);
    rect(ctx, x + 14, y + 13, 4, 3, pal.MARK);
    if (even) {
      rect(ctx, x + 4, y + 7, 2, 2, ROCK_EVEN.CRACK);
      rect(ctx, x + 6, y + 9, 2, 2, ROCK_EVEN.CRACK);
      rect(ctx, x + 8, y + 11, 2, 2, ROCK_EVEN.CRACK);
      rect(ctx, x + 10, y + 13, 2, 2, ROCK_EVEN.CRACK);
      rect(ctx, x + 18, y + 5, 2, 2, ROCK_EVEN.TOP);
    }
  }

  // scripts/lock.gd :: _draw (keeps full color in _dark)
  function drawLock(ctx, x, y, hasAbove, hasBelow) {
    rect(ctx, x, y, 4, TILE, LOCK.IRON);
    rect(ctx, x + 20, y, 4, TILE, LOCK.IRON);
    rect(ctx, x + 7, y, 4, TILE, LOCK.IRON);
    rect(ctx, x + 13, y, 4, TILE, LOCK.IRON);
    rect(ctx, x, y + 10, TILE, 3, LOCK.IRON_LIGHT);
    if (!hasAbove) {
      rect(ctx, x, y, TILE, 4, LOCK.GOLD_DARK);
      rect(ctx, x, y, TILE, 2, LOCK.GOLD);
    }
    if (!hasBelow) {
      rect(ctx, x + 8, y + 11, 8, 11, LOCK.GOLD);
      rect(ctx, x + 10, y + 10, 4, 1, LOCK.GOLD);
      rect(ctx, x + 11, y + 14, 2, 2, LOCK.SHADOW);
      rect(ctx, x + 11, y + 16, 2, 3, LOCK.SHADOW);
      rect(ctx, x, y + 21, TILE, 3, LOCK.SHADOW);
    }
  }

  // scripts/icons.gd :: draw_axe (blade keeps color in _dark; handle turns black)
  function drawAxe(ctx, x, y, blackout) {
    const ox = x + 4;
    const oy = y + 4;
    rect(ctx, ox + 6, oy + 4, 4, 11, blackout ? BLACK : '#8b5a2b');
    rect(ctx, ox + 3, oy + 2, 10, 5, '#c4cbd3');
    rect(ctx, ox + 3, oy + 6, 3, 3, '#7f8994');
  }

  // scripts/icons.gd :: draw_key (keeps full color in _dark)
  function drawKey(ctx, x, y) {
    const ox = x + 4;
    const oy = y + 4;
    rect(ctx, ox + 5, oy, 6, 2, ICONS.GOLD_LIGHT);
    rect(ctx, ox + 4, oy + 2, 2, 4, ICONS.GOLD);
    rect(ctx, ox + 10, oy + 2, 2, 4, ICONS.GOLD);
    rect(ctx, ox + 5, oy + 6, 6, 2, ICONS.GOLD_SHADE);
    rect(ctx, ox + 6, oy + 2, 4, 4, ICONS.HOLE);
    rect(ctx, ox + 6, oy + 8, 4, 8, ICONS.GOLD);
    rect(ctx, ox + 6, oy + 8, 2, 8, ICONS.GOLD_LIGHT);
    rect(ctx, ox + 8, oy + 8, 2, 8, ICONS.GOLD_SHADE);
    rect(ctx, ox + 10, oy + 11, 4, 2, ICONS.GOLD);
    rect(ctx, ox + 10, oy + 14, 3, 2, ICONS.GOLD);
  }

  // scripts/frog_art.gd :: draw_frog (dark room brighter palette + _dark silhouette w/ eyes)
  function drawFrog(ctx, x, y, time, animate, blackout, darkRoom) {
    const pal = darkRoom && !blackout ? FROG_DARK_ROOM : FROG;
    const bodyColor = blackout ? BLACK : pal.BODY;
    const bodyDark = blackout ? BLACK : pal.BODY_DARK;
    const belly = blackout ? BLACK : pal.BELLY;
    const bellyPuff = blackout ? BLACK : pal.BELLY_PUFF;
    const lean = 1;
    let drop = 0;
    let eyesClosed = false;
    let puff = 0;

    if (animate) {
      if (time % 10 > 9.75) eyesClosed = true;
      if (Math.sin(time * 2.1) > 0.65) drop = 1;
      const puffCycle = time % 5.5;
      if (puffCycle > 3.9 && puffCycle < 4.15) puff = 1;
      else if (puffCycle >= 4.15 && puffCycle < 4.5) puff = 2;
      else if (puffCycle >= 4.5 && puffCycle < 4.7) puff = 1;
    }

    rect(ctx, x + 1, y + 18, 6, 5, bodyDark);
    rect(ctx, x + 17, y + 18, 6, 5, bodyDark);
    rect(ctx, x + 2, y + 9, 20, 11, bodyColor);
    if (puff === 1) rect(ctx, x + 4 + lean, y + 12, 16, 8, belly);
    else if (puff === 2) rect(ctx, x + 3 + lean, y + 11, 18, 9, belly);
    else rect(ctx, x + 5 + lean, y + 13, 14, 6, belly);
    rect(ctx, x + 4, y + 5 + drop, 16, 9, bodyColor);

    if (puff === 1) rect(ctx, x + 7 + lean, y + 11, 10, 4, bellyPuff);
    else if (puff === 2) rect(ctx, x + 5 + lean, y + 11, 14, 6, bellyPuff);

    if (eyesClosed) {
      rect(ctx, x + 7 + lean, y + 6 + drop, 4, 2, bodyDark);
      rect(ctx, x + 13 + lean, y + 6 + drop, 4, 2, bodyDark);
    } else {
      rect(ctx, x + 7 + lean, y + 4 + drop, 4, 5, '#ffffff');
      rect(ctx, x + 13 + lean, y + 4 + drop, 4, 5, '#ffffff');
      rect(ctx, x + 8 + 2 * lean, y + 5 + drop, 2, 3, '#000000');
      rect(ctx, x + 14 + 2 * lean, y + 5 + drop, 2, 3, '#000000');
    }
    rect(ctx, x + 10, y + 10 + drop, 4, 2, bodyDark);
  }

  // scripts/bat.gd :: _draw_art (eyes & fangs stay colored in _dark)
  function drawBat(ctx, x, y, variant, evenPurple, time, animate, phaseOffset, blackout) {
    let pal = variant === 0
      ? BAT_PALETTE.red
      : (evenPurple ? BAT_PALETTE.purpleEven : BAT_PALETTE.purpleOdd);
    if (blackout) {
      pal = { body: BLACK, dark: BLACK, wingTip: BLACK };
    }
    const flap = animate
      ? Math.round(Math.sin((time + (phaseOffset || 0)) * 11.0) * 2.0)
      : 0;

    rect(ctx, x + 1, y + 6 + flap, 6, 4, pal.dark);
    rect(ctx, x + 17, y + 6 + flap, 6, 4, pal.dark);
    rect(ctx, x + 1, y + 7 + flap, 2, 2, pal.wingTip);
    rect(ctx, x + 21, y + 7 + flap, 2, 2, pal.wingTip);
    rect(ctx, x + 5, y + 8, 4, 5, pal.dark);
    rect(ctx, x + 15, y + 8, 4, 5, pal.dark);
    rect(ctx, x + 2, y + 11 + flap, 5, 3, pal.body);
    rect(ctx, x + 17, y + 11 + flap, 5, 3, pal.body);

    rect(ctx, x + 7, y + 8, 10, 9, pal.body);
    if (evenPurple) {
      rect(ctx, x + 9, y + 4, 2, 4, pal.body);
      rect(ctx, x + 13, y + 4, 2, 4, pal.body);
      rect(ctx, x + 10, y + 10, 2, 2, '#f2c94c');
      rect(ctx, x + 12, y + 10, 2, 2, '#f2c94c');
      rect(ctx, x + 10, y + 15, 1, 4, '#ffffff');
      rect(ctx, x + 13, y + 15, 1, 4, '#ffffff');
    } else {
      rect(ctx, x + 9, y + 6, 2, 2, pal.body);
      rect(ctx, x + 13, y + 6, 2, 2, pal.body);
      rect(ctx, x + 9, y + 10, 2, 2, '#f2c94c');
      rect(ctx, x + 13, y + 10, 2, 2, '#f2c94c');
      rect(ctx, x + 10, y + 15, 1, 2, '#ffffff');
      rect(ctx, x + 13, y + 15, 1, 2, '#ffffff');
    }
  }

  // scripts/wasp.gd :: _draw_art (pointing right; idle wing flap and bob)
  function drawWasp(ctx, x, y, time, animate, blackout) {
    const t = time || 0;
    const body = blackout ? BLACK : '#e8b23a';
    const light = blackout ? BLACK : '#ffe07a';
    const stripe = blackout ? BLACK : '#2a2233';
    const wing = blackout ? BLACK : 'rgba(199, 230, 255, 0.72)';
    const stinger = blackout ? BLACK : '#c93a3a';
    const flap = animate ? Math.round(Math.sin(t * 24.0)) : 0;
    const bob = animate ? Math.round(Math.sin(t * 4.5)) : 0;
    ctx.save();
    ctx.translate(x + TILE * 0.5, y + TILE * 0.5 + bob);
    rect(ctx, -5, -9 + flap, 6, 5, wing);
    rect(ctx, -2, -8 + flap, 3, 4, wing);
    rect(ctx, -5, 4 - flap, 6, 5, wing);
    rect(ctx, -2, 4 - flap, 3, 4, wing);
    rect(ctx, -8, -4, 12, 8, body);
    rect(ctx, -8, -4, 12, 2, light);
    rect(ctx, -5, -4, 2, 8, stripe);
    rect(ctx, -1, -4, 2, 8, stripe);
    rect(ctx, 4, -3, 4, 6, stripe);
    rect(ctx, 7, -1, 5, 2, stinger);
    rect(ctx, 10, -1, 2, 1, stinger);
    rect(ctx, 5, -2, 2, 2, '#ffffff');
    rect(ctx, 6, -2, 1, 1, '#1a1420');
    rect(ctx, -6, 4, 2, 3, stripe);
    rect(ctx, 1, 4, 2, 3, stripe);
    ctx.restore();
  }

  // scripts/hedgehog.gd :: _draw_art (Porcupo/Sonic azul, andar en 2 pasos)
  function drawHedgehog(ctx, x, y, time, animate, blackout) {
    const fur = blackout ? BLACK : '#2f6fd6';
    const furLight = blackout ? BLACK : '#5b9bff';
    const furDark = blackout ? BLACK : '#1d479e';
    const skin = blackout ? BLACK : '#f2c99b';
    const skinLight = blackout ? BLACK : '#ffe3bd';
    const nose = blackout ? BLACK : '#1a1420';
    const shoe = blackout ? BLACK : '#d8343f';
    const shoeLight = blackout ? BLACK : '#ff6b72';
    const shoeDark = blackout ? BLACK : '#8e1b27';
    const glove = blackout ? BLACK : '#ffffff';
    const frame = animate ? Math.floor((time || 0) / 0.14) % 2 : 0;
    const u = frame === 1 ? -1 : 0;
    ctx.save();
    ctx.translate(x + TILE * 0.5, y + TILE * 0.5);
    rect(ctx, -2, -6 + u, 5, 4, fur);
    rect(ctx, -6, -7 + u, 5, 3, fur);
    rect(ctx, -9, -8 + u, 4, 3, fur);
    rect(ctx, -11, -7 + u, 2, 2, fur);
    rect(ctx, -9, -8 + u, 4, 1, furLight);
    rect(ctx, -6, -7 + u, 3, 1, furLight);
    rect(ctx, -11, -5 + u, 4, 1, furDark);
    rect(ctx, -3, -2 + u, 7, 4, fur);
    rect(ctx, -7, -3 + u, 5, 4, fur);
    rect(ctx, -10, -2 + u, 4, 3, fur);
    rect(ctx, -11, -1 + u, 2, 2, fur);
    rect(ctx, -9, -3 + u, 4, 1, furLight);
    rect(ctx, -8, 0 + u, 5, 1, furDark);
    rect(ctx, -2, 2 + u, 5, 4, fur);
    rect(ctx, -5, 3 + u, 4, 3, fur);
    rect(ctx, -8, 4 + u, 4, 2, fur);
    rect(ctx, -10, 5 + u, 2, 2, fur);
    rect(ctx, -7, 4 + u, 3, 1, furLight);
    rect(ctx, -8, 6 + u, 4, 1, furDark);
    const backX = frame === 0 ? -7 : -4;
    const frontX = frame === 0 ? 3 : 2;
    rect(ctx, backX + 1, 7, 2, 2, glove);
    rect(ctx, frontX + 3, 7, 2, 2, glove);
    rect(ctx, backX, 8, 5, 3, shoe);
    rect(ctx, frontX, 8, 5, 3, shoe);
    rect(ctx, backX + 1, 8, 2, 1, shoeLight);
    rect(ctx, frontX + 1, 8, 2, 1, shoeLight);
    rect(ctx, backX + 2, 8, 1, 2, glove);
    rect(ctx, frontX + 2, 8, 1, 2, glove);
    rect(ctx, backX, 10, 5, 1, shoeDark);
    rect(ctx, frontX, 10, 5, 1, shoeDark);
    rect(ctx, -6, 0 + u, 11, 7, fur);
    rect(ctx, -5, -2 + u, 9, 9, fur);
    rect(ctx, -5, -2 + u, 6, 2, furLight);
    rect(ctx, -2, 2 + u, 6, 5, skin);
    rect(ctx, -1, 1 + u, 4, 6, skin);
    rect(ctx, 0, 3 + u, 2, 2, skinLight);
    rect(ctx, 2, -3 + u, 6, 7, fur);
    rect(ctx, 4, -6 + u, 2, 3, fur);
    rect(ctx, 4, -5 + u, 1, 1, skin);
    rect(ctx, 7, 1 + u, 4, 4, skin);
    rect(ctx, 8, 0 + u, 2, 2, skin);
    rect(ctx, 10, 2 + u, 2, 2, nose);
    rect(ctx, 8, 5 + u, 2, 1, furDark);
    rect(ctx, 4, -2 + u, 4, 4, '#ffffff');
    rect(ctx, 7, -1 + u, 2, 3, '#ffffff');
    rect(ctx, 7, 0 + u, 2, 2, '#102018');
    rect(ctx, 7, 0 + u, 1, 1, '#ffffff');
    const gloveX = frame === 0 ? 0 : 1;
    rect(ctx, -1 + gloveX, 4 + u, 2, 2, glove);
    ctx.restore();
  }

  // scripts/fish.gd :: _draw_art (static preview, flat head up)
  function drawFish(ctx, x, y, time, blackout) {
    const body = blackout ? BLACK : '#3f8fd8';
    const light = blackout ? BLACK : '#8fd0f5';
    const dark = blackout ? BLACK : '#23558f';
    const fin = blackout ? BLACK : '#e8a23a';
    const finDark = blackout ? BLACK : '#b56d20';
    const wag = Math.round(Math.sin((time || 0) * 9.0) * 2.0);
    const flap = Math.floor((time || 0) * 8.0) % 2 === 0 ? 1 : 0;
    ctx.save();
    ctx.translate(x + TILE * 0.5, y + TILE * 0.5);
    rect(ctx, -7 + wag, 8, 5, 4, fin);
    rect(ctx, 2 + wag, 8, 5, 4, finDark);
    rect(ctx, -3, 5, 6, 4, dark);
    rect(ctx, -6, -1, 12, 7, body);
    rect(ctx, -4, -1, 8, 6, light);
    rect(ctx, -11, 0 + flap, 5, 4, fin);
    rect(ctx, 6, 0 - flap, 5, 4, fin);
    rect(ctx, -10, -8, 20, 8, body);
    rect(ctx, -9, -8, 18, 2, light);
    rect(ctx, -10, -1, 20, 2, dark);
    rect(ctx, -8, -6, 5, 4, '#ffffff');
    rect(ctx, 3, -6, 5, 4, '#ffffff');
    rect(ctx, -6, -6, 2, 2, '#13213a');
    rect(ctx, 4, -6, 2, 2, '#13213a');
    ctx.restore();
  }

  // scripts/bubble_tile.gd :: _draw
  function drawBubble(ctx, x, y, time, animate, phaseOffset, blackout) {
    const t = time + (phaseOffset || 0);
    const rot = animate ? Math.sin(t * 1.8) * 0.12 : 0;
    const scale = animate ? 1.0 + Math.sin(t * 2.6) * 0.04 : 1.0;
    const radius = 9.0;

    ctx.save();
    ctx.translate(x + TILE * 0.5, y + TILE * 0.5);
    ctx.rotate(rot);
    ctx.scale(scale, scale);

    if (blackout) {
      ctx.beginPath();
      ctx.arc(0, 0, radius, 0, Math.PI * 2);
      ctx.lineWidth = 2.0;
      ctx.strokeStyle = BLACK;
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(0, 0, radius - 2.5, -2.5, -1.35);
      ctx.lineWidth = 1.5;
      ctx.strokeStyle = BLACK;
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(-3.5, -3.5, 1.5, 0, Math.PI * 2);
      ctx.fillStyle = BLACK;
      ctx.fill();
    } else {
      ctx.beginPath();
      ctx.arc(0, 0, radius, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(122, 209, 255, 0.16)';
      ctx.fill();
      ctx.lineWidth = 2.0;
      ctx.strokeStyle = 'rgba(230, 247, 255, 0.88)';
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(0, 0, radius - 2.5, -2.5, -1.35);
      ctx.lineWidth = 1.5;
      ctx.strokeStyle = 'rgba(255, 255, 255, 0.72)';
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(-3.5, -3.5, 1.5, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(255, 255, 255, 0.72)';
      ctx.fill();
    }
    ctx.restore();
  }

  // scripts/fire_totem.gd :: _draw
  function totemCutForY(ly) {
    if (ly >= 10 && ly < 14) return 8;
    if (ly >= 6 && ly < 18) return 4;
    return 0;
  }

  function drawTotemBand(ctx, x, y, y0, y1, dir, color) {
    const cut = totemCutForY(y0);
    const x0 = dir < 0 ? cut : 0;
    const x1 = dir < 0 ? TILE : TILE - cut;
    rect(ctx, x + x0, y + y0, x1 - x0, y1 - y0, color);
  }

  function drawFireTotem(ctx, x, y, c, r, dir, totemIndex, time, animate, blackout) {
    let kick = 0;
    let charged = false;
    let flashP = 0;
    const interval = 5.0;
    const initialDelay = (totemIndex > 1 && totemIndex % 2 === 0) ? 2.5 : 5.0;

    if (animate) {
      let cooldown;
      if (time < initialDelay) {
        cooldown = initialDelay - time;
      } else {
        const sinceFirst = (time - initialDelay) % interval;
        cooldown = interval - sinceFirst;
        if (sinceFirst < 0.14) flashP = 1 - sinceFirst / 0.14;
        if (sinceFirst < 0.10) kick = Math.round(-dir * 2.0 * (1 - sinceFirst / 0.10));
      }
      charged = cooldown <= 0.75;
    }

    const ox = x + kick;
    const bands = [[0, 6], [6, 10], [10, 14], [14, 18], [18, 24]];
    if (blackout) {
      for (let i = 0; i < bands.length; i++) {
        drawTotemBand(ctx, ox, y, bands[i][0], bands[i][1], dir, BLACK);
      }
      return;
    }

    const base = blockBaseColor(c, r);
    for (let i = 0; i < bands.length; i++) {
      drawTotemBand(ctx, ox, y, bands[i][0], bands[i][1], dir, base);
    }
    drawTotemBand(ctx, ox, y, 0, 3, dir, '#5b6480');
    drawTotemBand(ctx, ox, y, 21, 24, dir, '#222736');
    drawTotemBand(ctx, ox, y, 11, 13, dir, '#2a2f3f');
    rect(ctx, ox + 8, y, 2, 11, '#2a2f3f');
    rect(ctx, ox + 16, y + 14, 2, 10, '#2a2f3f');

    const innerBands = [[6, 10, 4], [10, 14, 8], [14, 18, 4]];
    for (let i = 0; i < innerBands.length; i++) {
      const [y0, y1, cut] = innerBands[i];
      const edgeX = dir < 0 ? cut : TILE - cut - 2;
      rect(ctx, ox + edgeX, y + y0, 2, y1 - y0, '#232838');
    }

    const emberX = dir < 0 ? 8 : 14;
    const emberColor = (charged && Math.floor(time * 18) % 2 === 0) ? '#ffe066' : '#f27a2a';
    rect(ctx, ox + emberX, y + 11, 2, 2, emberColor);
    rect(ctx, ox + emberX, y + 11, 1, 1, '#fff6b8');

    if (flashP > 0) {
      const mouthX = dir > 0 ? ox + TILE : ox;
      const outerLen = 3 + Math.round(5 * flashP);
      const outerX = dir > 0 ? mouthX : mouthX - outerLen;
      rect(ctx, outerX, y + 9, outerLen, 6, '#f27a2a');
      const innerLen = 2 + Math.round(3 * flashP);
      const innerX = dir > 0 ? mouthX : mouthX - innerLen;
      rect(ctx, innerX, y + 11, innerLen, 2, '#ffe066');
    }
  }

  // scripts/fireball.gd :: _draw_art (stays colored with halo in _dark)
  function drawFireball(ctx, cx, cy, dir, time) {
    const back = -dir;
    for (let i = 0; i < 3; i++) {
      const phase = ((time * 7.0 + i * 0.37) % 1 + 1) % 1;
      const tx = Math.round(back * (5 + i * 5 + phase * 5));
      const ty = Math.round(Math.sin(time * 13.0 + i * 2.3) * 3);
      const alpha = 1 - phase;
      ctx.fillStyle = `rgba(255, 140, 46, ${alpha.toFixed(3)})`;
      ctx.fillRect(Math.round(cx + tx - 1), Math.round(cy + ty - 1), 2, 2);
    }
    rectFloat(ctx, cx - 4, cy - 4, 8, 8, '#d9432a');
    rectFloat(ctx, cx - 5, cy - 2, 10, 4, '#d9432a');
    rectFloat(ctx, cx - 2, cy - 5, 4, 10, '#d9432a');
    rectFloat(ctx, cx - 3, cy - 3, 6, 6, '#f27a2a');
    rectFloat(ctx, cx - 4, cy - 1, 8, 2, '#f27a2a');
    rectFloat(ctx, cx - 1, cy - 4, 2, 8, '#f27a2a');
    rectFloat(ctx, cx - 2, cy - 2, 4, 4, '#ffd84a');
    if (Math.sin(time * 22.0) > 0) rectFloat(ctx, cx - 1, cy - 3, 2, 2, '#ffd84a');
    rectFloat(ctx, cx - 1, cy - 1, 2, 2, '#fff6b8');
  }

  // scripts/falling_block.gd :: _draw
  function drawFallingBlock(ctx, x, y, c, r, blackout) {
    if (blackout) {
      rect(ctx, x, y, TILE, TILE, BLACK);
      return;
    }
    drawBlock(ctx, x, y, c, r, false);
    const crack = '#1c2030';
    rect(ctx, x + 11, y + 3, 2, 4, crack);
    rect(ctx, x + 13, y + 7, 2, 4, crack);
    rect(ctx, x + 11, y + 11, 2, 4, crack);
    rect(ctx, x + 9, y + 15, 2, 5, crack);
    rect(ctx, x + 15, y + 9, 3, 2, crack);
    rect(ctx, x + 18, y + 11, 2, 3, crack);
    rect(ctx, x + 4, y + 18, 3, 2, crack);
    rect(ctx, x + 12, y + 4, 1, 2, '#8f7a55');
  }

  // scripts/waterfall_layer.gd :: _draw_column
  function drawWaterfallColumn(ctx, col, startRow, time, animate, blackout) {
    const x0 = col * TILE;
    const y0 = startRow * TILE;
    const height = SCREEN_HEIGHT - y0;
    if (height <= 0) return;

    ctx.fillStyle = blackout ? BLACK : 'rgba(20, 97, 194, 0.76)';
    ctx.fillRect(x0, y0, TILE, height);
    if (!blackout) {
      ctx.fillStyle = 'rgba(46, 143, 240, 0.12)';
      ctx.fillRect(x0 + 2, y0, TILE - 4, height);
      ctx.fillStyle = 'rgba(10, 54, 122, 0.30)';
      ctx.fillRect(x0, y0, 1, height);
      ctx.fillRect(x0 + TILE - 1, y0, 1, height);
    }

    const t = animate ? time : 0.35;
    for (let i = 0; i < WATERFALL_LANES.length; i++) {
      const [laneX, laneW, speed, period, dash, offset, laneAlpha] = WATERFALL_LANES[i];
      const shift = speed * t - offset;
      const mod = ((y0 - shift) % period + period) % period;
      let dashY = y0 - mod;
      if (dashY + dash <= y0) dashY += period;
      ctx.fillStyle = blackout ? BLACK : `rgba(230, 250, 255, ${laneAlpha})`;
      while (dashY < SCREEN_HEIGHT) {
        const top = Math.max(dashY, y0);
        const bottom = Math.min(dashY + dash, SCREEN_HEIGHT);
        if (bottom > top) {
          ctx.fillRect(x0 + laneX, Math.round(top), laneW, Math.round(bottom - top));
        }
        dashY += period;
      }
    }

    ctx.fillStyle = blackout ? BLACK : 'rgba(209, 242, 255, 0.45)';
    ctx.fillRect(x0, y0, TILE, 2);
  }

  // Subtle deterministic splash droplets at static/moving surfaces struck by waterfall
  function drawWaterfallSplashes(ctx, surfaces, time, animate, blackout) {
    if (!surfaces.length) return;
    const t = animate ? time : 0.18;
    for (let i = 0; i < surfaces.length; i++) {
      const sx = surfaces[i].x;
      const sy = surfaces[i].y;
      for (let d = 0; d < 4; d++) {
        const p = ((t * 2.8 + d * 0.27 + i * 0.41) % 1 + 1) % 1;
        const dir = d % 2 === 0 ? -1 : 1;
        const vx = dir * (6 + (d * 5) % 14);
        const vy = -22 - (d * 7) % 14;
        const px = Math.round(sx + vx * p);
        const py = Math.round(sy - 1 + vy * p + 55 * p * p);
        const alpha = (1 - p);
        const size = d % 3 === 0 ? 2 : 1;
        if (blackout) {
          ctx.fillStyle = `rgba(0, 0, 0, ${alpha.toFixed(2)})`;
        } else {
          ctx.fillStyle = d % 2 === 0
            ? `rgba(184, 235, 255, ${alpha.toFixed(2)})`
            : `rgba(242, 252, 255, ${alpha.toFixed(2)})`;
        }
        ctx.fillRect(px, py, size, size);
      }
    }
  }

  // Moving platform x position helper
  function movingPlatformX(startCol, length, time, animate) {
    const minX = startCol * TILE;
    const maxX = (startCol + length - 1) * TILE;
    if (!animate || length <= 1) return (minX + maxX) * 0.5;
    const span = maxX - minX;
    const speed = 48.0;
    const period = (span * 2) / speed;
    const u = ((time + (span * 0.5) / speed) % period + period) % period;
    const leg = u * speed;
    return leg <= span ? minX + leg : maxX - (leg - span);
  }

  function drawMovingTrack(ctx, startCol, row, length, time, animate, blackout, wfStarts) {
    const x0 = startCol * TILE;
    const y0 = row * TILE;
    const trackW = length * TILE;

    if (!blackout) {
      ctx.fillStyle = 'rgba(227, 176, 106, 0.14)';
      ctx.fillRect(x0, y0 + 2, trackW, 7);
      ctx.strokeStyle = 'rgba(227, 176, 106, 0.55)';
      ctx.lineWidth = 1;
      ctx.setLineDash([3, 3]);
      ctx.strokeRect(x0 + 0.5, y0 + 1.5, trackW - 1, 9);
      ctx.setLineDash([]);
      rect(ctx, x0, y0, 2, 11, 'rgba(227, 176, 106, 0.7)');
      rect(ctx, x0 + trackW - 2, y0, 2, 11, 'rgba(227, 176, 106, 0.7)');
    }

    const px = Math.round(movingPlatformX(startCol, length, time, animate));
    drawPlatformPlank(ctx, px, y0, blackout);

    // moving_platform.gd :: silhouette slice where overlapping waterfall columns
    if (!blackout && wfStarts && wfStarts.length > 0) {
      ctx.fillStyle = WATERFALL_SILHOUETTE_COLOR;
      for (let i = 0; i < wfStarts.length; i++) {
        const ws = wfStarts[i];
        const colLeft = ws.c * TILE;
        const colTop = ws.r * TILE;
        if (y0 + 11 <= colTop) continue;
        const oLeft = Math.max(px, colLeft);
        const oRight = Math.min(px + TILE, colLeft + TILE);
        const oTop = Math.max(y0, colTop);
        if (oRight > oLeft && y0 + 11 > oTop) {
          ctx.fillRect(oLeft, oTop, oRight - oLeft, y0 + 11 - oTop);
        }
      }
    }
  }

  function drawUnknownChar(ctx, x, y, ch) {
    rect(ctx, x + 1, y + 1, TILE - 2, TILE - 2, '#3a2234');
    ctx.strokeStyle = '#c04a5c';
    ctx.lineWidth = 1;
    ctx.strokeRect(x + 1.5, y + 1.5, TILE - 3, TILE - 3);
    ctx.fillStyle = '#ffe1e6';
    ctx.font = 'bold 13px ui-monospace, monospace';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(ch, x + TILE / 2, y + TILE / 2 + 1);
  }

  function isSolidForFireball(ch) {
    return ch === '#' || ch === 'o' || ch === '~' || ch === 'L' || ch === '<' || ch === '>' || ch === 'T';
  }

  // Exact dark overlay mask cutout replicating lighting_layer.gd DARK_OVERLAY_SHADER
  function drawDarkOverlayWithLights(ctx, candles, fireflies, frogs) {
    overlayCtx.globalCompositeOperation = 'source-over';
    overlayCtx.clearRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
    overlayCtx.fillStyle = `rgba(3, 3, 10, ${DARK_OVERLAY_ALPHA})`;
    overlayCtx.fillRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);

    // Exact stepped annulus cutouts matching DARK_OVERLAY_SHADER reveal values
    const punchBand = (cx, cy, rOuter, rInner, reveal) => {
      overlayCtx.save();
      overlayCtx.globalCompositeOperation = 'destination-out';
      overlayCtx.beginPath();
      overlayCtx.arc(cx, cy, rOuter, 0, Math.PI * 2);
      if (rInner > 0) {
        overlayCtx.arc(cx, cy, rInner, 0, Math.PI * 2, true);
      }
      overlayCtx.fillStyle = `rgba(0, 0, 0, ${reveal})`;
      overlayCtx.fill('evenodd');
      overlayCtx.restore();
    };

    // Soft frog reveal cutout (core 15, outer 34, reveal 0.86)
    for (let i = 0; i < frogs.length; i++) {
      const f = frogs[i];
      const grad = overlayCtx.createRadialGradient(f.cx, f.cy, 15, f.cx, f.cy, 34);
      grad.addColorStop(0, 'rgba(0, 0, 0, 0.86)');
      grad.addColorStop(0.5, 'rgba(0, 0, 0, 0.25)');
      grad.addColorStop(1, 'rgba(0, 0, 0, 0)');
      overlayCtx.save();
      overlayCtx.globalCompositeOperation = 'destination-out';
      overlayCtx.fillStyle = grad;
      overlayCtx.beginPath();
      overlayCtx.arc(f.cx, f.cy, 34, 0, Math.PI * 2);
      overlayCtx.fill();
      overlayCtx.restore();
    }

    // Candle stepped holes (0.30 / 0.60 / 0.88)
    for (let i = 0; i < candles.length; i++) {
      const pt = candles[i];
      punchBand(pt.cx, pt.cy, 36, 24, 0.30);
      punchBand(pt.cx, pt.cy, 24, 12, 0.60);
      punchBand(pt.cx, pt.cy, 12, 0, 0.88);
    }

    // Firefly stepped holes (0.22 / 0.50 / 0.80)
    for (let i = 0; i < fireflies.length; i++) {
      const pt = fireflies[i];
      punchBand(pt.cx, pt.cy, 12, 8, 0.22);
      punchBand(pt.cx, pt.cy, 8, 4, 0.50);
      punchBand(pt.cx, pt.cy, 4, 0, 0.80);
    }

    ctx.drawImage(overlayCanvas, 0, 0);
  }

  // scripts/lighting_layer.gd :: _draw (additive warm/cool zones at z=60)
  function drawLightingAdditive(ctx, candles, fireflies, time, animate) {
    if (!candles.length && !fireflies.length) return;
    ctx.save();
    ctx.globalCompositeOperation = 'lighter';

    for (let i = 0; i < candles.length; i++) {
      const pt = candles[i];
      const phase = pt.c * 1.7 + pt.r * 2.3;
      const flicker = animate ? 1.0 + Math.sin(time * 11.0 + phase) * 0.06 : 1.0;
      for (let z = 0; z < CANDLE_ZONES.length; z++) {
        const zone = CANDLE_ZONES[z];
        ctx.beginPath();
        ctx.arc(pt.cx, pt.cy, zone.r, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(${zone.rgb}, ${(zone.a * flicker).toFixed(3)})`;
        ctx.fill();
      }
      ctx.beginPath();
      ctx.arc(pt.cx, pt.r * TILE + 4, 3, 0, Math.PI * 2);
      ctx.fillStyle = `rgba(255, 199, 92, ${(0.22 * flicker).toFixed(3)})`;
      ctx.fill();
    }

    for (let i = 0; i < fireflies.length; i++) {
      const pt = fireflies[i];
      const phase = pt.c * 1.73 + pt.r * 2.41;
      const pulse = animate ? 1.0 + Math.sin(time * 4.2 + phase) * 0.12 : 1.0;
      for (let z = 0; z < FIREFLY_ZONES.length; z++) {
        const zone = FIREFLY_ZONES[z];
        ctx.beginPath();
        ctx.arc(pt.cx, pt.cy, zone.r, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(${zone.rgb}, ${(zone.a * pulse).toFixed(3)})`;
        ctx.fill();
      }
    }

    ctx.restore();
  }

  // Paint dark-blue silhouette of entities (frog, bats, fireballs) clipped to waterfall columns
  function drawWaterfallEntitySilhouettes(ctx, wfStarts, blackout, drawEntitiesFn) {
    if (!wfStarts.length) return;
    silCtx.globalCompositeOperation = 'source-over';
    silCtx.clearRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
    silCtx.save();
    silCtx.beginPath();
    for (let i = 0; i < wfStarts.length; i++) {
      const ws = wfStarts[i];
      silCtx.rect(ws.c * TILE, ws.r * TILE, TILE, SCREEN_HEIGHT - ws.r * TILE);
    }
    silCtx.clip();
    drawEntitiesFn(silCtx);
    silCtx.globalCompositeOperation = 'source-in';
    silCtx.fillStyle = blackout ? BLACK : WATERFALL_SILHOUETTE_COLOR;
    silCtx.fillRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
    silCtx.restore();
    ctx.drawImage(silCanvas, 0, 0);
  }

  /**
   * Renders a full 16x9 room onto a canvas context at native 384x216 coordinates.
   */
  function renderRoom(ctx, rows, options) {
    const opts = options || {};
    const time = opts.time || 0;
    const animate = Boolean(opts.animate);
    const showGrid = Boolean(opts.showGrid);
    const showDarkOverlay = opts.showDarkOverlay !== false;
    const showEffects = opts.showEffects !== false; // parallax, glow halos, lighting
    const blackout = Boolean(opts.blackout);
    const showExitMarkers = Boolean(opts.showExitMarkers);
    const exitInfo = opts.exitInfo || null;
    const isDark = global.MapParser ? global.MapParser.isDarkMap(rows) : false;

    ctx.imageSmoothingEnabled = false;

    // 1. Parallax backdrop (z=-20) or flat dungeon bg
    if (showEffects) {
      drawParallaxBackdrop(ctx, isDark, blackout, animate ? time : 0);
    } else {
      rect(ctx, 0, 0, SCREEN_WIDTH, SCREEN_HEIGHT, BG_COLOR);
    }

    if (!rows || rows.length === 0) return;

    const movingRuns = global.MapParser ? global.MapParser.platformRuns(rows) : [];
    const wfStarts = global.MapParser ? global.MapParser.waterfallStarts(rows) : [];
    const wfSurfaces = global.MapParser ? global.MapParser.waterfallSplashSurfaces(rows) : [];

    const candles = [];
    const fireflies = [];
    const frogs = [];
    const bubbles = [];
    const axes = [];
    const keys = [];
    const bats = [];
    const totemList = [];
    const fireballs = [];
    let purpleCount = 0;
    let totemCount = 0;
    let rockCount = 0;

    // 2. Base tiles & behind-waterfall objects
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      for (let c = 0; c < COLS; c++) {
        const ch = c < row.length ? row[c] : '.';
        const x = c * TILE;
        const y = r * TILE;

        switch (ch) {
          case '#':
            drawBlock(ctx, x, y, c, r, blackout);
            break;
          case '=':
            drawPlatformPlank(ctx, x, y, blackout);
            break;
          case '^':
            drawFloorSpike(ctx, x, y, blackout);
            break;
          case 'v':
            drawCeilingSpike(ctx, x, y, blackout);
            break;
          case 'H':
            drawDoor(ctx, x, y, c === 15 ? 'right' : 'left', blackout);
            break;
          case 'i':
            if (!blackout) {
              drawCandle(ctx, x, y, false, time, animate);
              candles.push({ c, r, cx: x + TILE * 0.5, cy: y + TILE * 0.5 });
            }
            break;
          case '~':
            drawFern(ctx, x, y, r % 2, blackout);
            break;
          case 'o':
            rockCount++;
            drawRock(ctx, x, y, rockCount % 2 === 0 ? 1 : 0, blackout);
            break;
          case 'L': {
            const hasAbove = r > 0 && rows[r - 1] && rows[r - 1][c] === 'L';
            const hasBelow = r + 1 < rows.length && rows[r + 1] && rows[r + 1][c] === 'L';
            drawLock(ctx, x, y, hasAbove, hasBelow);
            break;
          }
          case 'A':
            axes.push({ x, y });
            break;
          case 'K':
            keys.push({ x, y });
            break;
          case 'S':
            frogs.push({ x, y, cx: x + TILE * 0.5, cy: y + TILE * 0.5 });
            break;
          case 'B':
            bats.push({ x, y, variant: 0, evenPurple: false, phase: c * 0.37 + r * 0.19 });
            break;
          case 'b':
            purpleCount++;
            bats.push({ x, y, variant: 1, evenPurple: purpleCount % 2 === 0, phase: c * 0.41 + r * 0.23 });
            break;
          case 'V':
            drawWasp(ctx, x, y, time, animate, blackout);
            break;
          case '*':
            drawHedgehog(ctx, x, y, time, animate, blackout);
            break;
          case 'p':
            drawFish(ctx, x, y, time, blackout);
            break;
          case 'l':
            if (!blackout) {
              fireflies.push({ c, r, x, y, cx: x + TILE * 0.5, cy: y + TILE * 0.5, phase: c * 1.73 + r * 2.41 });
            }
            break;
          case '<':
          case '>': {
            totemCount++;
            const dir = ch === '>' ? 1 : -1;
            drawFireTotem(ctx, x, y, c, r, dir, totemCount, time, animate, blackout);
            totemList.push({ c, r, dir, index: totemCount });
            break;
          }
          case 'T':
            drawFallingBlock(ctx, x, y, c, r, blackout);
            break;
          case 'O':
            bubbles.push({ x, y, cx: x + TILE * 0.5, cy: y + TILE * 0.5, phase: c * 0.55 + r * 0.31 });
            break;
          case '-':
          case '.':
          case ' ':
          case 'a':
            break;
          default:
            drawUnknownChar(ctx, x, y, ch);
            break;
        }
      }
    }

    // Collect active fireballs when animating
    if (animate && totemList.length > 0) {
      for (let i = 0; i < totemList.length; i++) {
        const tm = totemList[i];
        const interval = 5.0;
        const initialDelay = (tm.index > 1 && tm.index % 2 === 0) ? 2.5 : 5.0;
        if (time >= initialDelay) {
          const elapsed = (time - initialDelay) % interval;
          const spawnX = tm.c * TILE + TILE * 0.5 + tm.dir * 17.0;
          const bx = spawnX + tm.dir * 96.0 * elapsed;
          const by = tm.r * TILE + TILE * 0.5;
          if (bx >= -16 && bx <= SCREEN_WIDTH + 16) {
            const stepCol = Math.floor(bx / TILE);
            let blocked = false;
            for (let cc = tm.c + tm.dir; tm.dir > 0 ? cc <= stepCol : cc >= stepCol; cc += tm.dir) {
              if (cc >= 0 && cc < COLS && rows[tm.r] && isSolidForFireball(rows[tm.r][cc])) {
                blocked = true;
                break;
              }
            }
            if (!blocked) {
              fireballs.push({ bx, by, dir: tm.dir });
            }
          }
        }
      }
    }

    // Draw collectible halos + items (behind waterfall, matching game z-order)
    for (let i = 0; i < axes.length; i++) {
      if (showEffects && !blackout) {
        drawGlowHalo(ctx, axes[i].x + 12, axes[i].y + 12, 18, '255, 209, 102', time, 3.2, 0.14, 0, 1);
      }
      drawAxe(ctx, axes[i].x, axes[i].y, blackout);
    }
    for (let i = 0; i < keys.length; i++) {
      if (showEffects && !blackout) {
        drawGlowHalo(ctx, keys[i].x + 12, keys[i].y + 12, 19, '255, 224, 138', time, 2.8, 0.13, 0, 1);
      }
      drawKey(ctx, keys[i].x, keys[i].y);
    }

    // Entities behind waterfall (bats, frog, fireballs)
    const drawActors = (targetCtx) => {
      for (let i = 0; i < bats.length; i++) {
        const b = bats[i];
        drawBat(targetCtx, b.x, b.y, b.variant, b.evenPurple, time, animate, b.phase, blackout);
      }
      for (let i = 0; i < frogs.length; i++) {
        drawFrog(targetCtx, frogs[i].x, frogs[i].y, time, animate, blackout, isDark);
      }
      for (let i = 0; i < fireballs.length; i++) {
        drawFireball(targetCtx, fireballs[i].bx, fireballs[i].by, fireballs[i].dir, time);
      }
    };
    drawActors(ctx);

    // 3. Waterfall layer (z=20)
    if (wfStarts.length > 0) {
      for (let i = 0; i < wfStarts.length; i++) {
        drawWaterfallColumn(ctx, wfStarts[i].c, wfStarts[i].r, time, animate, blackout);
      }
      // Entity silhouettes inside waterfall columns (z=25)
      drawWaterfallEntitySilhouettes(ctx, wfStarts, blackout, drawActors);

      // Compute splash points: static #/= surfaces + moving platforms currently under waterfall
      const splashPts = wfSurfaces.map(s => ({ x: s.c * TILE + TILE * 0.5, y: s.r * TILE }));
      for (let i = 0; i < movingRuns.length; i++) {
        const run = movingRuns[i];
        const px = movingPlatformX(run.start, run.length, time, animate);
        const py = run.row * TILE;
        for (let w = 0; w < wfStarts.length; w++) {
          const ws = wfStarts[w];
          if (py < ws.r * TILE) continue;
          const ol = Math.max(ws.c * TILE, px);
          const or = Math.min(ws.c * TILE + TILE, px + TILE);
          if (or > ol) splashPts.push({ x: (ol + or) * 0.5, y: py });
        }
      }
      drawWaterfallSplashes(ctx, splashPts, time, animate, blackout);
    }

    // 4. Fireflies (z=25, above waterfall)
    for (let i = 0; i < fireflies.length; i++) {
      const f = fireflies[i];
      drawFirefly(ctx, f.x, f.y, blackout, time, animate, f.phase);
    }

    // 5. Terrain foreground (z=30): static # and = drawn IN FRONT of waterfall
    if (wfStarts.length > 0) {
      for (let r = 0; r < rows.length; r++) {
        const row = rows[r] || '';
        for (let c = 0; c < COLS; c++) {
          const ch = c < row.length ? row[c] : '.';
          if (ch === '#') drawBlock(ctx, c * TILE, r * TILE, c, r, blackout);
          else if (ch === '=') drawPlatformPlank(ctx, c * TILE, r * TILE, blackout);
        }
      }
    }

    // 6. Moving platforms (z=30, paint their own dark-blue waterfall overlap slice)
    for (let i = 0; i < movingRuns.length; i++) {
      const run = movingRuns[i];
      drawMovingTrack(ctx, run.start, run.row, run.length, time, animate, blackout, wfStarts);
    }

    // 7. Bubbles (z=30, always in front of waterfall)
    for (let i = 0; i < bubbles.length; i++) {
      const b = bubbles[i];
      if (showEffects && !blackout && !isDark) {
        drawGlowHalo(ctx, b.cx, b.cy, 17, '159, 220, 255', time, 2.4, 0.16, b.phase, 1);
      }
      drawBubble(ctx, b.x, b.y, time, animate, b.phase, blackout);
    }

    // 8. Dark overlay veil (z=50, NOT in _dark blackout rooms)
    if (isDark && !blackout && showDarkOverlay) {
      if (showEffects && (candles.length > 0 || fireflies.length > 0 || frogs.length > 0)) {
        drawDarkOverlayWithLights(ctx, candles, fireflies, frogs);
      } else {
        ctx.fillStyle = `rgba(3, 3, 10, ${DARK_OVERLAY_ALPHA})`;
        ctx.fillRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
      }
    }

    // 9. Above-overlay halos (z=55): bubble halos in dark rooms + fireball halos (also in _dark!)
    if (showEffects) {
      if (isDark && !blackout) {
        for (let i = 0; i < bubbles.length; i++) {
          const b = bubbles[i];
          drawGlowHalo(ctx, b.cx, b.cy, 17, '159, 220, 255', time, 2.4, 0.16, b.phase, 1);
        }
      }
      for (let i = 0; i < fireballs.length; i++) {
        drawGlowHalo(ctx, fireballs[i].bx, fireballs[i].by, 12, '255, 171, 58', time, 6.0, 0.16, 0, 1);
      }
    }

    // 10. Additive lighting layer (z=60): warm candle & cool firefly zones (NOT in _dark!)
    if (showEffects && !blackout && (candles.length > 0 || fireflies.length > 0)) {
      drawLightingAdditive(ctx, candles, fireflies, time, animate);
    }

    // 11. Subtle exit edge markers (editor helper)
    if (showExitMarkers && exitInfo) {
      if (exitInfo.left) {
        exitInfo.left.forEach(band => {
          const y = band.start * TILE;
          const h = (band.end - band.start + 1) * TILE;
          ctx.fillStyle = band.linked ? 'rgba(79, 170, 82, 0.28)' : 'rgba(242, 201, 76, 0.20)';
          ctx.fillRect(0, y, 5, h);
          ctx.fillStyle = band.linked ? '#4faa52' : '#f2c94c';
          ctx.fillRect(0, y, 2, h);
        });
      }
      if (exitInfo.right) {
        exitInfo.right.forEach(band => {
          const y = band.start * TILE;
          const h = (band.end - band.start + 1) * TILE;
          const color = band.toEnd ? '#f2c94c' : (band.linked ? '#4faa52' : '#c04a5c');
          ctx.fillStyle = band.toEnd
            ? 'rgba(242, 201, 76, 0.25)'
            : (band.linked ? 'rgba(79, 170, 82, 0.28)' : 'rgba(192, 74, 92, 0.28)');
          ctx.fillRect(SCREEN_WIDTH - 5, y, 5, h);
          ctx.fillStyle = color;
          ctx.fillRect(SCREEN_WIDTH - 2, y, 2, h);
        });
      }
    }

    // 12. Crisp 1px pixel grid overlay
    if (showGrid) {
      ctx.fillStyle = blackout ? 'rgba(255, 255, 255, 0.14)' : 'rgba(255, 255, 255, 0.08)';
      for (let c = 1; c < COLS; c++) {
        ctx.fillRect(c * TILE, 0, 1, SCREEN_HEIGHT);
      }
      for (let r = 1; r < ROWS; r++) {
        ctx.fillRect(0, r * TILE, SCREEN_WIDTH, 1);
      }
    }
  }

  /**
   * Draws a single 24x24 tile icon (palette buttons and hover ghost).
   */
  function drawSingleTile(ctx, ch, x, y, opts) {
    const o = opts || {};
    const c = o.c !== undefined ? o.c : 1;
    const r = o.r !== undefined ? o.r : 1;
    const time = o.time || 0;
    const animate = Boolean(o.animate);

    if (o.clearBg) {
      rect(ctx, x, y, TILE, TILE, BG_COLOR);
    }

    switch (ch) {
      case '#': drawBlock(ctx, x, y, c, r, false); break;
      case '=': drawPlatformPlank(ctx, x, y, false); break;
      case '-': {
        ctx.fillStyle = 'rgba(227, 176, 106, 0.20)';
        ctx.fillRect(x, y + 2, TILE, 7);
        ctx.strokeStyle = 'rgba(227, 176, 106, 0.8)';
        ctx.lineWidth = 1;
        ctx.setLineDash([2, 2]);
        ctx.strokeRect(x + 0.5, y + 1.5, TILE - 1, 9);
        ctx.setLineDash([]);
        drawPlatformPlank(ctx, x, y + 1, false);
        poly(ctx, [[x + 4, y + 17], [x + 8, y + 14], [x + 8, y + 20]], '#ffe9a3');
        poly(ctx, [[x + 20, y + 17], [x + 16, y + 14], [x + 16, y + 20]], '#ffe9a3');
        rect(ctx, x + 8, y + 16, 8, 2, '#ffe9a3');
        break;
      }
      case 'T': drawFallingBlock(ctx, x, y, c, r, false); break;
      case 'H': drawDoor(ctx, x, y, 'left', false); break;
      case '~': drawFern(ctx, x, y, 0, false); break;
      case 'o': drawRock(ctx, x, y, 0, false); break;
      case 'L': drawLock(ctx, x, y, false, false); break;
      case 'A': drawAxe(ctx, x, y, false); break;
      case 'K': drawKey(ctx, x, y); break;
      case 'S': drawFrog(ctx, x, y, time, animate, false, false); break;
      case '^': drawFloorSpike(ctx, x, y, false); break;
      case 'v': drawCeilingSpike(ctx, x, y, false); break;
      case 'B': drawBat(ctx, x, y, 0, false, time, animate, 0, false); break;
      case 'b': drawBat(ctx, x, y, 1, false, time, animate, 0, false); break;
      case 'V': drawWasp(ctx, x, y, time, animate, false); break;
      case '*': drawHedgehog(ctx, x, y, time, animate, false); break;
      case 'p': drawFish(ctx, x, y, time, false); break;
      case '<': drawFireTotem(ctx, x, y, c, r, -1, 1, time, animate, false); break;
      case '>': drawFireTotem(ctx, x, y, c, r, 1, 1, time, animate, false); break;
      case 'O': drawBubble(ctx, x, y, time, animate, 0, false); break;
      case 'a':
        ctx.save();
        ctx.beginPath();
        ctx.rect(x, y, TILE, TILE);
        ctx.clip();
        ctx.translate(x, y);
        drawWaterfallColumn(ctx, 0, 0, time, animate, false);
        ctx.restore();
        break;
      case 'i':
        drawGlowHalo(ctx, x + 12, y + 10, 12, '255, 168, 70', 0, 1, 0, 0, 1.3);
        drawCandle(ctx, x, y, false, time, animate);
        break;
      case 'l':
        drawGlowHalo(ctx, x + 12, y + 12, 10, '210, 240, 255', 0, 1, 0, 0, 1.4);
        drawFirefly(ctx, x, y, false, time, animate, 0);
        break;
      case '.':
        rect(ctx, x, y, TILE, TILE, BG_COLOR);
        ctx.fillStyle = 'rgba(255, 255, 255, 0.22)';
        ctx.fillRect(x + 11, y + 11, 2, 2);
        break;
      case ' ':
        rect(ctx, x, y, TILE, TILE, '#05060b');
        ctx.strokeStyle = 'rgba(130, 146, 185, 0.32)';
        ctx.lineWidth = 1;
        ctx.setLineDash([2, 2]);
        ctx.strokeRect(x + 3.5, y + 3.5, TILE - 7, TILE - 7);
        ctx.setLineDash([]);
        break;
      default:
        drawUnknownChar(ctx, x, y, ch);
        break;
    }
  }

  /**
   * Renders a slim strip showing the edge column of a neighbor room.
   */
  function renderEdgeStrip(ctx, rows, side, blackout) {
    const col = side === 'left' ? 0 : COLS - 1;
    ctx.imageSmoothingEnabled = false;
    rect(ctx, 0, 0, TILE, SCREEN_HEIGHT, BG_COLOR);
    if (!rows) return;

    const tempCanvas = document.createElement('canvas');
    tempCanvas.width = SCREEN_WIDTH;
    tempCanvas.height = SCREEN_HEIGHT;
    const tctx = tempCanvas.getContext('2d');
    renderRoom(tctx, rows, {
      showDarkOverlay: false,
      showEffects: false,
      showGrid: false,
      animate: false,
      blackout: Boolean(blackout)
    });
    ctx.drawImage(tempCanvas, col * TILE, 0, TILE, SCREEN_HEIGHT, 0, 0, TILE, SCREEN_HEIGHT);
  }

  global.MapRenderer = {
    TILE,
    COLS,
    ROWS,
    SCREEN_WIDTH,
    SCREEN_HEIGHT,
    DARK_OVERLAY_ALPHA,
    renderRoom,
    drawSingleTile,
    renderEdgeStrip
  };
})(window);
