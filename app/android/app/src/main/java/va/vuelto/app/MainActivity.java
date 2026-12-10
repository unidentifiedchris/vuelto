package va.vuelto.app;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.util.Log;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public final class MainActivity extends FlutterActivity {
    private final CsvExport csv = new CsvExport();

    @Override
    public void configureFlutterEngine(FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "va.vuelto/files")
            .setMethodCallHandler((call, result) -> {
                if ("saveCsv".equals(call.method)) {
                    csv.choose(call.argument("name"), call.argument("bytes"), result);
                } else {
                    result.notImplemented();
                }
            });
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "va.vuelto/lab")
            .setMethodCallHandler((call, result) -> {
                if ("saveLabCache".equals(call.method)) {
                    String data = call.argument("data");
                    try {
                        File file = new File(getExternalFilesDir(null), "vuelto-cache.json");
                        try (FileOutputStream output = new FileOutputStream(file, true)) {
                            output.write((data + "\n").getBytes(StandardCharsets.UTF_8));
                        }
                        Log.d("vuelto-lab", data);
                        result.success(true);
                    } catch (Exception error) {
                        result.error("lab_error", error.getMessage(), null);
                    }
                } else {
                    result.notImplemented();
                }
            });
    }

    @Override
    public void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == CsvExport.REQUEST) {
            csv.complete(resultCode == Activity.RESULT_OK && data != null ? data.getData() : null);
        }
    }

    private final class CsvExport {
        private static final int REQUEST = 4201;
        private MethodChannel.Result pending;
        private byte[] bytes;

        void choose(String name, byte[] content, MethodChannel.Result result) {
            if (pending != null) {
                result.error("in_progress", "Ya se está exportando un CSV.", null);
                return;
            }
            if (name == null || content == null) {
                result.error("invalid_file", "El archivo es inválido.", null);
                return;
            }
            Intent request = new Intent(Intent.ACTION_CREATE_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType("text/csv")
                .putExtra(Intent.EXTRA_TITLE, name);
            pending = result;
            bytes = content;
            try {
                startActivityForResult(request, REQUEST);
            } catch (ActivityNotFoundException error) {
                pending = null;
                bytes = null;
                result.error("picker_unavailable", "No se pudo abrir el selector de archivos.", null);
            }
        }

        void complete(Uri uri) {
            final MethodChannel.Result response = pending;
            final byte[] content = bytes;
            pending = null;
            bytes = null;
            if (response == null) return;
            if (uri == null) {
                response.success(false);
                return;
            }
            new Thread(() -> write(uri, content, response), "vuelto-csv").start();
        }

        private void write(Uri uri, byte[] content, MethodChannel.Result response) {
            try (OutputStream output = getContentResolver().openOutputStream(uri, "wt")) {
                if (output == null) throw new IOException("Destino no disponible");
                output.write(content);
            } catch (IOException | SecurityException error) {
                runOnUiThread(() -> response.error("write_failed", "No se pudo guardar el CSV.", null));
                return;
            }
            runOnUiThread(() -> response.success(true));
        }
    }
}
