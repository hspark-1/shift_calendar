"""Generate the two deployable ShiftMate HTML pages from their shared sources."""

import argparse
import base64
import hashlib
from pathlib import Path


def cspHash(source):
    digest = hashlib.sha256(source.encode("utf-8")).digest()
    return "'sha256-" + base64.b64encode(digest).decode("ascii") + "'"


def replaceRequired(html, old, new, count=1):
    if html.count(old) != count:
        raise ValueError(f"Expected {count} occurrence(s) of {old!r}")
    return html.replace(old, new)


def renderPage(template, style, script, icon_url):
    html = template.read_text(encoding="utf-8")
    html = replaceRequired(html, "script-src 'self'", f"script-src {cspHash(script)}")
    html = replaceRequired(html, "style-src 'self'", f"style-src {cspHash(style)}")
    html = replaceRequired(html, "img-src 'self'", "img-src data:")
    html = replaceRequired(html, "/assets/shiftmate-web/app-icon.png", icon_url, count=2)
    html = replaceRequired(
        html,
        '<link rel="stylesheet" href="/assets/shiftmate-web/invite-download.css" />',
        f"<style>{style}</style>",
    )
    html = replaceRequired(
        html, '    <script defer src="/assets/shiftmate-web/invite-download.js"></script>\n', ""
    )
    html = replaceRequired(html, "  </body>", f"    <script>{script}</script>\n  </body>")
    return replaceRequired(
        html, "<!doctype html>", "<!doctype html>\n<!-- build_standalone.py로 생성한 배포 파일 -->"
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Check that the deployment HTML is current.")
    args = parser.parse_args()
    source_dir = Path(__file__).resolve().parent
    output_dir = source_dir / "standalone"
    style = "\n" + (source_dir / "invite-download.css").read_text(encoding="utf-8")
    script = "\n" + (source_dir / "invite-download.js").read_text(encoding="utf-8")
    if "</style" in style.lower() or "</script" in script.lower():
        parser.error("Shared assets must not contain a literal closing style or script tag.")

    icon = source_dir.parents[1] / "assets" / "icons" / "app_icon.png"
    icon_url = "data:image/png;base64," + base64.b64encode(icon.read_bytes()).decode("ascii")
    pages = {
        output_dir / name: renderPage(source_dir / name, style, script, icon_url).encode("utf-8")
        for name in ("invite.html", "download.html")
    }
    if args.check:
        for path, content in pages.items():
            if not path.is_file() or path.read_bytes() != content:
                parser.exit(1, f"Regenerate {path.name} with build_standalone.py.\n")
        return

    output_dir.mkdir(exist_ok=True)
    for path, content in pages.items():
        path.write_bytes(content)


if __name__ == "__main__":
    main()
