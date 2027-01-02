"""Create deterministic, independently installable ZIPs from tracked addon folders."""
from pathlib import Path
import re
import zipfile

out = Path("build")
out.mkdir(exist_ok=True)
for addon in ("Wyft", "Wyft_TradeServices", "Wyft_Crafting"):
    root = Path(addon)
    toc = (root / f"{addon}.toc").read_text(encoding="utf-8").splitlines()
    version = next(line.split(": ")[1] for line in toc if line.startswith("## Version: "))
    assert re.fullmatch(r"\d+\.\d+\.\d+", version), "Stable versions only"
    if addon != "Wyft":
        assert "## Dependencies: Wyft" in toc
    files = {p.as_posix(): p for p in root.rglob("*") if p.is_file() and p.name != "Background.tga"}
    declared = [f"{addon}/{line}" for line in toc if line.endswith(".lua")]
    packaged = sorted(name for name in files if name.endswith(".lua"))
    assert sorted(declared) == packaged, f"{addon}: every Lua file must appear exactly once in its TOC"
    for notice in ("LICENSE", "SECURITY.md"):
        files[f"{addon}/{notice}"] = Path(notice)
    with zipfile.ZipFile(out / f"{addon}-{version}.zip", "w") as archive:
        for name, path in sorted(files.items()):
            data = path.read_bytes()
            if path.suffix in (".lua", ".toc", ".txt", ".md", ".html"):
                data = data.replace(b"\r\n", b"\n")
            archive.writestr(zipfile.ZipInfo(name), data, compress_type=zipfile.ZIP_DEFLATED)
    print(addon, version, len(files), "files")
