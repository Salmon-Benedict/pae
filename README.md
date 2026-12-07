# parens

A Common Lisp library for working with algebra written as ordinary strings,
such as `"x^2 - 3x + 2"`. The code is in `pae.lsp` (PAE: polynomial algebra
engine), developed with SBCL.

**Status:** early work in progress. The API will change.

## Try it

```lisp
(load "pae.lsp")

(parse-str "3x^2 - 2")                  ; => (3 X ^ 2 - 2)
(parse-terms (parse-str "3x^2 - 2"))    ; => ((3 X ^ 2) - (2))

;; Build term objects, attaching exponents and coefficients
(smooth-structural_2
  (smooth-structural
    (structural (parse-str "3x^2 + y"))))

;; Multiply the variable parts of two terms
(mult-vars '((x 2)) '((x 1) (y 4)))     ; => ((X 3) (Y 4))
```

Each term is a `math-obj` with a `kind`, a `coeff` and a `poly`, which is a
list of `(variable exponent)` pairs.

## What works

- Tokenizing a string into numbers, symbols and parentheses
- Grouping tokens into terms
- Exponents and numeric coefficients, with any number of variables
- Multiplying two terms
- Finding the first `*`, `/` or implied product in a list of terms

## Known gaps

- Addition fails when a term has no written coefficient, as in `x + x`
- Subtraction is not written yet, so loading warns that `SUBT` is undefined
- Nothing rewrites a whole expression yet
- Parentheses are tokenized but not evaluated

## Planned

1. Sums, products and parentheses across a whole expression
2. Polynomial arithmetic
3. Real root isolation with Sturm's theorem

## License

MIT. See [LICENSE](LICENSE).
