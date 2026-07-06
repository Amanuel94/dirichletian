;; -*- lexical-binding: t; -*-

(TeX-add-style-hook
 "serg-lang-algebra-notes"
 (lambda ()
   (TeX-add-to-alist 'LaTeX-provided-class-options
                     '(("article" "") ("book" "")))
   (TeX-add-to-alist 'LaTeX-provided-package-options
                     '(("xcolor" "") ("iftex" "") ("fontenc" "T1") ("inputenc" "utf8") ("textcomp" "") ("unicode-math" "") ("lmodern" "") ("upquote" "") ("microtype" "") ("parskip" "") ("luacolor" "") ("lua-ul" "soul") ("soul" "") ("xurl" "") ("amsmath" "") ("amssymb" "") ("amsthm" "") ("hyperref" "") ("bookmark" "") ("cochineal" "") ("mathpazo" "") ("tikz-cd" "") ("enumerate" "")))
   (TeX-run-style-hooks
    "latex2e"
    "book"
    "bk10"
    "amsmath"
    "amssymb"
    "amsthm"
    "hyperref"
    "bookmark"
    "cochineal"
    "mathpazo"
    "tikz-cd"
    "enumerate")
   (TeX-add-symbols
    '("tor" 1)
    '("ddual" 1)
    '("dual" 1)
    '("m" 1)
    '("fto" 1)
    '("cat" 1)
    '("I" 1)
    '("dihedral" 1)
    '("C" 1)
    '("orbit" 1)
    '("normalizer" 1)
    '("set" 1)
    '("gen" 1)
    '("idx" 2)
    '("size" 1)
    "normal"
    "subgroup"
    "centerizer"
    "aut"
    "inn"
    "syl"
    "sym"
    "alt"
    "id"
    "im"
    "ZZ"
    "iso"
    "dicyc"
    "hol"
    "Map"
    "nequiv"
    "Cat"
    "Mor"
    "Ob"
    "End"
    "horline"
    "Img"
    "Hom"
    "from"
    "rank"
    "dirlim"
    "invlim")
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
    "sec:power-series")
   (LaTeX-add-environments
    "theorem"
    "lemma"
    "corollary"
    "conjecture"
    "proposition"
    "definition"
    "example"
    "remark"))
 :latex)

