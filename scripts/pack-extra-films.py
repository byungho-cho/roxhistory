"""Prepare immutable data-only companion packs without rewriting published chapter packs."""
import hashlib
import json
import pathlib
import shutil
import sys

game = pathlib.Path(__file__).resolve().parents[1] / "game"
out = pathlib.Path(sys.argv[1]).resolve()
out.mkdir(exist_ok=True, parents=True)
films = {
    "101": ("고조선 개막", "assets/dawn158/gojoseon"),
    "102": ("반구대 돌문 개방", "assets/video/bangudae/gate"),
}


def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


manifest = {}
for key, (title, stem) in films.items():
    files = {}
    tmp = out / (key + ".part")
    with tmp.open("wb") as fp:
        for suffix in [".ogv", "_mix.ogg"]:
            asset = game / (stem + suffix)
            files[asset.name] = [asset.stat().st_size, digest(asset)]
            with asset.open("rb") as src:
                if src.read(4) != b"OggS":
                    raise ValueError(asset)
                src.seek(0)
                shutil.copyfileobj(src, fp)
    sha = digest(tmp)
    name = f"{asset.stem.removesuffix('_mix')}-{sha[:16]}.bin"
    manifest[key] = dict(title=title, root="res://" + str(pathlib.PurePosixPath(stem).parent) + "/",
                         files=files, name=name, size=tmp.stat().st_size, sha=sha)
    tmp.replace(out / name)
    print(name, manifest[key]["size"])
(game / "data/extra_films.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + "\n", encoding="utf8")
