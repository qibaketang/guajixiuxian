"""只读校验松风台晋升样片的时间轴与双层 PNG 母版。"""
import argparse
import json
from pathlib import Path
import re
import struct
import zlib


def check_png(path, width, height):
    data = memoryview(path.read_bytes())
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("PNG 签名错误")
    offset = 8
    compressed = bytearray()
    while True:
        if offset + 12 > len(data):
            raise ValueError("PNG 截断或缺少 IEND")
        length, kind = struct.unpack_from(">I4s", data, offset)
        end = offset + 8 + length
        if end + 4 > len(data) or zlib.crc32(data[offset + 4:end]) != int.from_bytes(data[end:end + 4], "big"):
            raise ValueError("PNG 数据块截断或 CRC 错误")
        chunk = data[offset + 8:end]
        if offset == 8:
            if kind != b"IHDR" or chunk != struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0):
                raise ValueError(f"应为 {width}×{height} 的 8 位 RGBA 非交错 PNG")
        elif kind == b"IDAT":
            compressed.extend(chunk)
        elif kind == b"IEND":
            if length or end + 4 != len(data):
                raise ValueError("PNG 结尾异常")
            break
        elif kind == b"IHDR":
            raise ValueError("重复的 PNG 文件头")
        offset = end + 4

    # 每行有一个滤波标记，无须还原像素即可验证压缩流、行长和滤波类型。
    stride = 1 + width * 4
    expected = stride * height
    stream = zlib.decompressobj()
    raw = stream.decompress(compressed, expected + 1)
    if not stream.eof or stream.unused_data or len(raw) != expected or max(raw[::stride]) > 4:
        raise ValueError("PNG 像素流或扫描行异常")


def check(root, viewer_labels=False):
    frames = root / "02_序列帧"
    base = json.loads(Path(__file__).with_name("sequence.json").read_text(encoding="utf-8-sig"))
    actual = json.loads((frames / "sequence.json").read_text(encoding="utf-8-sig"))
    fx_id = actual.get("id") if isinstance(actual, dict) else None
    if not isinstance(fx_id, str) or not re.fullmatch(r"cave_01_qi_[a-z][a-z0-9_]{0,39}_v(?:0[1-9]|[1-9][0-9]+)", fx_id):
        raise ValueError("sequence.json 标识无效，示例 cave_01_qi_union_v26")
    base["id"] = fx_id
    if viewer_labels:
        # 仅允许更换章节名称。序号、帧号和清单其他字段仍按 v26 验证。
        viewer = (root / "逐帧审片.html").read_text(encoding="utf-8-sig")
        marks = re.findall(r'<button data-start="(\d+)">([^<>\s]{1,8})</button>', viewer)
        if [n for n, _ in marks] != [str(m["frame"]) for m in base["markers"]]:
            raise ValueError("逐帧审片页的六个定位点与模板不符")
        for marker, (_, label) in zip(base["markers"], marks):
            marker["label"] = label
    changed = [k for k in base.keys() | actual.keys() if k not in base or k not in actual
               or json.dumps(base[k], sort_keys=True) != json.dumps(actual[k], sort_keys=True)]
    if changed:
        raise ValueError("与 v26 模板不符的字段为 " + "、".join(sorted(changed)))

    for layer in base["layers"]:
        folder = frames / layer["name"]
        names = {Path(layer["path"] % i).name for i in range(base["startFrame"], base["endFrame"] + 1)}
        found = {p.name for p in folder.iterdir() if p.suffix.lower() == ".png" and p.is_file()}
        if names != found:
            missing, extra = names - found, found - names
            raise ValueError(f"{folder.name} 缺少 {len(missing)} 帧，多出 {len(extra)} 帧，"
                             f"请检查 {'、'.join(sorted(names ^ found)[:5])}")
        for name in sorted(names):
            try:
                check_png(folder / name, *base["size"])
            except (ValueError, zlib.error) as exc:
                raise ValueError(f"{folder.name}/{name} 校验失败，{exc}") from exc
        print(f"{folder.name} 通过，共 {len(names)} 帧。")
    print(f"{fx_id} 清单及双层 PNG 校验通过。")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("root", type=Path, help="包含 02_序列帧 的样片根目录")
    cli.add_argument("--viewer-labels", action="store_true", help="使用逐帧审片页上的六段标题校验主题稿")
    try:
        args = cli.parse_args()
        check(args.root, args.viewer_labels)
    except (OSError, ValueError) as exc:
        cli.exit(1, f"校验失败，{exc}\n")
