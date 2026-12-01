import re
import shlex
import subprocess
import time
import xml.etree.ElementTree as ET

PACKAGE = "va.vuelto.app"
ACTIVITY = f"{PACKAGE}/.MainActivity"
DUMP = "/sdcard/vuelto-window.xml"


def adb(*args, timeout=20):
    return subprocess.check_output(["adb", *args], text=True, timeout=timeout)


def shell(*args, timeout=20):
    return adb("shell", shlex.join(args), timeout=timeout)


def wait_label(label):
    deadline = time.monotonic() + 65
    last_nodes = []
    while time.monotonic() < deadline:
        try:
            shell("uiautomator", "dump", DUMP, timeout=12)
            root = ET.fromstring(shell("cat", DUMP))
        except (subprocess.SubprocessError, ET.ParseError):
            continue
        last_nodes = [
            (value, node)
            for node in root.iter("node")
            for key, value in node.attrib.items()
            if key in {"text", "content-desc", "hint"} and value
        ]
        for value, node in last_nodes:
            if label in value:
                return node
        time.sleep(0.3)
    labels = list(dict.fromkeys(value for value, _ in last_nodes))
    raise AssertionError(f"No apareció {label!r}. Elementos visibles: {labels}")


def tap(label):
    node = wait_label(label)
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.attrib["bounds"]))
    shell("input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))


def launch():
    result = shell("am", "start", "-W", "-n", ACTIVITY)
    assert "Status: ok" in result, result


def main():
    adb("reverse", "tcp:8000", "tcp:8000")
    adb("install", "-r", "dist/vuelto-va.apk", timeout=90)
    launch()
    wait_label("Inicia sesión")
    tap("Correo")
    shell("input", "text", "pro@vuelto.example")
    shell("input", "keyevent", "66")
    shell("input", "text", "VueltoDemo2026!")
    shell("input", "keyevent", "66")
    wait_label("Este mes")
    wait_label("Movimientos recientes")
    tap("USD")
    wait_label("178,50")
    tap("Informes")
    wait_label("Comparación mensual")
    shell("am", "force-stop", PACKAGE)
    launch()
    wait_label("Este mes")
    tap("Movimientos")
    tap("Exportar CSV")
    wait_label("vuelto-va-historial.csv")
    shell("input", "keyevent", "4")
    print("APK instalado, acceso Pro, balance en USD, informe, sesión al reabrir y selector CSV verificados.")


if __name__ == "__main__":
    main()
