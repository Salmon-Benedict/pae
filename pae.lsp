#|pae, a polynomial algebra engine by Stewart Breier
|#

; ex: "(3x^2y^4 - 2)(x^2 + y)"
; returns the math-obj structure

(defstruct math-obj

kind ;poly, sign 
coeff
poly 

)

(declaim (ftype function
    ; parsing
    ps-num parse-str separator? structural
    smooth-structural smooth-structural_2 parse-terms set-coeff-1 parse-paren
    ; simplifying
    pemdas simple pemdas-h
    ; arithmetic
    mult-vars mult add signed-terms add-all subt zero-zeroes expand-parens
    ; Wilkinson
    terms wilkinson-n alter-19 print-results))

(defun ps-num (c &optional (result 0))

    (cond
        ((null c) result)
        (t (ps-num (rest c) (+ (digit-char-p (first c)) (* result 10))))
    )   
)

; tokenizes out math objects from an equation string,
(defun parse-str (s &optional (result '()))

    (let ((pre-obj (coerce s 'list)) (temp))
        (cond ((null pre-obj) (reverse result))
            ((eql (first pre-obj) #\Space)                     ; skip
                (parse-str (rest pre-obj) result))
            ((digit-char-p (first pre-obj))            ;number
                (loop while (and pre-obj (digit-char-p (first pre-obj))) do
                    (push (first pre-obj) temp)
                    (setf pre-obj (rest pre-obj))
            )
            (setf temp (reverse temp))
            (push (ps-num temp) result)
            (parse-str pre-obj result)
            )
                ((member (first pre-obj) '(#\( #\)))
                (push (first pre-obj) result)
                (parse-str (rest pre-obj) result))
            ; (t (push (first pre-obj) result) old
            (t (push (intern (string-upcase (string (first pre-obj)))) result)  ; new
            (parse-str (rest pre-obj) result))
        )
    )
)


(defun separator? (tok)
    (member tok '(+ - * / #\( #\))))

(defun structural (l &optional (result '()))

    (cond
    ((null l) (reverse result))
    ((separator? (first l)) (structural (rest l) (cons (make-math-obj :kind (first l)) result)))
    ((numberp (first l)) (structural (rest l) (cons (make-math-obj :kind :number :coeff (first l)) result)))
    ((eql '^ (first l)) (structural (rest l) (cons (make-math-obj :kind :expt) result)))
    (t (structural (rest l) (cons (make-math-obj :kind :poly :poly (list (list (first l) 1))) result)))
    )
)

(defun smooth-structural (l &optional (result '()))

    (cond
        ((null l) (reverse result))
        ((and (rest l)
              (eq :poly (math-obj-kind (first l)))
              (eq :expt (math-obj-kind (second l))))
            (smooth-structural (cdddr l)
                (cons (make-math-obj :kind :poly :poly 
                (list (list (first (first (math-obj-poly (first l)))) (math-obj-coeff (third l))))) result)))
                (t (smooth-structural (rest l) (cons (first l) result))))
)

(defun smooth-structural_2 (l &optional (result '()))

    (cond
        ((null l) (reverse result))
        ((and (rest l)
              (eq :number (math-obj-kind (first l)))
              (eq :poly (math-obj-kind (second l))))
            (smooth-structural_2 (cddr l)
                (cons (make-math-obj
                          :kind  :poly
                          :coeff (math-obj-coeff (first l))
                          :poly (math-obj-poly (second l)))
                      result)))
        (t (smooth-structural_2 (rest l) (cons (first l) result)))))

;;; After structuring

; math object encountered (+,-,*,/, parenthesis)
; parse expression on math object
; separate it into bigger tokens of polynomials, signs, and parenthesis

(defun parse-terms (l &optional (term '()) (result '()))

    (cond
        ((null l)
            (reverse (if term (cons (reverse term) result) result)))
        ((separator? (first l))
            (parse-terms (rest l)
                         nil
                         (cons (first l)
                               (if term (cons (reverse term) result) result))))
        (t
            (parse-terms (rest l) (cons (first l) term) result))))

(defun set-coeff-1 (l &optional (result '()))

    (cond
    ((null l) (reverse result))
    ((and (eq :poly (math-obj-kind (first l))) (null (math-obj-coeff (first l))))
        (setf (math-obj-coeff (first l)) 1)
        (set-coeff-1 (rest l) (cons (first l) result))
    )
    (t (set-coeff-1 (rest l) (cons (first l) result)))
    )
)

; returns a the first parenthetical
(defun parse-paren (l &optional (result '()))

    (when (eql #\( (first l))
        (loop while (and l (not (eql (first result) #\))))
        do (push (pop l) result)
        )
        )        (reverse result)
)
#|
; returns a the first parenthetical
(defun parse_sign (l &optional (result '()))

    (when (eql '+ (first l))
        (loop while (and l (not (eql (first result) '+)))
            do (push (pop l) result)
        )
        (reverse result))
)
|#
; returns a polynomial followed by a ^ and a polynomial
; returns a polynomial followed by a * or / and a polynomial
; returns a polynomial followed by a + or - and a polynomial
; In a "xy" case, it returns x * y
; returns nil otherwise
; does so in pemdas order
; --sort of.
(defun pemdas (l)

    (cond
        ; xy case
        ((null (rest l)) nil)
        ((and (eq :poly (math-obj-kind (first l)))
              (eq :poly (math-obj-kind (second l))))
            (list (first l) (make-math-obj :kind '*) (second l)))
        ; * / case
        ((null (cddr l)) nil)
        ((member (math-obj-kind (second l)) '(* /))
            (list (first l) (second l) (third l)))
        
        (t (pemdas (rest l))))
)

; simplifies a 3-part expression
; ex:  5x * 5y
(defun simple (t1 t2 symbol)

    (cond
        ;((eq symbol '^) (power t1 t2))
        ((eq symbol '*) (mult t1 t2))
        ((eq symbol '/)
            (list (make-math-obj :kind #\()
            t1
            (make-math-obj :kind symbol)
            t2
            (make-math-obj :kind #\))))
        ((eq symbol '+) (add t1 t2))
        ((eq symbol '-) (subt t1 t2))
    )
)
; returns a simplified list expression
; ex 5x + y - 2x

(defun pemdas-h (l)

    (let* ((expression (pemdas l))
           (sign (and expression (math-obj-kind (second expression)))))
    (cond ((or (equal '* sign) (equal '/ sign))
          (progn
        (setf l (subst (simple (first expression) (third expression) sign) (first expression) l))
            (setf l (remove-if (lambda (x) (or (eql x (second expression)) (eql x (third expression)))) l))
            (pemdas-h l)))
    (t l)))
)
; helper, multiplies degree terms
(defun mult-vars (vars1 vars2 &optional (result '()))

    (cond
    ((null vars1) (append (reverse result) vars2))
    ((assoc (first (first vars1)) vars2)
        ;match
        (let* ((match (assoc (first (first vars1)) vars2))
            (deg (+ (second (first vars1)) (second match))))
        (mult-vars (rest vars1) (remove match vars2)
        (cons (list (first match) deg) result))
        )
    )
        ;no match
    (t (mult-vars (rest vars1) vars2 (cons (first vars1) result)))
    )
)

; multiplies 2 polynomial terms
(defun mult (t1 t2)

    (let ((result (make-math-obj  :kind :poly)))
        (setf (math-obj-coeff result)
            (* (or (math-obj-coeff t1) 1) (or (math-obj-coeff t2) 1)))
        (setf (math-obj-poly result)
            (mult-vars (math-obj-poly t1) (math-obj-poly t2)))
    result) 
)

; returns the sum of two polynomials
(defun add (t1 t2)

    (cond
    ((equal (math-obj-poly t1) (math-obj-poly t2))
        (let* ((n (+ (math-obj-coeff t1) (math-obj-coeff t2) ))
            (result (make-math-obj :kind :poly :coeff n :poly (math-obj-poly t1))))
        result)
    )
    (t (list t1 (make-math-obj :kind '+) t2))
    )
)
(defun signed-terms (l &optional (sign '+) (result '()))

    (cond
    ((null l) (reverse result))
    ((member (math-obj-kind (first l)) '(+ -))
        (signed-terms (rest l) (math-obj-kind (first l)) result))
    (t
        (when (eq sign '-)
            (setf (math-obj-coeff (first l)) (- (math-obj-coeff (first l)))))
        (signed-terms (rest l) '+ (cons (first l) result))))
)
(defun add-all (l &optional (saved '()))


    (cond
    ((null l) nil)
    ((null (rest l))                              ; first term is finished
        (cons (first l) (add-all saved)))         ; <- the saved line
    (t (let ((new (add (first l) (second l))))
        (if (listp new)
            (add-all (cons (first l) (cddr l))    ; unlike: set second aside
                     (append saved (list (second l))))
            (add-all (cons new (cddr l)) saved))))))   ; like: keep the sum; returns the difference of two polynomials
(defun subt (t1 t2)

    (cond
    ((equal (math-obj-poly t1) (math-obj-poly t2))
        (let* ((n (- (math-obj-coeff t1) (math-obj-coeff t2) ))
            (result (make-math-obj :kind :poly :coeff n :poly (math-obj-poly t1))))
        result)
    )
    (t (list t1 (make-math-obj :kind '-) t2))
    )
)

(defun zero-zeroes (l)
    (remove-if (lambda (term) (zerop (math-obj-coeff term))) l))

(defun degree-zeroes (l)
  "Returns l with all terms whose poly is ((x 0)) replaced  :poly nil."
  (mapcar (lambda (term)
            (if (and (math-obj-poly term)
                     (= (length (math-obj-poly term)) 1)
                     (zerop (second (first (math-obj-poly term)))))
                (let ((new-term (copy-structure term)))
                  ;(setf (math-obj-coeff new-term) 1)
                  (setf (math-obj-poly new-term) nil)
                  new-term)
                term))
          l))
(defun expand-parens (terms1 terms2 &rest more)
  "Expands the product of two or more lists of polynomial terms, terms1, terms2, and any additional lists provided via &rest."
  (unless (and (listp terms1) (listp terms2))
    (error "expand-parens: terms1 and terms2 must be lists"))
  (let ((result '()))
    (dolist (x terms1)
      (dolist (y terms2)
        (push (mult x y) result)))
    (setf result (add-all (reverse result)))
    (if (and more (first more))
        (apply #'expand-parens result (first more) (rest more))
        result))
)
(defun terms (s)
    (signed-terms (pemdas-h (set-coeff-1 (smooth-structural_2
        (smooth-structural (structural (parse-str s))))))))

; returns the derivative of an expression with respect to x (single variable, power rule)
(defun derivative (l)
    (remove nil (mapcar
     (lambda (term)
       (let* ((poly (math-obj-poly term))
              (coeff (math-obj-coeff term)))
         (if (and poly
                  (= (length poly) 1)
                  (eq (caar poly) 'X)
                  (numberp (cadar poly))
                  (not (zerop (cadar poly))))
             (make-math-obj
              :kind :poly
              :coeff (* coeff (cadar poly))
              :poly (list (list 'X (1- (cadar poly)))))
             (if (and poly (= (length poly) 1) (eq (caar poly) 'X) (zerop (cadar poly)))
                 nil ; derivative of constant is zero
                 nil))))
     l)))
(defun wilkinson-n ()
  "Returns a list of strings representing Wilkinson's polynomial factors: (\"x - 1\" \"x - 2\" ... \"x - 20\")."
  (let ((n 1) (result '()))
    (loop while (<= n 20) do
      (setf result (append result (list (format nil "x - ~A" n))))
      (incf n))
    result)
)
(defun alter-19 (terms p)
    (incf (math-obj-coeff
              (find '((x 19)) terms :key #'math-obj-poly :test #'equal))
          p)
    terms
)

; Given a flat list of tokens with parenthetical groupings (e.g., '(( ... ) ( ... ) ...)), 
; returns a list of lists, where each sublist contains the tokens inside a single parenthetical group.
(defun split-parens (parens &optional (result '()))

    (cond
    ((null parens) (reverse result))
    (t (let ((group (parse-paren parens)))
        (split-parens (nthcdr (length group) parens) (cons group result)))))
);;; Inputting equations, and calling functions to structure and expand.

(defun evaluate (terms values)
  "Evaluates a list of polynomial terms at a given value for the variable x.
   Arguments:
     terms - a list of math-obj structures representing polynomial terms.
     value - the numeric value at which to evaluate the variable x.
   Returns:
     A list of evaluated coefficients for each term at the specified value."
  (mapcar (lambda (term)
            (let* ((poly (math-obj-poly term))
                   (coeff (math-obj-coeff term))
                   (term-value (reduce #'* 
                                       (mapcar (lambda (pair)
                                                 (let ((var (first pair))
                                                       (deg (second pair)))
                                                   (expt (or (cdr (assoc var values)) 1) deg)))
                                               (or poly '()))
                                       :initial-value (or coeff 1))))
              term-value))
          terms))
(defun var-out (pair)
    (format nil "~(~A~)~:[^~A~;~]" (first pair) (= (second pair) 1) (second pair)))

(defun print-results (terms)
    (dolist (term terms)
        (format t "~A ~{~A~}~%" (math-obj-coeff term)
                (mapcar #'var-out (math-obj-poly term)))))
                        
(defun input-equation ()
  "Prompts the user to input an equation, reads a line from standard input, parses it into tokens, and returns the resulting list."
  (format t "input equation: ")
  (finish-output)
  (parse-str (read-line)))
  
  (defun equation-expand (p)
; p is the output of parse-str
    (zero-zeroes
    (apply #'expand-parens
        (mapcar (lambda (group)
                    (signed-terms (set-coeff-1 (smooth-structural_2 (smooth-structural
                        (structural (butlast (rest group))))))))   ; drop ( and )
                (split-parens p)))))
(defun poly-out (l)
  ; returns a list of math-obj as a string.
  (let ((result '()))
    (loop while l do
      (let ((term (first l)))
        (push (format nil "~A ~A" (math-obj-coeff term) (math-obj-poly term)) result))
      (setf l (rest l)))
    (reverse result))) ; Return the constructed list of strings

;;; main

(defparameter *w* (apply #'expand-parens (mapcar #'terms (wilkinson-n))))

(format t "Wilkinson's:~%~%")
(print-results *w*)
(alter-19 *w* (- (expt 2 -23)))
(format t "~%~% Wilkinson's perturbed:~%~%")
(print-results *w*)

;(print-results (equation-expand (input-equation)))
