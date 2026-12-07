// DevDeck site: small, dependency-free interactions. Nothing here talks to a server.
const doc = document.documentElement;
doc.classList.add('js');
const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];

// Scroll progress bar and the nav's frosted state.
const progress = $('.progress'), nav = $('.nav');
const onScroll = () => {
  const max = doc.scrollHeight - innerHeight;
  if (progress) progress.style.setProperty('--p', max > 0 ? (scrollY / max).toFixed(4) : 0);
  if (nav) nav.classList.toggle('is-scrolled', scrollY > 8);
};
addEventListener('scroll', onScroll, { passive: true }); onScroll();

// Mobile menu.
const toggle = $('.nav__toggle');
if (toggle) {
  toggle.addEventListener('click', () => {
    const open = nav.classList.toggle('is-open');
    toggle.setAttribute('aria-expanded', open);
  });
  $$('.nav__links a').forEach((a) => a.addEventListener('click', () => { nav.classList.remove('is-open'); toggle.setAttribute('aria-expanded', 'false'); }));
}

// Reveal on scroll.
const io = new IntersectionObserver((entries) => entries.forEach((e) => { if (e.isIntersecting) { e.target.classList.add('in'); io.unobserve(e.target); } }), { rootMargin: '0px 0px -8% 0px' });
$$('.reveal').forEach((el) => io.observe(el));

// Cursor spotlight on cards.
$$('.card').forEach((c) => c.addEventListener('pointermove', (e) => {
  const r = c.getBoundingClientRect();
  c.style.setProperty('--mx', `${e.clientX - r.left}px`);
  c.style.setProperty('--my', `${e.clientY - r.top}px`);
}));

// Typed words in the hero.
const typed = $('[data-typed]');
if (typed) {
  const words = JSON.parse(typed.dataset.typed);
  if (still) typed.textContent = words[0];
  else {
    let w = 0, i = 0, del = false;
    const tick = () => {
      const word = words[w];
      typed.textContent = word.slice(0, i);
      if (!del && i === word.length) { del = true; return setTimeout(tick, 1600); }
      if (del && i === 0) { del = false; w = (w + 1) % words.length; return setTimeout(tick, 250); }
      i += del ? -1 : 1;
      setTimeout(tick, del ? 35 : 70);
    };
    tick();
  }
}

// Count-up numbers.
const counters = new IntersectionObserver((entries) => entries.forEach((e) => {
  if (!e.isIntersecting) return;
  counters.unobserve(e.target);
  const el = e.target, end = +el.dataset.count, suffix = el.dataset.suffix || '';
  if (still) { el.textContent = end + suffix; return; }
  const t0 = performance.now(), dur = 1200;
  const step = (t) => { const k = Math.min(1, (t - t0) / dur), v = Math.round(end * (1 - Math.pow(1 - k, 3))); el.textContent = v + suffix; if (k < 1) requestAnimationFrame(step); };
  requestAnimationFrame(step);
}), { threshold: .6 });
$$('[data-count]').forEach((el) => counters.observe(el));

// Statement words light up as they cross the middle of the screen.
const statement = $('.statement');
if (statement) {
  const words = $$('.w', statement);
  const light = () => {
    const mid = innerHeight * .62;
    words.forEach((w) => w.classList.toggle('on', still || w.getBoundingClientRect().top < mid));
  };
  addEventListener('scroll', light, { passive: true }); light();
}

// Live clock in the kiosk section, in the visitor's own time.
const clock = $('[data-clock]');
if (clock) {
  const time = $('.clock__time', clock), date = $('.clock__date', clock), sec = $('.clock__sec', clock);
  const fmtT = new Intl.DateTimeFormat(undefined, { hour: '2-digit', minute: '2-digit' });
  const fmtD = new Intl.DateTimeFormat(undefined, { weekday: 'long', day: 'numeric', month: 'long' });
  const draw = () => { const n = new Date(); time.textContent = fmtT.format(n); date.textContent = fmtD.format(n); sec.textContent = `${String(n.getSeconds()).padStart(2, '0')} s · screen stays awake`; };
  draw(); setInterval(draw, 1000);
}

// Home lights you can switch.
$$('.light').forEach((b) => b.addEventListener('click', () => b.setAttribute('aria-pressed', b.getAttribute('aria-pressed') !== 'true')));

// Mac app hotspots: tap to open on touch, and light the matching legend row.
$$('.hot').forEach((h) => {
  const btn = $('button', h), row = $(`.legend [data-hot="${h.dataset.hot}"]`);
  const on = (v) => { h.classList.toggle('is-open', v); row && row.classList.toggle('is-on', v); };
  btn.addEventListener('click', () => { const v = !h.classList.contains('is-open'); $$('.hot').forEach((x) => x.classList.remove('is-open')); $$('.legend li').forEach((x) => x.classList.remove('is-on')); on(v); });
  h.addEventListener('mouseenter', () => on(true)); h.addEventListener('mouseleave', () => on(false));
  row && row.addEventListener('mouseenter', () => on(true)); row && row.addEventListener('mouseleave', () => on(false));
});

// Permission switches: turn one off to see what stops working.
const bar = $('.perm-bar');
$$('.perm .switch').forEach((s) => s.addEventListener('click', () => {
  const v = s.getAttribute('aria-checked') !== 'true';
  s.setAttribute('aria-checked', v);
  s.closest('.perm').classList.toggle('is-off', !v);
  if (bar) {
    const off = $$('.perm.is-off b').map((b) => b.textContent);
    bar.hidden = !off.length;
    $('span', bar).textContent = off.length ? `${off.join(', ')} off. Only ${off.length === 1 ? 'that feature turns' : 'those features turn'} off; everything else keeps working.` : '';
  }
}));

