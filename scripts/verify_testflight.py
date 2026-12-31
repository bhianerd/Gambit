"""Confirm Apple's build processing, give the build to Gambit Internal, then send it to the
external Friends group and TestFlight beta review (never App Store review)."""
import json
import os
import pathlib
import plistlib
import time
import urllib.request
import jwt

root = pathlib.Path("build/Gambit.xcarchive/Info.plist")
properties = plistlib.loads(root.read_bytes())["ApplicationProperties"]
version = properties["CFBundleShortVersionString"]
number = properties["CFBundleVersion"]
key = pathlib.Path(os.environ["ASC_KEY_PATH"]).read_text()

def api(path, method="GET", data=None):
    now = int(time.time())
    token = jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now+600, "aud": "appstoreconnect-v1"},
        key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"]})
    req = urllib.request.Request(
        "https://api.appstoreconnect.apple.com/v1/" + path,
        data=json.dumps({"data": data}).encode() if data is not None else None,
        headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"},
        method=method)
    with urllib.request.urlopen(req, timeout=45) as result:
        body = result.read()
        return json.loads(body)["data"] if body else None

app = "6849329323"
for _ in range(30):
    builds = api(f"builds?filter[app]={app}&filter[version]={number}")
    match = next((b for b in builds if api("builds/"+b["id"]+"/preReleaseVersion")["attributes"]["version"] == version), None)
    if match:
        state = match["attributes"]["processingState"]
        print(f"Apple build {version} ({number}): {state}", flush=True)
        if state == "VALID":
            break
        if state in ("FAILED", "INVALID"):
            raise SystemExit("Apple rejected build processing")
    else:
        print("Waiting for the uploaded build to appear in App Store Connect", flush=True)
    time.sleep(30)
else:
    raise SystemExit("Build upload completed but Apple processing is still pending")

bid = match["id"]
groups = api(f"apps/{app}/betaGroups")
group = next(g for g in groups if g["attributes"]["name"] == "Gambit Internal")
assert group["attributes"]["isInternalGroup"]
route = f"betaGroups/{group['id']}"
if not group["attributes"]["hasAccessToAllBuilds"] and not any(b["id"] == bid for b in api(route + "/builds")):
    api(route + "/relationships/builds", "POST", [{"type":"builds","id":bid}])
    assert any(b["id"] == bid for b in api(route + "/builds"))
print(f"Verified Gambit {version} ({number}) in App Store Connect; assigned to Gambit Internal.")

# What to Test: the newest CHANGELOG.md entry if there is one, else a short default.
notes = "Latest Gambit build: try today's puzzles and card packs, and send feedback from TestFlight."
changelog = pathlib.Path("CHANGELOG.md")
if changelog.exists():
    parts = changelog.read_text().split("\n## ")
    if len(parts) > 1 and parts[1].split("\n", 1)[1:]:
        notes = parts[1].split("\n", 1)[1].strip()[:3900] or notes
locs = api(f"builds/{bid}/betaBuildLocalizations")
en = [l for l in locs if l["attributes"]["locale"] == "en-US"]
if not en:
    api("betaBuildLocalizations", "POST", {"type": "betaBuildLocalizations",
        "attributes": {"locale": "en-US", "whatsNew": notes},
        "relationships": {"build": {"data": {"type": "builds", "id": bid}}}})
elif not en[0]["attributes"].get("whatsNew"):
    api(f"betaBuildLocalizations/{en[0]['id']}", "PATCH", {"type": "betaBuildLocalizations",
        "id": en[0]["id"], "attributes": {"whatsNew": notes}})

# Friends: the external group with the public link. Every build goes there (Abs, Dec 30, 2026).
friends = next((g for g in groups if g["attributes"]["name"] == "Friends"
                and not g["attributes"]["isInternalGroup"]), None)
if friends is None:
    raise SystemExit("No external Friends group in App Store Connect; create it once, then re-run.")
froute = f"betaGroups/{friends['id']}"
if not any(b["id"] == bid for b in api(froute + "/builds")):
    api(froute + "/relationships/builds", "POST", [{"type": "builds", "id": bid}])
print(f"Added Gambit {version} ({number}) to Friends.")

# TestFlight beta review only. Never App Store review.
detail = api(f"builds/{bid}/buildBetaDetail")
state = detail["attributes"].get("externalBuildState")
if state == "READY_FOR_BETA_SUBMISSION":
    sub = api("betaAppReviewSubmissions", "POST", {"type": "betaAppReviewSubmissions",
              "relationships": {"build": {"data": {"type": "builds", "id": bid}}}})
    state = sub["attributes"].get("betaReviewState")
print(f"Beta review: {state}. Friends get the build once Apple approves it.")
