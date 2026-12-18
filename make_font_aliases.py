#!/usr/bin/env python3
"""나눔 글꼴을 복사해 글꼴 이름(name 테이블)만 바꾼 별칭 글꼴을 만든다.

Wine 의 GDI+ 는 FontFamily("맑은 고딕") 처럼 이름을 설치된 글꼴과 직접 대조하므로
Windows 글꼴 이름이 실제로 있어야 한다. (카카오토 마이서버는 '맑은 고딕', Consolas 등을 요청한다)
"""
import os
import sys
from fontTools.ttLib import TTFont

SRC = os.environ.get("FONT_SRC", "/usr/share/fonts/truetype/nanum")
OUT = os.environ.get("FONT_OUT", "/usr/share/fonts/truetype/kakauto-alias")

# (영문 이름, 한글 이름 또는 None, 원본 글꼴 {스타일: 파일})
ALIASES = [
    ("Malgun Gothic", "맑은 고딕", {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("Gulim", "굴림", {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("Dotum", "돋움", {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("Segoe UI", None, {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("Consolas", None, {"Regular": "NanumGothicCoding.ttf", "Bold": "NanumGothicCodingBold.ttf"}),
    ("Courier New", None, {"Regular": "NanumGothicCoding.ttf", "Bold": "NanumGothicCodingBold.ttf"}),
    # WinForms 기본 글꼴 탐색 순서: MS Shell Dlg -> Tahoma -> Microsoft Sans Serif (모두 없으면 'Font cannot be found')
    ("Tahoma", None, {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("Microsoft Sans Serif", None, {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("MS Shell Dlg", None, {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("MS Shell Dlg 2", None, {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("Arial", None, {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("Verdana", None, {"Regular": "NanumGothic.ttf", "Bold": "NanumGothicBold.ttf"}),
    ("Times New Roman", None, {"Regular": "NanumMyeongjo.ttf", "Bold": "NanumMyeongjoBold.ttf"}),
]
STRIP = (1, 2, 3, 4, 6, 16, 17, 21, 22)


def rename(font, family_en, family_ko, style):
    name = font["name"]
    name.names = [n for n in name.names if n.nameID not in STRIP]
    full = family_en if style == "Regular" else f"{family_en} {style}"
    ps = f"{family_en}-{style}".replace(" ", "")
    for pid, eid, lid in ((3, 1, 0x409), (1, 0, 0)):
        name.setName(family_en, 1, pid, eid, lid)
        name.setName(style, 2, pid, eid, lid)
        name.setName(f"{full};alias", 3, pid, eid, lid)
        name.setName(full, 4, pid, eid, lid)
        name.setName(ps, 6, pid, eid, lid)
    if family_ko:
        full_ko = family_ko if style == "Regular" else f"{family_ko} {style}"
        name.setName(family_ko, 1, 3, 1, 0x412)
        name.setName(style, 2, 3, 1, 0x412)
        name.setName(full_ko, 4, 3, 1, 0x412)
    return ps


def main():
    os.makedirs(OUT, exist_ok=True)
    made = 0
    for fam_en, fam_ko, styles in ALIASES:
        for style, fname in styles.items():
            path = os.path.join(SRC, fname)
            if not os.path.isfile(path):
                print(f"skip (원본 없음): {path}", file=sys.stderr)
                continue
            font = TTFont(path, fontNumber=0)
            ps = rename(font, fam_en, fam_ko, style)
            dest = os.path.join(OUT, f"{ps}.ttf")
            font.save(dest)
            made += 1
            print(f"made {dest}")
    if made == 0:
        sys.exit("별칭 글꼴을 하나도 만들지 못했습니다 (원본 글꼴 경로 확인)")


if __name__ == "__main__":
    main()
