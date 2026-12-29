"""Read-only report of Gambit's TestFlight and App Store state. Changes nothing."""
import json, os, time, urllib.request, urllib.error
import jwt

key = open(os.environ["ASC_KEY_PATH"]).read()
def api(path):
    now = int(time.time())
    token = jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now+600, "aud": "appstoreconnect-v1"},
                       key, algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"]})
    req = urllib.request.Request("https://api.appstoreconnect.apple.com/v1/" + path, headers={"Authorization": "Bearer " + token})
    try:
        with urllib.request.urlopen(req, timeout=45) as r:
            return json.loads(r.read())
    except urllib.error.HTTPError as e:
        failures.append(f"{path}: HTTP {e.code}")
        return {"error": e.code, "detail": e.read().decode()[:300]}

failures = []
app = "6849329323"
def show(title, obj): print(f"== {title}\n{json.dumps(obj, indent=1)}", flush=True)

a = api(f"apps/{app}")
show("app", {k: a["data"]["attributes"].get(k) for k in ("name", "bundleId", "primaryLocale", "contentRightsDeclaration")} if "data" in a else a)

groups = api(f"apps/{app}/betaGroups?limit=50")
out = []
for g in groups.get("data", []):
    at = g["attributes"]
    builds = api(f"betaGroups/{g['id']}/builds?limit=50")
    testers = api(f"betaGroups/{g['id']}/betaTesters?limit=200")
    out.append({"name": at.get("name"), "internal": at.get("isInternalGroup"), "allBuilds": at.get("hasAccessToAllBuilds"),
                "publicLinkEnabled": at.get("publicLinkEnabled"), "publicLinkExists": bool(at.get("publicLink")),
                "publicLinkLimitEnabled": at.get("publicLinkLimitEnabled"), "publicLinkLimit": at.get("publicLinkLimit"),
                "builds": [b["attributes"]["version"] for b in builds["data"]] if "data" in builds else builds,
                "testers": testers.get("meta", {}).get("paging", {}).get("total", len(testers["data"])) if "data" in testers else testers})
show("beta groups", out or groups)

builds = api(f"builds?filter[app]={app}&sort=-uploadedDate&limit=15&include=buildBetaDetail,preReleaseVersion")
inc = {(i["type"], i["id"]): i["attributes"] for i in builds.get("included", [])}
rows = []
for b in builds.get("data", []):
    rel = b["relationships"]
    d = inc.get(("buildBetaDetails", rel["buildBetaDetail"]["data"]["id"]), {})
    pv = inc.get(("preReleaseVersions", rel["preReleaseVersion"]["data"]["id"]), {})
    sub = api(f"betaAppReviewSubmissions?filter[build]={b['id']}")
    loc_ = api(f"builds/{b['id']}/betaBuildLocalizations")
    rows.append({"whatToTest": any(l["attributes"].get("whatsNew") for l in loc_.get("data", [])), "version": pv.get("version"), "build": b["attributes"]["version"], "processing": b["attributes"]["processingState"],
                 "expired": b["attributes"].get("expired"), "usesNonExemptEncryption": b["attributes"].get("usesNonExemptEncryption"),
                 "internalState": d.get("internalBuildState"), "externalState": d.get("externalBuildState"),
                 "betaReview": [s["attributes"].get("betaReviewState") for s in sub.get("data", [])] if "data" in sub else sub})
show("builds", rows if "data" in builds else builds)

det = api(f"apps/{app}/betaAppReviewDetail")
if "data" in det:
    at = det["data"]["attributes"]
    show("beta review contact", {k: bool(at.get(k)) for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail", "notes")} | {"demoAccountRequired": at.get("demoAccountRequired")})
else:
    show("beta review contact", det)
loc = api(f"apps/{app}/betaAppLocalizations")
show("beta app info", [{"locale": l["attributes"].get("locale"), "description": bool(l["attributes"].get("description")),
      "feedbackEmail": bool(l["attributes"].get("feedbackEmail")), "privacyPolicyUrl": bool(l["attributes"].get("privacyPolicyUrl"))}
     for l in loc.get("data", [])] if "data" in loc else loc)
lic = api(f"apps/{app}/betaLicenseAgreement")
show("beta license agreement set", bool(((lic.get("data") or {}).get("attributes") or {}).get("agreementText")) if "data" in lic else lic)
ver = api(f"apps/{app}/appStoreVersions?limit=5")
show("app store versions", [{"version": v["attributes"].get("versionString"), "state": v["attributes"].get("appStoreState") or v["attributes"].get("appVersionState")} for v in ver.get("data", [])] if "data" in ver else ver)
for v in ver.get("data", []):
    b = api(f"appStoreVersions/{v['id']}/build")
    bd = (b.get("data") or {}) if "data" in b else {}
    show(f"app store version {v['attributes'].get('versionString')}", {"created": v["attributes"].get("createdDate"), "releaseType": v["attributes"].get("releaseType"),
         "build": (bd.get("attributes") or {}).get("version")})
subs = api(f"reviewSubmissions?filter[app]={app}&limit=10")
show("review submissions", [{"state": s["attributes"].get("state"), "submitted": s["attributes"].get("submittedDate"), "platform": s["attributes"].get("platform")} for s in subs.get("data", [])] if "data" in subs else subs)

if failures:
    print("== incomplete: these requests failed\n" + "\n".join(failures), flush=True)
    raise SystemExit(1)
