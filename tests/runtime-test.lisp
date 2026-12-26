(in-package #:python-backend-py4cl2/tests)

(deftest use-venv-sets-the-command
  (let ((command (pb:python-command))
        (ap:*venv-root* #p"/tmp/pyb-root/") (ap:*venv* nil))
    (unwind-protect
         (progn
           (ok (equal (pb:use-venv "music")
                      (uiop:native-namestring (ap:venv-python "music"))))
           (ok (equal (pb:python-command)
                      (uiop:native-namestring (ap:venv-python "music")))
               "py4cl2 starts Python from the venv"))
      (pb::%set-python-command command))))

(deftest component-wiring
  (let ((c (asdf:find-component (fixture-system "python-backend-py4cl2-fixture/named") "py4cl2")))
    (ok (typep c 'pb:py4cl2-python))
    (ok (equal (asdf:component-name (pb:py4cl2-python-source c)) "second") ":from picks the component")
    (ok (member (list 'asdf:load-op (pb:py4cl2-python-source c))
                (asdf:component-depends-on (asdf:make-operation 'asdf:load-op) c)
                :test #'equal)
        "loads after the requirements are installed"))
  (let ((c (asdf:find-component (fixture-system "python-backend-py4cl2-fixture") "py4cl2")))
    (ok (equal (asdf:component-name (pb:py4cl2-python-source c)) "python") "default: the first one"))
  (let ((c (asdf:find-component (fixture-system "python-backend-py4cl2-fixture/none") "py4cl2")))
    (ok (signals (pb:py4cl2-python-source c)) "no :python-requirements component: an error")))

(deftest calls-python-in-the-system-venv
  (let ((reason (skip-reason)))
    (if reason
        (skip reason)
        (with-test-venvs (root)
          (fixture-system "python-backend-py4cl2-fixture")
          (asdf:load-system "python-backend-py4cl2-fixture")
          (let ((venv (ap:system-venv "python-backend-py4cl2-fixture")))
            (ok (equal (pb:python-command) (uiop:native-namestring (ap:venv-python venv))))
            (ok (equal (py4cl2:pyeval "__import__('pyb_demo').VALUE") "pyb-demo")
                "a package asdf-python installed is importable")
            (ok (pb::%same-directory-p (py4cl2:pyeval "__import__('sys').prefix") venv)
                "Python runs from the venv")
            (ok (= (py4cl2:pycall "len" '(1 2 3)) 3))
            (ok (equal (pb:use-system-venv "python-backend-py4cl2-fixture")
                       (pb:python-command))
                "same venv while running: no condition")
            ;; Another venv while Python runs.
            (let ((other (ap:ensure-venv "other")))
              (ok (signals (pb:use-venv other) 'pb:python-running-elsewhere))
              (handler-bind ((pb:python-running-elsewhere
                               (lambda (c) (declare (ignore c)) (invoke-restart 'continue))))
                (pb:use-venv other))
              (ok (py4cl2:python-alive-p) "CONTINUE keeps the running Python")
              (pb:use-system-venv "python-backend-py4cl2-fixture")
              (handler-bind ((pb:python-running-elsewhere
                               (lambda (c) (declare (ignore c)) (invoke-restart 'pb:restart-python))))
                (pb:use-venv other))
              (ok (not (py4cl2:python-alive-p)) "RESTART-PYTHON stops it")
              (ok (pb::%same-directory-p (py4cl2:pyeval "__import__('sys').prefix") other)
                  "the next call starts the wanted venv")))))))

(deftest startup-error-keeps-its-message
  ;; Made here: PYSTART decides after 0.1 s, too short for a slow runner.
  (let ((c (make-condition 'py4cl2:python-process-startup-error
                           :command "python" :error-output "SyntaxError")))
    (ok (search "SyntaxError" (princ-to-string c))
        "the condition prints outside PYSTART")))
