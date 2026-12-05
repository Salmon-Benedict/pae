#|parens by Stewart Breier |#

(defstruct math-obj

(is-opera nil)
(is-paren nil)
(is-exp nil)

(signs #\+)
coeff
var-e

)
; parse a polynomial into a structure from "".
; ex: "(3x^2y^4)"
; returns the math-obj structure

; parses out math objects from an equation string,
(defun parse-str (s)

    (let ((pre-obj (coerce s 'list)) (poly (make-math-obj)) (temp))
        (cond (null pre-obj) nil)
        ((digit-char-p (first pre-obj)))            ;coeff
            (loop while (and pre-obj (digit-char-p (first pre-obj))) do
                (push (first pre-obj))
                (setf pre-obj (rest pre-obj))
                (push poly (parse-obj s))

                
                ((equalp (first pre-obj) #\^))

            (push (math-obj-is-exp t) poly)
                (setf pre-obj (rest pre-obj))
                (push poly (parse-obj s))


)

(defun parse-obj (s)

    (let ((pre-obj (coerce s 'list)) (poly (make-math-obj)))
        (setf pre-obj (remove #\Space pre-obj))
        (when (equalp (first pre-obj) #\-) ;sign
            (cond 
                ((math-obj-signs poly) #\-)
                    (setf (math-obj-signs poly) #\+)
                (t (setf (math-obj-signs poly) #\-)))
            (setf pre-obj (rest pre-obj))
        )
        (loop while (and pre-obj (digit-char-p (first pre-obj))) do ;coeff
            (cond ((equalp (first pre-obj) #\^)
                (push (math-obj-is-exp t) poly)
                (setf pre-obj (rest pre-obj))
                (push poly (parse-obj s))
#|
                (loop while (and pre-obj (digit-char-p (first pre-obj))) do
                    (push (first pre-obj) (math-obj-coeff poly))
                    (setf pre-obj (rest pre-obj))
                )
|#
            (t
                (push (first pre-obj) (math-obj-coeff poly))
            )
            )
            (setf pre-obj (rest pre-obj))
        )
        (setf (math-obj-coeff poly) (reverse (math-obj-coeff poly)))
        (if (null (math-obj-coeff poly))
            (setf(math-obj-coeff poly) 1)
            (setf (math-obj-coeff poly) (ps-coeff (math-obj-coeff poly)))
        )
        (let ((p) (e))
            (loop while (and pre-obj (alpha-char-p (first pre-obj))) do ;variables, exp
                (push (first pre-obj) p)
                (setf pre-obj (rest pre-obj))
                (loop while (and pre-obj (digit-char-p (first pre-obj))) do ;exp
                    (push (first pre-obj) e)
                    (setf pre-obj (rest pre-obj))
                )
                (setf e (reverse e))  
                (push (list p e) (math-obj-var-e poly))
            )
        )
        (reverse (math-obj-var-e poly)))
        poly
)
(defun ps-coeff (c &optional (result 0))

    (cond
        ((null c) result)
        (t (ps-coeff (rest c) (+ (digit-char-p (first c)) (* result 10))))
    )   
)