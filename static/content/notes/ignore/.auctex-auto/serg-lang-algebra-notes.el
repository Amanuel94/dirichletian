;; -*- lexical-binding: t; -*-

(TeX-add-style-hook
 "serg-lang-algebra-notes"
 (lambda ()
   (TeX-add-to-alist 'LaTeX-provided-class-options
                     '(("article" "")))
   (TeX-add-to-alist 'LaTeX-provided-package-options
                     '(("xcolor" "") ("amsmath" "") ("amssymb" "") ("iftex" "") ("fontenc" "T1") ("inputenc" "utf8") ("textcomp" "") ("unicode-math" "") ("lmodern" "") ("upquote" "") ("microtype" "") ("parskip" "") ("luacolor" "") ("lua-ul" "soul") ("soul" "") ("bookmark" "") ("xurl" "")))
   (TeX-run-style-hooks
    "latex2e"
    "article"
    "art10"
    "xcolor"
    "amsmath"
    "amssymb"
    "iftex"
    "fontenc"
    "inputenc"
    "textcomp"
    "unicode-math"
    "lmodern"
    "upquote"
    "microtype"
    "parskip"
    "luacolor"
    "lua-ul"
    "soul"
    "bookmark"
    "xurl")
   (TeX-add-symbols
    "tightlist")
   (LaTeX-add-labels
    "groups"
    "properties-of-common-non-abelian-groups"
    "notes-on-category-theory"
    "universal_object"
    "rings"
    "principal-ideal-domains-and-unique-factorization"
    "modules"
    "item:1"
    "item:2"
    "item:3"
    "item:4"
    "dual-space-and-dual-module"
    "modules-over-principal-ideal-domains"
    "direct-and-inverse-limits"
    "polynomials"
    "polynomials-over-a-factorial-ring"
    "critera-of-irreducibility"
    "hilberts-theorem"
    "partial-fractions"
    "symmetric-polynomials"
    "mason-stothers-theorem-and-the-abc-conjecture"
    "the-resultant"
    "sec:power-series"))
 :latex)

