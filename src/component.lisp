(in-package #:python-backend-py4cl2)

;;; (:py4cl2-python "py4cl2" [:from "python"] [:restart t]): at load-op,
;;; points py4cl2 at the venv of the system's :PYTHON-REQUIREMENTS
;;; component. It depends on that component's load-op, so no :serial needed.

(defclass py4cl2-python (asdf:component)
  ((from :initarg :from :initform nil :reader py4cl2-python-from
         :documentation "Name of the system's :PYTHON-REQUIREMENTS component. NIL: the first.")
   (restart :initarg :restart :initform nil
            :documentation "T: a Python already running from another environment is stopped."))
  (:documentation "Points py4cl2 at a :PYTHON-REQUIREMENTS venv at load-op.
The consuming system must :defsystem-depends-on (\"python-backend-py4cl2\")."))

;;; ASDF resolves (:py4cl2-python ...) through ASDF/INTERFACE.
(setf (find-class (intern (symbol-name '#:py4cl2-python) '#:asdf/interface))
      (find-class 'py4cl2-python))

(defun py4cl2-python-source (component)
  "The :PYTHON-REQUIREMENTS component whose venv COMPONENT uses."
  (let* ((from (py4cl2-python-from component))
         (system (asdf:component-system component))
         (all (asdf-python:system-python-requirements system))
         (found (if from
                    (find from all :key #'asdf:component-name :test #'string=)
                    (first all))))
    (or found
        (error "System ~A has no :python-requirements component~@[ named ~A~] for :py4cl2-python ~A."
               (asdf:component-name system) from (asdf:component-name component)))))

(defmethod asdf:component-depends-on ((op asdf:load-op) (component py4cl2-python))
  (cons (list 'asdf:load-op (py4cl2-python-source component))
        (call-next-method)))

(defmethod asdf:component-pathname ((component py4cl2-python)) nil)
(defmethod asdf:input-files ((op asdf:operation) (component py4cl2-python)) nil)
(defmethod asdf:output-files ((op asdf:operation) (component py4cl2-python)) (values nil t))
(defmethod asdf:perform ((op asdf:compile-op) (component py4cl2-python)) nil)
;; The setting lives in the image: do it in every image.
(defmethod asdf:operation-done-p ((op asdf:load-op) (component py4cl2-python)) nil)

(defmethod asdf:perform ((op asdf:load-op) (component py4cl2-python))
  (let ((source (py4cl2-python-source component)))
    (handler-bind ((python-running-elsewhere
                     (lambda (c)
                       (when (slot-value component 'restart)
                         (invoke-restart (find-restart 'restart-python c))))))
      (use-system-venv (asdf:component-system component)
                       (asdf:component-name source)))))
