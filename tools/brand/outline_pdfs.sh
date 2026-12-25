#!/bin/bash
# Turns all text in the CMYK vector PDFs into outlines (no embedded fonts) so any print-shop RIP opens them.
# Uses Ghostscript; keeps CMYK colours untouched. Page boxes/bleed are preserved by pdfwrite.
set -e
cd "$(dirname "$0")/../../site/brand/print/vector"
for f in *.pdf; do
  gs -q -dNOPAUSE -dBATCH -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 -dNoOutputFonts \
     -sColorConversionStrategy=LeaveColorUnchanged -dProcessColorModel=/DeviceCMYK \
     -dAutoRotatePages=/None -dPDFSETTINGS=/prepress -sOutputFile="/tmp/outl-$f" "$f" && mv "/tmp/outl-$f" "$f"
done
