"""Draws the title cards and captions of the dual-boot tutorial (HTML, rendered with headless Edge: it shapes Arabic correctly).
cards.py OUTDIR"""
import html, os, pathlib, subprocess, sys
out = pathlib.Path(sys.argv[1]).resolve(); out.mkdir(parents=True, exist_ok=True); here = pathlib.Path(__file__).resolve().parent
EDGE = r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
wall = (here / '../assets/wallpapers/lunar-lake.jpg').resolve().as_uri()
star = '<svg viewBox="0 0 100 100" width="{0}"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff5470"/><stop offset="1" stop-color="#d81e3f"/></linearGradient></defs><polygon fill="url(#g)" points="50,2 62.2,37.2 99.5,37.9 69.8,60.4 80.6,96.1 50,74.8 19.4,96.1 30.2,60.4 .5,37.9 37.8,37.2"/></svg>'
CSS = f'''*{{box-sizing:border-box;margin:0}}body{{width:1920px;height:1080px;overflow:hidden;font-family:Inter,"Segoe UI",sans-serif;color:#f1f6fc;background:#071426 url({wall}) center/cover}}
.shade{{position:absolute;inset:0;background:rgba(5,14,28,.72)}}.in{{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:70px 150px;text-align:center}}
h1{{font-size:76px;font-weight:700;letter-spacing:-1px}}h2{{font-size:56px;font-weight:700}}.ar{{direction:rtl;font-family:"Segoe UI","Noto Sans Arabic",sans-serif}}h1+.ar{{font-size:54px;margin-top:22px;color:#c9dbf2}}h2+.ar{{font-size:40px;margin:8px 0 34px;color:#c9dbf2}}
.n{{display:inline-block;background:#3f8cff;border-radius:40px;padding:8px 30px;font-size:30px;font-weight:600;margin-bottom:22px}}
.list{{width:1500px;background:rgba(36,69,98,.55);border:1px solid rgba(160,190,225,.35);border-radius:28px;padding:18px 44px}}.row{{display:flex;justify-content:space-between;align-items:center;gap:60px;padding:17px 0;border-top:1px solid rgba(160,190,225,.16);font-size:31px}}.row:first-child{{border:0}}.row span:first-child{{text-align:left}}.row .ar{{text-align:right;font-size:30px;color:#c9dbf2}}b{{color:#8ec0ff}}
.disk{{display:flex;width:1500px;height:92px;border-radius:16px;overflow:hidden;font-size:27px;font-weight:600;margin-top:14px;border:1px solid rgba(255,255,255,.3)}}.disk div{{display:flex;align-items:center;justify-content:center}}.lab{{width:1500px;text-align:left;font-size:25px;color:#a9bed4;margin-top:24px}}
.foot{{position:absolute;bottom:34px;left:0;right:0;text-align:center;font-size:22px;color:#a9bed4}}'''
def shot(name, body, css=''):
    f = out / (name + '.html'); f.write_text(f'<!doctype html><meta charset="utf-8"><style>{CSS}{css}</style>{body}', encoding='utf-8')
    subprocess.run([EDGE, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files', '--default-background-color=00000000', '--window-size=1920,1080', f'--user-data-dir={out / "edge"}', f'--screenshot={out / (name + ".png")}', f.as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
    print(name, (out / (name + '.png')).stat().st_size)
def card(name, inner, foot=''): shot(name, f'<div class="shade"></div><div class="in">{inner}</div><div class="foot">{foot}</div>')
def rows(l): return '<div class="list">' + ''.join(f'<div class="row"><span>{e}</span><span class="ar">{a}</span></div>' for e, a in l) + '</div>'
def step(n, e, a): return f'<div class="n">Step {n} &nbsp;·&nbsp; الخطوة {n}</div><h2>{e}</h2><div class="ar">{a}</div>'
card('01', star.format(190) + '<div style="height:34px"></div><h1>Install Sputnik OS next to Windows</h1><div class="ar">تثبيت Sputnik OS بجانب Windows من دون حذفه</div>')
card('02', '<h2>Before you start</h2><div class="ar">قبل أن تبدأ</div>' + rows([
    ('<b>Back up</b> your important files', 'انسخ ملفاتك المهمة احتياطيًا'), ('A USB stick of <b>4 GB or more</b>: it will be erased', 'ذاكرة USB بسعة 4 GB أو أكثر: سيتم مسحها'),
    ('Find your <b>BitLocker recovery key</b>, if Windows is encrypted', 'جهّز مفتاح استرداد BitLocker إذا كان Windows مشفّرًا'), ('<b>Secure Boot</b> must be off', 'يجب إيقاف Secure Boot'), ('A computer with <b>UEFI</b>, like every PC with Windows 11', 'حاسوب بنظام UEFI، مثل كل حاسوب يعمل بـ Windows 11')]))
card('03', step(1, 'Make room in Windows', 'وفّر مساحة من داخل Windows') + rows([
    ('Right-click <b>Start</b> → <b>Disk Management</b>', 'انقر بالزر الأيمن على ابدأ ← إدارة الأقراص'), ('Right-click <b>C:</b> → <b>Shrink Volume…</b>', 'انقر بالزر الأيمن على C: ← تقليص وحدة التخزين'), ('Enter <b>40000</b> (40 GB; at least 16000) → <b>Shrink</b>', 'أدخل 40000 (أي 40 GB، و16000 على الأقل) ← تقليص'), ('Leave the new space <b>Unallocated</b>', 'اترك المساحة الجديدة غير مخصصة')])
    + '<div class="lab">Before &nbsp;·&nbsp; قبل</div><div class="disk"><div style="width:100%;background:#2b6fd0">Windows (C:)</div></div><div class="lab">After &nbsp;·&nbsp; بعد</div><div class="disk"><div style="width:76%;background:#2b6fd0">Windows (C:)</div><div style="width:24%;background:repeating-linear-gradient(45deg,#26384e 0 14px,#1c2b3d 14px 28px)">Unallocated</div></div>')
card('04', step(2, 'Write the USB stick with Rufus', 'اكتب ذاكرة USB باستخدام Rufus') + rows([
    ('<b>Device:</b> your USB stick', 'الجهاز: ذاكرة USB الخاصة بك'), ('<b>SELECT</b> → the Sputnik OS ISO file', 'SELECT ← ملف Sputnik OS ISO'), ('<b>START</b> → choose <b>Write in DD Image mode</b>', 'START ← اختر Write in DD Image mode'), ('Wait for <b>READY</b>', 'انتظر ظهور READY')]))
card('05', step(3, 'Start from the USB stick', 'ابدأ من ذاكرة USB') + rows([
    ('Restart the computer', 'أعد تشغيل الحاسوب'), ('Press <b>F12</b> at the Lenovo logo', 'اضغط F12 عند ظهور شعار Lenovo'), ('Other brands: often <b>F9</b>, <b>F11</b>, <b>F12</b> or <b>Esc</b>', 'الشركات الأخرى: غالبًا F9 أو F11 أو F12 أو Esc'), ('Choose the <b>USB stick</b>', 'اختر ذاكرة USB')]))
card('99', star.format(150) + '<div style="height:26px"></div><h1>Both systems, side by side</h1><div class="ar">النظامان جنبًا إلى جنب</div><div style="height:44px"></div>' + rows([
    ('The menu appears at <b>every start</b>', 'تظهر القائمة عند كل تشغيل'), ('No menu? Press <b>F12</b> and choose <b>Sputnik</b>', 'لا تظهر القائمة؟ اضغط F12 واختر Sputnik'), ('Windows asks for a key? It is the <b>BitLocker recovery key</b>', 'إذا طلب Windows مفتاحًا فهو مفتاح استرداد BitLocker')]), 'Recorded in a virtual machine with Sputnik OS 0.6.3')
# captions: a transparent picture laid over the recording; the bar is the lowest 120 pixels
cap = '.bar{position:absolute;left:0;right:0;bottom:0;height:120px;display:flex;align-items:center;justify-content:space-between;padding:0 70px;gap:60px}.bar .e{font-size:36px;font-weight:650}.bar .ar{font-size:34px;font-weight:600;color:#c9dbf2}.warn .e,.warn .ar{color:#ffc66b}body{background:none}'
for name, e, a, w in [
    ('c_welcome', 'Step 4: click <b>Install Sputnik OS</b>', 'الخطوة 4: انقر على Install Sputnik OS', 0), ('c_lang', 'Choose your language', 'اختر لغتك', 0), ('c_kb', 'Choose your keyboard', 'اختر لوحة المفاتيح', 0),
    ('c_zone', 'Type your city, then choose the time zone', 'اكتب اسم مدينتك ثم اختر المنطقة الزمنية', 0), ('c_disk', 'Choose the disk with Windows on it', 'اختر القرص الذي يحتوي على Windows', 0),
    ('c_dual', 'Important: <b>Keep Windows</b> must be blue. Do not choose “Erase”', 'مهم: يجب أن يكون خيار الإبقاء على Windows محددًا. لا تختر المحو', 1), ('c_account', 'Create your account and password', 'أنشئ حسابك وكلمة المرور', 0),
    ('c_summary', 'Check that it says <b>Next to Windows</b>, then switch this on', 'تأكد من عبارة Next to Windows ثم فعّل المفتاح', 1), ('c_install', 'About 5 minutes (sped up here)', 'نحو 5 دقائق (مسرّعة هنا)', 0),
    ('c_done', 'Done! Click <b>Restart now</b> and take the USB stick out', 'انتهى! انقر على Restart now وأخرج ذاكرة USB', 0), ('c_menu', 'Step 5: choose <b>Sputnik</b> or <b>Windows</b> with the arrow keys and Enter', 'الخطوة 5: اختر Sputnik أو Windows بمفاتيح الأسهم وEnter', 0), ('c_boot', 'Sputnik starts. Log in with your password', 'يبدأ Sputnik. سجّل الدخول بكلمة المرور', 0)]:
    shot(name, f'<div class="bar {"warn" if w else ""}"><div class="e">{e}</div><div class="ar">{a}</div></div>', cap)
shot('bg', '<div class="shade" style="background:rgba(5,14,28,.86)"></div>')
