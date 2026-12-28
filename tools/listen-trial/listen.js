// "Listen" button (trial): reads the page aloud with the browser's own voices.
// Website only. Never starts by itself. Reads headings, paragraphs, list items
// and captions; a map's text description only if the reader has opened it.
(function () {
  'use strict';
  var synth = window.speechSynthesis;
  if (!synth || !window.SpeechSynthesisUtterance) return; // unsupported: no button
  var main = document.querySelector('main');
  if (!main) return;

  var BLOCKS = 'h1,h2,h3,h4,h5,h6,p,li,dt,dd,figcaption';
  var SKIP = '.listen-player,.quarto-title-meta,.handbook-download,.print-only,' +
    '.visually-hidden,.sr-only,.anchorjs-link,nav,script,style,[aria-hidden="true"]';

  var player = document.createElement('div');
  player.className = 'listen-player';
  player.setAttribute('role', 'group');
  player.setAttribute('aria-label', 'Read aloud');
  player.innerHTML = '<div class="listen-controls">' +
    '<button type="button" class="listen-main">Listen to this page</button>' +
    '<button type="button" class="listen-stop" hidden>Stop</button></div>' +
    '<p class="listen-status" role="status"></p>';
  var mainBtn = player.querySelector('.listen-main');
  var stopBtn = player.querySelector('.listen-stop');
  var status = player.querySelector('.listen-status');
  var header = main.querySelector('#title-block-header');
  if (header) header.after(player); else main.prepend(player);

  var state = 'idle';  // idle, playing, paused
  var queue = [];      // { el, text }: short pieces, in reading order
  var pos = 0;
  var run = 0;         // goes up at each start/pause/stop, so late events are ignored
  var utterance = null; // kept here: Chrome can drop one nothing refers to
  var watchdog = 0;
  var current = null;

  function speakable(text) {
    return text
      .replace(/\b(\d+) r(\d+)\b/g, '$1, role $2')   // "13 r2"
      .replace(/(\d)\s*[–—]\s*(\d)/g, '$1 to $2')     // "Chapters 1–3"
      .replace(/\s+/g, ' ').trim();
  }
  // Pieces of a sentence or so: Chrome cuts off long ones.
  function pieces(text) {
    var out = [], buf = '';
    (text.match(/[^.!?]+(?:[.!?]+["”’')\]]*(?=\s|$)|[.!?]+|$)/g) || [text]).forEach(function (s) {
      if (buf && !/\s$/.test(buf) && !/^\s/.test(s)) { buf += s; return; } // "uwsp.edu"
      if (buf && (buf + s).length > 200) { out.push(buf); buf = ''; }
      buf += s;
    });
    if (buf) out.push(buf);
    var done = [];
    out.forEach(function (s) {
      s = s.trim();
      while (s.length > 250) {
        var cut = Math.max(s.lastIndexOf(', ', 220), s.lastIndexOf('; ', 220));
        if (cut < 60) cut = s.lastIndexOf(' ', 220);
        if (cut < 1) break;
        done.push(s.slice(0, cut + 1).trim());
        s = s.slice(cut + 1).trim();
      }
      if (/[A-Za-z0-9]/.test(s)) done.push(s);
    });
    return done;
  }
  function collect() {
    var list = [];
    main.querySelectorAll(BLOCKS).forEach(function (el) {
      if (el.closest(SKIP) || el.closest('details:not([open])')) return;
      if (!el.getClientRects().length) return;
      var copy = el.cloneNode(true);
      // Nested blocks have their own turn.
      copy.querySelectorAll(BLOCKS + ',ul,ol,details,' + SKIP).forEach(function (n) { n.remove(); });
      pieces(speakable(copy.textContent)).forEach(function (t) { list.push({ el: el, text: t }); });
    });
    return list;
  }

  function inView(el) {
    var r = el.getBoundingClientRect();
    return r.bottom > 0 && r.top < window.innerHeight;
  }
  function mark(el) {
    if (el === current) return;
    // Follow along only if the reader hasn't scrolled somewhere else.
    var follow = !current || inView(current);
    if (current) current.classList.remove('listen-now');
    current = el;
    if (!el) return;
    el.classList.add('listen-now');
    var r = el.getBoundingClientRect();
    if (follow && (r.top < 60 || r.bottom > window.innerHeight - 90)) {
      var calm = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      window.scrollBy({ top: r.top - 100, behavior: calm ? 'auto' : 'smooth' });
    }
  }
  function show(next) {
    state = next;
    var active = next !== 'idle';
    mainBtn.textContent = next === 'playing' ? 'Pause' : next === 'paused' ? 'Resume' : 'Listen to this page';
    player.classList.toggle('active', active);
    document.documentElement.classList.toggle('listen-active', active);
    if (!active && document.activeElement === stopBtn) mainBtn.focus({ preventScroll: true });
    stopBtn.hidden = !active;
  }
  function halt() {
    run++;
    clearTimeout(watchdog);
    if (synth.speaking || synth.pending) synth.cancel();
  }
  function stop(message) {
    halt();
    mark(null);
    show('idle');
    status.textContent = message || '';
  }
  function voice() {
    var all = synth.getVoices().filter(function (v) { return /^en\b/i.test(v.lang.replace('_', '-')); });
    return all.find(function (v) { return v.default; }) ||
      all.find(function (v) { return v.localService && /^en[-_]US/i.test(v.lang); }) || all[0] || null;
  }
  function speak() {
    if (pos >= queue.length) { stop(); return; }
    var id = run, item = queue[pos], u = new SpeechSynthesisUtterance(item.text), v = voice();
    utterance = u;
    u.lang = v ? v.lang : 'en-US';
    if (v) u.voice = v;
    u.onstart = function () { if (id === run) clearTimeout(watchdog); };
    u.onend = function () {
      if (id !== run) return;
      clearTimeout(watchdog);
      pos++;
      speak();
    };
    u.onerror = function () {
      if (id === run) stop('Sorry, this browser couldn’t read the page aloud.');
    };
    mark(item.el);
    clearTimeout(watchdog);
    watchdog = setTimeout(function () {
      if (id === run) stop('Sorry, no voice is responding in this browser.');
    }, 8000);
    synth.speak(u);
  }

  mainBtn.addEventListener('click', function () {
    status.textContent = '';
    if (state === 'playing') {
      // Browsers' own pause is unreliable (Android), so stop and remember
      // the place; Resume starts again from the same sentence.
      halt();
      show('paused');
      return;
    }
    if (state === 'idle') { queue = collect(); pos = 0; }
    halt();
    show('playing');
    speak();
  });
  stopBtn.addEventListener('click', function () { stop(); });
  window.addEventListener('pagehide', function () { stop(); });
  synth.getVoices(); // some browsers load the voices only when first asked
})();
