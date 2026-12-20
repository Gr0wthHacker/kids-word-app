#!/usr/bin/env python3
"""Google Play Families and privacy policy checks on the source tree. Fails on any problem."""
import os, re, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
problems = []
lock = open(os.path.join(ROOT, "pubspec.lock")).read()
# Families policy: no ad, analytics, tracking, purchase, web or sensor SDKs anywhere in the dependency tree.
banned_prefixes = ["firebase", "google_mobile_ads", "admob", "crashlytics", "sentry", "facebook", "appsflyer", "adjust_sdk",
                   "mixpanel", "amplitude", "segment_analytics", "unity_ads", "applovin", "in_app_purchase", "url_launcher",
                   "webview", "geolocator", "location", "camera", "contacts_service", "device_info", "advertising_id",
                   "google_analytics", "firebase_analytics", "app_tracking_transparency", "onesignal", "branch_sdk"]
pkgs = set(re.findall(r"^  ([a-z0-9_]+):\n", lock, re.M))
for pk in pkgs:
    if any(pk == b or pk.startswith(b + "_") for b in banned_prefixes) or "analytics" in pk or pk.endswith("_ads"):
        problems.append(f"banned dependency in pubspec.lock: {pk}")
# The app's own code may not import network packages (audioplayers pulls in http for URL sources, unused here).
main_manifest = open(os.path.join(ROOT, "android/app/src/main/AndroidManifest.xml")).read()
if 'android.permission.INTERNET" tools:node="remove"' not in main_manifest:
    problems.append("main manifest must remove the INTERNET permission")
for perm in re.findall(r'<uses-permission android:name="([^"]+)"(?![^>]*tools:node="remove")', main_manifest):
    problems.append(f"main manifest requests a permission: {perm}")
if 'android:allowBackup="false"' not in main_manifest:
    problems.append("cloud backup must be off")
dart = ""
for dp, _, fs in os.walk(os.path.join(ROOT, "lib")):
    for f in fs:
        if f.endswith(".dart"):
            dart += open(os.path.join(dp, f)).read()
for bad in ["HttpClient", "package:http/", "Uri.parse('http", "launchUrl(", "UrlSource(", "package:dio/", "Socket.connect"]:
    if bad in dart:
        problems.append(f"network code found in lib/: {bad}")
gradle = open(os.path.join(ROOT, "android/app/build.gradle.kts")).read()
if "minSdk = 24" not in gradle:
    problems.append("minSdk should be 24")
if problems:
    print("\n".join(" - " + p for p in problems)); sys.exit(1)
print(f"Policy checks passed ({len(pkgs)} packages checked).")
