// #import "@preview/ctheorems:1.1.3" : *
// #show: thmrules.with(qed-symbol: $square$)
// #let theorem = thmbox(
//  "theorem", // identifier
//  "Theorem", // head
//  // fill: rgb("#e8e8f8")
// )

// #let proof = thmproof(
//     "proof", // identifier
//     "Proof", // head
// )
// #set heading(
//     numbering: "1.1"
// )
= Background
== Combinatorics
// #theorem()[
// ]

    Let $alpha_1, alpha_2, dots.h, alpha_n$ be a fixed sequence of complex numbers. Let $f: bb(N) -> bb(C)$ be a polynomial. Then the following three conditions are equivalent:
    \
    
    (i) $
        sum_(n in bb(N)) f(n)x^n  =  P(x)/Q(x)
    $
    where $Q(x) = 1 + alpha_1 x + dots.h + alpha_d x^d$ and $deg P < d$.
    \
    (ii) For all $n >= 0$,
    $ f(n + d) + alpha_1 f(n + d - 1) + dots.h + f(n) = 0 $
    (iii) For all $n >= 0$, 
    $ f(n) = sum_( x= 1)^k P_i (n) gamma^n $
    where $1 + alpha_1x + alpha_2 x^2 + dots.h + alpha_d x^d  = product (1  - gamma_i x)^(d_i)$ and $P_i $ are polynomials in $n$ of degree less than $d_i$.

