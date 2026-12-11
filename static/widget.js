/* PacoChat chat widget.
 *
 * Embed it with one line:
 *   <script src="https://YOUR-PACOCHAT-SERVER/widget.js" defer></script>
 *
 * Optional attributes on that tag:
 *   data-color="#2f5be7"      main colour
 *   data-position="left"      launcher on the left instead of the right
 *   data-title="Help"         header title (default: the bot name from the admin panel)
 *   data-welcome="Hi!"        first message
 *   data-open="true"          start opened
 *   data-inline="#help-chat"  render inside that element instead of a floating bubble
 */
(() => {
  const me = document.currentScript;
  if (!me || window.__pacochatLoaded) return;
  window.__pacochatLoaded = true;
  const BASE = new URL(me.src).origin;
  const ds = me.dataset;
  const KEY = 'pacochat:' + BASE;
  const esc = s => String(s).replace(/[&<>"']/g, c => ({'&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'}[c]));

  let cfg = {};
  let state = {open: false, msgs: []};
  try { state = JSON.parse(sessionStorage.getItem(KEY)) || state; } catch (e) { /* storage blocked: start fresh */ }
  const save = () => { try { sessionStorage.setItem(KEY, JSON.stringify(state)); } catch (e) { /* ignore */ } };

  fetch(BASE + '/api/widget-config').then(r => r.ok ? r.json() : Promise.reject(r.status))
    .then(c => { cfg = c; mount(); })
    .catch(err => console.warn('PacoChat: could not load settings from ' + BASE, err));

  function textOn(hex) {
    const n = parseInt(hex.slice(1), 16), ch = [n >> 16, (n >> 8) & 255, n & 255].map(v => {
      v /= 255; return v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
    });
    return 0.2126 * ch[0] + 0.7152 * ch[1] + 0.0722 * ch[2] > 0.4 ? '#111' : '#fff';
  }

  function md(t) {
    const inline = s => s.replace(/\*\*(.+?)\*\*/g, '<b>$1</b>').replace(/`([^`]+)`/g, '<code>$1</code>')
      .replace(/\[(\d+)\]/g, '<sup>$1</sup>')
      .replace(/(https?:\/\/[^\s<]+[^\s<.,;:!?)])/g, '<a href="$1" target="_blank" rel="noopener noreferrer">$1</a>');
    let html = '', list = null;
    for (const line of esc(t).split('\n')) {
      const m = line.match(/^\s*(?:[-*•]|\d+[.)])\s+(.*)$/);
      if (m) {
        const tag = /^\s*\d/.test(line) ? 'ol' : 'ul';
        if (list !== tag) { if (list) html += `</${list}>`; html += `<${tag}>`; list = tag; }
        html += `<li>${inline(m[1])}</li>`;
        continue;
      }
      if (list) { html += `</${list}>`; list = null; }
      if (line.trim()) html += `<p>${inline(line)}</p>`;
    }
    return list ? html + `</${list}>` : html;
  }

  function mount() {
    const color = /^#[0-9a-f]{6}$/i.test(ds.color || '') ? ds.color : (cfg.color || '#2f5be7');
    const left = (ds.position || cfg.position) === 'left';
    const inlineHost = ds.inline ? document.querySelector(ds.inline) : null;
    const title = ds.title || cfg.bot_name || 'Assistant';
    const welcome = ds.welcome || cfg.welcome || '';
    if (ds.open === 'true' || inlineHost) state.open = true;

    const host = document.createElement('div');
    host.setAttribute('data-pacochat', '');
    (inlineHost || document.body).appendChild(host);
    const root = host.attachShadow({mode: 'open'});
    const face = size => `<svg width="${size}" height="${size}" viewBox="0 0 32 32" aria-hidden="true" fill="none" stroke="currentColor" stroke-linecap="round">
      <path d="M16 7.5V4.5" stroke-width="2"/><circle cx="16" cy="3.6" r="1.9" fill="currentColor" stroke="none"/>
      <rect x="5.6" y="7.6" width="20.8" height="17" rx="6.2" stroke-width="2.3"/>
      <circle cx="12" cy="15.2" r="2.3" fill="currentColor" stroke="none"/><circle cx="20" cy="15.2" r="2.3" fill="currentColor" stroke="none"/>
      <path d="M12.4 19.6q3.6 2.6 7.2 0" stroke-width="2"/><path d="M2.9 13.6v4.8M29.1 13.6v4.8" stroke-width="2.3"/></svg>`;  // a friendly bot face
    root.innerHTML = `<style>
      :host{all:initial}
      *{box-sizing:border-box;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
      .launch{position:fixed;bottom:20px;${left ? 'left' : 'right'}:20px;z-index:2147483000;width:56px;height:56px;border-radius:50%;border:0;background:${color};color:${textOn(color)};box-shadow:0 6px 20px rgba(0,0,0,.22);cursor:pointer;display:grid;place-items:center;transition:transform .15s}
      .launch:hover{transform:scale(1.06)}
      .launch[aria-expanded=true] .face,.launch[aria-expanded=false] .shut{display:none}
      @media (prefers-reduced-motion:reduce){.launch{transition:none}.launch:hover{transform:none}}
      .ava{width:32px;height:32px;border-radius:50%;background:rgba(255,255,255,.18);display:grid;place-items:center;flex:none}
      .launch:focus-visible,button:focus-visible,textarea:focus-visible,input:focus-visible{outline:3px solid #ffbf47;outline-offset:2px}
      .panel{position:fixed;bottom:90px;${left ? 'left' : 'right'}:20px;z-index:2147483000;width:380px;height:min(620px,calc(100vh - 120px));background:#fff;color:#1b1d21;border-radius:16px;box-shadow:0 12px 40px rgba(0,0,0,.25);display:flex;flex-direction:column;overflow:hidden;font-size:15px;line-height:1.45}
      .panel.inline{position:static;width:100%;height:${inlineHost ? (inlineHost.clientHeight > 300 ? inlineHost.clientHeight + 'px' : '560px') : 'auto'};box-shadow:0 0 0 1px #dfe2e6;border-radius:12px}
      .panel[hidden]{display:none}
      header{background:${color};color:${textOn(color)};padding:14px 16px;display:flex;align-items:center;gap:10px}
      header b{flex:1;font-size:16px}
      header button{background:transparent;border:0;color:inherit;width:36px;height:36px;border-radius:8px;cursor:pointer;font-size:22px;line-height:1}
      .log{flex:1;overflow-y:auto;padding:16px 14px;display:flex;flex-direction:column;gap:10px;background:#f7f8fa}
      .msg{max-width:85%;padding:9px 13px;border-radius:14px;overflow-wrap:anywhere}
      .msg p{margin:0 0 6px}.msg p:last-child{margin:0}.msg ul,.msg ol{margin:4px 0;padding-left:20px}
      .msg sup{font-size:11px;color:#5b6270}
      .msg code{background:#e9ecf0;padding:0 4px;border-radius:4px}
      .bot{align-self:flex-start;background:#fff;border:1px solid #e3e6ea;border-bottom-left-radius:4px}
      .me{align-self:flex-end;background:${color};color:${textOn(color)};border-bottom-right-radius:4px}
      .me a{color:inherit}
      .src{align-self:flex-start;font-size:12px;color:#5b6270;margin:-4px 0 0 4px}
      .typing span{display:inline-block;width:7px;height:7px;margin:0 2px;border-radius:50%;background:#9aa1ab;animation:b 1s infinite}
      .typing span:nth-child(2){animation-delay:.15s}.typing span:nth-child(3){animation-delay:.3s}
      @keyframes b{0%,60%,100%{opacity:.3}30%{opacity:1}}
      @media (prefers-reduced-motion:reduce){.typing span{animation:none}}
      .card{align-self:stretch;background:#fff;border:1px solid #d5d9df;border-radius:12px;padding:12px}
      .card p{margin:0 0 8px}
      .card label{display:block;font-size:13px;color:#4a505a;margin:8px 0 3px}
      .card input,.card textarea{width:100%;font-size:16px;padding:8px 10px;border:1px solid #c5cad1;border-radius:8px;resize:vertical}
      .btn{display:inline-block;margin-top:10px;background:${color};color:${textOn(color)};border:0;border-radius:8px;padding:10px 14px;font-size:15px;cursor:pointer;text-decoration:none;min-height:44px}
      .err{color:#b3261e;font-size:13px;margin-top:6px}
      form.ask{display:flex;gap:8px;padding:10px;border-top:1px solid #e3e6ea;background:#fff}
      form.ask textarea{flex:1;resize:none;border:1px solid #c5cad1;border-radius:10px;padding:10px 12px;font-size:16px;max-height:120px}
      form.ask button{width:46px;border:0;border-radius:10px;background:${color};color:${textOn(color)};cursor:pointer;display:grid;place-items:center}
      form.ask button:disabled{opacity:.5;cursor:default}
      .foot{display:flex;justify-content:center;align-items:center;gap:12px;padding:0 10px 8px;background:#fff}
      .foot button{background:none;border:0;color:#4a505a;font-size:13px;text-decoration:underline;cursor:pointer;min-height:32px}
      .count{font-size:12px;color:#4a505a}.count.over{color:#b3261e}
      .priv{font-size:12px;color:#5b6270;margin:8px 0 0}.priv a{color:inherit}
      @media (max-width:480px){.panel:not(.inline){inset:0;width:auto;height:auto;border-radius:0;bottom:0}}
    </style>
    ${inlineHost ? '' : `<button class="launch" aria-label="Open chat" aria-expanded="false"><span class="face">${face(32)}</span><svg class="shut" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M6 9l6 6 6-6"/></svg></button>`}
    <div class="panel ${inlineHost ? 'inline' : ''}" role="dialog" aria-label="${esc(title)}" hidden>
      <header><span class="ava">${face(24)}</span><b>${esc(title)}</b>${inlineHost ? '' : '<button class="close" aria-label="Close chat">×</button>'}</header>
      <div class="log" aria-live="polite"></div>
      <form class="ask"><textarea rows="1" placeholder="Type your question..." aria-label="Your question" maxlength="${+cfg.max_message_chars || 1000}"></textarea>
        <button aria-label="Send"><svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M3 20.5 21 12 3 3.5 5 12z"/></svg></button></form>
      <div class="foot"><span class="count" aria-live="polite"></span><button class="human" type="button">Talk to a person</button></div>
    </div>`;

    const $ = s => root.querySelector(s);
    const panel = $('.panel'), log = $('.log'), launch = $('.launch'), form = $('form.ask'), input = $('form.ask textarea');
    let busy = false;

    function setOpen(open) {
      state.open = open; save();
      panel.hidden = !open;
      if (launch) { launch.setAttribute('aria-expanded', String(open)); launch.setAttribute('aria-label', open ? 'Close chat' : 'Open chat'); }
      if (open) { render(); setTimeout(() => input.focus(), 50); }
    }
    launch && launch.addEventListener('click', () => setOpen(!state.open));
    $('.close') && $('.close').addEventListener('click', () => { setOpen(false); launch && launch.focus(); });
    panel.addEventListener('keydown', e => { if (e.key === 'Escape' && launch) { setOpen(false); launch.focus(); } });
    const limit = +cfg.max_message_chars || 1000, count = $('.count');
    input.addEventListener('input', () => {
      input.style.height = 'auto'; input.style.height = input.scrollHeight + 'px';
      const n = input.value.length;
      count.textContent = n > limit * 0.8 ? `${n} / ${limit}` : '';
      count.classList.toggle('over', n >= limit);
    });
    input.addEventListener('keydown', e => { if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); form.requestSubmit(); } });
    form.addEventListener('submit', e => { e.preventDefault(); ask(input.value); });
    $('.human').addEventListener('click', () => {
      state.msgs.push({role: 'assistant', content: '', handover: true, manual: true}); save(); render();
    });

    function lastQuestion() {
      for (let i = state.msgs.length - 1; i >= 0; i--) if (state.msgs[i].role === 'user') return state.msgs[i].content;
      return '';
    }

    function handoverCard(m, i) {
      const text = m.manual || m.error ? 'Leave your email and a person from our team will get back to you.' : cfg.handover_message;
      if (m.sent) return `<div class="card"><p>Thanks! We'll reply to <b>${esc(m.sent)}</b> as soon as we can.</p></div>`;
      if (cfg.handover_mode === 'link' && cfg.handover_link) {
        return `<div class="card"><p>${esc(text)}</p><a class="btn" href="${esc(cfg.handover_link)}" target="_blank" rel="noopener">${esc(cfg.handover_link_label || 'Contact us')}</a></div>`;
      }
      return `<form class="card" data-i="${i}"><p>${esc(text)}</p>
        <label>Email</label><input type="email" name="email" required autocomplete="email">
        <label>Name (optional)</label><input name="name" autocomplete="name">
        <label>Your question</label><textarea name="message" rows="3" required>${esc(lastQuestion())}</textarea>
        <button class="btn">Send to a person</button><div class="err" role="alert"></div>
        ${cfg.privacy_text || cfg.privacy_link ? `<p class="priv">${esc(cfg.privacy_text || '')}${cfg.privacy_link ? ` <a href="${esc(cfg.privacy_link)}" target="_blank" rel="noopener">Privacy policy</a>` : ''}</p>` : ''}</form>`;
    }

    function render() {
      let html = welcome ? `<div class="msg bot">${md(welcome)}</div>` : '';
      state.msgs.forEach((m, i) => {
        if (m.role === 'user') { html += `<div class="msg me">${esc(m.content)}</div>`; return; }
        if (m.content) html += `<div class="msg bot">${md(m.content)}</div>`;
        else if (m.pending) html += `<div class="msg bot typing" aria-label="Typing"><span></span><span></span><span></span></div>`;
        if (m.error) html += `<div class="msg bot">${esc(m.error)}</div>`;
        if (cfg.show_sources && m.sources && m.sources.length) {
          const names = [...new Set(m.sources.map(s => s.doc))];
          html += `<div class="src">Sources: ${names.map(esc).join(' · ')}</div>`;
        }
        if (m.handover) html += handoverCard(m, i);
      });
      log.innerHTML = html;
      log.querySelectorAll('form.card').forEach(f => f.addEventListener('submit', sendHandover));
      log.scrollTop = log.scrollHeight;
    }

    async function sendHandover(e) {
      e.preventDefault();
      const f = e.currentTarget, m = state.msgs[+f.dataset.i], data = new FormData(f), err = f.querySelector('.err');
      f.querySelector('button').disabled = true;
      try {
        const r = await fetch(BASE + '/api/handover', {method: 'POST', headers: {'Content-Type': 'application/json'},
          body: JSON.stringify({email: data.get('email'), name: data.get('name'), message: data.get('message'),
            transcript: history(), page: location.href})});
        const j = await r.json().catch(() => ({}));
        if (!r.ok) throw new Error(j.error || 'Sending failed.');
        m.sent = String(data.get('email')); save(); render();
      } catch (ex) {
        err.textContent = ex.message || 'Sending failed. Please try again.';
        f.querySelector('button').disabled = false;
      }
    }

    function history() {  // assistant turns carry the server's signature, or the server ignores them
      return state.msgs.filter(m => m.content && !m.pending)
        .map(m => m.role === 'assistant' ? {role: m.role, content: m.content, sig: m.sig || ''} : {role: m.role, content: m.content})
        .slice(-6);
    }

    async function ask(text) {
      text = text.trim();
      if (!text || busy) return;
      busy = true; form.querySelector('button').disabled = true;
      const past = history();
      state.msgs.push({role: 'user', content: text});
      const m = {role: 'assistant', content: '', pending: true};
      state.msgs.push(m);
      input.value = ''; input.style.height = 'auto';
      render();
      try {
        const r = await fetch(BASE + '/api/chat', {method: 'POST', headers: {'Content-Type': 'application/json'},
          body: JSON.stringify({message: text, history: past, stream: true})});
        if (!r.ok) { const j = await r.json().catch(() => ({})); throw new Error(j.error || 'The assistant is unavailable right now.'); }
        const reader = r.body.getReader(), dec = new TextDecoder();
        let buf = '';
        for (;;) {
          const {done, value} = await reader.read();
          if (done) break;
          buf += dec.decode(value, {stream: true});
          let cut;
          while ((cut = buf.indexOf('\n\n')) >= 0) {
            const block = buf.slice(0, cut); buf = buf.slice(cut + 2);
            for (const line of block.split('\n')) if (line.startsWith('data:')) onEvent(m, JSON.parse(line.slice(5)));
          }
        }
      } catch (ex) {
        m.error = ex.message || 'Connection problem. Please try again.';
        m.handover = true;
      }
      m.pending = false;
      if (!m.content && !m.error && !m.handover) m.error = 'Sorry, no answer came back. Please try again.';
      busy = false; form.querySelector('button').disabled = false;
      save(); render(); input.focus();
    }

    function onEvent(m, ev) {
      if (ev.type === 'token') { m.content += ev.text; m.pending = false; render(); }
      else if (ev.type === 'sources') m.sources = ev.items;
      else if (ev.type === 'done') {
        m.handover = ev.handover;
        if (ev.answer) { m.content = ev.answer; m.sig = ev.sig; }  // exactly the text the server signed
      }
      else if (ev.type === 'error') { m.error = ev.message; m.handover = true; }
    }

    if (state.open) setOpen(true); else render();
  }
})();
