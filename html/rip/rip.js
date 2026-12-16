(() => {
    const $ = id => document.getElementById(id);
    const root = $('rip'), fillEl = $('fill'), cap = $('cap');
    const FILL_LEN = 2 * Math.PI * 64;
    fillEl.style.strokeDasharray = FILL_LEN;

    let ring = null;
    let raf = 0, upTimer = 0, count = 3;

    function now() { return performance.now(); }
    function fillAt(t) {
        return ring.held != null ? ring.held : Math.max(0, ring.fill - ring.drain * (t - ring.at) / 1000);
    }
    function draw(t) {
        raf = 0;
        if (!ring) return;
        fillEl.style.strokeDashoffset = FILL_LEN * (1 - Math.min(1, fillAt(t)));
        if (ring.held == null) raf = requestAnimationFrame(draw);
    }
    function run() { if (!raf) raf = requestAnimationFrame(draw); }
    function hold(value) {
        if (!ring) return;
        ring.held = value != null ? value : fillAt(now());
        draw(now());
    }

    function pips(stage) {
        const box = $('pips');
        box.textContent = '';
        for (let i = 1; i <= count; i++) {
            const p = document.createElement('span');
            p.className = 'rip-pip' + (i < stage ? ' done' : i === stage ? ' now' : '');
            p.appendChild(document.createElement('i'));
            box.appendChild(p);
        }
    }

    const on = {
        ripOpen(d) {
            count = d.stages;
            $('key').textContent = d.key;
            root.classList.toggle('pad', !!d.pad);
            root.classList.remove('passed', 'failed');
            pips(1);
            ring = null;
            fillEl.style.strokeDashoffset = FILL_LEN;
            root.classList.add('open');
        },
        ripStage(d) {
            root.classList.remove('passed', 'failed');
            pips(d.stage);
            ring = { fill: 0, at: now(), drain: d.drain, held: null };
            run();
        },
        ripPress(d) {
            if (!ring || ring.held != null) return;
            ring.fill = d.fill;
            ring.at = now();
            cap.classList.add('down');
            clearTimeout(upTimer);
            upTimer = setTimeout(() => cap.classList.remove('down'), 70);
            run();
        },
        ripPad(d) { root.classList.toggle('pad', !!d.pad); },
        ripStageDone(d) {
            hold(1);
            root.classList.add('passed');
            pips(d.stage + 1);
        },
        ripFail() {
            hold();
            root.classList.add('failed');
        },
        ripClose() {
            root.classList.remove('open');
            ring = null;
        },
    };

    window.addEventListener('message', e => {
        const d = typeof e.data === 'string' ? JSON.parse(e.data) : e.data;
        if (d && on[d.action]) on[d.action](d);
    });
})();
