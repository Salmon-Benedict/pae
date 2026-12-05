#|parens, a polynomial algebra engine (PAE) by Stewart Breier |#

; ex: "(3x^2y^4 - 2)(x^2 + y)"
; returns the math-obj structure

(defstruct math-obj

kind
coeff
var-e 

)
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
    (t (structural (rest l) (cons (make-math-obj :kind :var-e :var-e (list (first l) 1)) result)))
    )
)

(defun smooth-structural (l &optional (result '()))

    (cond
        ((null l) (reverse result))
        ((and (rest l)
              (eq :var-e (math-obj-kind (first l)))
              (eq :expt (math-obj-kind (second l))))
            (smooth-structural (cdddr l)
                (cons (make-math-obj :kind :var-e :var-e 
                (list (first (math-obj-var-e (first l))) (math-obj-coeff (third l)))) result))) 
                (t (smooth-structural (rest l) (cons (first l) result))))
)

(defun smooth-structural_2 (l &optional (result '()))

    (cond
        ((null l) (reverse result))
        ((and (rest l)
              (eq :number (math-obj-kind (first l)))
              (eq :var-e (math-obj-kind (second l))))
            (smooth-structural_2 (cddr l)
                (cons (make-math-obj
                          :kind  :var-e
                          :coeff (math-obj-coeff (first l))
                          :var-e (math-obj-var-e (second l)))
                      result)))
        (t (smooth-structural_2 (rest l) (cons (first l) result)))))        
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


; returns a the first parenthetical
(defun parse_paren (l &optional (result '()))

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
; returns nil if no * or / is found
; returns a polynomial followed by a * or / and a polynomial
(defun pemdas (l)

    (cond
        ((null (cddr l)) nil)
        ((member (math-obj-kind (second l)) '(* /))
            (list (first l) (second l) (third l)))
        (t (pemdas (rest l))))
)
; multiplies 2 polynomial terms
(defun mult (t1 t2)

    (let ((result (make-math-obj  :kind :var-e)))
        (setf (math-obj-coeff result)
            (* (or (math-obj-coeff t1) 1) (or (math-obj-coeff t2) 1)))
        (setf (math-obj-var-e result)
              (list (first (math-obj-var-e t1))        ; the variable
                    (+ (second (math-obj-var-e t1))                             ; exponent of t1
                       (second (math-obj-var-e t2)))))                        ; exponent of t2    result) 
    result) 
)
#|
; simplify terms
; find the first set of parenthesis
; find the innermost set of parenthesis
; operate on same term expressions

; (x + x^2 + 2x + 5) -> x^2 + 3x + 5
(defun opera (l)
    
    (cond
    ((null l) nil)
    ((eql (math-obj-kind (first l) (:polynomial)))
        (when (and (rest l) (eql (math-obj-kind (second l) :sign)))

    )

    )
|#