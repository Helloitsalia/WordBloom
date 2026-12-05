
from pathlib import Path
from io import BytesIO
import xml.etree.ElementTree as ET

import pymupdf
from svglib.svglib import svg2rlg
from reportlab.graphics import renderPDF


ROOT = Path(__file__).resolve().parents[1]

SOURCE = ROOT / "android/app/src/main/res/drawable"
OUTPUT = ROOT / "assets/images/decor"

ANDROID = "{http://schemas.android.com/apk/res/android}"

IMAGE_SIZE = 192


def convert_vector(source):
    root = ET.parse(source).getroot()

    width = root.attrib[ANDROID + "viewportWidth"]
    height = root.attrib[ANDROID + "viewportHeight"]

    svg = ET.Element(
        "svg",
        {
            "xmlns": "http://www.w3.org/2000/svg",
            "width": str(IMAGE_SIZE),
            "height": str(IMAGE_SIZE),
            "viewBox": f"0 0 {width} {height}",
        },
    )

    for element in root:
        if element.tag != "path":
            raise ValueError(
                f"Unsupported vector element: {element.tag}"
            )

        attributes = {
            "d": element.attrib[ANDROID + "pathData"],
            "fill": element.attrib.get(
                ANDROID + "fillColor", "#000000"
            ),
        }

        if element.attrib.get(
            ANDROID + "fillType"
        ) == "evenOdd":
            attributes["fill-rule"] = "evenodd"

        ET.SubElement(svg, "path", attributes)

    svg_data = ET.tostring(svg, encoding="utf-8")

    drawing = svg2rlg(BytesIO(svg_data))

    if drawing is None:
        raise RuntimeError(f"Could not convert {source.name}")

    pdf_data = renderPDF.drawToString(drawing)

    destination = OUTPUT / f"{source.stem}.png"

    with pymupdf.open(
        stream=pdf_data, filetype="pdf"
    ) as document:
        page = document[0]

        matrix = pymupdf.Matrix(
            IMAGE_SIZE / page.rect.width,
            IMAGE_SIZE / page.rect.height,
        )

        pixmap = page.get_pixmap(
            matrix=matrix,
            alpha=True,
        )

        pixmap.save(str(destination))

    print(f"Generated: {destination.name}")


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)

    sources = sorted(
        SOURCE.glob("widget_decor_*.xml")
    )

    if not sources:
        raise FileNotFoundError(
            "No widget decorations found."
        )

    for source in sources:
        convert_vector(source)

    print(
        f"\nSuccessfully generated "
        f"{len(sources)} decorations."
    )


if __name__ == "__main__":
    main()
