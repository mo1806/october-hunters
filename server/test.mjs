// node test.mjs [address]  — accounts, saves and rooms against a running server
const B = process.argv[2] || "http://127.0.0.1:8787"; let bad = 0;
const ok = (w, y, x = "") => { console.log((y ? "ok   " : "FAIL ") + w, y ? "" : x); bad += !y; };
const call = async (m, p, j, t) => { const r = await fetch(B + p, { method: m, headers: { ...(t && { authorization: "Bearer " + t }) }, body: j && JSON.stringify(j) }); return [r.status, await r.json()]; };
const name = "test " + Math.random().toString(36).slice(2, 8), pass = "ab".repeat(32), wrong = "cd".repeat(32);
let [s, a] = await call("POST", "/signup", { name, pass, save: { coins: 50 } }); ok("sign up", s === 200 && a.token && a.rev === 1, s + JSON.stringify(a));
ok("name is taken, any case", (await call("POST", "/signup", { name: name.toUpperCase(), pass }))[0] === 409);
ok("arabic name allowed, bad one refused", (await call("POST", "/signup", { name: "<b>", pass }))[0] === 400);
ok("wrong password", (await call("POST", "/login", { name, pass: wrong }))[0] === 401);
let [s2, b] = await call("POST", "/login", { name, pass }); ok("log in elsewhere", s2 === 200 && b.save.coins === 50 && b.token !== a.token);
ok("no token, no save", (await call("GET", "/save"))[0] === 401);
ok("save", (await call("PUT", "/save", { save: { coins: 90 }, rev: 1 }, a.token))[1].rev === 2);
let [s3, c] = await call("PUT", "/save", { save: { coins: 10 }, rev: 1 }, b.token); ok("older save does not overwrite", s3 === 409 && c.save.coins === 90 && c.rev === 2);
ok("log out", (await call("POST", "/logout", null, b.token))[0] === 200 && (await call("GET", "/save", null, b.token))[0] === 401);
let slow = 0; for (let i = 0; i < 9; i++) slow = (await call("POST", "/login", { name, pass: wrong }))[0]; ok("guessing is stopped", slow === 429, slow);
const open = p => new Promise((yes, no) => { const w = new WebSocket(B.replace("http", "ws") + p); w.binaryType = "arraybuffer"; w.q = []; w.w = []; w.onmessage = e => w.w.length ? w.w.shift()(e.data) : w.q.push(e.data); w.onopen = () => yes(w); w.onerror = no; w.next = () => w.q.length ? Promise.resolve(w.q.shift()) : new Promise(r => { w.w.push(r); setTimeout(() => r("TIMEOUT"), 5000); }); });
const h = await open("/room/new"), room = JSON.parse(await h.next()); ok("room code", /^[A-Z2-9]{5}$/.test(room.code), JSON.stringify(room));
const g = await open("/room/" + room.code); ok("guest is in", JSON.parse(await g.next()).n === 1);
const g2 = await open("/room/" + room.code); ok("second guest", JSON.parse(await g2.next()).n === 2);
g2.send(JSON.stringify({ at: ["1.2.3.4:5"] })); let m = JSON.parse(await h.next()); ok("host hears the guest", m.n === 2 && m.at[0] === "1.2.3.4:5");
h.send(JSON.stringify({ to: 2, at: ["9.9.9.9:1"] })); ok("guest hears the host", JSON.parse(await g2.next()).at[0] === "9.9.9.9:1");
g.send(new Uint8Array([3, 0, 7, 8, 9])); let p = new Uint8Array(await h.next()); ok("packet to the host", p.join() === "1,3,0,7,8,9", p.join());
h.send(new Uint8Array([2, 2, 0, 5, 6, 1, 1, 0, 4, 2, 1, 0, 3])); p = [new Uint8Array(await g2.next()).join(), new Uint8Array(await g2.next()).join(), new Uint8Array(await g.next()).join()]; ok("three packets in one message", p.join("|") === "5,6|3|4", p.join("|"));
const T = []; for (let i = 0; i < 40; i++) { const t = performance.now(); g.send(new Uint8Array([1, 0, i])); await h.next(); h.send(new Uint8Array([1, 1, 0, i])); await g.next(); T.push(performance.now() - t); }
T.sort((x, y) => x - y); console.log("guest > host > guest through the room: middle %d ms, slowest %d ms", Math.round(T[20]), Math.round(T[39]));
g2.close(); ok("host sees a guest leave", JSON.parse(await h.next()).t === "left");
const gone = new Promise(r => { g.onclose = () => r(true); setTimeout(() => r(false), 5000); }); h.close(); ok("room closes with its host", await gone);
const n = await open("/room/ZZZZZ"); ok("no such room", JSON.parse(await n.next()).t === "none");
console.log("SERVER bad", bad); process.exit(bad ? 1 : 0);
