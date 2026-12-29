class Component extends DCLogic {
  constructor(props) {
    super(props);
    this.state = { lang: 'ar', view: 'all', prices: this.list(), fee: 12, imgs: {}, draft: null, note: '', role: 0, known: {}, ...this.preset('collect') };
  }
  list() { return [[9, 13, 3], [8, 12, 3], [8, 12, 3], [39, 59, 15], [8, 12, 3], [39, 52, 15], [23, 30, 9], [26, 39, 0]]; }
  draftOf(s) { return s.draft || { p: s.prices.map((r) => r.map((n) => (n ? String(n) : ''))), fee: String(s.fee) }; }
  type(v) { return v.replace(/[٠-٩]/g, (d) => '٠١٢٣٤٥٦٧٨٩'.indexOf(d)).replace(/[٫,]/g, '.').replace(/[^\d.]/g, '').slice(0, 7); }
  digits(v, n) { return v.replace(/[٠-٩]/g, (d) => '٠١٢٣٤٥٦٧٨٩'.indexOf(d)).replace(/\D/g, '').slice(0, n); }
  enter(s, user) {
    return { user, known: { ...s.known, [user.phone]: user.name }, auth: null, err: false, otp: '', ...(s.after === 'book' ? { tab: 'order', bstep: 2 } : { tab: 'me' }) };
  }
  savePrices() {
    this.setState((s) => {
      if (s.role !== 0) return {};
      const d = this.draftOf(s), ok = (t, blank) => (blank && t === '') || /^\d{1,4}(\.\d{1,2})?$/.test(t);
      if (!d.p.every((r) => r.every((t) => ok(t, true))) || !ok(d.fee, false)) return { note: 'bad' };
      const p = d.p.map((r) => r.map(Number));
      if (![0, 1, 2].every((i) => p.some((r) => r[i] > 0))) return { note: 'none' };
      return { prices: p, fee: Number(d.fee), draft: null, note: 'saved', est: [0, 0, 0, 0, 0, 0, 0, 0] };
    });
  }
  upload(k, e) {
    if (this.state.role !== 0) return;
    const f = e.target.files && e.target.files[0];
    if (!f) return;
    if (!/^image\/(png|jpeg|webp)$/.test(f.type) || f.size > 5 * 1024 * 1024) { this.setState({ note: 'file' }); return; }
    const r = new FileReader();
    r.onload = () => this.setState((s) => ({ imgs: { ...s.imgs, [k]: r.result }, note: 'image' }));
    r.onerror = () => this.setState({ note: 'file' });
    r.readAsDataURL(f);
  }
  base() {
    return {
      stage: 'home', tab: 'order', op: null, user: { name: '', phone: '0500000000' }, auth: null, after: 'book', ph: '', otp: '', nm: '', err: false, bstep: 1, addr: 0, day: 0, slot: 1, svc: 0, priv: true, est: [0, 0, 0, 0, 0, 0, 0, 0], scanned: false, route: 'door',
      items: [], nid: 1, type: 0, mark: 0, online: true, pay: 0, paid: false, pstep: 0, code: '', bad: false, happy: 0, open: 0
    };
  }
  preset(name) {
    const b = this.base();
    const it = (id, k, mark, np) => ({ id, k, mark, np: !!np, up: true, v: 1, fix: false, chk: false, issue: null, res: null });
    const three = [it(1, 0, 0), it(2, 4, 1), it(3, 1, 0)];
    const five = [...three, it(4, 6, 0), it(5, 5, 2)];
    if (name === 'home') return { ...b, tab: 'home', user: null };
    b.op = { p: this.list(), fee: 12 };
    if (name === 'collect') return { ...b, est: [2, 1, 0, 0, 1, 0, 0, 0], stage: 'collect', scanned: true, items: three, nid: 4, type: 6 };
    if (name === 'await') return { ...b, est: [2, 1, 0, 0, 1, 0, 0, 0], stage: 'await', scanned: true, items: five, nid: 6 };
    if (name === 'receive') return { ...b, est: [2, 1, 0, 0, 1, 0, 0, 0], stage: 'receive', scanned: true, items: five, nid: 6, paid: true };
    return { ...b, est: [2, 1, 0, 0, 1, 0, 0, 0], stage: 'out', scanned: true, items: five.map((x) => ({ ...x, chk: true })), nid: 6, paid: true, pstep: 3 };
  }
  edit(id, f) {
    this.setState((s) => ({ items: s.items.map((x) => (x.id === id ? { ...x, ...f(x) } : x)) }));
  }
  snap(np, t) {
    this.setState((s) => ({
      nid: s.nid + 1, mark: 0,
      items: [...s.items, { id: s.nid, k: t, mark: np ? 0 : s.mark, np, up: s.online, v: 1, fix: false, chk: false, issue: null, res: null }]
    }));
  }
  renderVals() {
    const s = this.state, ar = s.lang === 'ar', l = (e, a) => (ar ? a : e);
    const set = (o) => () => this.setState(o);
    const BLUE = '#2F54EB', INK = '#0D1B36', RED = '#B92B19', SOFT = '#EDF1FF', PINK = '#C8F169';
    const G = [
      { n: l('Thobe', 'ثوب'), p: [9, 13, 3], bg: '#8FA6F5', f: '#FFFFFF', c: '#B9C0D8', d: 'M40 14 Q50 19 60 14 L72 20 L89 53 L78 58 L69 42 L73 91 Q50 95 27 91 L31 42 L22 58 L11 53 L28 20 Z', e: 'M50 17 L50 46 M41 14 L50 23 L59 14' },
      { n: l('Shemagh', 'شماغ'), p: [8, 12, 3], bg: '#E8E6FB', f: '#FFFFFF', c: '#C2302A', d: 'M18 24 Q50 29 82 24 L84 72 L50 91 L16 72 Z', e: 'M18 38 H82 M17 50 H83 M17 62 H83 M30 26 V79 M43 27 V87 M57 27 V87 M70 26 V79' },
      { n: l('Ghutra', 'غترة'), p: [8, 12, 3], bg: '#E1F5F0', f: '#FFFFFF', c: '#C9D2E6', d: 'M18 24 Q50 29 82 24 L84 72 L50 91 L16 72 Z', e: 'M18 24 L50 60 L82 24 M50 60 V90' },
      { n: l('Bisht', 'بشت'), p: [39, 59, 15], bg: '#F1E6CF', f: '#3A2A1E', c: '#D0A646', d: 'M40 12 Q50 17 60 12 L79 20 L91 87 Q50 94 9 87 L21 20 Z', e: 'M43 13 L46 90 M57 13 L54 90 M40 12 Q50 22 60 12' },
      { n: l('Shirt', 'قميص'), p: [8, 12, 3], bg: '#DDF5A4', f: '#4F8FD9', c: '#2A5F9E', d: 'M38 22 Q50 28 62 22 L74 27 L91 49 L79 58 L70 49 L70 84 Q50 87 30 84 L30 49 L21 58 L9 49 L26 27 Z', e: 'M50 26 L50 85 M39 22 L50 33 L61 22' },
      { n: l('Suit', 'بدلة'), p: [39, 52, 15], bg: '#E8E6FB', f: '#33415F', c: '#A9B5CF', d: 'M37 14 L63 14 L76 20 L88 56 L77 61 L69 44 L70 90 Q50 93 30 90 L31 44 L23 61 L12 56 L24 20 Z', e: 'M37 14 L50 50 L63 14 M50 50 V91 M38 66 H44 M56 66 H62' },
      { n: l('Abaya', 'عباية'), p: [23, 30, 9], bg: '#E1F5F0', f: '#20202A', c: '#5A5A6B', d: 'M42 12 Q50 17 58 12 L70 19 L93 62 L80 69 L71 50 L81 91 Q50 96 19 91 L29 50 L20 69 L7 62 L30 19 Z', e: 'M50 15 L50 93 M42 12 L50 30 L58 12' },
      { n: l('Blanket', 'بطانية'), p: [26, 39, 0], bg: '#C9D8FF', f: '#2F54EB', c: '#C8F169', d: 'M14 30 Q50 22 86 30 L88 44 L86 58 L88 78 Q50 86 12 78 L14 58 L12 44 Z', e: 'M13 44 Q50 37 87 44 M14 58 Q50 52 86 58 M20 72 Q50 78 80 72' }
    ];
    // an order keeps the prices it was booked with; the catalogue shows today's prices
    const PR = s.op ? s.op.p : s.prices, FEE = s.op ? s.op.fee : s.fee;
    G.forEach((g, k) => { g.p = PR[k]; g.pic = !!s.imgs[k]; g.draw = !s.imgs[k]; g.img = s.imgs[k] || ''; });
    const low = (i) => Math.min(...s.prices.map((p) => p[i]).filter((n) => n > 0));
    const type = G[s.type].p[s.svc] > 0 ? s.type : G.findIndex((g) => g.p[s.svc] > 0);
    const MARK = [l('Good condition', 'حالة جيدة'), l('Stain', 'بقعة'), l('Tear', 'تمزق')];
    const ISS = { stain: l('New stain found', 'بقعة جديدة'), tear: l('New tear found', 'تمزق جديد'), missing: l('Item not in the bag', 'القطعة غير موجودة في الكيس') };
    const SVC = [
      [l('Normal', 'عادي'), l('24 hours', 'خلال 24 ساعة'), l('from ', 'من ') + low(0) + l(' SAR', ' ريال')],
      [l('Express', 'مستعجل'), l('12 hours', 'خلال 12 ساعة'), l('from ', 'من ') + low(1) + l(' SAR', ' ريال')],
      [l('Iron only', 'كوي فقط'), l('24 hours', 'خلال 24 ساعة'), l('from ', 'من ') + low(2) + l(' SAR', ' ريال')]
    ];
    const can = (k) => G[k].p[s.svc] > 0;
    const sar = (n) => (Number.isInteger(n) ? n : n.toFixed(2)) + ' ' + l('SAR', 'ريال');
    const price = (x) => G[x.k].p[s.svc];
    const back = s.items.filter((x) => x.res === 'return');
    const total = FEE + s.items.filter((x) => x.res !== 'return').reduce((a, x) => a + price(x), 0);
    const estN = s.est.reduce((a, n, k) => a + (can(k) ? n : 0), 0), estSum = FEE + s.est.reduce((a, n, k) => a + n * G[k].p[s.svc], 0);
    const refund = back.reduce((a, x) => a + price(x), 0);
    const lit = (on) => ({ bg: on ? SOFT : '#FFFFFF', bd: on ? BLUE : '#C9D2E6', on });
    const count = (n) => (ar ? (n === 1 ? 'قطعة واحدة' : n === 2 ? 'قطعتان' : n <= 10 ? n + ' قطع' : n + ' قطعة') : n + (n === 1 ? ' item' : ' items'));
    const open = (x) => x.issue && !x.res;
    const items = s.items.map((x, i) => {
      const g = G[x.k];
      return {
        ...x, no: i + 1, name: g.n, bg: x.np ? '#DDE3F0' : g.bg, f: g.f, c: g.c, d: g.d, e: g.e,
        art: x.np ? 0 : 1, lock: x.np ? 1 : 0, ring: x.mark ? 1 : 0, ring2: x.issue && x.issue !== 'missing' ? 1 : 0,
        price: sar(price(x)),
        cond: x.np ? l('Counted, no photo', 'معدودة بدون صورة') : MARK[x.mark], condC: x.mark ? RED : '#4A5875',
        ver: x.v > 1 ? l('Photo ', 'الصورة ') + x.v : '', hasVer: x.v > 1, wait: !x.up,
        frame: x.fix ? RED : '#DDE3F0', fixText: x.fix ? l('Marked to fix', 'محددة للتصحيح') : l('Fix this item', 'صحح هذه القطعة'), fixBg: x.fix ? RED : '#FFFFFF', fixC: x.fix ? '#FFFFFF' : INK,
        fix: x.fix, toggleFix: () => this.edit(x.id, (y) => ({ fix: !y.fix })),
        retake: () => this.edit(x.id, (y) => ({ v: y.v + 1, fix: false, up: s.online, mark: y.np ? 0 : s.mark })),
        remove: () => this.setState((q) => ({ items: q.items.filter((y) => y.id !== x.id) })),
        fresh: !x.chk && !x.issue, checked: x.chk, isOpen: s.open === x.id,
        match: () => { this.edit(x.id, () => ({ chk: true })); this.setState({ open: 0 }); },
        differ: set({ open: s.open === x.id ? 0 : x.id }),
        rStain: () => { this.edit(x.id, () => ({ issue: 'stain' })); this.setState({ open: 0 }); },
        rTear: () => { this.edit(x.id, () => ({ issue: 'tear' })); this.setState({ open: 0 }); },
        rMiss: () => { this.edit(x.id, () => ({ issue: 'missing' })); this.setState({ open: 0 }); },
        found: () => this.edit(x.id, () => ({ res: 'found', chk: true })),
        go: () => this.edit(x.id, () => ({ res: 'go' })), ret: () => this.edit(x.id, () => ({ res: 'return' })),
        issueText: x.issue ? ISS[x.issue] : '', hasIssue: !!x.issue, isMissing: x.issue === 'missing', canAsk: open(x) && x.issue !== 'missing', openMissing: open(x) && x.issue === 'missing',
        resText: x.res === 'go' ? l('Customer said: clean it', 'العميل: نظفوها') : x.res === 'return' ? l('Customer said: return it uncleaned', 'العميل: أعيدوها دون تنظيف') : x.res === 'found' ? l('Found', 'تم العثور عليها') : x.issue === 'missing' ? l('On hold. The customer has been told.', 'موقوفة. تم إبلاغ العميل.') : l('On hold. Waiting for the customer.', 'موقوفة بانتظار العميل.'),
        state: x.res === 'return' ? l('Returned uncleaned', 'تعاد دون تنظيف') : open(x) ? l('On hold', 'موقوفة') : null
      };
    });
    const live = items.filter((x) => x.up);
    const queued = items.length - live.length, flagged = items.filter((x) => x.fix).length, held = s.items.filter(open).length;
    const unseen = s.items.filter((x) => !x.chk && !x.issue).length;
    const door = s.route === 'door', st = s.stage;
    const P = (s.svc === 2 ? [] : [l('Washing', 'الغسيل')]).concat([l('Ironing', 'الكوي'), l('Quality check', 'فحص الجودة'), l('Packing', 'التغليف')]);
    const pi = Math.min(s.pstep, P.length - 1), last = pi === P.length - 1;
    const steps = (names, at) => names.map((n, i) => ({ n, bg: i < at ? BLUE : i === at ? PINK : '#FFFFFF', bd: i <= at ? BLUE : '#A9B5CF', w: i === at ? 700 : 400, tick: i < at ? 1 : 0, note: i === at ? l('Now', 'الآن') : '' }));
    const at = { booked: 0, door: 0, seal: door ? 2 : 1, transit: door ? 2 : 1, receive: 2, process: 3, ready: 4 }[st] ?? 0;
    const TITLE = {
      booked: l('Your pickup is booked', 'تم حجز الاستلام'), door: l('Your rider is at the door', 'المندوب عند الباب'),
      seal: l('Your bag is being sealed', 'يتم ختم الكيس'), transit: l('Your bag is on its way to the laundry', 'الكيس في الطريق إلى المغسلة'),
      receive: l('The laundry is checking your items', 'المغسلة تراجع قطعك'), process: l('Now: ', 'الآن: ') + P[pi], ready: l('Clean, packed and ready', 'نظيفة ومغلفة وجاهزة')
    };
    const R = {
      home: [l('No jobs yet', 'لا توجد مهام'), l('Book a pickup in the customer app and it appears here.', 'احجز استلاما من تطبيق العميل ليظهر هنا.')],
      await: [l('Waiting for the customer', 'بانتظار العميل'), l('The customer is checking the photos. Do not leave with the bag yet.', 'العميل يراجع الصور. لا تغادر بالكيس الآن.')],
      pay: [l('Items confirmed', 'تم تأكيد القطع'), l('The customer is choosing how to pay.', 'العميل يختار طريقة الدفع.')],
      transit: [l('Take the bag to the laundry', 'أوصل الكيس إلى المغسلة'), l('The laundry scans the seal when you arrive.', 'تمسح المغسلة الختم عند وصولك.')],
      done: [l('Job complete', 'اكتملت المهمة'), l('The bag was handed over with the delivery code.', 'تم تسليم الكيس برمز التسليم.')]
    };
    const atL = [l('The bag is at the laundry', 'الكيس في المغسلة'), l('You will get a delivery job when it is packed.', 'ستصلك مهمة التوصيل بعد التغليف.')];
    const L = {
      await: [l('Waiting for the customer', 'بانتظار العميل'), l('Cleaning starts only after the customer confirms the photos.', 'لا يبدأ التنظيف قبل تأكيد العميل للصور.')],
      ready: [l('Packed and ready', 'مغلفة وجاهزة'), l('Waiting for the rider to collect it.', 'بانتظار المندوب لاستلامها.')],
      out: [l('Out for delivery', 'خرجت للتوصيل'), l('The rider has the sealed bag.', 'الكيس المختوم مع المندوب.')],
      done: [l('Order closed', 'أغلق الطلب'), l('Photos and every step stay on record.', 'الصور وكل الخطوات محفوظة.')]
    };
    const passiveR = st === 'receive' || st === 'process' || (!door && ['collect', 'await', 'pay'].includes(st)) ? atL : R[st];
    const passiveL = (!door && st === 'pay') ? L.await : !door && st === 'await' ? L.await : ['await', 'pay'].includes(st) ? null : L[st];
    const idleL = [l('Nothing to receive', 'لا يوجد ما يستلم'), l('Bags appear here when a rider is on the way.', 'تظهر الأكياس هنا عندما يكون المندوب في الطريق.')];
    const capR = st === 'collect' && door, capL = st === 'collect' && !door;
    const showL = capL || ['transit', 'receive', 'process'].includes(st);
    const turn = { home: 'c', booked: 'r', door: 'r', collect: door ? 'r' : 'l', await: 'c', pay: 'c', seal: 'r', transit: 'l', receive: 'l', process: last && held ? 'c' : 'l', ready: 'r', out: 'r', done: 'c' }[st];
    const v = (k) => s.view === 'all' || s.view === k;
    const PAY = [l('mada or credit card', 'مدى أو بطاقة ائتمانية'), 'Apple Pay', 'STC Pay', l('Pay the rider on delivery', 'الدفع للمندوب عند التسليم')];
    const DAY = [l('Today', 'اليوم'), l('Tomorrow', 'غدا')], SLOT = ['12:00 - 16:00', '16:00 - 20:00', '20:00 - 24:00'];
    const ADDR = [[l('Home', 'المنزل'), l('Al Olaya, Riyadh, building 12', 'العليا، الرياض، مبنى 12')], [l('Work', 'العمل'), l('King Fahd Road, Riyadh, floor 4', 'طريق الملك فهد، الرياض، الدور 4')]];
    const AREAS = [l('Orders', 'الطلبات'), l('Pickup and delivery', 'الاستلام والتوصيل'), l('Item checks and cleaning', 'فحص القطع والتنظيف'), l('Customer details', 'بيانات العملاء'), l('Reports', 'التقارير'), l('Prices and item images', 'الأسعار وصور القطع'), l('Staff accounts', 'حسابات الموظفين')];
    // m change, b own branch, o own jobs, v view, x none; same order as AREAS
    const ROLES = [
      [l('Owner', 'المالك'), l('Sees every branch and controls prices and staff.', 'يرى كل الفروع ويتحكم بالأسعار والموظفين.'), 'mmmmmmm'],
      [l('Branch manager', 'مدير الفرع'), l('Runs one branch. Cannot change prices or staff.', 'يدير فرعا واحدا. لا يغير الأسعار أو الموظفين.'), 'bbbbbvx'],
      [l('Dispatcher', 'منسق التوصيل'), l('Assigns riders for one branch.', 'يوزع المهام على المندوبين في فرع واحد.'), 'bbxbxvx'],
      [l('Laundry staff', 'موظف المغسلة'), l('Checks and cleans items. Sees no phone numbers or addresses.', 'يفحص القطع وينظفها. لا يرى أرقام الجوال أو العناوين.'), 'bxbxxvx'],
      [l('Rider', 'المندوب'), l('Sees customer details only while the job is active.', 'يرى بيانات العميل أثناء المهمة فقط.'), 'ooxoxvx']
    ];
    const cur = G[type];
    const tab = (on) => ({ bg: on ? '#C8F169' : 'transparent', c: on ? INK : '#FFFFFF', on });
    return {
      T: __T__,
      dir: ar ? 'rtl' : 'ltr', lang: s.lang,
      swap: set({ lang: ar ? 'en' : 'ar' }), restart: set(this.preset('home')),
      views: [['all', l('All three', 'الثلاثة معا')], ['c', l('Customer', 'العميل')], ['r', l('Rider', 'المندوب')], ['l', l('Laundry', 'المغسلة')], ['a', l('Admin settings', 'إعدادات المدير')]].map(([k, n]) => ({ n, ...tab(s.view === k), pick: set(k === 'a' ? { view: k, tab: 'home', note: '' } : { view: k }) })),
      jumps: [['home', l('Booking', 'الحجز')], ['collect', l('Item photos', 'تصوير القطع')], ['await', l('Confirmation', 'التأكيد')], ['receive', l('Laundry check', 'فحص المغسلة')], ['out', l('Delivery', 'التوصيل')]].map(([k, n]) => ({ n, pick: set(this.preset(k)) })),
      vC: v('c') || s.view === 'a', vA: s.view === 'a',
      goods: G.map((g, k) => { const d = this.draftOf(s), name = SVC.map((a) => g.n + ', ' + a[0]);
        const put = (i) => (e) => { const t = this.type(e.target.value); this.setState((q) => { const o = this.draftOf(q); return { note: '', draft: { ...o, p: o.p.map((r, a) => (a === k ? r.map((x, b) => (b === i ? t : x)) : r)) } }; }); };
        return { ...g, canUndo: g.pic && s.role === 0, name: g.n, art: 1, lock: 0, ring: 0, ring2: 0, a: d.p[k][0], b: d.p[k][1], c3: d.p[k][2], aL: name[0], bL: name[1], cL: name[2], setA: put(0), setB: put(1), setC: put(2), upL: l('Change image: ', 'تغيير الصورة: ') + g.n, up: (e) => { this.upload(k, e); }, reset: () => this.setState((q) => { const m = { ...q.imgs }; delete m[k]; return { imgs: m, note: '' }; }) }; }),
      feeDraft: this.draftOf(s).fee, setFee: (e) => { const t = this.type(e.target.value); this.setState((q) => ({ note: '', draft: { ...this.draftOf(q), fee: t } })); },
      save: () => this.savePrices(), undo: set({ draft: null, note: '' }), noDraft: !s.draft, saveOp: s.draft ? 1 : 0.45, hasNote: !!s.note, noteC: ['bad', 'none', 'file'].includes(s.note) ? RED : BLUE,
      note: { '': '', saved: l('Saved. New orders use these prices. Orders already booked keep their old prices.', 'تم الحفظ. تطبق الأسعار على الطلبات الجديدة، وتبقى الطلبات السابقة بأسعارها.'), image: l('Image updated in the customer app.', 'تم تحديث الصورة في تطبيق العميل.'), bad: l('Check the prices. Use numbers only, such as 9 or 9.50.', 'راجع الأسعار. استخدم الأرقام فقط مثل 9 أو 9.50.'), none: l('Each service needs at least one item with a price.', 'تحتاج كل خدمة إلى قطعة واحدة مسعرة على الأقل.'), file: l('Choose a JPG, PNG or WebP image under 5 MB.', 'اختر صورة JPG أو PNG أو WebP أقل من 5 ميجابايت.') }[s.note],
      isOwner: s.role === 0, notOwner: s.role !== 0,
      roles: ROLES.map((r, i) => ({ n: r[0], ...lit(s.role === i), pick: set({ role: i, draft: null, note: '' }) })), roleName: ROLES[s.role][0], roleNote: ROLES[s.role][1],
      access: AREAS.map((n, i) => { const a = ROLES[s.role][2][i]; return { n, t: a === 'm' ? l('Can change', 'يعدل') : a === 'b' ? l('Own branch', 'فرعه فقط') : a === 'o' ? l('Own jobs only', 'مهامه فقط') : a === 'v' ? l('View only', 'عرض فقط') : l('No access', 'لا يدخل'), bg: a === 'x' ? '#DDE3F0' : a === 'v' ? '#EDF1FF' : '#C8F169' }; }),
      svcA: SVC[0][0], svcB: SVC[1][0], svcC: SVC[2][0], vR: v('r'), vL: v('l'), tC: turn === 'c' || (held > 0 && items.some((x) => x.canAsk)), tR: turn === 'r', tL: turn === 'l',
      cHome: s.tab === 'home' && !s.auth, cMe: s.tab === 'me' && !!s.user && !s.auth, cGuest: s.tab === 'me' && !s.user && !s.auth, active: st !== 'home', idle: st === 'home', activeTitle: st === 'done' ? l('Delivered', 'تم التسليم') : TITLE[st] || { collect: l('Your items are being photographed', 'يتم تصوير قطعك'), await: l('Your items are ready to confirm', 'قطعك جاهزة للتأكيد'), pay: l('Choose how to pay', 'اختر طريقة الدفع'), out: l('Your clothes are on the way', 'ملابسك في الطريق') }[st] || '',
      popular: [0, 1, 4, 6].map((k) => ({ ...G[k], name: G[k].n, art: 1, lock: 0, ring: 0, ring2: 0, cost: s.prices[k][0] ? sar(s.prices[k][0]) : l('Not offered', 'غير متاح') })), feeNow: sar(s.fee),
      tabs: [['home', l('Home', 'الرئيسية'), 'M4 11 L12 4 L20 11 V20 H4 Z'], ['order', st === 'home' ? l('Order', 'اطلب') : l('My order', 'طلبي'), 'M5 9 H19 L18 20 H6 Z M9 9 V7 Q12 2 15 7 V9'], ['me', l('Account', 'حسابي'), 'M12 4 A4 4 0 1 1 12 12 A4 4 0 1 1 12 4 M4 21 Q5 15 12 15 Q19 15 20 21']].map(([k, n, d]) => ({ n, d, on: s.tab === k, bg: s.tab === k ? '#C8F169' : 'transparent', c: s.tab === k ? INK : '#4A5875', pick: set({ tab: k, auth: null, err: false }) })),
      goOrder: set({ tab: 'order' }), home2: ADDR[0][1], work2: ADDR[1][1],
      ...((on) => ({ c1: on && st === 'home' && s.bstep === 1, c2: on && st === 'home' && s.bstep === 2, c3: on && st === 'home' && s.bstep === 3,
        cTrack: on && ['booked', 'door', 'seal', 'transit', 'receive', 'process', 'ready'].includes(st), cLive: on && st === 'collect', cConfirm: on && st === 'await', cPay: on && st === 'pay', cOut: on && st === 'out', cDone: on && st === 'done' }))(s.tab === 'order' && !s.auth),
      stepText: l('Step ', 'الخطوة ') + s.bstep + l(' of 3', ' من 3'),
      addrs: ADDR.map((a, i) => ({ n: a[0], d: a[1], ...lit(s.addr === i), pick: set({ addr: i }) })),
      days: DAY.map((n, i) => ({ n, ...lit(s.day === i), pick: set({ day: i }) })), slots: SLOT.map((n, i) => ({ n, ...lit(s.slot === i), pick: set({ slot: i }) })),
      svcs: SVC.map((a, i) => ({ n: a[0], d: a[1], from: a[2], ...lit(s.svc === i), pick: set({ svc: i, type: 0 }) })),
      menu: G.map((g, k) => ({ ...g, name: g.n, art: 1, lock: 0, ring: 0, ring2: 0, k, qty: s.est[k], cost: sar(g.p[s.svc]), addL: l('Add ', 'إضافة ') + g.n, subL: l('Remove ', 'إنقاص ') + g.n, add: () => this.setState((q) => ({ est: q.est.map((n, i) => (i === k ? n + 1 : n)) })), sub: () => this.setState((q) => ({ est: q.est.map((n, i) => (i === k ? Math.max(0, n - 1) : n)) })) })).filter((g) => can(g.k)),
      estLine: estN ? l('Estimate for ', 'تقدير ') + count(estN) : l('No estimate yet', 'لم تحدد القطع بعد'), estTotal: estN ? sar(estSum) : '', hasEst: estN > 0,
      compare: l('You estimated ', 'قدرت ') + count(estN) + l('. We counted ', '، وعددنا ') + count(items.length),
      to1: set({ bstep: 1 }), to2: set({ bstep: 2 }), to3: set({ bstep: 3 }), priv: s.priv, setPriv: () => this.setState((q) => ({ priv: !q.priv })),
      book: () => this.setState((q) => (q.user ? { stage: 'booked', op: { p: q.prices, fee: q.fee } } : { auth: 'phone', after: 'book' })),
      goBook: () => this.setState((q) => (q.user ? { bstep: 2 } : { auth: 'phone', after: 'book', err: false })), signIn: set({ auth: 'phone', after: 'me', err: false }), signOut: set({ user: null, ph: '', nm: '' }), leaveAuth: set({ auth: null, err: false }),
      aPhone: s.auth === 'phone', aCode: s.auth === 'code', aName: s.auth === 'name', authErr: s.err, forBook: s.after === 'book' && estN > 0, kept: l('Your basket is saved: ', 'سلتك محفوظة: ') + count(estN),
      ph: s.ph, otp: s.otp, nm: s.nm, setPh: (e) => this.setState({ ph: this.digits(e.target.value, 10), err: false }), setOtp: (e) => this.setState({ otp: this.digits(e.target.value, 4), err: false }), setNm: (e) => this.setState({ nm: e.target.value.slice(0, 60), err: false }),
      sendCode: () => this.setState((q) => (/^05\d{8}$/.test(q.ph) ? { auth: 'code', otp: '', err: false } : { err: true })), changePh: set({ auth: 'phone', err: false }),
      checkCode: () => this.setState((q) => (q.otp !== '1234' ? { err: true } : q.known[q.ph] ? this.enter(q, { name: q.known[q.ph], phone: q.ph }) : { auth: 'name', err: false })),
      saveName: () => this.setState((q) => (q.nm.trim() ? this.enter(q, { name: q.nm.trim(), phone: q.ph }) : { err: true })),
      userName: s.user ? s.user.name || l('Sample customer', 'عميل تجريبي') : '', userPhone: s.user ? s.user.phone : '',
      again: () => this.setState((q) => ({ ...this.preset('home'), user: q.user })), when: DAY[s.day], slotText: SLOT[s.slot], where: ADDR[s.addr][0] + l(', ', '، ') + ADDR[s.addr][1], svcName: SVC[s.svc][0],
      title: TITLE[st] || '', track: steps([l('Booked', 'الحجز'), l('Collected', 'الاستلام'), l('Confirmed', 'التأكيد'), l('Cleaning', 'التنظيف'), l('Delivery', 'التوصيل')], at),
      items, live, hasItems: items.length > 0, noLive: live.length === 0, itemCount: count(items.length), liveCount: count(live.length),
      liveTitle: door ? l('Your rider is photographing your items', 'المندوب يصور قطعك') : l('The laundry is photographing your items', 'المغسلة تصور قطعك'),
      total: sar(total), vat: sar(Math.round((total * 15 / 115) * 100) / 100), liveTotal: sar(FEE + live.reduce((a, x) => a + price(x), 0)), fee: sar(FEE),
      asks: items.filter((x) => x.canAsk), lost: items.filter((x) => x.openMissing),
      noFlag: flagged === 0, someFlag: flagged > 0, flagText: l('Send back ', 'إعادة ') + count(flagged) + l(' to fix', ' للتصحيح'),
      confirm: set({ stage: 'pay' }), sendBack: set({ stage: 'collect' }),
      pays: PAY.map((n, i) => ({ n, ...lit(s.pay === i), pick: set({ pay: i }) })), payName: PAY[s.pay],
      payText: s.pay === 3 ? l('Confirm, pay on delivery', 'تأكيد والدفع عند التسليم') : l('Pay ', 'ادفع ') + sar(total),
      doPay: set({ paid: s.pay !== 3, stage: door ? 'seal' : 'process' }),
      hasRefund: refund > 0, refund: sar(refund), refundLabel: s.paid ? l('Refunded for returned items', 'مبلغ مسترد عن القطع المعادة') : l('Removed for returned items', 'مخصوم عن القطع المعادة'),
      ask: s.happy === 0 && st === 'done', yes: s.happy === 1, no: s.happy === 2, setYes: set({ happy: 1 }), setNo: set({ happy: 2 }), rewash: s.happy === 3, setRewash: set({ happy: 3 }),
      rMsg: !!passiveR, rA: (passiveR || ['', ''])[0], rB: (passiveR || ['', ''])[1], rJob: st === 'booked', rDoor: st === 'door' && !s.scanned, rPick: st === 'door' && s.scanned, capR, capL, rSeal: st === 'seal', rReady: st === 'ready', rOut: st === 'out',
      arrive: set({ stage: 'door' }), scan: set({ scanned: true }), atDoor: set({ route: 'door', stage: 'collect' }), asBag: set({ route: 'bag', stage: 'seal' }), seal: set({ stage: 'transit' }), leave: set({ stage: 'out' }),
      types: G.map((g, i) => ({ n: g.n, i, ...lit(type === i), pick: set({ type: i }) })).filter((g) => can(g.i)), marks: MARK.map((n, i) => ({ n, ...lit(s.mark === i), pick: set({ mark: i }) })),
      cur: { name: cur.n, bg: cur.bg, f: cur.f, c: cur.c, d: cur.d, e: cur.e, art: 1, lock: 0, ring: s.mark ? 1 : 0, ring2: 0 },
      snap: () => this.snap(false, type), tally: () => this.snap(true, type), 
      netText: s.online ? l('Online', 'متصل') : l('No signal', 'لا توجد شبكة'), netDot: s.online ? BLUE : RED, netBtn: s.online ? l('Try without signal', 'جرب بدون شبكة') : l('Signal is back', 'عادت الشبكة'),
      net: () => this.setState((q) => ({ online: !q.online, items: q.online ? q.items : q.items.map((x) => ({ ...x, up: true })) })), hasQueue: queued > 0, queueText: l('Saved on this phone, not sent yet: ', 'محفوظة على الجهاز ولم ترسل بعد: ') + count(queued),
      someFix: flagged > 0, fixNote: l('Customer asked you to fix: ', 'طلب العميل تصحيح: ') + count(flagged),
      cantSend: !items.length || queued > 0 || flagged > 0, sendOp: !items.length || queued > 0 || flagged > 0 ? 0.45 : 1, sendText: l('Send ', 'إرسال ') + count(items.length) + l(' to customer', ' إلى العميل'),
      send: set({ stage: 'await' }), sealNote: door ? l('The customer confirmed everything. Close the bag and photograph the seal.', 'أكد العميل كل شيء. أغلق الكيس وصور الختم.') : l('Close the bag in front of the customer and photograph the seal. The laundry will photograph the items.', 'أغلق الكيس أمام العميل وصور الختم. ستصور المغسلة القطع.'),
      cash: s.pay === 3, noCash: s.pay !== 3, code: s.code, bad: s.bad, setCode: (e) => this.setState({ code: e.target.value.replace(/[٠-٩]/g, (d) => '٠١٢٣٤٥٦٧٨٩'.indexOf(d)).replace(/\D/g, '').slice(0, 4), bad: false }),
      hand: () => this.setState((q) => (q.code === '4827' ? { stage: 'done', bad: false } : { bad: true })),
      lMsg: !showL, lA: (passiveL || idleL)[0], lB: (passiveL || idleL)[1], lTransit: st === 'transit', lReceive: st === 'receive', lProcess: st === 'process',
      receive: set({ stage: door ? 'receive' : 'collect' }), cantStart: unseen > 0, startOp: unseen ? 0.45 : 1, startText: unseen ? l('Left to check: ', 'المتبقي للفحص: ') + count(unseen) : l('Start cleaning', 'ابدأ التنظيف'), start: set({ stage: 'process', pstep: 0 }),
      psteps: steps(P, pi), heldNow: held > 0, heldText: l('On hold: ', 'موقوفة: ') + count(held), cantNext: last && held > 0, nextOp: last && held > 0 ? 0.45 : 1,
      nextText: last ? l('Packed, call the rider', 'تم التغليف، اطلب المندوب') : l('Finish: ', 'إنهاء: ') + P[pi], next: set(last ? { stage: 'ready' } : { pstep: pi + 1 }), issues: items.filter((x) => x.hasIssue)
    };
  }
}
