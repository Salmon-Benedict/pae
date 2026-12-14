(load (merge-pathnames "pae.lsp" *load-truename*))

(defparameter *w* (apply #'expand-parens (mapcar #'terms (wilkinson-n))))

(format t "Wilkinson's:~%~%")
(print-results *w*)
(alter-19 *w* (- (expt 2 -23)))
(format t "~%~% Wilkinson's perturbed:~%~%")
(print-results *w*)
