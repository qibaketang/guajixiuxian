"""Create a separate 松风台 review package without touching a previous version."""
import argparse
import json
from pathlib import Path
import re
import shutil


KIT = Path(__file__).resolve().parent
PROJECT = KIT.parents[1]


def main():
    cli = argparse.ArgumentParser(description="从万流归一 v26 模板新建松风台小境界晋升样片。")
    cli.add_argument("name", help="招式名，如 沧海生月")
    cli.add_argument("key", help="英文标识，如 moon_tide")
    cli.add_argument("version", type=int, help="稿号，填整数，如 27")
    cli.add_argument("--root", type=Path, default=PROJECT.parent / "设计稿",
                     help="样片的父目录，默认使用工程旁的设计稿目录")
    args = cli.parse_args()
    if not re.fullmatch(r"[\u3400-\u9fffA-Za-z0-9]{1,24}", args.name):
        cli.error("名称限 1 至 24 个汉字、字母或数字。")
    if re.fullmatch(r"(?i:con|prn|aux|nul|(?:com|lpt)[0-9])", args.name):
        cli.error("该名称是 Windows 保留文件名。")
    if not re.fullmatch(r"[a-z][a-z0-9_]{0,39}", args.key) or args.version < 1:
        cli.error("标识须以小写字母开头，只含小写字母、数字和下划线，最多 40 位。稿号须为正整数。")

    parent = args.root.resolve()
    if PROJECT == parent or PROJECT in parent.parents:
        cli.error("请选择 Godot 工程外的目录，避免批量导入序列帧。")
    rev = f"v{args.version:02d}"
    target = parent / f"松风台-{args.name}序列帧-{rev}"
    manifest = json.loads((KIT / "sequence.json").read_text(encoding="utf-8"))
    fx_id = f"cave_01_qi_{args.key}_{rev}"
    if fx_id == manifest["id"] or (args.name == "万流归一" and rev == "v26"):
        cli.error("万流归一 v26 已归档，请使用新稿号或新题材。")
    manifest["id"] = fx_id

    def render(filename):
        source = (KIT / filename).read_text(encoding="utf-8")
        return source.replace("{{名称}}", args.name).replace("{{稿号}}", rev).replace("{{标识}}", fx_id)

    card = render("制作卡.md")
    viewer = render("逐帧审片.html")
    try:
        target.mkdir(parents=True, exist_ok=False)
    except FileExistsError:
        cli.error(f"样片目录已存在，未覆盖。请换稿号。{target}")
    (target / "01_原画").mkdir()
    frames = target / "02_序列帧"
    for layer in manifest["layers"]:
        (frames / layer["name"]).mkdir(parents=True)
    (frames / "sequence.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    shutil.copytree(KIT / "source", target / "03_制作记录",
                    ignore=shutil.ignore_patterns("bin", "obj", "*.log", "*.exe", "*.uid"))
    (target / "制作卡.md").write_text(card, encoding="utf-8")
    (target / "逐帧审片.html").write_text(viewer, encoding="utf-8")
    print(target)


if __name__ == "__main__":
    main()
