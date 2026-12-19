# PAE, Polynomial Algebra Engine

A Common Lisp library for working with algebra written as ordinary strings,
such as `"x^2 - 3x + 2"`. The code is in `pae.lsp`,
developed with SBCL.

Lambda expressions, do you like them enough to parse them from infix,
or do you like them enough to write them out each time?

The code could use some tidyng up, and the interface could use some work,
but it parses and does a little math.

## Try it

```lisp
(load "pae.lsp")

(parse-str "3x^2 - 2")                  ; => (3 X ^ 2 - 2)
(parse-terms (parse-str "3x^2 - 2"))    ; => ((3 X ^ 2) - (2))

;; Build term objects, attaching exponents and coefficients
(smooth-structural_2
  (smooth-structural
    (structural (parse-str "3x^2 + y"))))
;; => a list of math-objs: 3x^2, the + sign, and y

;; Multiply the variable parts of two terms
(mult-vars '((x 2)) '((x 1) (y 4)))     ; => ((X 3) (Y 4))

;; Go straight from a string to a list of terms, and print them
(print-results (terms "3x^2y - 2"))     ; prints "3 x^2y" and "-2"

;; Evaluate each term at x = 3
(evaluate (terms "x^2 - 3x + 2") '((x . 3)))   ; => (9 -9 2)
```

Each term is a `math-obj` with a `kind`, a `coeff` and a `poly`, which is a
list of `(variable exponent)` pairs.

## What works

- Tokenizing a string into numbers, symbols and parentheses
- Exponents and numeric coefficients, with any number of variables
- Multiplying out products, including implied ones such as `xy`
- Collecting like terms across a sum, including subtraction and a leading minus

To simplify an expression:

```lisp
(defun prep (s)
  (set-coeff-1 (smooth-structural_2 (smooth-structural (structural (parse-str s))))))

(add-all (signed-terms (pemdas-h (prep "x^2 - 3x + 2 + x"))))
;; => three terms: x^2, -2x and 2
```

To expand a product, pass each factor as a list of terms:

```lisp
(expand-parens (terms "x - 1") (terms "x - 2"))
;; => x^2, -3x and 2

;; Wilkinson's polynomial, (x - 1)(x - 2)...(x - 20)
(apply (function expand-parens)
       (loop for k from 1 to 20
             collect (terms (format nil "x - ~D" k))))
;; => 21 terms with exact integer coefficients
```

`pae.lsp` also has `terms`, `wilkinson-n` (the twenty factors as strings) and
`alter-19`, which adds to the x^19 coefficient. `examples.lsp` loads `pae.lsp`,
builds Wilkinson's polynomial in `*w*`, prints it, applies his perturbation of
-2^-23 and prints it again:

```
sbcl --script examples.lsp
```

To expand a product of your own, uncomment the last line of `pae.lsp`
and run `sbcl --script pae.lsp`. It then asks for two or more parenthesized
factors, such as `(x - 1)(x - 2)(x - 3)`, with nothing outside the parentheses.

To differentiate a single-variable polynomial given as a list of terms:

```lisp
(degree-zeroes (derivative (terms "x^2 - 3x + 2")))
;; => 2x and -3
```

## Coefficient lists

`pae.cld.lisp`, written by Claude, turns polynomials into plain lists. It loads
`pae.lsp` itself.

```lisp
(load "pae.cld.lisp")

;; One variable: coefficients from the highest degree down
(struct-list (string-struct "x^3 + 2x + 9"))   ; => (1 0 2 9)

;; Any number of variables: each entry is a coefficient, then the exponents
(multi-list (string-struct "x^5y^3 + x^3yz^2 + xyz + 10"))
;; => ((1 5 3 0) (1 3 1 2) (1 1 1 1) (10 0 0 0))
;;    (X Y Z)
```

`struct-list` signals an error for more than one variable. `multi-list` also
combines terms such as `xy + yx`. `string-struct` takes a sum of terms; to use
a product, expand it first with `expand-parens`.

## Known gaps

- Terms that cancel are kept with a zero coefficient (`x - x` gives `0x`)
  unless you pass the result through `zero-zeroes`
- In `pae.lsp`, variables must be in the same order to match: `xy + yx` is not
  combined
- Division is not supported by the steps above
- `derivative` is with respect to `x` only, and drops mixed terms such
  as `xy`
- In that input, anything outside the parentheses, as in `2(x - 1)(x - 2)`, is
  not supported and can loop forever
- Nested parentheses and powers of a factor, as in `(x - 1)^2`, are not
  supported

## Planned

1. Sums, products and parentheses across a whole expression
2. Polynomial arithmetic
3. Real root isolation with Sturm's theorem

## License

MIT. See [LICENSE](LICENSE).
