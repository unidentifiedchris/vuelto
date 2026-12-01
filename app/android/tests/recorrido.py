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


def screen():
    shell("uiautomator", "dump", DUMP, timeout=12)
    return ET.fromstring(shell("cat", DUMP))


def fields():
    nodes = [
        node for node in screen().iter("node")
        if node.attrib.get("class") == "android.widget.EditText"
    ]
    assert len(nodes) == 2, f"Se esperaban los campos de acceso. Se encontraron {len(nodes)}."
    return nodes


def wait_label(*labels, exact=False):
    wanted = {label.casefold() for label in labels}
    deadline = time.monotonic() + 65
    last_nodes = []
    while time.monotonic() < deadline:
        try:
            root = screen()
        except (subprocess.SubprocessError, ET.ParseError):
            continue
        last_nodes = [
            (value, node)
            for node in root.iter("node")
            for key, value in node.attrib.items()
            if key in {"text", "content-desc", "hint"} and value
        ]
        for value, node in last_nodes:
            if wanted.intersection(value.casefold().splitlines()):
                return node
        if not exact:
            for value, node in last_nodes:
                if any(label in value.casefold() for label in wanted):
                    return node
        time.sleep(0.3)
    visible = list(dict.fromkeys(value for value, _ in last_nodes))
    raise AssertionError(f"No apareció {labels!r}. Elementos visibles: {visible}")


def tap_node(node):
    x1, y1, x2, y2 = map(int, re.findall(r"\d+", node.attrib["bounds"]))
    shell("input", "tap", str((x1 + x2) // 2), str((y1 + y2) // 2))


def tap(*labels):
    tap_node(wait_label(*labels, exact=True))


def launch():
    result = shell("am", "start", "-W", "-n", ACTIVITY)
    assert "Status: ok" in result, result


def main():
    adb("reverse", "tcp:8000", "tcp:8000")
    adb("install", "-r", "dist/vuelto.apk", timeout=90)
    shell("settings", "put", "global", "hide_error_dialogs", "1")
    shell("am", "force-stop", "com.android.launcher3")
    launch()
    wait_label("Inicia sesión")
    print("El APK abre la pantalla de acceso.", flush=True)
    tap_node(fields()[0])
    shell("input", "text", "pro@vuelto.example")
    shell("input", "keyevent", "4")
    tap_node(fields()[1])
    shell("input", "text", "VueltoDemo2026!")
    shell("input", "keyevent", "4")
    tap("Entrar")
    wait_label("Este mes")
    wait_label("Movimientos recientes")
    tap("USD")
    wait_label("178,50")
    tap("Informes")
    wait_label("Comparación mensual")
    print("Acceso Pro, balance en USD e informe disponibles.", flush=True)
    shell("am", "force-stop", PACKAGE)
    launch()
    wait_label("Este mes")
    print("La sesión se conserva al volver a abrir la app.", flush=True)
    tap("Movimientos")
    tap("Exportar CSV")
    wait_label("vuelto-historial")
    tap("Save", "Guardar")
    wait_label("Movimientos")
    exported = shell("find", "/sdcard/Download", "-iname", "vuelto-historial*.csv")
    paths = [path for path in exported.splitlines() if path.endswith(".csv")]
    assert len(paths) == 1, exported
    content = shell("cat", paths[0])
    assert "Categoría" in content and "Proyecto de fotografía" in content, content
    print("APK instalado, acceso Pro, balance en USD, informe, sesión al reabrir y CSV guardado verificados.")


if __name__ == "__main__":
    main()
