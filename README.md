# parens

A Common Lisp library for working with algebra written as ordinary strings,
such as `"x^2 - 3x + 2"`.

**Status:** early work in progress. `pae.lsp` tokenizes a string, builds term
objects and has first pieces of term multiplication. The API will change.

## Planned

1. Parse single terms (sign, coefficient, variables, exponents)
2. Parse sums, products and parentheses
3. Polynomial arithmetic
4. Real root isolation with Sturm's theorem

## License

MIT. See [LICENSE](LICENSE).
