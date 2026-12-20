#|An interface library to help with pae.lsp.|#

(load (merge-pathnames "pae.lsp" *load-truename*))

(defun string-struct (s)
  "Takes a string, and returns it as a list of math-obj terms,
without the terms that cancelled to zero."
  (zero-zeroes (terms s)))

(defun term-degree (term)
  "Returns the degree of a single-variable term. A constant has degree 0."
  (let ((poly (math-obj-poly term)))
    (cond
      ((null poly) 0)
      ((rest poly) (error "term-degree: more than one variable in ~S" poly))
      (t (second (first poly))))))

(defun struct-list (terms)
  "Takes a single-variable polynomial as a list of math-obj terms, and returns
its coefficients from the highest degree down: x^3 + 2x + 9 gives (1 0 2 9).
The zero polynomial gives (0)."
  (let ((vars (remove-duplicates
               (loop for term in terms
                     append (mapcar #'first (math-obj-poly term))))))
    (when (rest vars)
      (error "struct-list: expected one variable, got ~S" vars)))
  (let* ((degree (reduce #'max (mapcar #'term-degree terms) :initial-value 0))
         (coeffs (make-list (1+ degree) :initial-element 0)))
    (dolist (term terms)
      (incf (nth (- degree (term-degree term)) coeffs)
            (math-obj-coeff term)))
    ;; drop leading zeros, keeping at least the constant
    (loop while (and (rest coeffs) (eql (first coeffs) 0))
          do (pop coeffs))
    coeffs))

(defun variables (terms)
  "Returns the variables used in a list of math-obj terms, in alphabetical order."
  (sort (remove-duplicates
         (loop for term in terms
               append (mapcar #'first (math-obj-poly term))))
        #'string< :key #'symbol-name))

(defun exponents (term vars)
  "Returns the exponent of each of vars in term, 0 where a variable is absent."
  (mapcar (lambda (var)
            (loop for (v d) in (math-obj-poly term)
                  when (eq v var) sum d))
          vars))

(defun higher-p (a b)
  "True if exponent list a comes before b: the first differing exponent is larger."
  (loop for x in a
        for y in b
        unless (= x y) return (> x y)))

(defun multi-list (terms)
  "Takes a polynomial in any number of variables as a list of math-obj terms.
Returns a list of (coefficient . exponents), highest first, and as a second
value the variables the exponents refer to. x^2y + 3 gives ((1 2 1) (3 0 0))
and (X Y)."
  (let ((vars (variables terms))
        (sums (make-hash-table :test #'equal)))
    (dolist (term terms)
      (incf (gethash (exponents term vars) sums 0)
            (math-obj-coeff term)))
    (let ((result '()))
      (maphash (lambda (exps coeff)
                 (unless (eql coeff 0)
                   (push (cons coeff exps) result)))
               sums)
      (values (sort result #'higher-p :key #'rest)
              vars))))

;;; The other direction: list -> math-obj terms -> string

(defun make-term (coeff vars exps)
  "Returns a math-obj for coeff times each of vars raised to the matching one of exps."
  (let ((poly (loop for var in vars
                    for exp in exps
                    unless (eql exp 0) collect (list var exp))))
    (make-math-obj :kind (if poly :poly :number) :coeff coeff :poly poly)))

(defun list-struct (coeffs &optional (var 'x))
  "The reverse of struct-list: (1 0 2 9) gives the terms of x^3 + 2x + 9."
  (loop for c in coeffs
        for degree downfrom (1- (length coeffs))
        unless (eql c 0)
          collect (make-term c (list var) (list degree))))

(defun multi-struct (entries vars)
  "The reverse of multi-list: takes a list of (coefficient . exponents) and the
variables the exponents refer to, and returns math-obj terms."
  (loop for (c . exps) in entries
        unless (eql c 0)
          collect (make-term c vars exps)))

(defun term-string (term)
  "Returns a term as a string, without its sign: -3x^2y gives \"3x^2y\"."
  (let ((coeff (abs (math-obj-coeff term)))
        (poly (math-obj-poly term)))
    ;; a coefficient of 1 is only written for a constant
    (format nil "~:[~A~;~*~]~{~A~}"
            (and poly (eql coeff 1))
            coeff
            (mapcar #'var-out poly))))

(defun struct-string (terms)
  "The reverse of string-struct: returns a list of math-obj terms as a string,
in the order given."
  (let ((terms (zero-zeroes terms)))
    (if (null terms)
        "0"
        (with-output-to-string (out)
          (loop for term in terms
                for first = t then nil
                for negative = (minusp (math-obj-coeff term))
                do (write-string (cond (first (if negative "-" ""))
                                       (negative " - ")
                                       (t " + "))
                                 out)
                   (write-string (term-string term) out))))))
