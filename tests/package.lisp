(defpackage #:python-backend-py4cl2/tests
  (:use #:cl #:rove)
  (:local-nicknames (#:pb #:python-backend-py4cl2) (#:ap #:asdf-python)))
(in-package #:python-backend-py4cl2/tests)

(defparameter *fixture-dir*
  (asdf:system-relative-pathname "python-backend-py4cl2" "tests/fixture/"))

(defun fixture-system (name)
  (or (asdf:find-system name nil)
      (progn (asdf:load-asd (merge-pathnames "python-backend-py4cl2-fixture.asd" *fixture-dir*))
             (asdf:find-system name))))

(defun fresh-directory (tag)
  (let ((d (merge-pathnames
            (format nil "python-backend-py4cl2-test-~A-~36R/" tag
                    (random (expt 36 8) (make-random-state t)))
            (uiop:ensure-directory-pathname (uiop:temporary-directory)))))
    (ensure-directories-exist d)
    d))

(defun host-python ()
  (let ((p (or (ap:find-executable "python3") (ap:find-executable "python"))))
    (and p (uiop:native-namestring p))))

(defun skip-reason ()
  (cond ((null (host-python)) "no Python on this host")
        ((null (ap:find-executable "uv")) "no uv on this host")))

(defun make-wheelhouse (dir)
  (uiop:run-program (list (host-python)
                          (uiop:native-namestring (merge-pathnames "make_wheel.py" *fixture-dir*))
                          (uiop:native-namestring dir) "pyb-demo" "0.1")
                    :output nil :error-output :output)
  dir)

(defun delete-test-tree (dir)
  "Delete DIR. Windows keeps python.exe locked for a moment after the process
stops: retry for a few seconds, then leave the temp directory behind."
  (loop repeat 20
        do (handler-case
               (return (uiop:delete-directory-tree dir :validate t :if-does-not-exist :ignore))
             (file-error () (sleep 0.25)))))

(defmacro with-test-venvs ((root) &body body)
  "BODY with asdf-python installing offline (uv) into venvs under a fresh ROOT.
py4cl2's Python is stopped and its command put back afterwards."
  (let ((wheels (gensym)) (command (gensym)) #+darwin (bash-env (gensym)))
    `(let* ((,root (fresh-directory "venvs"))
            (,wheels (make-wheelhouse (fresh-directory "wheels")))
            (,command (pb:python-command))
            #+darwin (,bash-env (stack-process:environment-variable "BASH_ENV"))
            (ap:*venv-root* ,root)
            (ap:*venv* nil)
            (ap:*installer* :uv)
            (ap:*install-policy* :install)
            (ap:*install-args* (list "--no-index" "--find-links" (uiop:native-namestring ,wheels)))
            (ap:*verbose* nil))
       (unwind-protect
            (progn
              #+darwin
              (setf (stack-process:environment-variable "BASH_ENV")
                    (uiop:native-namestring
                     (merge-pathnames "py4cl2-bash.sh" *fixture-dir*)))
              ,@body)
         #+darwin (setf (stack-process:environment-variable "BASH_ENV") ,bash-env)
         (py4cl2:pystop)
         (pb::%set-python-command ,command)
         (delete-test-tree ,root)
         (delete-test-tree ,wheels)))))
