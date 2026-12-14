import os

root = os.getcwd()
skip = {
    "banner-red.mov", "banner-green.mov", "banner-gold.mov",
    "banner-blue.mov", "banner-orange.mov", "Localizable.strings"
}
srcs = []
assets = []

for d in ["ThreeOneOSFive", "ROMEOFFHX"]:
    base = os.path.join(root, d)
    if not os.path.isdir(base):
        continue
    for dp, dn, fn in os.walk(base):
        if dp.endswith(".xcassets"):
            rel = os.path.relpath(dp, root)
            if rel not in assets:
                assets.append(rel)
            dn[:] = []
            continue
        if ".xcassets" in dp or ".lproj" in dp:
            continue
        for f in sorted(fn):
            if f in skip or f.startswith("."):
                continue
            if f.endswith((".swift", ".m", ".mm", ".c", ".cpp")):
                rel = os.path.relpath(os.path.join(dp, f), root)
                if rel not in srcs:
                    srcs.append(rel)

plist = "ThreeOneOSFive/Info.plist" if os.path.isfile(os.path.join(root, "ThreeOneOSFive/Info.plist")) else ""

lines = [
    "name: ROMEOFFHX".replace("ROMEOFFHX", "ROMEOFFHX"),
    "options:",
    "  deploymentTarget:",
    "    iOS: '16.0'",
    "targets:",
    "  ROMEOFFHX:",
    "    type: application",
    "    platform: iOS",
    "    sources:"
]

for s in srcs:
    lines.append(f"      - path: {s}")
for a in assets:
    lines.append(f"      - path: {a}")
    lines.append("        buildPhase: resources")

lines += [
    "    settings:",
    "      base:",
    "        PRODUCT_NAME: ROMEOFFHX",
    "        PRODUCT_BUNDLE_IDENTIFIER: com.romeoffhx.app",
    "        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon",
    "        CODE_SIGNING_STYLE: Manual",
    "        DEVELOPMENT_TEAM: \"\"",
    "        PROVISIONING_PROFILE_SPECIFIER: \"\"",
    "        SIGNING_IDENTITY: \"\"",
    "        TARGETED_DEVICE_FAMILY: \"1,2\"",
    "        SWIFT_VERSION: \"5.0\""
]
if plist:
    lines.append("        SWIFT_OBJC_BRIDGING_HEADER: ThreeOneOSFive/ROMEOFFHX-Bridging-Header.h")
lines.append(f"        INFOPLIST_FILE: {plist}")

open("project.yml", "w", encoding="utf-8").write("\n".join(lines) + "\n")
print("PROJECT_YML_OK:", len(srcs), "sources,", len(assets), "assets")
