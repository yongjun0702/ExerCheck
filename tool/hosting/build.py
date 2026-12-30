"""Combine the verified 2024 Hosting release with a Flutter weight-only build."""
from pathlib import Path
import hashlib
import json
import re
import shutil
import sys

BASE_SHA = "fcfedb657de8a407a4506fef94c54f1cdcc7404f23601680b7964adfbb567603"
HERE = Path(__file__).resolve().parent


def replace(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Unexpected occurrence count for {old[:40]}")
    return text.replace(old, new)


def integrate(app):
    if hashlib.sha256(app.encode()).hexdigest() != BASE_SHA:
        raise ValueError("Wrong Firebase release. Refusing to change this app.")
    # Keep the signed-in home, start/restore flow, timer and all other routes.
    app = replace(app, "(function dartProgram(){",
                  "(function dartProgram(){\n" + (HERE / "review.js").read_text() + "\n")
    app = replace(app, """$0(){var s=A.h6(new A.auh(),null,t.z)
A.ce(this.a,!1).hU(s)}""", """$0(){window.location.assign("/weights/")}""")
    # The 2024 app stores milliseconds on DateTime.a and microseconds on
    # Duration.a. Supply the corrected end instant, then use the native formatter,
    # goal check, session ID, Firestore update, cleanup and navigation unchanged.
    app = replace(app, "rh(){var s=0,r=A.A(t.H),q,p=this,o,n,m,l,k,j,i,h,g",
                  """rh(){return reviewExercise(this,Date.now(),(end,reviewed)=>this.saveReviewedExercise(end,reviewed))},
saveReviewedExercise(end,reviewed){var s=0,r=A.A(t.H),q,p=this,o,n,m,l,k,j,i,h,g""")
    app = replace(app, "p.ai(new A.aA4(p))\ng=new A.aA(Date.now(),0,!1)",
                  "p.ai(new A.aA4(p))\ng=new A.aA(end,0,!1)")
    app = replace(app, '"duration",m,"is_goal_achieved",o.a>=g.a]',
                  '"duration",m,"is_goal_achieved",o.a>=g.a,...(reviewed?["duration_reviewed",true]:[])]')
    return app


def digest(path):
    return hashlib.md5(path.read_bytes(), usedforsecurity=False).hexdigest()


def build(base, weights, dest):
    if dest.exists():
        raise ValueError("Use a new output directory")
    original = (base / "main.dart.js").read_text()
    patched = integrate(original)
    sw = (base / "flutter_service_worker.js").read_text()
    resources = json.loads(re.search(r"const RESOURCES = (\{[^;]+\});", sw)[1])
    if '<base href="/weights/">' not in (weights / "index.html").read_text():
        raise ValueError("Build the weight entry point with --base-href=/weights/")
    for name, expected in resources.items():
        if name == "/":
            continue
        if Path(name).is_absolute() or ".." in Path(name).parts or digest(base / name) != expected:
            raise ValueError(f"Unexpected original resource {name}")
    dest.mkdir(parents=True)
    for name in resources:
        if name != "/":
            (dest / name).parent.mkdir(exist_ok=True, parents=True)
            shutil.copyfile(base / name, dest / name)
    # Only public Firebase Web settings already shipped with this version.
    values = re.search(r'B\.QR=new A\.v5\(((?:"[^"]+",){4}"[^"]+")', original)[1]
    config = dict(zip(['apiKey', 'appId', 'messagingSenderId', 'projectId', 'authDomain'],
                      json.loads('[' + values + ']')))
    if config['projectId'] != 'checkbike-331c8':
        raise ValueError("Mismatched project")
    target = dest / "weights"
    shutil.copytree(weights, target, ignore=shutil.ignore_patterns("*.symbols", "flutter_service_worker.js"))
    (target / "web-config.json").write_text(json.dumps(config))
    # Only the original application owns a service worker.
    (target / 'flutter_bootstrap.js').write_text(
        (target / 'flutter_bootstrap.js').read_text().split('_flutter.loader.load({\n  serviceWorkerSettings:')[0]
        + '_flutter.loader.load({});\n')
    (dest / 'main.dart.js').write_text(patched)
    version = str(int(hashlib.sha256(patched.encode()).hexdigest()[:8], 16))
    boot = dest / 'flutter_bootstrap.js'
    data, count = re.subn(r'(serviceWorkerVersion:\s*["\x27])\d+', lambda m: m[1]+version, boot.read_text())
    if count != 1:
        raise ValueError('Unexpected original bootstrap')
    boot.write_text(data)
    for name in ['main.dart.js', 'flutter_bootstrap.js']:
        sw = replace(sw, resources[name], digest(dest / name))
    (dest / 'flutter_service_worker.js').write_text(sw)
    print("Retained", len(resources)-3, "unchanged original assets. Worker version", version)


if __name__ == '__main__':
    build(*(Path(v) for v in sys.argv[1:]))
