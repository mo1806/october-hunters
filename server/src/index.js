// October Hunters: player accounts (D1) and rooms (one Durable Object each).
// Rooms introduce the computers to each other; the race itself goes directly between them. Only when that is
// impossible do the same packets travel through the room.
import { DurableObject } from "cloudflare:workers";
const enc = new TextEncoder(), now = () => Math.floor(Date.now() / 1000);
const hex = b => [...new Uint8Array(b)].map(x => x.toString(16).padStart(2, "0")).join("");
const rand = n => hex(crypto.getRandomValues(new Uint8Array(n)));
const sha = async s => hex(await crypto.subtle.digest("SHA-256", enc.encode(s)));
const say = (o, status = 200) => Response.json(o, { status });
const no = (why, status = 400) => say({ error: why }, status);
const ABC = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
// the game has already stretched the password; this adds a salt of our own so the table alone is no use
async function hash(pass, salt) {
  const k = await crypto.subtle.importKey("raw", enc.encode(pass), "PBKDF2", false, ["deriveBits"]);
  return hex(await crypto.subtle.deriveBits({ name: "PBKDF2", hash: "SHA-256", salt: enc.encode(salt), iterations: 5000 }, k, 256));
}
function same(a, b) { let d = a.length ^ b.length; for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i); return d === 0; }
// counts one try and says whether it is still within the limit
async function allowed(env, key, max, secs) {
  const t = now(), r = await env.DB.prepare("INSERT INTO tries (key,n,since) VALUES (?1,1,?2) ON CONFLICT(key) DO UPDATE SET n = CASE WHEN since < ?3 THEN 1 ELSE n+1 END, since = CASE WHEN since < ?3 THEN ?2 ELSE since END RETURNING n").bind(key, t, t - secs).first();
  return r.n <= max;
}
async function token(env, id) {
  const t = rand(32);
  await env.DB.batch([
    env.DB.prepare("INSERT INTO tokens (hash,player,made) VALUES (?,?,?)").bind(await sha(t), id, now()),
    env.DB.prepare("DELETE FROM tokens WHERE player=?1 AND hash NOT IN (SELECT hash FROM tokens WHERE player=?1 ORDER BY made DESC, rowid DESC LIMIT 8)").bind(id)]);
  return t;
}
async function who(req, env) {
  const t = (req.headers.get("authorization") || "").replace(/^Bearer /, "");
  return /^[0-9a-f]{64}$/.test(t) ? env.DB.prepare("SELECT p.* FROM tokens t JOIN players p ON p.id=t.player WHERE t.hash=?").bind(await sha(t)).first() : null;
}
async function body(req) {
  if (+(req.headers.get("content-length") || 0) > 20000) return null;
  try { const s = await req.text(); const j = s.length > 20000 ? null : JSON.parse(s); return j && typeof j === "object" && !Array.isArray(j) ? j : null; } catch { return null; }
}
// the leaderboards: [least, most, whether less is better]. race:N = one for each road
const BOARDS = { react: [0, 5, 1], drag201: [4, 60, 1], drag402: [7, 60, 1], speed: [20, 600, 0], combo: [1, 999, 0], catch: [1, 30, 0] };
const board = b => /^race:[0-9]$/.test(b) ? [30, 7200, 1] : Object.hasOwn(BOARDS, b) ? BOARDS[b] : null;
async function boards(env) {
  const o = {}, put = (b, r) => (o[b] ||= []).push([r.name, r.val, r.car || ""]);
  const [a, p] = await env.DB.batch([
    env.DB.prepare("SELECT r.board, COALESCE(p.name, r.name) name, r.val, r.car FROM records r LEFT JOIN players p ON p.id=r.player"),
    env.DB.prepare("SELECT name, CAST(json_extract(save,'$.races') AS INTEGER) races, CAST(json_extract(save,'$.wins') AS INTEGER) wins FROM players WHERE key NOT LIKE 'test %'")]);
  const by = {}; for (const r of a.results) (by[r.board] ||= []).push(r);
  for (const b in by) { const d = board(b); if (d) by[b].sort((x, y) => d[2] ? x.val - y.val : y.val - x.val).slice(0, 10).forEach(r => put(b, r)); }
  const top = (b, f, ok) => p.results.filter(ok).map(r => ({ name: r.name, val: f(r), n: r.races })).sort((x, y) => y.val - x.val || y.n - x.n).slice(0, 10).forEach(r => put(b, r));
  top("wins", r => r.wins, r => r.wins > 0); top("rate", r => Math.round(100 * r.wins / r.races), r => r.races >= 10 && r.wins > 0); top("races", r => r.races, r => r.races > 0);
  return o;
}
const plain = o => o && typeof o === "object" && !Array.isArray(o);
export default {
  async fetch(req, env) {
    const u = new URL(req.url), at = req.method + " " + u.pathname, ip = await sha("ip" + (req.headers.get("cf-connecting-ip") || ""));
    if (at === "GET /") return say({ game: "October Hunters", ok: true });
    if (at === "POST /signup" || at === "POST /login") {
      const j = await body(req); if (!j) return no("bad");
      const name = String(j.name || "").normalize("NFKC").replace(/\s+/g, " ").trim(), key = name.toLowerCase();
      if (!/^[\p{L}\p{N}\p{M}_ .-]{2,16}$/u.test(name) || !/^[0-9a-f]{64}$/.test(j.pass)) return no("bad");
      if (at === "POST /signup") {
        if (!await allowed(env, "new:" + ip, 10, 86400)) return no("slow", 429);
        const salt = rand(16), save = plain(j.save) ? JSON.stringify(j.save) : "{}";
        const r = await env.DB.prepare("INSERT INTO players (name,key,salt,pass,save,rev,made,seen) VALUES (?,?,?,?,?,1,?,?) ON CONFLICT(key) DO NOTHING RETURNING id").bind(name, key, salt, await hash(j.pass, salt), save, now(), now()).first();
        if (!r) return no("taken", 409);
        return say({ name, token: await token(env, r.id), save: JSON.parse(save), rev: 1 });
      }
      if (!await allowed(env, "in:" + ip, 40, 900) || !await allowed(env, "in:" + ip + key, 8, 900)) return no("slow", 429);
      const p = await env.DB.prepare("SELECT * FROM players WHERE key=?").bind(key).first(), h = await hash(j.pass, p ? p.salt : "none");
      if (!p || !same(h, p.pass)) return no("wrong", 401);
      return say({ name: p.name, token: await token(env, p.id), save: JSON.parse(p.save), rev: p.rev });
    }
    if (at === "POST /report") {   // the game died on somebody's device and they let it tell us. Nobody can read these from outside
      const j = await body(req); if (!j || typeof j.log !== "string" || typeof j.ver !== "string") return no("bad");
      if (!await allowed(env, "report:" + ip, 12, 86400) || !await allowed(env, "reports", 2000, 86400)) return no("slow", 429);
      const code = [...crypto.getRandomValues(new Uint8Array(5))].map(x => ABC[x & 31]).join(""), s = (x, n = 60) => String(x ?? "").slice(0, n), log = j.log; delete j.log;
      await env.DB.batch([
        env.DB.prepare("INSERT INTO reports (code,made,ver,os,device,at,data,log) VALUES (?,?,?,?,?,?,?,?)").bind(code, now(), s(j.ver, 20), s(j.os), s(j.device), s(j.died?.at), JSON.stringify(j), log),
        env.DB.prepare("DELETE FROM reports WHERE made < ?").bind(now() - 90 * 86400)]);
      return say({ code });
    }
    if (at === "GET /boards") return say({ boards: await boards(env) });
    if (at === "POST /record") {
      const p = await who(req, env); if (!p) return no("login", 401);
      const j = await body(req); if (!j || !Array.isArray(j.list) || j.list.length > 20) return no("bad");
      if (!await allowed(env, "rec:" + p.id, 500, 86400)) return no("slow", 429);
      const todo = [];
      for (const q of j.list) {   // one that cannot be true is passed over, the others count
        const d = plain(q) && typeof q.board === "string" && board(q.board);
        if (!d || typeof q.val !== "number" || !(q.val >= d[0] && q.val <= d[1]) || !/^[0-9a-f]{16}$/.test(q.rid)) continue;
        const car = /^[a-z0-9_]{1,20}$/.test(q.car) ? q.car : "", less = d[2] ? "<" : ">";
        todo.push(env.DB.prepare("INSERT OR IGNORE INTO records (rid,board,player,name,val,car,made) VALUES (?,?,?,?,?,?,?)").bind(q.rid, q.board, p.id, p.name, q.val, car, now()));
        todo.push(q.board === "react"   // every reaction by itself, the best fifty; elsewhere each player's best
          ? env.DB.prepare("DELETE FROM records WHERE board='react' AND id NOT IN (SELECT id FROM records WHERE board='react' ORDER BY val, id LIMIT 50)")
          : env.DB.prepare(`DELETE FROM records AS r WHERE r.board=?1 AND r.player=?2 AND EXISTS (SELECT 1 FROM records o WHERE o.board=?1 AND o.player=?2 AND (o.val ${less} r.val OR (o.val = r.val AND o.id < r.id)))`).bind(q.board, p.id));
      }
      if (todo.length) await env.DB.batch(todo);
      return say({ boards: await boards(env) });
    }
    if (u.pathname === "/save" || at === "POST /logout") {
      const p = await who(req, env); if (!p) return no("login", 401);
      if (at === "GET /save") return say({ name: p.name, save: JSON.parse(p.save), rev: p.rev });
      if (at === "POST /logout") { await env.DB.prepare("DELETE FROM tokens WHERE hash=?").bind(await sha(req.headers.get("authorization").slice(7))).run(); return say({ ok: true }); }
      if (req.method !== "PUT") return no("bad", 405);
      const j = await body(req); if (!j || !plain(j.save) || !Number.isInteger(j.rev)) return no("bad");
      const r = await env.DB.prepare("UPDATE players SET save=?, rev=rev+1, seen=? WHERE id=? AND rev=? RETURNING rev").bind(JSON.stringify(j.save), now(), p.id, j.rev).first();
      if (r) return say({ rev: r.rev });
      const q = await env.DB.prepare("SELECT save,rev FROM players WHERE id=?").bind(p.id).first();   // another computer saved first
      return say({ error: "old", save: JSON.parse(q.save), rev: q.rev }, 409);
    }
    const m = u.pathname.match(/^\/room\/(new|[A-Z2-9]{5})$/);
    if (m) {
      if (req.headers.get("upgrade") !== "websocket") return no("socket", 426);
      const host = m[1] === "new", h = new Headers(req.headers); let code = m[1];
      if (!await allowed(env, (host ? "host:" : "join:") + ip, host ? 60 : 120, 3600)) return no("slow", 429);
      if (host) code = [...crypto.getRandomValues(new Uint8Array(5))].map(x => ABC[x & 31]).join("");
      h.set("x-code", code); h.set("x-host", host ? "1" : "0");
      return env.ROOMS.get(env.ROOMS.idFromName(code), { locationHint: "me" }).fetch(new Request(req.url, { headers: h }));
    }
    return no("none", 404);
  }
};
// Control messages are JSON. Relayed packets are binary and several travel in one message:
// host to us [guest, length (2 bytes), packet]..., us to a guest one packet each; guest to us [length, packet]..., us to the host the same after [guest].
export class Room extends DurableObject {
  constructor(ctx, env) { super(ctx, env); ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair("ping", "pong")); }
  host() { return this.ctx.getWebSockets("host")[0]; }
  guest(n) { return this.ctx.getWebSockets("g" + n)[0]; }
  async fetch(req) {
    const [a, b] = Object.values(new WebSocketPair()), host = req.headers.get("x-host") === "1", code = req.headers.get("x-code");
    if (host) {
      if (this.host()) return no("again", 409);
      this.ctx.acceptWebSocket(b, ["host"]); b.serializeAttachment({ host: true }); b.send(JSON.stringify({ t: "room", code }));
    } else {
      let n = 1; while (n < 24 && this.guest(n)) n++;
      if (!this.host() || n >= 24) { b.accept(); b.send(JSON.stringify({ t: "none" })); b.close(4004, "none"); }
      else { this.ctx.acceptWebSocket(b, ["g" + n]); b.serializeAttachment({ n }); b.send(JSON.stringify({ t: "in", n })); }
    }
    return new Response(null, { status: 101, webSocket: a });
  }
  webSocketMessage(ws, msg) {
    const me = ws.deserializeAttachment();
    if (typeof msg !== "string") {
      if (msg.byteLength < 3 || msg.byteLength > 8192) return;
      const d = new Uint8Array(msg);
      if (me.host) for (let i = 0; i + 3 <= d.length;) { const n = d[i + 1] | d[i + 2] << 8, g = this.guest(d[i]); if (g) g.send(d.slice(i + 3, i + 3 + n)); i += 3 + n; }
      else { const h = this.host(); if (h) { const o = new Uint8Array(d.length + 1); o[0] = me.n; o.set(d, 1); h.send(o); } }
      return;
    }
    if (msg.length > 1000) return;
    let j; try { j = JSON.parse(msg); } catch { return; }
    if (!plain(j)) return;
    if (me.host) { const g = this.guest(j.to); if (g) g.send(JSON.stringify({ t: "host", at: j.at })); }
    else { const h = this.host(); if (h) h.send(JSON.stringify({ t: "guest", n: me.n, at: j.at, relay: !!j.relay })); }
  }
  webSocketClose(ws) {
    const me = ws.deserializeAttachment() || {};
    if (me.host) for (const g of this.ctx.getWebSockets()) { if (g !== ws) try { g.close(4001, "host left"); } catch {} }
    else { const h = this.host(); if (h && me.n) try { h.send(JSON.stringify({ t: "left", n: me.n })); } catch {} }
    try { ws.close(); } catch {}
  }
  webSocketError(ws) { this.webSocketClose(ws); }
}
