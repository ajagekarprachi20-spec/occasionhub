package com.example.occasionhub;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;

import androidx.annotation.NonNull;

import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "occasionhub/upi";
    private static final int UPI_PAYMENT_REQUEST_CODE = 2001;

    private MethodChannel.Result pendingUpiResult;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        new MethodChannel(
                flutterEngine.getDartExecutor().getBinaryMessenger(),
                CHANNEL
        ).setMethodCallHandler((call, result) -> {
            if ("startUpiPayment".equals(call.method)) {
                startUpiPayment(call, result);
            } else {
                result.notImplemented();
            }
        });
    }

    private void startUpiPayment(MethodCall call, MethodChannel.Result result) {
        if (pendingUpiResult != null) {
            result.error("PAYMENT_IN_PROGRESS", "Another UPI payment is already in progress.", null);
            return;
        }

        String uriString = call.argument("uri");
        if (uriString == null || uriString.trim().isEmpty()) {
            result.error("INVALID_URI", "UPI payment URI is missing.", null);
            return;
        }

        Intent intent = new Intent(Intent.ACTION_VIEW);
        intent.setData(Uri.parse(uriString));

        List activities = getPackageManager().queryIntentActivities(intent, 0);
        if (activities == null || activities.isEmpty()) {
            result.error("NO_UPI_APP", "No UPI app found on this device.", null);
            return;
        }

        pendingUpiResult = result;
        Intent chooser = Intent.createChooser(intent, "Pay with UPI");
        startActivityForResult(chooser, UPI_PAYMENT_REQUEST_CODE);
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);

        if (requestCode != UPI_PAYMENT_REQUEST_CODE || pendingUpiResult == null) {
            return;
        }

        Map<String, Object> parsedResult = parseUpiResult(resultCode, data);
        pendingUpiResult.success(parsedResult);
        pendingUpiResult = null;
    }

    private Map<String, Object> parseUpiResult(int resultCode, Intent data) {
        Map<String, Object> result = new HashMap<>();
        String rawResponse = "";

        if (data != null) {
            String directResponse = data.getStringExtra("response");
            if (directResponse != null && !directResponse.trim().isEmpty()) {
                rawResponse = directResponse;
            } else if (data.getDataString() != null) {
                rawResponse = data.getDataString();
            } else if (data.getExtras() != null && data.getExtras().get("response") != null) {
                rawResponse = String.valueOf(data.getExtras().get("response"));
            }
        }

        Map<String, String> values = parseKeyValueResponse(rawResponse);
        String status = firstNonBlank(
                values.get("status"),
                values.get("Status")
        );

        if (status == null || status.trim().isEmpty()) {
            status = resultCode == Activity.RESULT_CANCELED ? "cancelled" : "failed";
        }

        String normalizedStatus = status.trim().toLowerCase();
        String responseCode = firstNonBlank(
                values.get("responseCode"),
                values.get("responsecode")
        );
        boolean success = "success".equals(normalizedStatus)
                || ("00".equals(responseCode) && resultCode != Activity.RESULT_CANCELED);

        result.put("success", success);
        result.put("status", normalizedStatus);
        result.put("txnId", firstNonBlank(
                values.get("txnId"),
                values.get("txnid"),
                values.get("txnRef"),
                values.get("txnref"),
                values.get("ApprovalRefNo"),
                values.get("approvalRefNo"),
                values.get("approvalrefno")
        ));
        result.put("responseCode", responseCode);
        result.put("rawResponse", rawResponse);
        return result;
    }

    private Map<String, String> parseKeyValueResponse(String response) {
        Map<String, String> values = new HashMap<>();
        if (response == null || response.trim().isEmpty()) {
            return values;
        }

        String[] pairs = response.split("&");
        for (String pair : pairs) {
            String[] parts = pair.split("=", 2);
            if (parts.length == 2) {
                values.put(parts[0], decode(parts[1]));
            }
        }
        return values;
    }

    private String decode(String value) {
        try {
            return URLDecoder.decode(value, StandardCharsets.UTF_8.name());
        } catch (Exception exception) {
            return value;
        }
    }

    private String firstNonBlank(String... values) {
        for (String value : values) {
            if (value != null && !value.trim().isEmpty()) {
                return value.trim();
            }
        }
        return "";
    }
}
