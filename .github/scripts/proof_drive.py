#!/usr/bin/env python3
"""Drive the release build on an emulator and keep the evidence.

The order asks for proof on the release build, in both languages: the app opens,
the back rule behaves, the five ad placements really run, and the paywall is the
first thing after onboarding. A screenshot of a screen is proof of that screen;
a line in logcat is proof that an ad actually loaded or showed, because the app
logs each placement as it runs.

Three runs died on the same class of fault: the driver assumed it was looking at
the app. It now proves that before every scene, closes an explanation dialog
before touching the tab bar, computes swipes from the device's own reported size
(this emulator is 320x640), taps text fields by class because a hint is not
text, and sends the exit test's pair of presses inside the two-second window
without a screenshot between them.

A MISS is recorded and the run continues, so the evidence shows everything that
was not reached instead of stopping at the first gap; the step that runs this
script then fails the job.
"""
import os
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

PKG = os.environ["PKG"]
ACT = os.environ["ACT"]
OUT = os.environ.get("SHOTS", "shots")
os.makedirs(OUT, exist_ok=True)

STEP = 0
MISSES = []


def adb(*args, capture=True):
    cmd = ["adb", "shell"] + list(args)
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=180)
    return r.stdout if capture else r


def shot(name):
    global STEP
    STEP += 1
    path = os.path.join(OUT, f"{STEP:02d}_{name}.png")
    with open(path, "wb") as f:
        subprocess.run(["adb", "exec-out", "screencap", "-p"], stdout=f, timeout=180)
    print(f"shot {path}")
    return path


def ad_evidence(stage):
    """Keep the app's own ad lines for this stage on the host.

    The log ring buffer does not survive the reboot the locale change needs, so
    the five placements are read out of a file the driver keeps, not out of
    whatever logcat still holds at the end of the run.
    """
    r = subprocess.run(["adb", "logcat", "-d"], capture_output=True, text=True, timeout=180)
    lines = [ln for ln in r.stdout.splitlines() if "Ads: " in ln]
    path = os.path.join(OUT, "ads_evidence.txt")
    with open(path, "a", encoding="utf-8") as f:
        f.write(f"== {stage}\n")
        for ln in lines:
            f.write(ln.strip() + "\n")
    print(f"ad evidence {stage}: {len(lines)} line(s)")


def icon_evidence():
    """The icon the APK actually carries, at the sizes a launcher draws.

    The resource path cannot be guessed: a shrunk APK renames its drawables, so
    the entry is read out of the APK's own manifest with aapt2.
    """
    import glob
    aapt = None
    for root in (os.environ.get("ANDROID_HOME", ""), os.environ.get("ANDROID_SDK_ROOT", "")):
        if root:
            found = sorted(glob.glob(os.path.join(root, "build-tools", "*", "aapt2")))
            if found:
                aapt = found[-1]
                break
    if not aapt:
        print("no aapt2: the icon cannot be read out of the APK")
        MISSES.append(("aapt2",))
        return
    r = subprocess.run([aapt, "dump", "badging", "apk/app-release.apk"],
                       capture_output=True, text=True, timeout=120)
    icons = dict(re.findall(r"application-icon-(\d+):'([^']+)'", r.stdout))
    wanted = (("apk_icon_48", "160"), ("apk_icon_192", "480"), ("apk_icon_640", "640"))
    def resource_file(name, kind):
        dump = subprocess.run([aapt, "dump", "resources", "apk/app-release.apk"],
                              capture_output=True, text=True, timeout=180).stdout
        m = re.search(rf"resource 0x[0-9a-f]+ {kind}/{name}\b\s*\n\s*\(\) \(file\) (\S+)", dump)
        return m.group(1) if m else None

    def save(name, entry):
        out = os.path.join(OUT, f"{name}.png")
        with open(out, "wb") as f:
            subprocess.run(["unzip", "-p", "apk/app-release.apk", entry], stdout=f, timeout=120)
        size = os.path.getsize(out)
        print(f"icon from the apk: {entry} -> {out} ({size} bytes)")
        if size < 200:
            MISSES.append((f"icon {name}",))

    # An adaptive icon is compiled binary XML inside the APK, and a shrunk APK
    # renames both its files and its resources, so neither the path nor the name
    # can be guessed. Two routes, both by identity rather than by name: the
    # layer ids the icon XML points at, then the pixel size of the pngs.
    dump = subprocess.run([aapt, "dump", "resources", "apk/app-release.apk"],
                          capture_output=True, text=True, timeout=180).stdout
    by_id = dict(re.findall(r"resource (0x[0-9a-f]+) [^\n]*\n\s*\(\) \(file\) (\S+\.png)", dump))
    entry = icons.get("480") or (sorted(icons.values())[-1] if icons else None)
    if entry and entry.endswith(".xml"):
        tree = subprocess.run([aapt, "dump", "xmltree", "apk/app-release.apk", "--file", entry],
                              capture_output=True, text=True, timeout=120).stdout
        ids = re.findall(r"@(0x[0-9a-f]{8})", tree)
        saved = 0
        for i in dict.fromkeys(ids):
            f = by_id.get(i)
            if f:
                save(f"apk_icon_layer_{i}", f)
                saved += 1
        if saved:
            return

    # Fallback: the launcher pngs are the square ones, and their size is the
    # one thing a shrunk APK cannot rename.
    listing = subprocess.run(["unzip", "-l", "apk/app-release.apk"],
                             capture_output=True, text=True, timeout=120).stdout
    candidates = [ln.split()[-1] for ln in listing.splitlines()
                  if ln.strip().endswith(".png") and ln.split()[-1].startswith("res/")]
    saved = 0
    for path in candidates:
        raw = subprocess.run(["unzip", "-p", "apk/app-release.apk", path],
                             capture_output=True, timeout=120).stdout
        if len(raw) < 33 or raw[12:16] != b"IHDR":
            continue
        w = int.from_bytes(raw[16:20], "big")
        h = int.from_bytes(raw[20:24], "big")
        if w != h or w < 48 or w > 432:
            continue
        if w not in (48, 72, 96, 144, 192, 108, 162, 216, 324, 432):
            continue
        out = os.path.join(OUT, f"apk_icon_{w}px.png")
        with open(out, "wb") as f:
            f.write(raw)
        print(f"icon from the apk: {path} ({w}x{h}) -> {out}")
        saved += 1
    if saved:
        return
    print("no launcher png could be found inside the apk")
    MISSES.append(("icon in apk",))


