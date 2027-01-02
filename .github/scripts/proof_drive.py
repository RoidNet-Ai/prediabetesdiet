#!/usr/bin/env python3
"""Drive the release build on an emulator and keep the evidence.

The order asks for proof on the release build, in both languages: the app opens,
the back rule behaves, the five ad placements really run, and the paywall is the
first thing after onboarding. A screenshot of a screen is proof of that screen;
a line in logcat is proof that an ad actually loaded or showed, because the app
logs each placement as it runs.

Every step taps by text read from uiautomator, never by a guessed coordinate, so
the same script works in English and in Arabic and after a layout change. Swipes
and fallbacks are computed from the device's own reported size: the emulator is
320x640 here, and coordinates written for a phone silently miss.

A MISS is recorded and the run continues, so the evidence shows what was not
reached instead of stopping at the first gap; the step that runs this script
then fails the job if any placement went unproven.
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


def screen_size():
    out = adb("wm", "size")
    m = re.findall(r"(\d+)x(\d+)", out)
    if not m:
        return 320, 640
    return int(m[-1][0]), int(m[-1][1])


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
        bounds = node.get("bounds") or ""
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", bounds)
        if not m:
            continue
        x1, y1, x2, y2 = map(int, m.groups())
        label = ((node.get("text") or "") + " " + (node.get("content-desc") or "")).strip()
        cls = node.get("class") or ""
        nodes.append({
            "label": label,
            "class": cls,
            "x": (x1 + x2) // 2,
            "y": (y1 + y2) // 2,
        })
    return nodes


def find(*needles, tries=8, wait=1.0):
    """The first node whose label contains one of the needles."""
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


def tap(*needles, tries=8, settle=1.2):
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
    """Tap a label that may be below the fold: scroll the list until it shows."""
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
    """A text field has no text of its own until it is typed in: tap by class."""
    for _ in range(4):
        fields = [n for n in dump() if "EditText" in n["class"]]
        if len(fields) > index:
            tap_node(fields[index], settle=0.8)
            return True
        time.sleep(1.0)
    miss(("EditText",))
    return False


def dismiss_dialog():
    """Close an explanation dialog if one is up, so the tab bar is reachable."""
    for label in ("Got it", "فهمت", "OK", "حسنًا"):
        hit = find(label, tries=2)
        if hit:
            tap_node(hit)
            time.sleep(1.0)
            return True
    return False


def start():
    adb("am", "start", "-W", "-n", f"{PKG}/{ACT}")
    time.sleep(7)


def wait_boot(limit=240):
    subprocess.run(["adb", "wait-for-device"], timeout=limit)
    for _ in range(limit):
        if "1" in adb("getprop", "sys.boot_completed"):
            time.sleep(5)
            return True
        time.sleep(2)
    return False


def set_locale(tag, home_label):
    """Arabic has to be the app's own locale, not just the system's setting.

    The per-app locale is tried first because it needs no reboot. On this image
    it does not change what the app renders, so the system locale is written and
    the device is rebooted: a boot is the only thing that made
    `settings put system_locales` take effect in the first two runs.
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
    time.sleep(8)
    ok = bool(find(home_label, tries=5))
    print(f"locale {tag} after reboot: {'took' if ok else 'still not applied'}")
    return ok


def pid():
    return adb("pidof", PKG).strip()


def main():
    # A clean slate, then the first run: onboarding, then the paywall.
    adb("pm", "clear", PKG)
    start()
    shot("first_run_onboarding")
    tap("Skip", "تخطٍ", "تخطي", "Next", "التالي")
    time.sleep(2)
    shot("paywall_after_onboarding")
    tap("Not now", "ليس الآن")
    time.sleep(2)
    shot("after_paywall_close")
    tap("No thanks", "لا شكرًا", "لا شكرا")
    time.sleep(2)
    shot("home_after_offer")

    # Home, with the banner above the bottom bar.
    time.sleep(3)
    shot("home_banner")

    # The back rule, in the order that proves both halves: one press warns and
    # stays; two presses inside the two seconds leave. The pair is sent without
    # a screenshot between them, because a capture takes longer than the window
    # and the second press would arrive as a fresh first press.
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.6)
    shot("back_first_press_notice")
    print(f"BACK after one press: pid=[{pid()}]")
    time.sleep(2.5)
    before = pid()
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.2)
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(2.5)
    after = pid()
    print(f"BACK pair: pid before=[{before}] after=[{after}]")
    shot("back_after_pair")

    # Back from another tab goes home, it does not leave.
    start()
    tap("Log", "السجل")
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(1.5)
    shot("back_from_tab_home")
    print(f"BACK from tab: pid=[{pid()}]")

    # The plate: one food from each of the three parts, scrolling the list.
    tap("Plate", "الطبق")
    time.sleep(1)
    dismiss_dialog()
    shot("plate_empty")
    tap_scrolling("Tomato and cucumber", "طماطم وخيار")
    tap_scrolling("100% whole grain bread", "خبز الحبوب الكاملة", "Whole grain bread")
    tap_scrolling("Eggs", "بيض")
    shot("plate_filled")

    # The plan, scrolled to the native placement in the list.
    dismiss_dialog()
    tap("Plan", "الخطة")
    time.sleep(3)
    shot("plan")
    swipe_up(0.5)
    time.sleep(2)
    swipe_up(0.5)
    time.sleep(3)
    shot("plan_native")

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
    time.sleep(5)
    shot("interstitial_after_save")

    # The rewarded entry, visible before the free log runs out.
    tap("Watch and add 10", "شاهد وأضف 10")
    time.sleep(8)
    shot("rewarded")
    # Close the end card the way a reader would, then let the app settle.
    tap("×", "Close", "إغلاق", tries=2, settle=1.0)
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(2)

    # The app-open placement: only a real return from the background earns it.
    adb("input", "keyevent", "KEYCODE_HOME")
    time.sleep(3)
    adb("am", "start", "-W", "-n", f"{PKG}/{ACT}")
    time.sleep(8)
    shot("app_open")

    # The same tour in Arabic.
    set_locale("ar-SA", "اليوم")
    shot("home_ar")
    tap("الخطة", tries=3)
    time.sleep(3)
    shot("plan_ar")
    tap("السجل", tries=3)
    time.sleep(2)
    shot("log_ar")
    tap("المؤشر", tries=3)
    time.sleep(2)
    shot("table_ar")
    tap("الطبق", tries=3)
    time.sleep(2)
    shot("plate_ar")
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.6)
    shot("back_notice_ar")

    # Back to English for the store captures.
    set_locale("en-US", "Today")
    shot("home_en_again")

    if MISSES:
        print(f"VERDICT: {len(MISSES)} step(s) not reached")
        for m in MISSES:
            print(f"  missed {m}")
        sys.exit(1)
    print("VERDICT: every step was reached")


if __name__ == "__main__":
    main()
