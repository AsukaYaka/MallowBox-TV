"""Build a Marshmallow-compatible Java embedding for the pinned Flutter SDK.

Only the six Java sources in flutter.patch change. libflutter.so (ARMv7,
NDK API 21), Dart and the Maven dependency graph stay at the upstream version.
The resulting Maven repository belongs to this build, not the Flutter cache.
"""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SDK = Path(os.environ["FLUTTER_ROOT"])
ENGINE = "89c39edfdfae2949f6806e4a315c0c08522238b7"
MODULE = "flutter_embedding_release"
COORD = f"io/flutter/{MODULE}/1.0.0-{ENGINE}"
BASE = f"https://storage.googleapis.com/download.flutter.io/{COORD}"
ANDROIDX = "https://dl.google.com/dl/android/maven2/androidx"
SOURCES = {
    "plugin/localization/LocalizationPlugin.java": "ddbd8dc7a8014c56687393efe4d69257375b5cb2c7e4e23c7061fdc9990a3e99",
    "plugin/editing/TextInputPlugin.java": "6e1b0e9bb3cab332131bc25f410e44a3eeb6b6b2db66188e17ee1d9bf63e6634",
    "plugin/mouse/MouseCursorPlugin.java": "a1bb5e5ac947bd7e41b1d56367b22f1fc6ddfa6d93c6b425a7c275b58387a495",
    "util/PathUtils.java": "18a4151766741d81acbdc608600bf2b5329679aa8d4cd0c44901746800dbeafc",
    "view/AccessibilityBridge.java": "757809c02b5611d42842dec4599eadf60d9706dfc3d164c713e879e889d982da",
    "view/AccessibilityViewEmbedder.java": "be68ef3ef1f8a778ff6974ff0858eeac1ffd887545aba519b98f27b2f8877768",
}


def download(url, dest, digest):
    subprocess.run(["curl", "-fsSL", "--retry", "4", "--max-time", "120",
                    "-o", dest, url], check=True)
    if hashlib.sha256(dest.read_bytes()).hexdigest() != digest:
        raise SystemExit(f"Unexpected SHA-256 for {dest.name}")


def build(work):
    version = json.loads((ROOT / ".fvmrc").read_text())["flutter"]
    if version != "3.47.9" or (SDK / "bin/internal/engine.version").read_text().strip() != ENGINE:
        raise SystemExit("Revalidate the Android 6 embedding patch against this Flutter version.")
    repo = ROOT / "build/tv6-maven" / COORD
    repo.mkdir(parents=True, exist_ok=True)
    name = f"{MODULE}-1.0.0-{ENGINE}"
    jar = repo / f"{name}.jar"
    download(f"{BASE}/{name}.jar", jar,
             "859b7c9bf06e1c0844c0be381c37d1b5d2d2f4823c8a241075eef89b2b06ae6d")
    download(f"{BASE}/{name}.pom", repo / f"{name}.pom",
             "41872988c39554cf793f38c7108bb303c86f6790aae5dcf4f8bf4144669e47f3")
    # These compile-time stubs don't change Gradle's choice of runtime libraries.
    download(f"{ANDROIDX}/annotation/annotation-jvm/1.9.1/annotation-jvm-1.9.1.jar",
             work / "annotations.jar",
             "1e343917ebf27ba96fe4dc52b1cad7fd32b738fbc6355bb6cd5b3b305d7212d0")
    download(f"{ANDROIDX}/core/core/1.15.0/core-1.15.0.aar", work / "core.aar",
             "432b85a1974076e14b487ece4a28c59a84f1b9efc3fc8be72cd7f05d32055e51")
    with ZipFile(work / "core.aar") as aar:
        aar.extract("classes.jar", work)
    for source, digest in SOURCES.items():
        path = "engine/src/flutter/shell/platform/android/io/flutter/" + source
        dest = work / source
        dest.parent.mkdir(parents=True, exist_ok=True)
        # Flutter release archives may omit engine sources.
        if (SDK / path).is_file():
            dest.write_bytes((SDK / path).read_bytes())
            if hashlib.sha256(dest.read_bytes()).hexdigest() != digest:
                raise SystemExit(f"Unexpected Flutter source for {source}")
        else:
            download(f"https://raw.githubusercontent.com/flutter/flutter/{version}/{path}", dest, digest)

    subprocess.run(["patch", "--batch", "--fuzz=0", "-p1", "-i", HERE / "flutter.patch"],
                   cwd=work, check=True)
    android = Path(os.environ["ANDROID_HOME"]) / "platforms/android-36/android.jar"
    classpath = os.pathsep.join(map(str, [android, jar, work / "annotations.jar", work / "classes.jar"]))
    subprocess.run(["javac", "-proc:none", "--release", "17", "-cp", classpath,
                    "-d", "out", *SOURCES], cwd=work, check=True)
    subprocess.run(["jar", "uf", jar, "-C", "out", "."], cwd=work, check=True)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as temp:
        build(Path(temp))
