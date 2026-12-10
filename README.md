# vuelto

Registra gastos e ingresos manualmente en bolívares y dólares. En **Inicio** puedes ver el balance del mes de cada moneda por separado. Con Pro de prueba también puedes comparar meses y consultar los totales por categoría. La activación es simulada y gratuita.

## Levanta el servidor de prueba

Instala Python 3.11 o posterior y abre una terminal en la carpeta del proyecto. Estos comandos preparan el entorno, cargan las dos cuentas ficticias y ejecutan el servidor en el puerto 8000.

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r servidor/requirements.txt
cd servidor
python -m vuelto.demo
python -m uvicorn vuelto.main:app --host 127.0.0.1 --port 8000
```

Mantén la terminal abierta mientras uses la app. Puedes abrir [la comprobación del servidor](http://127.0.0.1:8000/health) en la computadora. Debe mostrar `{"status":"ok"}`. Los datos se guardan en `servidor/vuelto.sqlite3` y se mantienen al reiniciar el servidor. Puedes usar otro archivo para una prueba independiente definiendo `VUELTO_DB` al cargar las cuentas y al iniciar el servidor.

## Instala y conecta el APK

En GitHub, abre la [última compilación exitosa](https://github.com/unidentifiedchris/vuelto/actions/workflows/android.yml), descarga el artefacto **vuelto-android** y descomprime `vuelto.apk`. GitHub puede pedirte que inicies sesión para descargarlo. El APK de prueba admite Android 7 o posterior.

- **Emulador de Android Studio.** Instala el APK arrastrándolo a la ventana del emulador. En **Configurar servidor**, guarda `http://10.0.2.2:8000`.
- **Teléfono con cable USB.** Activa la depuración por USB y autoriza la computadora al conectar el teléfono. Con las herramientas de Android instaladas y la terminal en la carpeta del APK, ejecuta estos comandos. La dirección de la app puede seguir en `http://127.0.0.1:8000`.

  ```sh
  adb install -r vuelto.apk
  adb reverse tcp:8000 tcp:8000
  ```

- **Teléfono por Wi-Fi.** Conecta el teléfono y la computadora a la misma red. Reinicia el servidor con `--host 0.0.0.0`. Copia el APK al teléfono, ábrelo y sigue los pasos de instalación de Android. En **Configurar servidor**, guarda `http://IP-DE-LA-COMPUTADORA:8000` con la dirección real de la computadora. Usa esta opción con los datos ficticios en una red de confianza.

## Prueba Gratis y Pro

| Plan inicial | Correo |
| --- | --- |
| Gratis | `gratis@vuelto.example` |
| Pro de prueba | `pro@vuelto.example` |

Ambas cuentas usan la contraseña `VueltoDemo2026!`. Cada una tiene su propio historial en ambas monedas, con movimientos del mes actual y el mes anterior.

1. Entra con la cuenta Gratis. Cambia entre **Bs.** y **USD** en **Inicio** y abre **Informes** para ver el resumen mensual.
2. Anota un gasto de **10,50**, elige una categoría y, si quieres, una etiqueta como **Pago móvil**. Revisa la confirmación y el nuevo balance.
3. En **Movimientos**, filtra por mes, moneda y tipo. Busca la categoría o una palabra de la nota. Abre el movimiento para editarlo o eliminarlo. Toca **Exportar CSV** y elige dónde guardar el archivo. Las columnas se separan con punto y coma y los montos llevan coma decimal.
4. En **Perfil**, toca **Activar Pro de prueba**. Vuelve a **Informes** y revisa la comparación con el mes anterior y el desglose por categoría. El cambio queda guardado en tu cuenta.
5. Cierra sesión, entra con la cuenta Pro ficticia y verifica que muestra sus propios movimientos. Cierra y vuelve a abrir la app para comprobar que conserva una sesión vigente.
6. Crea otra cuenta para probar el historial vacío. En **Informes**, también puedes elegir un mes sin registros.

## Ejecuta las pruebas o genera otro APK

Desde la carpeta del proyecto, con el entorno de Python activado:

```sh
python -m pip install -r servidor/requirements-dev.txt
(cd servidor && python -m pytest -q)
```

Con Flutter 3.50.1, JDK 21 y las herramientas de compilación de Android instaladas, ejecuta estos comandos.

```sh
cd app
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release
```

El archivo generado queda en `app/build/app/outputs/flutter-apk/app-release.apk` y usa una firma de prueba. [Guía de compilación de Flutter](https://docs.flutter.dev/deployment/android).