def screen_size():
    m = re.findall(r"(\d+)x(\d+)", adb("wm", "size"))
    return (int(m[-1][0]), int(m[-1][1])) if m else (320, 640)


W, H = screen_size()


def dump():
    """Every labelled node, and every text field even when it has no label."""
    adb("uiautomator", "dump", "/sdcard/ui.xml")
    subprocess.run(["adb", "pull", "/sdcard/ui.xml", "/tmp/ui.xml"],
                   capture_output=True, text=True, timeout=120)
    if not os.path.exists("/tmp/ui.xml"):
        return []
    try:
        tree = ET.parse("/tmp/ui.xml")
    except ET.ParseError:
        return []
    nodes = []
    for node in tree.iter("node"):
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds") or "")
        if not m:
            continue
        x1, y1, x2, y2 = map(int, m.groups())
        nodes.append({
            "label": ((node.get("text") or "") + " " + (node.get("content-desc") or "")).strip(),
            "class": node.get("class") or "",
            "x": (x1 + x2) // 2,
            "y": (y1 + y2) // 2,
        })
    return nodes


def find(*needles, tries=6, wait=1.0):
    for _ in range(tries):
        for node in dump():
            low = node["label"].lower()
            for needle in needles:
                if needle.lower() in low:
                    return node
        time.sleep(wait)
    return None


def miss(what):
    print(f"MISS: nothing matching {what}")
    MISSES.append(what)


def tap_node(node, settle=1.2):
    adb("input", "tap", str(node["x"]), str(node["y"]))
    print(f"tap '{node['label'][:60]}' at {node['x']},{node['y']}")
    time.sleep(settle)


def tap(*needles, tries=6, settle=1.2):
    hit = find(*needles, tries=tries)
    if not hit:
        miss(needles)
        return False
    tap_node(hit, settle=settle)
    return True


