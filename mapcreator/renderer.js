/*
 * Procedural 1:1 renderer for Frog Dungeon Escape.
 * Ports every _draw() routine from scripts/*.gd to HTML5 Canvas
 * at native 24x24 px per tile (384x216 full screen).
 */
(function (global) {
  'use strict';

  const TILE = 24;
  const COLS = 16;
  const ROWS = 9;
  const SCREEN_WIDTH = COLS * TILE;   // 384
  const SCREEN_HEIGHT = ROWS * TILE;  // 216
  const DARK_OVERLAY_ALPHA = 0.80;

  // Color constants ported directly from Godot scripts
  const BG_COLOR = '#0a0d16';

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

  const BAT_PALETTE = {
    red: { body: '#b23a48', dark: '#5e1f2a', wingTip: '#e0606f' },
    purpleOdd: { body: '#7b4bb2', dark: '#43276b', wingTip: '#a678d8' },
    purpleEven: { body: '#5a2aa8', dark: '#2f175f', wingTip: '#8a5ce6' }
  };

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

  // scripts/level.gd :: _draw_block
  function drawBlock(ctx, x, y, c, r) {
    const base = blockBaseColor(c, r);
    rect(ctx, x, y, TILE, TILE, base);
    rect(ctx, x, y, TILE, 3, '#5b6480');
    rect(ctx, x, y + TILE - 3, TILE, 3, '#222736');
    rect(ctx, x, y + 11, TILE, 2, '#2a2f3f');
    rect(ctx, x + 8, y, 2, 11, '#2a2f3f');
    rect(ctx, x + 16, y + 13, 2, 11, '#2a2f3f');
  }

  // scripts/level.gd :: _draw_platform & scripts/moving_platform.gd :: _draw
  function drawPlatformPlank(ctx, x, y) {
    rect(ctx, x, y, TILE, 7, '#c58b4a');
    rect(ctx, x, y, TILE, 2, '#e3b06a');
    rect(ctx, x, y + 7, TILE, 4, '#6b4326');
    rect(ctx, x + 11, y, 2, 7, '#9a6735');
  }

  // scripts/level.gd :: _draw_pit
  function drawFloorSpike(ctx, x, y) {
    rect(ctx, x, y, TILE, TILE, BG_COLOR);
    rect(ctx, x, y + 19, TILE, 5, '#262b3b');
    rect(ctx, x, y + 19, TILE, 1, '#454c66');
    rect(ctx, x, y + 23, TILE, 1, '#151925');
    for (let i = 0; i < 3; i++) {
      const cx = x + 6 + i * 6;
      const tipY = y + 8;
      const baseY = y + 20;
      const half = 3.5;
      poly(ctx, [[cx - half, baseY], [cx, tipY], [cx + half, baseY]], '#c04a5c');
      poly(ctx, [[cx, tipY], [cx + half, baseY], [cx + 1, baseY]], '#8a3042');
      poly(ctx, [[cx - half + 1, baseY], [cx, tipY + 1], [cx - 1.5, baseY]], '#e07a88');
      rect(ctx, cx - 1, tipY + 1, 2, 2, '#ffe1e6');
    }
  }

  // scripts/level.gd :: _draw_ceiling_pit
  function drawCeilingSpike(ctx, x, y) {
    rect(ctx, x, y, TILE, TILE, BG_COLOR);
    rect(ctx, x, y, TILE, 5, '#262b3b');
    rect(ctx, x, y, TILE, 1, '#454c66');
    rect(ctx, x, y + 5, TILE, 1, '#151925');
    for (let i = 0; i < 3; i++) {
      const cx = x + 6 + i * 6;
      const baseY = y + 4;
      const tipY = y + 16;
      const half = 3.5;
      poly(ctx, [[cx - half, baseY], [cx, tipY], [cx + half, baseY]], '#c04a5c');
      poly(ctx, [[cx, tipY], [cx + half, baseY], [cx + 1, baseY]], '#8a3042');
      poly(ctx, [[cx - half + 1, baseY], [cx, tipY], [cx - 1.5, baseY]], '#e07a88');
      rect(ctx, cx - 1, tipY - 3, 2, 2, '#ffe1e6');
    }
  }

  // scripts/level.gd :: _draw_door
  function drawDoor(ctx, x, y, sideHint) {
    rect(ctx, x, y, TILE, TILE, '#171b28');
    // Match level.gd exactly (yellow bar on left edge of tile)
    rect(ctx, x, y, 3, TILE, '#f2c94c');
    rect(ctx, x + 3, y, 2, TILE, '#7a6420');
    // Subtle translucent indicator if it's a right-edge door to help reading exit
    if (sideHint === 'right') {
      ctx.fillStyle = 'rgba(242, 201, 76, 0.08)';
      ctx.fillRect(x + 5, y, TILE - 5, TILE);
    }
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

  function drawFern(ctx, x, y, variant) {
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

  // scripts/rock.gd :: _draw
  function drawRockBand(ctx, x, y, yFrom, yTo, color) {
    ctx.fillStyle = color;
    for (let ry = yFrom; ry < yTo; ry++) {
      if (ry === 0 || ry === 23) {
        ctx.fillRect(x + 3, y + ry, 18, 1);
      } else if (ry === 1 || ry === 22) {
        ctx.fillRect(x + 1, y + ry, 22, 1);
      } else {
        ctx.fillRect(x, y + ry, 24, 1);
      }
    }
  }

  function drawRock(ctx, x, y) {
    drawRockBand(ctx, x, y, 0, 24, '#6a6f80');
    drawRockBand(ctx, x, y, 0, 6, '#9299ad');
    drawRockBand(ctx, x, y, 19, 24, '#444958');
    rect(ctx, x + 7, y + 10, 3, 6, '#4f5464');
    rect(ctx, x + 14, y + 13, 4, 3, '#4f5464');
  }

  // scripts/lock.gd :: _draw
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

  // scripts/icons.gd :: draw_axe
  function drawAxe(ctx, x, y) {
    // Positioned at (+4, +4) in level.gd
    const ox = x + 4;
    const oy = y + 4;
    rect(ctx, ox + 6, oy + 4, 4, 11, '#8b5a2b');
    rect(ctx, ox + 3, oy + 2, 10, 5, '#c4cbd3');
    rect(ctx, ox + 3, oy + 6, 3, 3, '#7f8994');
  }

  // scripts/icons.gd :: draw_key
  function drawKey(ctx, x, y) {
    // Positioned at (+4, +4) in key_pickup.gd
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

  // scripts/frog_art.gd :: draw_frog
  function drawFrog(ctx, x, y, time, animate) {
    const lean = 1; // facing right
    let drop = 0;
    let eyesClosed = false;
    let puff = 0;

    if (animate) {
      const cycle = time % 10;
      if (cycle > 9.75) eyesClosed = true;
      const headWave = Math.sin(time * 2.1);
      if (headWave > 0.65) drop = 1;
      const puffCycle = time % 5.5;
      if (puffCycle > 3.9 && puffCycle < 4.15) puff = 1;
      else if (puffCycle >= 4.15 && puffCycle < 4.5) puff = 2;
      else if (puffCycle >= 4.5 && puffCycle < 4.7) puff = 1;
    }

    rect(ctx, x + 1, y + 18, 6, 5, FROG.BODY_DARK);
    rect(ctx, x + 17, y + 18, 6, 5, FROG.BODY_DARK);
    rect(ctx, x + 2, y + 9, 20, 11, FROG.BODY);
    if (puff === 1) {
      rect(ctx, x + 4 + lean, y + 12, 16, 8, FROG.BELLY);
    } else if (puff === 2) {
      rect(ctx, x + 3 + lean, y + 11, 18, 9, FROG.BELLY);
    } else {
      rect(ctx, x + 5 + lean, y + 13, 14, 6, FROG.BELLY);
    }
    rect(ctx, x + 4, y + 5 + drop, 16, 9, FROG.BODY);

    if (puff === 1) {
      rect(ctx, x + 7 + lean, y + 11, 10, 4, FROG.BELLY_PUFF);
    } else if (puff === 2) {
      rect(ctx, x + 5 + lean, y + 11, 14, 6, FROG.BELLY_PUFF);
    }

    if (eyesClosed) {
      rect(ctx, x + 7 + lean, y + 6 + drop, 4, 2, FROG.BODY_DARK);
      rect(ctx, x + 13 + lean, y + 6 + drop, 4, 2, FROG.BODY_DARK);
    } else {
      rect(ctx, x + 7 + lean, y + 4 + drop, 4, 5, '#ffffff');
      rect(ctx, x + 13 + lean, y + 4 + drop, 4, 5, '#ffffff');
      rect(ctx, x + 8 + 2 * lean, y + 5 + drop, 2, 3, '#000000');
      rect(ctx, x + 14 + 2 * lean, y + 5 + drop, 2, 3, '#000000');
    }
    rect(ctx, x + 10, y + 10 + drop, 4, 2, FROG.BODY_DARK);
  }

  // scripts/bat.gd :: _draw
  function drawBat(ctx, x, y, variant, evenPurple, time, animate, phaseOffset) {
    const pal = variant === 0
      ? BAT_PALETTE.red
      : (evenPurple ? BAT_PALETTE.purpleEven : BAT_PALETTE.purpleOdd);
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

  // scripts/bubble_tile.gd :: _draw
  function drawBubble(ctx, x, y, time, animate, phaseOffset) {
    const t = time + (phaseOffset || 0);
    const rot = animate ? Math.sin(t * 1.8) * 0.12 : 0;
    const scale = animate ? 1.0 + Math.sin(t * 2.6) * 0.04 : 1.0;
    const radius = 9.0;

    ctx.save();
    ctx.translate(x + TILE * 0.5, y + TILE * 0.5);
    ctx.rotate(rot);
    ctx.scale(scale, scale);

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

  function drawFireTotem(ctx, x, y, c, r, dir, totemIndex, time, animate) {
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
    const base = blockBaseColor(c, r);
    const bands = [[0, 6], [6, 10], [10, 14], [14, 18], [18, 24]];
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

  // scripts/fireball.gd :: _draw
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
    if (Math.sin(time * 22.0) > 0) {
      rectFloat(ctx, cx - 1, cy - 3, 2, 2, '#ffd84a');
    }
    rectFloat(ctx, cx - 1, cy - 1, 2, 2, '#fff6b8');
  }

  // scripts/falling_block.gd :: _draw
  function drawFallingBlock(ctx, x, y, c, r) {
    drawBlock(ctx, x, y, c, r);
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

  // Planned waterfall tile 'a' (TODO Lote 8 — visual preview only)
  function drawWaterfallTile(ctx, x, y, isSource, time, animate) {
    const offset = animate ? Math.floor(time * 40) % 12 : 0;
    ctx.fillStyle = isSource ? 'rgba(56, 130, 214, 0.72)' : 'rgba(38, 102, 186, 0.50)';
    ctx.fillRect(x, y, TILE, TILE);
    if (isSource) {
      ctx.fillStyle = 'rgba(182, 226, 255, 0.85)';
      ctx.fillRect(x, y, TILE, 3);
      ctx.fillStyle = 'rgba(104, 178, 245, 0.85)';
      ctx.fillRect(x, y + 3, TILE, 2);
    }
    ctx.fillStyle = 'rgba(218, 242, 255, 0.65)';
    const streaks = [3, 9, 15, 20];
    for (let i = 0; i < streaks.length; i++) {
      const sx = x + streaks[i];
      const base = (offset + i * 5) % 12;
      ctx.fillRect(sx, y + base, 2, 6);
      if (base + 12 < TILE) {
        ctx.fillRect(sx, y + base + 12, 2, Math.min(6, TILE - (base + 12)));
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

  // Moving platform dashed track preview
  function drawMovingTrack(ctx, startCol, row, length, time, animate) {
    const x0 = startCol * TILE;
    const y0 = row * TILE;
    const trackW = length * TILE;

    // Track rail
    ctx.fillStyle = 'rgba(227, 176, 106, 0.14)';
    ctx.fillRect(x0, y0 + 2, trackW, 7);
    ctx.strokeStyle = 'rgba(227, 176, 106, 0.55)';
    ctx.lineWidth = 1;
    ctx.setLineDash([3, 3]);
    ctx.strokeRect(x0 + 0.5, y0 + 1.5, trackW - 1, 9);
    ctx.setLineDash([]);

    // End caps
    rect(ctx, x0, y0, 2, 11, 'rgba(227, 176, 106, 0.7)');
    rect(ctx, x0 + trackW - 2, y0, 2, 11, 'rgba(227, 176, 106, 0.7)');

    // Platform position (starts in the exact center and moves right first)
    const minX = x0;
    const maxX = x0 + (length - 1) * TILE;
    let px = (minX + maxX) * 0.5;
    if (animate && length > 1) {
      const span = maxX - minX;
      const speed = 48.0; // px/sec from moving_platform.gd
      const period = (span * 2) / speed;
      // Start at midpoint going right
      const halfSpan = span * 0.5;
      const tOffset = halfSpan / speed;
      const u = ((time + tOffset) % period + period) % period;
      const leg = u * speed;
      px = leg <= span ? minX + leg : maxX - (leg - span);
    }
    drawPlatformPlank(ctx, Math.round(px), y0);
  }

  function isSolidForFireball(ch) {
    return ch === '#' || ch === 'o' || ch === '~' || ch === 'L' || ch === '<' || ch === '>' || ch === 'T';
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
    const showExitMarkers = Boolean(opts.showExitMarkers);
    const exitInfo = opts.exitInfo || null;
    const isDark = global.MapParser ? global.MapParser.isDarkMap(rows) : false;

    ctx.imageSmoothingEnabled = false;
    rect(ctx, 0, 0, SCREEN_WIDTH, SCREEN_HEIGHT, BG_COLOR);

    if (!rows || rows.length === 0) return;

    // Collect metadata first (purple bat parity, totem parity, moving tracks, waterfall columns)
    const movingRuns = global.MapParser ? global.MapParser.platformRuns(rows) : [];
    const totemList = [];
    let purpleCount = 0;
    let totemCount = 0;

    // Base pass
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      for (let c = 0; c < COLS; c++) {
        const ch = c < row.length ? row[c] : '.';
        const x = c * TILE;
        const y = r * TILE;

        switch (ch) {
          case '#':
            drawBlock(ctx, x, y, c, r);
            break;
          case '=':
            drawPlatformPlank(ctx, x, y);
            break;
          case '^':
            drawFloorSpike(ctx, x, y);
            break;
          case 'v':
            drawCeilingSpike(ctx, x, y);
            break;
          case 'H':
            drawDoor(ctx, x, y, c === 15 ? 'right' : 'left');
            break;
          case '~':
            drawFern(ctx, x, y, r % 2);
            break;
          case 'o':
            drawRock(ctx, x, y);
            break;
          case 'L': {
            const hasAbove = r > 0 && rows[r - 1] && rows[r - 1][c] === 'L';
            const hasBelow = r + 1 < rows.length && rows[r + 1] && rows[r + 1][c] === 'L';
            drawLock(ctx, x, y, hasAbove, hasBelow);
            break;
          }
          case 'A':
            drawAxe(ctx, x, y);
            break;
          case 'K':
            drawKey(ctx, x, y);
            break;
          case 'S':
            drawFrog(ctx, x, y, time, animate);
            break;
          case 'B':
            drawBat(ctx, x, y, 0, false, time, animate, (c * 0.37 + r * 0.19));
            break;
          case 'b':
            purpleCount++;
            drawBat(ctx, x, y, 1, purpleCount % 2 === 0, time, animate, (c * 0.41 + r * 0.23));
            break;
          case '<':
          case '>': {
            totemCount++;
            const dir = ch === '>' ? 1 : -1;
            drawFireTotem(ctx, x, y, c, r, dir, totemCount, time, animate);
            totemList.push({ c, r, dir, index: totemCount });
            break;
          }
          case 'T':
            drawFallingBlock(ctx, x, y, c, r);
            break;
          case 'O':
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

    // Moving platforms (drawn over track rails)
    for (let i = 0; i < movingRuns.length; i++) {
      const run = movingRuns[i];
      drawMovingTrack(ctx, run.start, run.row, run.length, time, animate);
    }

    // Bubbles (z_index = 2 in Godot)
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      for (let c = 0; c < COLS; c++) {
        if (c < row.length && row[c] === 'O') {
          drawBubble(ctx, c * TILE, r * TILE, time, animate, c * 0.55 + r * 0.31);
        }
      }
    }

    // Live fireballs emitted by totems when animation is enabled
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
            // Stop at solid tiles
            const stepCol = Math.floor(bx / TILE);
            let blocked = false;
            const startC = tm.c + tm.dir;
            for (let cc = startC; tm.dir > 0 ? cc <= stepCol : cc >= stepCol; cc += tm.dir) {
              if (cc >= 0 && cc < COLS && rows[tm.r] && isSolidForFireball(rows[tm.r][cc])) {
                blocked = true;
                break;
              }
            }
            if (!blocked) {
              drawFireball(ctx, bx, by, tm.dir, time);
            }
          }
        }
      }
    }

    // Waterfall columns ('a' preview — flows down to bottom)
    const activeWaterfallCols = new Array(COLS).fill(false);
    for (let r = 0; r < rows.length; r++) {
      const row = rows[r] || '';
      for (let c = 0; c < COLS; c++) {
        const ch = c < row.length ? row[c] : '.';
        if (ch === 'a') {
          activeWaterfallCols[c] = true;
          drawWaterfallTile(ctx, c * TILE, r * TILE, true, time, animate);
        } else if (activeWaterfallCols[c]) {
          drawWaterfallTile(ctx, c * TILE, r * TILE, false, time, animate);
        }
      }
    }

    // Dark room overlay matching level.gd (DARK_OVERLAY_ALPHA = 0.80)
    if (isDark && showDarkOverlay) {
      ctx.fillStyle = `rgba(3, 3, 10, ${DARK_OVERLAY_ALPHA})`;
      ctx.fillRect(0, 0, SCREEN_WIDTH, SCREEN_HEIGHT);
    }

    // Optional edge exit highlights (matching derive_links)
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

    // Crisp 1px pixel grid overlay
    if (showGrid) {
      ctx.fillStyle = 'rgba(255, 255, 255, 0.08)';
      for (let c = 1; c < COLS; c++) {
        ctx.fillRect(c * TILE, 0, 1, SCREEN_HEIGHT);
      }
      for (let r = 1; r < ROWS; r++) {
        ctx.fillRect(0, r * TILE, SCREEN_WIDTH, 1);
      }
    }
  }

  /**
   * Draws a single 24x24 tile icon (used for palette buttons and hover ghost).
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
      case '#': drawBlock(ctx, x, y, c, r); break;
      case '=': drawPlatformPlank(ctx, x, y); break;
      case '-': {
        ctx.fillStyle = 'rgba(227, 176, 106, 0.20)';
        ctx.fillRect(x, y + 2, TILE, 7);
        ctx.strokeStyle = 'rgba(227, 176, 106, 0.8)';
        ctx.lineWidth = 1;
        ctx.setLineDash([2, 2]);
        ctx.strokeRect(x + 0.5, y + 1.5, TILE - 1, 9);
        ctx.setLineDash([]);
        drawPlatformPlank(ctx, x, y + 1);
        // Tiny arrows
        ctx.fillStyle = '#ffe9a3';
        poly(ctx, [[x + 4, y + 17], [x + 8, y + 14], [x + 8, y + 20]], '#ffe9a3');
        poly(ctx, [[x + 20, y + 17], [x + 16, y + 14], [x + 16, y + 20]], '#ffe9a3');
        rect(ctx, x + 8, y + 16, 8, 2, '#ffe9a3');
        break;
      }
      case 'T': drawFallingBlock(ctx, x, y, c, r); break;
      case 'H': drawDoor(ctx, x, y, 'left'); break;
      case '~': drawFern(ctx, x, y, 0); break;
      case 'o': drawRock(ctx, x, y); break;
      case 'L': drawLock(ctx, x, y, false, false); break;
      case 'A': drawAxe(ctx, x, y); break;
      case 'K': drawKey(ctx, x, y); break;
      case 'S': drawFrog(ctx, x, y, time, animate); break;
      case '^': drawFloorSpike(ctx, x, y); break;
      case 'v': drawCeilingSpike(ctx, x, y); break;
      case 'B': drawBat(ctx, x, y, 0, false, time, animate, 0); break;
      case 'b': drawBat(ctx, x, y, 1, false, time, animate, 0); break;
      case '<': drawFireTotem(ctx, x, y, c, r, -1, 1, time, animate); break;
      case '>': drawFireTotem(ctx, x, y, c, r, 1, 1, time, animate); break;
      case 'O': drawBubble(ctx, x, y, time, animate, 0); break;
      case 'a': drawWaterfallTile(ctx, x, y, true, time, animate); break;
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
  function renderEdgeStrip(ctx, rows, side) {
    const col = side === 'left' ? 0 : COLS - 1;
    ctx.imageSmoothingEnabled = false;
    rect(ctx, 0, 0, TILE, SCREEN_HEIGHT, BG_COLOR);
    if (!rows) return;

    const tempCanvas = document.createElement('canvas');
    tempCanvas.width = SCREEN_WIDTH;
    tempCanvas.height = SCREEN_HEIGHT;
    const tctx = tempCanvas.getContext('2d');
    renderRoom(tctx, rows, { showDarkOverlay: false, showGrid: false, animate: false });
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
