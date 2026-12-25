# PAE, Polynomial Algebra Engine

A Common Lisp library for working with algebra written as ordinary strings,
such as `"x^2 - 3x + 2"`. The code is in `pae.lsp`,
developed with SBCL.

Lambda expressions, do you like them enough to parse them from infix,
or do you like them enough to write them out each time?

I developed the code, then added Claude with a .cld file to clean up the interface.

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

## Using pae.cld.lisp as an interface

`pae.cld.lisp`, written by Claude, takes polynomials as strings and returns
plain lists, so you don't have to work with `math-obj` structures yourself.

### 1. Load it

Start `sbcl` in the folder that holds the files, then:

```lisp
(load "pae.cld.lisp")   ; loads pae.lsp too
```

### 2. Read a polynomial

```lisp
(defparameter *p* (string-struct "x^3 + 2x + 9"))
```

Write it as a sum of terms, with `^` for powers and no `*` between factors, as
in `3x^2y`.

### 3. Get a list back

For one variable, `struct-list` gives the coefficients from the highest degree
down, with a `0` for each missing degree:

```lisp
(struct-list *p*)   ; => (1 0 2 9)
```

For any number of variables, `multi-list` gives one entry per term: the
coefficient, then the exponent of each variable. Its second value names the
variables, in alphabetical order:

```lisp
(multi-list (string-struct "x^5y^3 + x^3yz^2 + xyz + 10"))
;; => ((1 5 3 0) (1 3 1 2) (1 1 1 1) (10 0 0 0))
;;    (X Y Z)
```

To keep both values:

```lisp
(multiple-value-bind (entries vars)
    (multi-list (string-struct "2x - 3y"))
  (format t "~S ~S~%" vars entries))
;; prints (X Y) ((2 1 0) (-3 0 1))
```

### Products

`string-struct` does not take parentheses. Expand a product first, passing each
factor to `terms`:

```lisp
(struct-list (expand-parens (terms "x - 1") (terms "x - 2")))   ; => (1 -3 2)
```

### Results to expect

- `struct-list` signals an error if there is more than one variable
- A polynomial that cancels to nothing, such as `x - x`, gives `(0)` from
  `struct-list` and `NIL` from `multi-list`
- `multi-list` combines `xy + yx` into one entry

### From a script

Save this as `mine.lsp` in the same folder and run `sbcl --script mine.lsp`:

```lisp
(load (merge-pathnames "pae.cld.lisp" *load-truename*))

(print (struct-list (string-struct "x^2 - 3x + 2")))   ; prints (1 -3 2)
```

### 4. Turn a list back into a string

`list-struct` and `multi-struct` make terms from lists, and `struct-string`
writes terms as a string:

```lisp
(struct-string (list-struct '(1 0 2 9)))     ; => "x^3 + 2x + 9"
(struct-string (list-struct '(1 0 -4) 'y))   ; => "y^2 - 4"

(struct-string (multi-struct '((1 5 3 0) (1 3 1 2) (1 1 1 1) (10 0 0 0))
                             '(x y z)))
;; => "x^5y^3 + x^3yz^2 + xyz + 10"
```

`list-struct` uses `x` unless you name another variable.

## Demos

Expand a product and read the answer as a string:

```lisp
(struct-string (expand-parens (terms "x - 1") (terms "x - 2") (terms "x - 3")))
;; => "x^3 - 6x^2 + 11x - 6"
```

Combine like terms and put them in order:

```lisp
(multiple-value-bind (entries vars)
    (multi-list (string-struct "3yx + 10 + x^2 - xy"))
  (struct-string (multi-struct entries vars)))
;; => "x^2 + 2xy + 10"
```

Do arithmetic on a coefficient list, here doubling every coefficient:

```lisp
(struct-string
  (list-struct (mapcar (lambda (c) (* 2 c))
                       (struct-list (string-struct "x^2 - 3x + 2")))))
;; => "2x^2 - 6x + 4"
```

## Limitations of pae.cld.lisp

Some input gives a wrong answer without any error:

- Decimals: `"1.5x"` is read as `5x`
- A doubled sign: `"x - -1"` is read as `x - 1`

Other limits:

- Parentheses and negative exponents, such as `x^-1`, signal an error
- Division is not read. `struct-string` can write a fraction, as in
  `"1/2x - 3/4"`, but `string-struct` can't read it back
- `struct-list` takes one variable only
- `string-struct` and `struct-string` keep the terms as given. Use `multi-list`
  to combine terms such as `2x^2y + 3yx^2`
- A variable that drops out is forgotten: `"x^0 + 1"` comes back as `"2"`
- Upper and lower case are the same variable, written back in lower case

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
