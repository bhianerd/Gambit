"""Confirm Apple's build processing and grant the existing internal TestFlight group access."""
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

def api(path, method="GET", data=None, whole=False):
    now = int(time.time())
    token = jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now+600, "aud": "appstoreconnect-v1"},
        key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"]})
    url = path if path.startswith("https://") else "https://api.appstoreconnect.apple.com/v1/" + path
    req = urllib.request.Request(
        url,
        data=json.dumps({"data": data}).encode() if data is not None else None,
        headers={"Authorization": "Bearer " + token, "Content-Type": "application/json"},
        method=method)
    with urllib.request.urlopen(req, timeout=45) as result:
        body = result.read()
        doc = json.loads(body) if body else None
        return doc if whole else (doc["data"] if doc else None)

def every(path):
    """Every item of a collection, following Apple's links.next across pages."""
    items, doc = [], api(path, whole=True)
    while True:
        items += doc["data"]
        nxt = doc.get("links", {}).get("next")
        if not nxt:
            return items
        doc = api(nxt, whole=True)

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
groups = every(f"apps/{app}/betaGroups")
group = next(g for g in groups if g["attributes"]["name"] == "Gambit Internal")
assert group["attributes"]["isInternalGroup"]
route = f"betaGroups/{group['id']}"
if not group["attributes"]["hasAccessToAllBuilds"] and not any(b["id"] == bid for b in every(route + "/builds")):
    api(route + "/relationships/builds", "POST", [{"type":"builds","id":bid}])
    assert any(b["id"] == bid for b in every(route + "/builds"))
print(f"Verified Gambit {version} ({number}) in App Store Connect; assigned to Gambit Internal.")