def swipe_up(part=0.45):
    adb("input", "swipe", str(W // 2), str(int(H * 0.78)),
        str(W // 2), str(int(H * (0.78 - part))), "300")
    time.sleep(1.0)


def tap_scrolling(*needles, scrolls=4):
    hit = find(*needles, tries=3)
    if hit:
        tap_node(hit)
        return True
    for _ in range(scrolls):
        swipe_up()
        hit = find(*needles, tries=2)
        if hit:
            tap_node(hit)
            return True
    miss(needles)
    return False


def tap_field(index=0):
    for _ in range(4):
        fields = [n for n in dump() if "EditText" in n["class"]]
        if len(fields) > index:
            tap_node(fields[index], settle=0.8)
            return True
        time.sleep(1.0)
    miss(("EditText",))
    return False


def focused():
    out = adb("dumpsys", "window")
    for line in out.splitlines():
        if "mCurrentFocus" in line or "mFocusedApp" in line:
            if PKG in line:
                return True
    return False


def ensure_app(settle=6):
    """Prove the app is the thing on screen before driving it.

    `pm clear` returns before the package manager has finished, and an `am start`
    issued straight after it can land while the launcher still owns the screen:
    the third proof run's first eight steps tapped the launcher's wallpaper menu.
    """
    for attempt in range(4):
        if focused():
            time.sleep(1)
            return True
        adb("am", "start", "-W", "-n", f"{PKG}/{ACT}")
        time.sleep(settle)
        if focused():
            return True
        print(f"the app is not on screen after start attempt {attempt + 1}")
        time.sleep(3)
    print("MISS: the app never came to the foreground")
    MISSES.append(("app foreground",))
    return False


def dismiss_dialog():
    for label in ("Got it", "فهمت", "OK", "حسنًا"):
        hit = find(label, tries=2)
        if hit:
            tap_node(hit)
            time.sleep(1.0)
            return True
    return False


def pass_intro():
    """Walk past onboarding if it is up: Skip, then any paywall.

    A label that is not there is not a miss here: onboarding has one Skip, and
    the launch-offer sheet closes itself when the store has no offering to show,
    which is what an emulator without Play billing looks like.
    """
    for _ in range(3):
        hit = find("Skip", "تخطٍ", "تخطي", tries=2)
        if not hit:
            break
        tap_node(hit, settle=2.0)
    for label in ("Not now", "ليس الآن"):
        hit = find(label, tries=3)
        if hit:
            tap_node(hit, settle=2.0)
            break
    hit = find("No thanks", "لا شكرًا", "لا شكرا", tries=2)
    if hit:
        tap_node(hit, settle=2.0)
    else:
        print("no launch-offer sheet: the store returned no offering to price it")
    dismiss_dialog()


def settle_after_ad(what, tries=4):
    """Close an ad if one took the screen, and prove the app is back.

    The interstitial fires on a balanced plate and on a saved log entry, so the
    scene after either one starts on an ad, not on the app. This run's own
    evidence: the plate scene ended on Google's interstitial and every tab tap
    after it landed on the ad.
    """
    # The ad arrives a second or two after the break it was earned by.
    appeared = None
    for _ in range(6):
        appeared = find("Test Ad", "Advertisement", "إعلان", tries=1)
        if appeared:
            break
        time.sleep(1.5)
    if not appeared:
        print(f"{what}: no ad took the screen")
        return True
    for _ in range(tries):
        if find("Today", "اليوم", "Log", "السجل", tries=2):
            print(f"{what}: the app is back after the ad")
            return True
        adb("input", "tap", str(int(W * 0.93)), str(int(H * 0.05)))
        time.sleep(2)
        adb("input", "keyevent", "KEYCODE_BACK")
        time.sleep(2)
    print(f"MISS: {what}: an ad kept the screen")
    MISSES.append((f"after ad in {what}",))
    return False


def wait_boot(limit=180):
    subprocess.run(["adb", "wait-for-device"], timeout=limit)
    for _ in range(limit):
        if "1" in adb("getprop", "sys.boot_completed"):
            time.sleep(6)
            return True
        time.sleep(2)
    return False


def set_locale(tag, home_label):
    """Arabic has to be the app's own locale, not just the system's setting.

    The per-app call is tried first because it needs no reboot; on this image it
    does not change what the app renders, so the system locale is written and
    the device rebooted, which is the only thing that worked.
    """
    adb("cmd", "locale", "set-app-locales", PKG, "--user", "0", tag)
    adb("am", "force-stop", PKG)
    time.sleep(1)
    adb("am", "start", "-W", "-n", f"{PKG}/{ACT}")
    time.sleep(7)
    if find(home_label, tries=3):
        print(f"locale {tag} took without a reboot")
        return True
    print(f"locale {tag} did not take; writing the system locale and rebooting")
    adb("settings", "put", "system", "system_locales", tag)
    adb("setprop", "persist.sys.locale", tag)
    adb("reboot")
    time.sleep(5)
    wait_boot()
    adb("am", "start", "-W", "-n", f"{PKG}/{ACT}")
    time.sleep(9)
    ok = bool(find(home_label, tries=5))
    print(f"locale {tag} after reboot: {'took' if ok else 'still not applied'}")
    if not ok:
        MISSES.append((f"locale {tag}",))
    return ok


def main():
    # A clean slate, then the first run: onboarding, then the paywall.
    adb("pm", "clear", PKG)
    time.sleep(3)
    ensure_app()
    shot("first_run_onboarding")
    pass_intro()
    shot("home_after_offer")

    # Home, with the banner above the bottom bar.
    time.sleep(3)
    shot("home_banner")
    ad_evidence("banner")

    # The back rule, both halves. One press warns and stays; a pair inside the
    # two seconds leaves. The pair goes out without a screenshot between them,
    # because a capture takes longer than the window.
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.6)
    shot("back_first_press_notice")
    time.sleep(2.5)
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.2)
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(2.5)
    shot("back_after_pair")
    left = not focused()
    print(f"BACK pair left the app: {left}")

    # Back from another tab goes home, it does not leave.
    ensure_app()
    tap("Log", "السجل")
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(1.5)
    shot("back_from_tab_home")
    print(f"BACK from tab stayed in the app: {focused()}")

    # The plate: the explanation first, then one food from each of three parts.
    tap("Plate", "الطبق")
    time.sleep(1)
    dismiss_dialog()
    shot("plate_empty")
    tap_scrolling("Tomato and cucumber", "طماطم وخيار")
    tap_scrolling("100% whole grain bread", "خبز الحبوب الكاملة", "Whole grain bread")
    tap_scrolling("Eggs", "بيض")
    time.sleep(2)
    shot("plate_filled")
    settle_after_ad("plate")

    # The plan, scrolled to the native placement in the list.
    dismiss_dialog()
    tap("Plan", "الخطة")
    time.sleep(3)
    shot("plan")
    for _ in range(3):
        swipe_up(0.5)
        time.sleep(2)
    time.sleep(4)
    shot("plan_native")
    ad_evidence("native")

    # The index table.
    tap("Index", "المؤشر")
    time.sleep(3)
    shot("table")

    # The log: a real entry, which is the natural break an interstitial uses.
    tap("Log", "السجل")
    time.sleep(1)
    shot("log")
    tap("Add an entry", "أضف سجلًا", "أضف سجلا")
    time.sleep(1)
    tap_field(0)
    adb("input", "text", "82.5")
    time.sleep(0.5)
    shot("log_dialog")
    tap("Save", "حفظ")
    time.sleep(6)
    shot("interstitial_after_save")
    ad_evidence("interstitial")
    settle_after_ad("log save")

    # The rewarded entry, visible before the free log runs out.
    tap("Watch and add 10", "شاهد وأضف 10")
    time.sleep(10)
    shot("rewarded")
    ad_evidence("rewarded")
    settle_after_ad("rewarded")

    # The app-open placement: only a real return from the background earns it,
    # and the app's own policy calls a return real after 30 seconds away. A
    # four-second glance is refused by design, which is why the first run that
    # looked for this placement found nothing.
    adb("input", "keyevent", "KEYCODE_HOME")
    print("app-open: 35s in the background, the policy's minimum is 30")
    time.sleep(35)
    ensure_app(settle=8)
    shot("app_open")
    ad_evidence("app-open")

    # The same tour in Arabic, after the locale change restarts the device.
    set_locale("ar-SA", "اليوم")
    ensure_app()
    pass_intro()
    shot("home_ar")
    tap("الخطة", tries=4)
    time.sleep(3)
    shot("plan_ar")
    tap("السجل", tries=4)
    time.sleep(2)
    shot("log_ar")
    tap("المؤشر", tries=4)
    time.sleep(2)
    shot("table_ar")
    tap("الطبق", tries=4)
    time.sleep(2)
    dismiss_dialog()
    shot("plate_ar")
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.6)
    shot("back_notice_ar")

    # Back to English for the store captures.
    set_locale("en-US", "Today")
    ensure_app()
    shot("home_en_again")

    # The icon, as the device draws it and as the APK carries it.
    icon_evidence()
    adb("input", "keyevent", "KEYCODE_HOME")
    time.sleep(5)
    shot("launcher_home")
    adb("input", "swipe", str(W // 2), str(int(H * 0.85)), str(W // 2), str(int(H * 0.25)), "300")
    time.sleep(4)
    shot("launcher_drawer")

    if MISSES:
        print(f"VERDICT: {len(MISSES)} step(s) not reached")
        for m in MISSES:
            print(f"  missed {m}")
        sys.exit(1)
    print("VERDICT: every step was reached")


if __name__ == "__main__":
    main()
