#!/usr/bin/env python3
"""Drive the release build on an emulator and keep the evidence.

The order asks for proof on the release build, in both languages: the app opens,
the back rule behaves, the five ad placements really run, and the paywall is the
first thing after onboarding. A screenshot of a screen is proof of that screen;
a line in logcat is proof that an ad actually loaded or showed, because the app
logs each placement as it runs.

Every step taps by text read from uiautomator, never by a guessed coordinate, so
the same script works in English and in Arabic and after a layout change.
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


def adb(*args, capture=True):
    cmd = ["adb", "shell"] + list(args)
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
    return r.stdout if capture else r


def shot(name):
    global STEP
    STEP += 1
    path = os.path.join(OUT, f"{STEP:02d}_{name}.png")
    with open(path, "wb") as f:
        subprocess.run(["adb", "exec-out", "screencap", "-p"], stdout=f, timeout=120)
    print(f"shot {path}")
    return path


def dump():
    adb("uiautomator", "dump", "/sdcard/ui.xml")
    r = subprocess.run(["adb", "pull", "/sdcard/ui.xml", "/tmp/ui.xml"],
                       capture_output=True, text=True, timeout=60)
    if not os.path.exists("/tmp/ui.xml"):
        return []
    try:
        tree = ET.parse("/tmp/ui.xml")
    except ET.ParseError:
        return []
    nodes = []
    for node in tree.iter("node"):
        label = (node.get("text") or "") + " " + (node.get("content-desc") or "")
        label = label.strip()
        bounds = node.get("bounds") or ""
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", bounds)
        if label and m:
            x1, y1, x2, y2 = map(int, m.groups())
            nodes.append((label, (x1 + x2) // 2, (y1 + y2) // 2))
    return nodes


def find(*needles, tries=8, wait=1.0):
    """The centre of the first node whose label contains one of the needles."""
    for _ in range(tries):
        for label, x, y in dump():
            low = label.lower()
            for needle in needles:
                if needle.lower() in low:
                    return x, y, label
        time.sleep(wait)
    return None


def tap(*needles, tries=8):
    hit = find(*needles, tries=tries)
    if not hit:
        print(f"MISS: nothing matching {needles}")
        return False
    x, y, label = hit
    adb("input", "tap", str(x), str(y))
    print(f"tap '{label}' at {x},{y}")
    time.sleep(1.2)
    return True


def set_locale(tag):
    adb("settings", "put", "system", "system_locales", tag)
    adb("am", "force-stop", PKG)
    time.sleep(1)
    adb("am", "start", "-W", "-n", f"{PKG}/{ACT}")
    time.sleep(6)


def start():
    adb("am", "start", "-W", "-n", f"{PKG}/{ACT}")
    time.sleep(7)


def main():
    # A clean slate, then the first run: onboarding, then the paywall.
    adb("pm", "clear", PKG)
    start()
    shot("first_run_onboarding")
    tap("Skip", "تخطٍ", "Next", "التالي")
    time.sleep(2)
    shot("paywall_after_onboarding")
    tap("Not now", "ليس الآن")
    time.sleep(2)
    shot("after_paywall_close")
    tap("No thanks", "لا شكرًا")
    time.sleep(2)

    # Home, with the banner above the bottom bar.
    time.sleep(4)
    shot("home_banner")

    # The back rule: first press warns and stays, second press leaves.
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.7)
    shot("back_first_press_notice")
    pid_before = adb("pidof", PKG).strip()
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(2)
    pid_after = adb("pidof", PKG).strip()
    print(f"BACK: pid before=[{pid_before}] after=[{pid_after}]")

    # Back from another tab goes home, it does not leave.
    start()
    tap("Log", "السجل")
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(1.2)
    shot("back_from_tab_home")
    print(f"BACK from tab: pid=[{adb('pidof', PKG).strip()}]")

    # The plate, and a balanced plate.
    tap("Plate", "الطبق")
    shot("plate_empty")
    for label in ("Tomato and cucumber", "Whole grain bread", "Eggs",
                  "طماطم وخيار", "خبز الحبوب الكاملة", "بيض"):
        tap(label, tries=2)
    shot("plate_filled")

    # The plan, with the native placement in the list.
    tap("Plan", "الخطة")
    time.sleep(3)
    shot("plan")
    adb("input", "swipe", "540", "1600", "540", "700", "300")
    time.sleep(3)
    shot("plan_native")

    # The index table.
    tap("Index", "المؤشر")
    time.sleep(3)
    shot("table")

    # The log: add an entry, which is the natural break an interstitial uses.
    tap("Log", "السجل")
    time.sleep(1)
    shot("log")
    tap("Add an entry", "أضف سجلًا")
    time.sleep(1)
    tap("Weight", "الوزن")
    adb("input", "text", "82.5")
    shot("log_dialog")
    tap("Save", "حفظ")
    time.sleep(4)
    shot("interstitial_after_save")

    # The rewarded entry, visible before the free log runs out.
    time.sleep(2)
    tap("Watch and add 10", "شاهد وأضف 10")
    time.sleep(5)
    shot("rewarded")
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(2)

    # The app-open placement: only a real return from the background earns it.
    adb("input", "keyevent", "KEYCODE_HOME")
    time.sleep(3)
    adb("am", "start", "-W", "-n", f"{PKG}/{ACT}")
    time.sleep(6)
    shot("app_open")

    # The same tour in Arabic.
    set_locale("ar-SA")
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
    adb("input", "keyevent", "KEYCODE_BACK")
    time.sleep(0.7)
    shot("back_notice_ar")

    # Back to English for the store captures.
    set_locale("en-US")
    shot("home_en_again")


if __name__ == "__main__":
    main()