// The live deck demo: tap a button on the phone, watch the Mac run it.
const ACTIONS = {
  play: { t: 'Play/Pause', cmd: `osascript -e 'tell application "Spotify" to playpause'`, out: [['ok', 'Spotify: playing "Midnight City"']] },
  next: { t: 'Next Track', cmd: `osascript -e 'tell application "Music" to next track'`, out: [['ok', 'Music: next track']] },
  mute: { t: 'Mute', cmd: `osascript -e 'set volume output muted (not output muted of (get volume settings))'`, out: [['ok', 'Sound muted']] },
  volup: { t: 'Volume Up', cmd: `osascript -e 'set volume output volume ((output volume of (get volume settings)) + 6)'`, out: [['ok', 'Volume 56%']] },
  awake: { t: 'Keep Awake', cmd: 'caffeinate -di -t 28800 &', out: [['dim', '[1] 48213'], ['ok', 'Keep Awake on for 8 h. Tap again to stop.']] },
  shot: { t: 'Screenshot', cmd: 'screencapture -x ~/Desktop/"Screenshot $(date +%H.%M.%S).png"', out: [['ok', 'Saved to Desktop']] },
  lock: { t: 'Lock Mac', cmd: 'pmset displaysleepnow', out: [['ok', 'Display off, Mac locked']] },
  term: { t: 'Terminal', cmd: 'open -a Terminal ~/Developer/DevDeck', out: [['ok', 'Terminal opened in DevDeck']] },
  build: { t: 'Build', cmd: 'swift build', out: [['dim', 'Building for debugging...'], ['dim', '[24/31] Compiling DevDeckKit ActionMessages.swift'], ['dim', '[31/31] Linking DevDeck'], ['ok', 'Build complete! (8.42s)']] },
  test: { t: 'Test', cmd: 'swift test', out: [['dim', 'Test run started.'], ['dim', 'Suite DeckLayoutTests passed after 0.04 seconds.'], ['ok', 'Test run with 26 tests passed after 1.9 seconds.']] },
  pull: { t: 'Pull', cmd: 'git pull --ff-only', out: [['dim', 'From github.com:you/DevDeck'], ['ok', 'Fast-forward  3 files changed, 41 insertions(+)']] },
  push: { t: 'Push', cmd: 'git push', out: [['dim', 'Enumerating objects: 9, done.'], ['ok', 'main -> main']] },
  clean: { t: 'Clean', confirm: true, cmd: 'rm -rf .build DerivedData', out: [['ok', 'Removed .build and DerivedData (1.2 GB)']] },
};
const demo = $('[data-demo]');
if (demo) {
  const term = $('.term', demo), toast = $('.toast', demo), packet = $('.packet', demo), conf = $('.confirm', demo);
  let busy = false, user = false, auto;
  const line = (cls, text) => { const p = document.createElement('p'); if (cls) p.className = cls; p.textContent = text; term.append(p); while (term.children.length > 13) term.firstElementChild.remove(); return p; };
  const prompt = () => { $$('.cur', term).forEach((c) => c.classList.remove('cur')); const p = line('', ''); p.innerHTML = '<span class="p">~/DevDeck</span> <span class="c">%</span> '; p.classList.add('cur'); return p; };
  const wait = (ms) => new Promise((r) => setTimeout(r, still ? 0 : ms));
  const run = async (id, tile) => {
    const a = ACTIONS[id]; if (!a || busy) return;
    busy = true;
    $$('.tile', demo).forEach((t) => t.classList.remove('is-running'));
    tile.classList.add('is-running');
    toast.classList.remove('done'); toast.querySelector('span').textContent = `Running ${a.t}...`; toast.classList.add('show');
    packet.textContent = `{ "action": "${id}" }`;
    packet.classList.remove('go'); void packet.offsetWidth; packet.classList.add('go');
    await wait(800);
    const p = $('.cur', term) || prompt();
    if (still) p.insertAdjacentText('beforeend', a.cmd);
    else for (const ch of a.cmd) { p.insertAdjacentText('beforeend', ch); await wait(a.cmd.length > 50 ? 8 : 18); }
    p.classList.remove('cur');
    for (const [cls, text] of a.out) { await wait(260); line(cls, text); }
    prompt();
    toast.classList.add('done'); toast.querySelector('span').textContent = `${a.t} done`;
    await wait(1100);
    toast.classList.remove('show'); tile.classList.remove('is-running');
    busy = false;
  };
  const press = (tile, fromUser) => {
    if (fromUser && !user) { user = true; clearInterval(auto); }
    const id = tile.dataset.action;
    if (ACTIONS[id].confirm) {
      conf.classList.add('show');
      $('[data-run]', conf).onclick = () => { conf.classList.remove('show'); run(id, tile); };
      $('[data-cancel]', conf).onclick = () => conf.classList.remove('show');
      if (!fromUser) setTimeout(() => { if (conf.classList.contains('show')) $('[data-run]', conf).click(); }, 1200);
      return;
    }
    run(id, tile);
  };
  $$('.tile', demo).forEach((t) => t.addEventListener('click', () => press(t, true)));
  prompt();
  // Plays itself through a few buttons until the visitor taps one.
  if (!still) {
    const order = ['build', 'play', 'test', 'shot', 'push', 'awake'];
    let k = 0;
    const startAuto = () => { auto = setInterval(() => { if (!user && !busy && !document.hidden) press($(`.tile[data-action="${order[k++ % order.length]}"]`, demo), false); }, 4200); };
    const seen = new IntersectionObserver((es) => { if (es[0].isIntersecting) { seen.disconnect(); setTimeout(() => !user && press($('.tile[data-action="build"]', demo), false), 900); startAuto(); } }, { threshold: .4 });
    seen.observe(demo);
  }
}
