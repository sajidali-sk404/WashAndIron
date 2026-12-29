// Runs the real screens and handlers through whole orders, outside the canvas.
const fs = require('fs'), path = require('path'), assert = require('assert');
const src = fs.readFileSync(path.join(__dirname, 'project/Main.dc.html'), 'utf8');
const code = src.match(/data-dc-script[^\n]*>\n([\s\S]*?)<\/script>/)[1];
class DCLogic { constructor(p) { this.props = p || {}; } setState(o) { this.state = { ...this.state, ...(typeof o === 'function' ? o(this.state) : o) }; } }
const Component = new Function('DCLogic', code + ';return Component')(DCLogic);
const tpl = src.match(/<\/helmet>([\s\S]*?)<\/x-dc>/)[1];
// tiny expander: throws on any hole that does not resolve
function parse(s) {
  const re = /<(\/?)(sc-if|sc-for)([^>]*)>/g, top = { kids: [] }, st = [top]; let i = 0, m;
  while ((m = re.exec(s))) {
    st.at(-1).kids.push(s.slice(i, m.index)); i = re.lastIndex;
    if (m[1]) { assert.equal(st.pop().tag, m[2]); } else { const n = { tag: m[2], a: m[3], kids: [] }; st.at(-1).kids.push(n); st.push(n); }
  }
  top.kids.push(s.slice(i)); assert.equal(st.length, 1); return top;
}
const tree = parse(tpl);
const get = (k, c) => { let v = c; for (const x of k.split('.')) { if (v == null || !(x in Object(v))) throw Error('unresolved hole ' + k); v = v[x]; } return v; };
const hole = (a, n) => a.match(new RegExp(n + '="\\{\\{ (.+?) \\}\\}"'))[1];
function out(n, c) {
  return n.kids.map((k) => {
    if (typeof k === 'string') return k.replace(/\{\{ (.+?) \}\}/g, (_, p) => { const v = get(p, c); if (v === undefined || Number.isNaN(v)) throw Error('undefined ' + p); return typeof v === 'function' ? 'fn' : v === null ? '' : v; });
    if (k.tag === 'sc-if') return get(hole(k.a, 'value'), c) ? out(k, c) : '';
    const as = k.a.match(/as="(\w+)"/)[1];
    return get(hole(k.a, 'list'), c).map((x) => out(k, { ...c, [as]: x })).join('');
  }).join('');
}
const C = () => new Component({}), V = (c) => c.renderVals();
const see = (c) => { let r; for (const lang of ['ar', 'en']) { c.setState({ lang }); r = out(tree, V(c)); assert(!/undefined|NaN|\[object/.test(r)); } return r; };
const act = (c, f) => { f(V(c)); return see(c); };
module.exports = { C, V, out, tree, src, act, see };
const typed = (t) => ({ target: { value: t } });
// a guest fills the basket, is asked to sign in only when booking, and keeps the basket
function book(c, phone, name) {
  act(c, (v) => v.goBook());
  if (!V(c).c2) {
    assert(V(c).aPhone); act(c, (v) => v.sendCode()); assert(V(c).authErr);
    act(c, (v) => v.setPh(typed(phone))); act(c, (v) => v.sendCode()); assert(V(c).aCode);
    act(c, (v) => v.setOtp(typed('9999'))); act(c, (v) => v.checkCode()); assert(V(c).authErr);
    act(c, (v) => v.setOtp(typed('١٢٣٤'))); act(c, (v) => v.checkCode());
    if (V(c).aName) { act(c, (v) => v.setNm(typed(name))); act(c, (v) => v.saveName()); }
  }
  assert(V(c).c2); act(c, (v) => v.to3()); act(c, (v) => v.book()); assert.equal(c.state.stage, 'booked');
}
if (require.main === module) {
  // door route, with a correction, offline photo, stain, and a returned item
  let c = C(); act(c, (v) => v.restart()); assert(V(c).cHome && !V(c).c1); act(c, (v) => v.goOrder()); assert(V(c).c1); act(c, (v) => v.tabs[2].pick()); assert(V(c).cGuest && !V(c).cMe); act(c, (v) => v.tabs[1].pick()); act(c, (v) => v.menu[0].add()); act(c, (v) => v.goBook()); assert(V(c).forBook); act(c, (v) => v.leaveAuth()); assert.equal(V(c).menu[0].qty, 1); act(c, (v) => v.to3()); act(c, (v) => v.book()); assert.equal(c.state.stage, 'home'); act(c, (v) => v.leaveAuth()); act(c, (v) => v.to1()); book(c, '0500000001', 'Test'); assert.equal(V(c).estTotal, '21 SAR');
  for (const k of ['arrive', 'scan', 'atDoor']) act(c, (v) => v[k]());
  assert(V(c).cantSend);
  act(c, (v) => v.snap()); act(c, (v) => v.types[6].pick()); act(c, (v) => v.net()); act(c, (v) => v.snap());
  assert.equal(V(c).live.length, 1); assert(V(c).cantSend); act(c, (v) => v.net()); assert(!V(c).cantSend);
  act(c, (v) => v.tally()); act(c, (v) => v.send()); assert.equal(V(c).total, '67 SAR');
  act(c, (v) => v.items[0].toggleFix()); assert(V(c).someFlag); act(c, (v) => v.sendBack()); assert(V(c).cantSend);
  act(c, (v) => v.items[0].retake()); assert.equal(V(c).items[0].v, 2); act(c, (v) => v.send());
  for (const k of ['confirm', 'doPay', 'seal', 'receive']) act(c, (v) => v[k]());
  assert(V(c).cantStart); act(c, (v) => v.items[0].match()); act(c, (v) => v.items[1].differ()); act(c, (v) => v.items[1].rStain()); act(c, (v) => v.items[2].rMiss());
  assert(!V(c).cantStart); act(c, (v) => v.start()); for (let i = 0; i < 3; i++) act(c, (v) => v.next());
  assert(V(c).cantNext); act(c, (v) => v.asks[0].ret()); assert.equal(V(c).refund, '23 SAR'); assert.equal(V(c).total, '44 SAR'); assert(V(c).cantNext);
  act(c, (v) => v.items[2].found()); assert(!V(c).cantNext); act(c, (v) => v.next()); act(c, (v) => v.leave());
  act(c, (v) => v.setCode({ target: { value: '1111' } })); act(c, (v) => v.hand()); assert(V(c).bad);
  act(c, (v) => v.setCode({ target: { value: '٤٨٢٧' } })); act(c, (v) => v.hand()); assert(V(c).cDone); act(c, (v) => v.setRewash()); assert(V(c).rewash); act(c, (v) => v.tabs[0].pick()); assert(V(c).active && V(c).activeTitle);
  act(c, (v) => v.again()); assert(c.state.user); act(c, (v) => v.goOrder()); act(c, (v) => v.goBook()); assert(V(c).c2, 'signed-in customer is not asked again');
  act(c, (v) => v.signOut()); act(c, (v) => v.to1()); act(c, (v) => v.goBook()); act(c, (v) => v.setPh(typed('0500000001'))); act(c, (v) => v.sendCode()); act(c, (v) => v.setOtp(typed('1234'))); act(c, (v) => v.checkCode()); assert(V(c).c2 && !V(c).aName, 'known customer skips the name');
  // sealed-bag route, iron only, pay on delivery
  c = C(); act(c, (v) => v.restart()); act(c, (v) => v.goOrder()); act(c, (v) => v.svcs[2].pick()); assert.equal(V(c).menu.length, 7); act(c, (v) => v.menu[0].add()); act(c, (v) => v.menu[0].add()); act(c, (v) => v.menu[6].add()); act(c, (v) => v.menu[6].sub()); assert.equal(V(c).estTotal, '18 SAR');
  book(c, '0500000002', 'Test');
  for (const k of ['arrive', 'scan', 'asBag', 'seal', 'receive']) act(c, (v) => v[k]());
  assert(V(c).capL && !V(c).capR); act(c, (v) => v.snap()); act(c, (v) => v.send()); act(c, (v) => v.confirm());
  assert.equal(V(c).total, '15 SAR'); act(c, (v) => v.pays[3].pick()); act(c, (v) => v.doPay()); assert(V(c).lProcess);
  while (V(c).lProcess) act(c, (v) => v.next()); act(c, (v) => v.leave()); assert(V(c).cash);
  for (let i = 0; i < 5; i++) act(c, (v) => v.jumps[i].pick());
  // admin: a new price reaches new orders only; bad input is refused; images change the catalogue, not order photos
  const type = (x, t) => ({ target: { value: t } });
  c = C(); act(c, (v) => v.views[4].pick()); assert(V(c).vA && V(c).vC && V(c).noDraft); const before = V(c).total;
  act(c, (v) => v.goods[0].setA(type(0, '١٠٫٥٠'))); assert.equal(V(c).popular[0].cost, '9 SAR'); act(c, (v) => v.save());
  assert.equal(V(c).popular[0].cost, '10.50 SAR'); assert.equal(V(c).total, before);
  act(c, (v) => v.setFee(type(0, '15'))); act(c, (v) => v.save()); act(c, (v) => v.restart()); act(c, (v) => v.goOrder()); act(c, (v) => v.menu[0].add()); assert.equal(V(c).estTotal, '25.50 SAR');
  act(c, (v) => v.goods[0].setA(type(0, '1.2.3'))); act(c, (v) => v.save()); assert(/numbers only/.test(V(c).note)); act(c, (v) => v.undo()); assert.equal(V(c).goods[0].a, '10.5');
  for (let k = 0; k < 8; k++) act(c, (v) => v.goods[k].setC(type(0, ''))); act(c, (v) => v.save()); assert(/at least one/.test(V(c).note)); act(c, (v) => v.undo());
  act(c, (v) => v.goods[0].setA(type(0, ''))); act(c, (v) => v.save()); assert.equal(V(c).menu.length, 7); book(c, '0500000003', 'Test'); act(c, (v) => v.snap()); assert.equal(V(c).items[0].k, 1);
  global.FileReader = class { readAsDataURL() { this.result = 'data:image/png;base64,AA'; this.onload(); } };
  act(c, (v) => v.goods[1].up({ target: { files: [{ type: 'text/html', size: 9 }] } })); assert(!V(c).goods[1].pic); act(c, (v) => v.goods[1].up({ target: { files: [{ type: 'image/png', size: 9 }] } })); assert(V(c).goods[1].pic && V(c).items[0].d); act(c, (v) => v.goods[1].reset()); assert(!V(c).goods[1].pic);
  // only the owner can change prices or images, whatever the screen shows
  c = C(); act(c, (v) => v.views[4].pick());
  for (let r = 1; r < 5; r++) { act(c, (v) => v.roles[r].pick()); assert(V(c).notOwner && !V(c).isOwner); act(c, (v) => v.goods[0].setA(typed('99'))); act(c, (v) => v.save()); act(c, (v) => v.goods[0].up({ target: { files: [{ type: 'image/png', size: 9 }] } })); assert.equal(c.state.prices[0][0], 9); assert(!V(c).goods[0].pic); assert.equal(V(c).access.length, 7); }
  // static pictures of key moments for a local look
  const page = (r) => '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">' + src.match(/<helmet>([\s\S]*?)<\/helmet>/)[1] + r.replace(/disabled="false"/g, '').replace(/checked="true"/g, 'checked').replace(/ on\w+="fn"/g, '');
  const shot = (n, lang, f) => { const x = C(); x.setState({ lang }); f(V(x), x); x.setState({ lang }); fs.writeFileSync(path.join(__dirname, 'look-' + n + '.html'), page(out(tree, V(x)))); };
  shot('collect', 'ar', () => {}); shot('await', 'en', (v) => v.jumps[2].pick());
  shot('issue', 'ar', (v, x) => { v.jumps[3].pick(); V(x).items[0].match(); V(x).items[1].rStain(); V(x).items[2].differ(); });
  shot('admin', 'ar', (v) => v.views[4].pick()); shot('role', 'ar', (v, x) => { v.views[4].pick(); V(x).roles[3].pick(); }); shot('auth', 'ar', (v, x) => { v.jumps[0].pick(); V(x).goOrder(); V(x).menu[0].add(); V(x).menu[0].add(); V(x).goBook(); }); shot('home', 'en', (v) => v.jumps[0].pick()); shot('out', 'ar', (v) => v.jumps[4].pick());
  console.log('orders, sign-in, prices and roles pass');
}
