(in-package #:python-backend-py4cl2)

;;; py4cl2 runs Python as a subprocess of the command in its config
;;; (PYCMD). This points PYCMD at a venv asdf-python made, in the image
;;; only: py4cl2's own .config file is not written.

(define-condition python-running-elsewhere (error)
  ((running :initarg :running :reader python-running-elsewhere-running
            :documentation "sys.prefix of the running Python.")
   (wanted :initarg :wanted :reader python-running-elsewhere-wanted
           :documentation "Venv directory asked for."))
  (:documentation "py4cl2's Python process already runs from another
environment. Restarts: RESTART-PYTHON (stop it; the next call starts the
wanted one), CONTINUE (keep it; the venv applies from the next start).")
  (:report (lambda (c s)
             (format s "py4cl2's Python runs from ~A, not ~A. Restarts: RESTART-PYTHON, CONTINUE."
                     (python-running-elsewhere-running c)
                     (uiop:native-namestring (python-running-elsewhere-wanted c))))))

(defun python-command ()
  "The command py4cl2 starts Python with now."
  (py4cl2:config-var 'py4cl2:pycmd))

(defun %set-python-command (command)
  ;; Not (SETF CONFIG-VAR): that prints a note about SAVE-CONFIG.
  (let ((cell (assoc 'py4cl2:pycmd py4cl2:*config*)))
    (if cell
        (setf (cdr cell) command)
        (push (cons 'py4cl2:pycmd command) py4cl2:*config*))
    command))

(defun %running-prefix ()
  "sys.prefix of py4cl2's Python process, or NIL when none runs."
  (when (py4cl2:python-alive-p)
    (py4cl2:pyeval "__import__('sys').prefix")))

(defun %same-directory-p (a b)
  (flet ((key (x)
           (let ((p (uiop:ensure-directory-pathname
                     (if (pathnamep x) x (uiop:parse-native-namestring x)))))
             (uiop:native-namestring (or (uiop:truename* p) p)))))
    (string= (key a) (key b))))

(defun use-venv (&optional venv)
  "Make py4cl2 start Python from VENV (an asdf-python designator: a name,
a path, NIL for the default). → the python command. A Python already
running from another environment signals PYTHON-RUNNING-ELSEWHERE."
  (let* ((dir (asdf-python:venv-directory venv))
         (command (uiop:native-namestring (asdf-python:venv-python dir)))
         (running (%running-prefix)))
    (when (and running (not (%same-directory-p running dir)))
      (restart-case (error 'python-running-elsewhere :running running :wanted dir)
        (restart-python ()
          :report "Stop the running Python; the next call starts the wanted one."
          (py4cl2:pystop))
        (continue ()
          :report "Keep the running Python; the venv applies from the next start.")))
    (%set-python-command command)))

(defun use-system-venv (system &optional name)
  "USE-VENV on the venv SYSTEM's :PYTHON-REQUIREMENTS component NAME
(default: the first one) installed into."
  (use-venv (asdf-python:system-venv system name)))
