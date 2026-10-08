package com.livetrainstation.raiilsaathi;

import androidx.annotation.NonNull;
import cl.puntito.simple_pip_mode.PipCallbackHelperActivityWrapper;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends PipCallbackHelperActivityWrapper {
    private static final String CHANNEL = "rail/lock_screen";

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    if ("setShowOnLock".equals(call.method)) {
                        Boolean enabled = call.argument("enabled");
                        boolean on = enabled != null && enabled;
                        setShowWhenLocked(on);
                        setTurnScreenOn(on);
                        result.success(null);
                    } else {
                        result.notImplemented();
                    }
                });
    }
}
