#!/bin/zsh
# Rigenera il manuale PDF dal contenuto della guida (FieldDesigner/HelpContent.swift), in carattere Arial.
cd "$(dirname "$0")" || exit 1
mkdir -p .build
swiftc -O -o .build/GeneraManuale main.swift ../FieldDesigner/HelpContent.swift || exit 1
.build/GeneraManuale "Manuale FieldDesigner.pdf"
