/* Extracted from doomscroll-design-system.html */

  lucide.createIcons();

  /* ==========================================================
     PARTICLE ENGINE
     ========================================================== */
  const canvas = document.getElementById('particleCanvas');
  const ctx = canvas.getContext('2d');
  let particles = [];
  let rafId = null;
  let dpr = window.devicePixelRatio || 1;
  const prefersReducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  function resizeCanvas() {
    dpr = window.devicePixelRatio || 1;
    canvas.width = window.innerWidth * dpr;
    canvas.height = window.innerHeight * dpr;
    canvas.style.width = window.innerWidth + 'px';
    canvas.style.height = window.innerHeight + 'px';
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }
  resizeCanvas();
  window.addEventListener('resize', () => { if (rafId !== null) return; resizeCanvas(); });

  const PALETTES = {
    green:  ['#58CC02', '#89E219', '#A8F060', '#DBF8C5', '#46A302'],
    blue:   ['#1CB0F6', '#4FC3F7', '#7DD8FF', '#DDF4FF', '#1899D6'],
    orange: ['#FF9600', '#FFB74D', '#FFD54F', '#FFE082', '#CC7A00'],
    red:    ['#FF4B4B', '#FF6B6B', '#FF9E9E', '#FFEBEB', '#EA2B2B'],
    purple: ['#CE82FF', '#D9A6FF', '#E8C5FF', '#F3E8FF', '#A568CC'],
    yellow: ['#FFC800', '#FFD54F', '#FFE082', '#FFF8E0', '#D9A800']
  };
  function rand(a,b){ return Math.random()*(b-a)+a; }
  function pick(a){ return a[Math.floor(Math.random()*a.length)]; }

  function spawnBurst(x, y, colors, intensity=1) {
    const count = Math.round(28 * intensity);
    for (let i=0; i<count; i++) {
      const angle = (Math.PI*2*i)/count + rand(-0.3,0.3);
      const speed = rand(2.5,7)*intensity;
      particles.push({ x, y, vx: Math.cos(angle)*speed, vy: Math.sin(angle)*speed, gravity: 0.18, life: 0, maxLife: rand(45,80), size: rand(3,7), color: pick(colors), type: 'circle', rotation: 0, vr: 0, drag: 0.97 });
    }
  }
  function spawnRise(x, y, colors, intensity=1) {
    for (let i=0; i<Math.round(18*intensity); i++) {
      particles.push({ x: x+rand(-40,40), y: y+rand(-6,6), vx: rand(-1.2,1.2), vy: rand(-4,-1.5)*intensity, gravity: -0.02, life: 0, maxLife: rand(60,110), size: rand(3,9), color: pick(colors), type: 'bubble', rotation: 0, vr: 0, drag: 0.99, wobble: rand(0,Math.PI*2) });
    }
  }
  function spawnEmbers(x, y, colors, intensity=1) {
    for (let i=0; i<Math.round(22*intensity); i++) {
      particles.push({ x: x+rand(-30,30), y: y+rand(-4,4), vx: rand(-1.5,1.5), vy: rand(-3.5,-1)*intensity, gravity: -0.06, life: 0, maxLife: rand(50,95), size: rand(2,6), color: pick(colors), type: 'ember', rotation: 0, vr: 0, drag: 0.98, flicker: rand(0,Math.PI*2) });
    }
    particles.push({ x, y, vx: 0, vy: 0, gravity: 0, life: 0, maxLife: 30, size: 8, color: pick(colors), type: 'ring', rotation: 0, vr: 0, drag: 1 });
  }
  function spawnShockwave(x, y, colors, intensity=1) {
    for (let r=0; r<3; r++) particles.push({ x, y, vx: 0, vy: 0, gravity: 0, life: 0, maxLife: 35+r*8, size: 6+r*4, color: pick(colors), type: 'ring', rotation: 0, vr: 0, drag: 1 });
    for (let i=0; i<Math.round(20*intensity); i++) {
      const angle = (Math.PI*2*i)/Math.round(20*intensity);
      const speed = rand(4,9)*intensity;
      particles.push({ x, y, vx: Math.cos(angle)*speed, vy: Math.sin(angle)*speed, gravity: 0.05, life: 0, maxLife: rand(35,55), size: rand(2,5), color: pick(colors), type: 'spark', rotation: angle, vr: rand(-0.2,0.2), drag: 0.94 });
    }
  }
  function spawnSparkle(x, y, colors, intensity=1) {
    for (let i=0; i<Math.round(16*intensity); i++) {
      const angle = rand(0,Math.PI*2);
      const dist = rand(20,80);
      particles.push({ x: x+Math.cos(angle)*dist, y: y+Math.sin(angle)*dist, vx: rand(-0.5,0.5), vy: rand(-0.5,0.5), gravity: 0, life: 0, maxLife: rand(50,90), size: rand(6,14), color: pick(colors), type: 'star', rotation: rand(0,Math.PI*2), vr: rand(-0.15,0.15), drag: 0.99, pulse: rand(0,Math.PI*2) });
    }
  }
  function spawnConfetti(x, y, colors, intensity=1) {
    for (let i=0; i<Math.round(40*intensity); i++) {
      particles.push({ x: x+rand(-80,80), y: y+rand(-20,20), vx: rand(-3,3), vy: rand(-8,-2), gravity: 0.15, life: 0, maxLife: rand(80,140), size: rand(4,8), color: pick(colors), type: 'confetti', rotation: rand(0,Math.PI*2), vr: rand(-0.3,0.3), drag: 0.98, ratio: rand(0.4,0.8) });
    }
  }
  /* --- UNIQUE SWITCH PARTICLES --- */
  function spawnSparks(x, y, colors, intensity=1) {
    const count = Math.round(14 * intensity);
    for (let i=0; i<count; i++) {
      /* Shoot upwards in a semi-circle like a broken power line */
      const angle = rand(-Math.PI, 0);
      const speed = rand(5, 12) * intensity;
      particles.push({
        x, y,
        vx: Math.cos(angle) * speed,
        vy: Math.sin(angle) * speed,
        gravity: 0.5,          /* Heavy gravity so they drop fast */
        life: 0,
        maxLife: rand(15, 30), /* Very short lifespan */
        size: rand(1.5, 3),
        color: pick(colors),
        type: 'spark',
        rotation: angle,
        vr: rand(-0.2, 0.2),
        drag: 0.94
      });
    }
  }

  function spawnPuffs(x, y, colors, intensity=1) {
    const count = Math.round(8 * intensity);
    for (let i=0; i<count; i++) {
      particles.push({
        x: x + rand(-10, 10),
        y: y + rand(-4, 4),
        vx: rand(-1.5, 1.5),
        vy: rand(-2, 0),
        gravity: -0.05,        /* Drifts upward slightly */
        life: 0,
        maxLife: rand(30, 50),
        size: rand(4, 8),
        color: pick(colors),
        type: 'puff',
        rotation: 0,
        vr: 0,
        drag: 0.96
      });
    }
  }

  /* --- CARTOON CEL-SHADED SMOKE (Sakuga Style) --- */
  function spawnCelSmoke(x, y, fillColor, strokeColor, intensity=1) {
    const count = Math.round(6 * intensity); /* Fewer particles — each one is a multi-lobed cloud */
    for (let i=0; i<count; i++) {
      const angle = rand(0, Math.PI * 2);
      const dist = rand(4, 10);

      particles.push({
        x: x + Math.cos(angle) * dist,
        y: y + Math.sin(angle) * dist,
        vx: Math.cos(angle) * rand(1, 3),
        vy: Math.sin(angle) * rand(1, 3) - 1,
        gravity: -0.02,
        life: 0,
        maxLife: rand(25, 35), /* Short, snappy lifespan */
        size: rand(4, 6),      /* Start small */
        color: fillColor,
        borderColor: strokeColor,
        type: 'cel-smoke',
        rotation: rand(0, Math.PI * 2), /* Randomize cloud direction */
        vr: rand(-0.05, 0.05),
        drag: 0.88
      });
    }
  }

  /* --- STREAK FLAME BURST (curving glowing embers + hot sparks) --- */
  function spawnFlameBurst(x, y, colors, intensity=1) {
    const emberCount = Math.round(16 * intensity);
    for (let i=0; i<emberCount; i++) {
      const spread = rand(-Math.PI * 0.85, -Math.PI * 0.15);
      const speed = rand(1.8, 5.2) * intensity;
      particles.push({
        x: x + rand(-8, 8),
        y: y + rand(-6, 4),
        vx: Math.cos(spread) * speed,
        vy: Math.sin(spread) * speed - rand(0.6, 1.8),
        gravity: -0.055,
        life: 0,
        maxLife: rand(34, 62),
        size: rand(2.2, 4.8) * Math.min(1.2, 0.75 + intensity * 0.25),
        color: pick(colors),
        type: 'flame-ember',
        rotation: 0,
        vr: 0,
        drag: 0.96,
        wobble: rand(0, Math.PI * 2),
        wobbleSpeed: rand(0.14, 0.26),
        flicker: rand(0, Math.PI * 2)
      });
    }
    const sparkCount = Math.round(8 * intensity);
    for (let i=0; i<sparkCount; i++) {
      const angle = rand(-Math.PI * 0.92, -Math.PI * 0.08);
      const speed = rand(4.5, 8.5) * intensity;
      particles.push({
        x, y: y - 2,
        vx: Math.cos(angle) * speed,
        vy: Math.sin(angle) * speed,
        gravity: 0.22,
        life: 0,
        maxLife: rand(18, 32),
        size: rand(1.4, 2.6),
        color: pick(['#FFF8E0', '#FFE066', '#FFC800', '#FF9600']),
        type: 'spark',
        rotation: angle,
        vr: rand(-0.15, 0.15),
        drag: 0.93
      });
    }
  }

  function spawnFrostBurst(x, y, colors, intensity=1) {
    const count = Math.round(12 * intensity);
    for (let i=0; i<count; i++) {
      const angle = (Math.PI * 2 * i) / count + rand(-0.25, 0.25);
      const speed = rand(1.6, 4.2) * intensity;
      particles.push({
        x: x + rand(-4, 4),
        y: y + rand(-4, 4),
        vx: Math.cos(angle) * speed,
        vy: Math.sin(angle) * speed - 0.8,
        gravity: -0.02,
        life: 0,
        maxLife: rand(36, 60),
        size: rand(3.5, 7.5),
        color: pick(colors),
        type: 'star',
        rotation: rand(0, Math.PI * 2),
        vr: rand(-0.12, 0.12),
        drag: 0.95,
        pulse: rand(0, Math.PI * 2)
      });
    }
  }

  const SPAWNERS = { burst: spawnBurst, rise: spawnRise, embers: spawnEmbers, shockwave: spawnShockwave, sparkle: spawnSparkle, confetti: spawnConfetti, sparks: spawnSparks, puffs: spawnPuffs, celSmoke: spawnCelSmoke, flameBurst: spawnFlameBurst, frostBurst: spawnFrostBurst };

  function drawStar(cx, cy, r, rot) {
    ctx.save(); ctx.translate(cx,cy); ctx.rotate(rot); ctx.beginPath();
    for (let i=0; i<8; i++) {
      const a = (Math.PI*i)/4 - Math.PI/2;
      const rad = i%2 === 0 ? r : r*0.4;
      i === 0 ? ctx.moveTo(Math.cos(a)*rad, Math.sin(a)*rad) : ctx.lineTo(Math.cos(a)*rad, Math.sin(a)*rad);
    }
    ctx.closePath(); ctx.fill(); ctx.restore();
  }

  function tick() {
    ctx.clearRect(0,0,canvas.width/dpr,canvas.height/dpr);
    const alive = [];
    for (let i=0; i<particles.length; i++) {
      const p = particles[i];
      p.life++;
      if (p.life >= p.maxLife) continue;
      const progress = p.life/p.maxLife;
      let alpha = 1;
      if (p.type === 'ring') { p.size += 3; alpha = 1-progress; }
      else {
        p.vy += p.gravity; p.vx *= p.drag; p.vy *= p.drag;
        p.x += p.vx; p.y += p.vy; p.rotation += p.vr;
        if (p.type === 'bubble') { p.wobble += 0.08; p.x += Math.sin(p.wobble)*0.6; alpha = 1-progress; }
        else if (p.type === 'ember') { p.flicker += 0.25; alpha = (1-progress)*(0.6+Math.sin(p.flicker)*0.4); }
        else if (p.type === 'flame-ember') {
          p.wobble += p.wobbleSpeed;
          p.flicker += 0.32;
          p.x += Math.sin(p.wobble) * 0.75;
          alpha = (1 - Math.pow(progress, 1.6)) * (0.72 + Math.sin(p.flicker) * 0.28);
        }
        else if (p.type === 'puff') { p.size += 0.3; alpha = (1 - progress) * 0.7; }
        else if (p.type === 'cel-smoke') { alpha = 1; } /* No fading — scaling handles the pop-out */
        else if (p.type === 'star') { p.pulse += 0.15; alpha = (1-progress)*(0.5+Math.sin(p.pulse)*0.5); }
        else if (p.type === 'confetti') { alpha = 1-Math.pow(progress,3); }
        else { alpha = 1-Math.pow(progress,2); }
      }
      ctx.globalAlpha = Math.max(0, alpha);
      ctx.fillStyle = p.color;
      if (p.type === 'ring') { ctx.strokeStyle = p.color; ctx.lineWidth = 3*(1-progress)+1; ctx.beginPath(); ctx.arc(p.x,p.y,p.size,0,Math.PI*2); ctx.stroke(); }
      else if (p.type === 'star') { drawStar(p.x,p.y,p.size,p.rotation); }
      else if (p.type === 'confetti') { ctx.save(); ctx.translate(p.x,p.y); ctx.rotate(p.rotation); ctx.fillRect(-p.size/2,-p.size*p.ratio/2,p.size,p.size*p.ratio); ctx.restore(); }
      else if (p.type === 'spark') { ctx.save(); ctx.translate(p.x,p.y); ctx.rotate(p.rotation); ctx.fillRect(-p.size*2,-p.size/2,p.size*3,p.size); ctx.restore(); }
      else if (p.type === 'puff') { ctx.beginPath(); ctx.arc(p.x,p.y,p.size,0,Math.PI*2); ctx.fill(); }
      else if (p.type === 'flame-ember') {
        const radius = Math.max(0.5, p.size * (1 - progress * 0.65));
        /* Soft outer glow */
        ctx.globalAlpha = Math.max(0, alpha * 0.35);
        ctx.fillStyle = p.color;
        ctx.beginPath();
        ctx.arc(p.x, p.y, radius * 2.1, 0, Math.PI * 2);
        ctx.fill();
        /* Solid ember body */
        ctx.globalAlpha = Math.max(0, alpha);
        ctx.fillStyle = p.color;
        ctx.beginPath();
        ctx.arc(p.x, p.y, radius, 0, Math.PI * 2);
        ctx.fill();
        /* Hot cream center */
        ctx.fillStyle = '#FFFBE6';
        ctx.beginPath();
        ctx.arc(p.x, p.y, radius * 0.45, 0, Math.PI * 2);
        ctx.fill();
      }
      else if (p.type === 'cel-smoke') {
        /* Grow slightly for most of life, then snap out of existence at the end */
        let scale = 1;
        if (progress < 0.8) {
          scale = 0.8 + (progress * 0.625); /* 0.8 -> 1.3, continuous at the 80% cutoff */
        } else {
          scale = (1 - progress) / 0.2 * 1.3; /* Rapidly shrinks to 0 in the last 20% */
        }

        const b = p.size * scale;
        const t = 2.5; /* Thickness of the cartoon outline */

        ctx.save();
        ctx.translate(p.x, p.y);
        ctx.rotate(p.rotation);

        /* 1. Thick outline: overlapping circles in border color */
        ctx.fillStyle = p.borderColor;
        ctx.beginPath();
        ctx.arc(0, 0, b + t, 0, Math.PI * 2);
        ctx.arc(-b * 0.6, -b * 0.4, b * 0.6 + t, 0, Math.PI * 2);
        ctx.arc(b * 0.5, -b * 0.5, b * 0.7 + t, 0, Math.PI * 2);
        ctx.arc(b * 0.6, b * 0.3, b * 0.5 + t, 0, Math.PI * 2);
        ctx.arc(-b * 0.5, b * 0.5, b * 0.55 + t, 0, Math.PI * 2);
        ctx.fill();

        /* 2. Solid fill: same circles in fill color, hiding the inner lines */
        ctx.fillStyle = p.color;
        ctx.beginPath();
        ctx.arc(0, 0, b, 0, Math.PI * 2);
        ctx.arc(-b * 0.6, -b * 0.4, b * 0.6, 0, Math.PI * 2);
        ctx.arc(b * 0.5, -b * 0.5, b * 0.7, 0, Math.PI * 2);
        ctx.arc(b * 0.6, b * 0.3, b * 0.5, 0, Math.PI * 2);
        ctx.arc(-b * 0.5, b * 0.5, b * 0.55, 0, Math.PI * 2);
        ctx.fill();

        /* 3. Sakuga highlight: solid white, sharp edge */
        if (b > 2) {
          ctx.fillStyle = 'rgba(255, 255, 255, 0.7)';
          ctx.beginPath();
          ctx.arc(-b * 0.6, -b * 0.5, b * 0.25, 0, Math.PI * 2);
          ctx.fill();
        }

        ctx.restore();
      }
      else { ctx.beginPath(); ctx.arc(p.x,p.y,p.size,0,Math.PI*2); ctx.fill(); }
      alive.push(p);
    }
    ctx.globalAlpha = 1;
    particles = alive;
    if (particles.length > 0) rafId = requestAnimationFrame(tick);
    else rafId = null;
  }
  function startLoop() { if (!rafId) rafId = requestAnimationFrame(tick); }

  function fireParticlesFrom(el, variant, intensity=1) {
    if (prefersReducedMotion) return;
    let palette = PALETTES.green;
    if (el.classList.contains('btn-info')) palette = PALETTES.blue;
    else if (el.classList.contains('btn-warning')) palette = PALETTES.orange;
    else if (el.classList.contains('btn-danger')) palette = PALETTES.red;
    else if (el.classList.contains('btn-premium')) palette = PALETTES.purple;
    const rect = el.getBoundingClientRect();
    const spawner = SPAWNERS[variant] || spawnBurst;
    spawner(rect.left + rect.width/2, rect.top + rect.height/2, palette, intensity);
    startLoop();
  }

  /* Wire celebration buttons only — utility buttons get no particles */
  document.querySelectorAll('[data-particle]').forEach(btn => {
    btn.addEventListener('click', () => {
      fireParticlesFrom(btn, btn.dataset.particle, parseFloat(btn.dataset.intensity) || 1);
    });
  });

  /* ==========================================================
     STREAK PILLS — interactive ignition, count pop & embers
     ========================================================== */
  document.querySelectorAll('[data-streak-pill]').forEach(pill => {
    let resetTimer = null;
    pill.addEventListener('click', () => {
      const flameEl = pill.querySelector('.streak-flame-container') || pill;
      const rect = flameEl.getBoundingClientRect();
      const fx = rect.left + rect.width / 2;
      const fy = rect.top + rect.height * 0.42;

      if (pill.classList.contains('inactive')) {
        /* Unlit match-strike wiggle + cool grey cel-smoke puff */
        pill.classList.remove('is-shaking');
        void pill.offsetWidth;
        pill.classList.add('is-shaking');
        clearTimeout(resetTimer);
        resetTimer = setTimeout(() => pill.classList.remove('is-shaking'), 420);
        if (!prefersReducedMotion) {
          spawnCelSmoke(fx, fy, '#E5E5E5', '#8A9AA3', 0.85);
          startLoop();
        }
        return;
      }

      /* Retrigger CSS ignition flare + ring burst + number pop */
      pill.classList.remove('is-igniting');
      void pill.offsetWidth;
      pill.classList.add('is-igniting');
      clearTimeout(resetTimer);
      resetTimer = setTimeout(() => pill.classList.remove('is-igniting'), 600);

      const isFrozen = pill.classList.contains('frozen');
      const isBlazing = pill.classList.contains('blazing');
      const isSm = pill.classList.contains('sm');
      const isLg = pill.classList.contains('lg');

      /* Increment active & blazing streak counters on click */
      if (!isFrozen) {
        const countEl = pill.querySelector('.streak-count');
        if (countEl) {
          const current = parseInt(countEl.textContent.replace(/,/g, ''), 10);
          if (!Number.isNaN(current)) {
            countEl.textContent = (current + 1).toLocaleString();
          }
        }
      }

      if (!prefersReducedMotion) {
        if (isFrozen) {
          spawnFrostBurst(fx, fy, ['#1CB0F6', '#4FC3F7', '#7DD8FF', '#DDF4FF', '#FFFFFF'], 1);
        } else {
          const intensity = isLg ? 1.45 : isBlazing ? 1.25 : isSm ? 0.85 : 1.05;
          const firePalette = isBlazing
            ? ['#FF3D00', '#FF6D00', '#FF9600', '#FFC800', '#FFF282']
            : ['#FF6D00', '#FF9600', '#FFC800', '#FFE066', '#FFF5CC'];
          spawnFlameBurst(fx, fy, firePalette, intensity);
        }
        startLoop();
      }
    });
  });

  /* ==========================================================
     CUSTOM SELECT
     ========================================================== */
  document.querySelectorAll('[data-select]').forEach(sel => {
    const trigger = sel.querySelector('.custom-select-trigger');
    const label = sel.querySelector('.custom-select-label');
    const options = sel.querySelectorAll('.custom-select-option');
    trigger.addEventListener('click', e => { e.stopPropagation(); sel.classList.toggle('open'); });
    options.forEach(opt => {
      opt.addEventListener('click', () => {
        label.textContent = opt.querySelector('span').textContent;
        options.forEach(o => o.classList.remove('selected'));
        opt.classList.add('selected');
        sel.classList.remove('open');
      });
    });
    document.addEventListener('click', e => { if (!sel.contains(e.target)) sel.classList.remove('open'); });
  });

  /* ==========================================================
     TOGGLE
     ========================================================== */
  document.querySelectorAll('[data-toggle]').forEach(t => {
    if (t.disabled) return;
    t.addEventListener('click', () => {
      const wasOn = t.classList.contains('on');
      t.classList.toggle('on');

      if (!prefersReducedMotion) {
        const rect = t.getBoundingClientRect();
        /* Center of the knob before the toggle animates: right when ON, left when OFF */
        const knobX = wasOn ? rect.left + rect.width - 16 : rect.left + 16;
        const centerY = rect.top + rect.height / 2;

        if (!wasOn) {
          /* Turning ON -> green cel-shaded smoke */
          spawnCelSmoke(knobX, centerY, '#89E219', '#58A700', 1);
        } else {
          /* Turning OFF -> grey cel-shaded smoke */
          spawnCelSmoke(knobX, centerY, '#E5E5E5', '#777777', 1);
        }
        startLoop();
      }
    });
  });

  /* ==========================================================
     NATIVE CHECKBOX & RADIO — sync visual with native state
     ========================================================== */
  document.querySelectorAll('.checkbox-row input[type="checkbox"]').forEach(input => {
    const visual = input.parentElement.querySelector('.checkbox');
    function sync() {
      visual.classList.toggle('checked', input.checked);
      if (input.indeterminate) visual.classList.add('indeterminate');
      else visual.classList.remove('indeterminate');
    }
    input.addEventListener('change', sync);
    sync();
  });
  document.querySelectorAll('.radio-row input[type="radio"]').forEach(input => {
    const visual = input.parentElement.querySelector('.radio');
    function sync() {
      visual.classList.toggle('checked', input.checked);
    }
    input.addEventListener('change', sync);
    sync();
  });

  /* ==========================================================
     SLIDER — custom visual thumb + click-to-jump bounce
     ========================================================== */
  document.querySelectorAll('[data-slider]').forEach(slider => {
    const wrap = slider.closest('[data-slider-wrap]');
    const fill = wrap.querySelector('.slider-fill');
    const thumb = wrap.querySelector('.slider-thumb');
    const bubble = wrap.querySelector('.slider-value-bubble');
    const container = wrap.querySelector('.slider-container');
    const min = parseFloat(slider.min) || 0;
    const max = parseFloat(slider.max) || 100;

    let isAnimating = false;
    let rafId = null;

    /* Position the visual thumb + fill + bubble from the input's value */
    function update() {
      const value = parseFloat(slider.value);
      const pct = (value - min) / (max - min);
      const cw = container.offsetWidth;

      fill.style.width = (pct * 100) + '%';

      /* Track spans from x=14 to x=(width-14); thumb center follows the same range */
      const thumbCenter = 14 + (cw - 28) * pct;
      thumb.style.left = thumbCenter + 'px';

      /* Clamp bubble so it never overflows at 0% / 100% */
      const clamped = Math.max(24, Math.min(cw - 24, thumbCenter));
      bubble.style.left = clamped + 'px';
      bubble.textContent = Math.round(value);
    }

    /* Animate the input's value from current → target with a smooth ease.
       The visual blob bounce is handled entirely by CSS on .is-bouncing. */
    function animateTo(targetValue, duration = 500) {
      if (isAnimating) return;
      isAnimating = true;

      const startValue = parseFloat(slider.value);
      const startTime = performance.now();
      const range = targetValue - startValue;

      wrap.classList.add('is-bouncing');

      function frame(now) {
        const t = Math.min((now - startTime) / duration, 1);
        /* easeOutCubic — fast start, gentle settle. Value never overshoots. */
        const eased = 1 - Math.pow(1 - t, 3);
        slider.value = startValue + range * eased;
        update();

        if (t < 1) {
          rafId = requestAnimationFrame(frame);
        } else {
          slider.value = targetValue;
          update();
          isAnimating = false;
          rafId = null;
          /* Let the CSS bounce finish, then clear the class */
          setTimeout(() => wrap.classList.remove('is-bouncing'), 100);
        }
      }
      rafId = requestAnimationFrame(frame);
    }

    /* Live update on every native input change (drag, keyboard, animation) */
    slider.addEventListener('input', update);

    /* Intercept pointerdown — track click animates, thumb click drags */
    slider.addEventListener('pointerdown', (e) => {
      if (isAnimating) return;

      const rect = slider.getBoundingClientRect();
      const clickX = e.clientX - rect.left;
      const value = parseFloat(slider.value);
      const pct = (value - min) / (max - min);
      const thumbX = 14 + (rect.width - 28) * pct;

      /* If pointer is far from the thumb, treat as track click */
      if (Math.abs(clickX - thumbX) > 22) {
        e.preventDefault();
        slider.focus();

        const targetPct = Math.max(0, Math.min(1, (clickX - 14) / (rect.width - 28)));
        const targetValue = min + targetPct * (max - min);
        animateTo(targetValue, 500);
      } else {
        /* Near the thumb — let the native drag happen, add blob morph class */
        wrap.classList.add('is-dragging');
      }
    });

    window.addEventListener('pointerup', () => wrap.classList.remove('is-dragging'));
    window.addEventListener('pointercancel', () => wrap.classList.remove('is-dragging'));

    /* Focus ring on the visual thumb */
    slider.addEventListener('focus', () => wrap.classList.add('is-focused'));
    slider.addEventListener('blur', () => wrap.classList.remove('is-focused'));

    update();
    window.addEventListener('resize', update);
  });

  /* ==========================================================
     TABS & SEGMENTED
     ========================================================== */
  function setupSlidingIndicator(container, itemSel, indicatorSel) {
    const indicator = container.querySelector(indicatorSel);
    if (!indicator) return;
    function update() {
      const active = container.querySelector(itemSel + '.active');
      if (!active) return;
      const cRect = container.getBoundingClientRect();
      const aRect = active.getBoundingClientRect();
      indicator.style.left = (aRect.left - cRect.left) + 'px';
      indicator.style.width = aRect.width + 'px';
    }
    container.querySelectorAll(itemSel).forEach(item => {
      item.addEventListener('click', () => {
        container.querySelectorAll(itemSel).forEach(i => i.classList.remove('active'));
        item.classList.add('active');
        update();
      });
    });
    document.fonts.ready.then(update);
    setTimeout(update, 100);
    window.addEventListener('resize', update);
  }
  document.querySelectorAll('.tabs').forEach(t => setupSlidingIndicator(t, '.tab', '.tabs-indicator'));
  document.querySelectorAll('.segmented').forEach(s => setupSlidingIndicator(s, '.segment', '.segmented-indicator'));

  /* ==========================================================
     MODAL — focus trap + scroll lock + ESC
     ========================================================== */
  let lastFocused = null;
  document.querySelectorAll('[data-open-modal]').forEach(btn => {
    btn.addEventListener('click', () => {
      const modal = document.getElementById(btn.dataset.openModal);
      if (!modal) return;
      lastFocused = document.activeElement;
      modal.classList.add('open');
      document.body.style.overflow = 'hidden';
      const focusable = modal.querySelector('button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])');
      if (focusable) focusable.focus();
    });
  });
  document.querySelectorAll('.modal-overlay').forEach(overlay => {
    overlay.addEventListener('click', e => { if (e.target === overlay) closeModal(overlay); });
    overlay.querySelectorAll('[data-close-modal]').forEach(btn => btn.addEventListener('click', () => closeModal(overlay)));
  });
  function closeModal(overlay) {
    overlay.classList.remove('open');
    document.body.style.overflow = '';
    if (lastFocused) { lastFocused.focus(); lastFocused = null; }
  }
  window.addEventListener('keydown', e => {
    if (e.key === 'Escape') document.querySelectorAll('.modal-overlay.open').forEach(closeModal);
  });

  /* ==========================================================
     DROPDOWN
     ========================================================== */
  document.querySelectorAll('[data-dropdown]').forEach(dd => {
    const trigger = dd.querySelector('.dropdown-trigger');
    if (!trigger) return;
    trigger.addEventListener('click', e => { e.stopPropagation(); dd.classList.toggle('open'); });
    dd.querySelectorAll('.dropdown-item').forEach(item => item.addEventListener('click', () => dd.classList.remove('open')));
    document.addEventListener('click', e => { if (!dd.contains(e.target)) dd.classList.remove('open'); });
  });

  /* ==========================================================
     ACCORDION
     ========================================================== */
  document.querySelectorAll('.accordion-item').forEach(item => {
    const trigger = item.querySelector('.accordion-trigger');
    trigger.addEventListener('click', () => {
      const accordion = item.closest('.accordion');
      const wasOpen = item.classList.contains('open');
      accordion.querySelectorAll('.accordion-item.open').forEach(i => i.classList.remove('open'));
      if (!wasOpen) item.classList.add('open');
    });
  });

  /* ==========================================================
     TEXTAREA CHAR COUNTER
     ========================================================== */
  document.querySelectorAll('.textarea-wrap').forEach(wrap => {
    const ta = wrap.querySelector('.textarea');
    const counter = wrap.querySelector('.textarea-counter span');
    if (!ta || !counter) return;
    const max = parseInt(ta.maxLength) || 200;
    ta.addEventListener('input', () => {
      const len = ta.value.length;
      counter.textContent = len;
      wrap.classList.toggle('near-limit', len >= max * 0.8 && len < max);
      wrap.classList.toggle('at-limit', len === max);
    });
  });

  /* ==========================================================
     ALERT DISMISS
     ========================================================== */
  document.querySelectorAll('.alert-close').forEach(btn => {
    btn.addEventListener('click', e => {
      e.stopPropagation();
      const alert = btn.closest('.alert');
      alert.classList.add('dismissing');
      setTimeout(() => alert.remove(), 400);
    });
  });

  /* ==========================================================
     BUTTON LOADING → SUCCESS MORPH
     ========================================================== */
  const morphBtn = document.getElementById('morphBtn');
  if (morphBtn) {
    morphBtn.addEventListener('click', () => {
      if (morphBtn.classList.contains('loading') || morphBtn.classList.contains('success-morph')) return;
      const label = morphBtn.querySelector('.btn-label');
      const original = label.textContent;
      morphBtn.classList.add('loading');
      setTimeout(() => {
        morphBtn.classList.remove('loading');
        morphBtn.classList.add('success-morph');
        label.textContent = '✓ Saved!';
        setTimeout(() => {
          morphBtn.classList.remove('success-morph');
          label.textContent = original;
        }, 1400);
      }, 1200);
    });
  }

  /* ==========================================================
     ERROR SHAKE
     ========================================================== */
  const shakeInput = document.getElementById('shakeInput');
  if (shakeInput) {
    shakeInput.addEventListener('click', () => {
      shakeInput.classList.remove('shake');
      void shakeInput.offsetWidth;
      shakeInput.classList.add('shake');
    });
  }

  /* ==========================================================
     HEATMAP GENERATION
     ========================================================== */
  const heatmap = document.getElementById('heatmap');
  if (heatmap) {
    for (let i=0; i<140; i++) {
      const cell = document.createElement('div');
      cell.className = 'heatmap-cell';
      const level = Math.random() < 0.35 ? 0 : Math.ceil(Math.random() * 4);
      if (level) cell.setAttribute('data-level', level);
      heatmap.appendChild(cell);
    }
  }

  /* ==========================================================
     CHART SCROLL & REPLAY ANIMATIONS
     ========================================================== */
  const chartObserver = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
      if (entry.isIntersecting) {
        entry.target.classList.add('in-view');
      }
    });
  }, { threshold: 0.2 });

  document.querySelectorAll('.chart-animate').forEach(el => {
    chartObserver.observe(el);
  });

  /* Replay Button — snap charts to zero, then re-run the animation */
  const replayBtn = document.getElementById('replayChartsBtn');
  if (replayBtn) {
    replayBtn.addEventListener('click', () => {
      const charts = document.querySelectorAll('.chart-animate');

      /* 1. Instantly snap to 0 */
      charts.forEach(chart => {
        chart.classList.remove('in-view');
        chart.classList.add('chart-reset');
      });

      /* 2. Force the browser to register the reset (reflow) */
      void document.body.offsetWidth;

      /* 3. Remove reset class and add in-view to trigger animation */
      setTimeout(() => {
        charts.forEach(chart => {
          chart.classList.remove('chart-reset');
          chart.classList.add('in-view');
        });
      }, 50);
    });
  }

  /* ==========================================================
     SCROLL SPY + REVEAL
     ========================================================== */
  const navItems = document.querySelectorAll('.nav-item');
  const linkMap = {};
  navItems.forEach(l => { const id = l.getAttribute('href').slice(1); if (id) linkMap[id] = l; });
  const sidebar = document.getElementById('sidebar');
  const sections = document.querySelectorAll('.component-section');
  const spyObserver = new IntersectionObserver(entries => {
    entries.forEach(entry => {
      if (entry.isIntersecting) {
        navItems.forEach(l => l.classList.remove('active'));
        const active = linkMap[entry.target.id];
        if (active) {
          active.classList.add('active');
          const sRect = sidebar.getBoundingClientRect();
          const iRect = active.getBoundingClientRect();
          if (iRect.top < sRect.top || iRect.bottom > sRect.bottom) active.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
        }
      }
    });
  }, { rootMargin: '-20% 0px -70% 0px', threshold: 0 });
  sections.forEach(s => spyObserver.observe(s));

  const revealObserver = new IntersectionObserver(entries => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return;
      entry.target.classList.add('in-view');
      entry.target.querySelectorAll('.progress-fill[data-fill]').forEach(bar => {
        const target = bar.getAttribute('data-fill');
        setTimeout(() => { bar.style.width = target + '%'; }, 80);
      });
      entry.target.querySelectorAll('[data-count]').forEach(el => {
        const target = parseInt(el.getAttribute('data-count'), 10);
        const suffix = el.textContent.includes('%') ? '%' : '';
        const start = performance.now();
        function step(now) {
          const t = Math.min((now - start) / 1200, 1);
          const eased = 1 - Math.pow(1 - t, 3);
          el.textContent = Math.round(target * eased) + suffix;
          if (t < 1) requestAnimationFrame(step);
        }
        requestAnimationFrame(step);
      });
      entry.target.querySelectorAll('.ring-fill[data-ring]').forEach(ring => {
        const target = ring.getAttribute('data-ring');
        const total = ring.getAttribute('stroke-dasharray').split(' ')[1];
        setTimeout(() => { ring.setAttribute('stroke-dasharray', target + ' ' + total); }, 100);
      });
      revealObserver.unobserve(entry.target);
    });
  }, { rootMargin: '0px 0px -10% 0px', threshold: 0.1 });
  document.querySelectorAll('.reveal').forEach(el => revealObserver.observe(el));

  /* ==========================================================
     THEME TOGGLE
     ========================================================== */
  const root = document.documentElement;
  const themeToggle = document.getElementById('themeToggle');
  function setTheme(theme) {
    if (theme === 'dark') root.setAttribute('data-theme', 'dark');
    else root.removeAttribute('data-theme');
    try { localStorage.setItem('duo-theme', theme); } catch (e) {}
    themeToggle.setAttribute('aria-label', theme === 'dark' ? 'Switch to light mode' : 'Switch to dark mode');
  }
  themeToggle.addEventListener('click', () => {
    const current = root.getAttribute('data-theme') === 'dark' ? 'dark' : 'light';
    setTheme(current === 'dark' ? 'light' : 'dark');
  });
  themeToggle.setAttribute('aria-label', root.getAttribute('data-theme') === 'dark' ? 'Switch to light mode' : 'Switch to dark mode');

  /* ==========================================================
     MOBILE SIDEBAR
     ========================================================== */
  const hamburger = document.getElementById('hamburger');
  const overlay = document.getElementById('overlay');
  function toggleSidebar(open) { sidebar.classList.toggle('open', open); overlay.classList.toggle('show', open); }
  hamburger.addEventListener('click', () => toggleSidebar(!sidebar.classList.contains('open')));
  overlay.addEventListener('click', () => toggleSidebar(false));
  document.querySelectorAll('.nav-item').forEach(item => {
    item.addEventListener('click', () => { if (window.innerWidth <= 1024) toggleSidebar(false); });
  });

  /* ==========================================================
     SEARCH FILTER
     ========================================================== */
  const searchInput = document.getElementById('navSearch');
  const groups = document.querySelectorAll('.nav-group');
  searchInput.addEventListener('input', e => {
    const term = e.target.value.toLowerCase().trim();
    navItems.forEach(item => {
      item.style.display = term === '' || item.textContent.toLowerCase().includes(term) ? '' : 'none';
    });
    groups.forEach(group => {
      const anyVisible = [...group.querySelectorAll('.nav-item')].some(i => i.style.display !== 'none');
      group.style.display = anyVisible ? '' : 'none';
    });
  });
