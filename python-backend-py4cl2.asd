(defsystem "python-backend-py4cl2"
  :version "0.1.1"
  :description "Call Python from Common Lisp through py4cl2, in the venv asdf-python installed: (:py4cl2-python ...) next to (:python-requirements ...)"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ((:version "asdf-python" "0.3.1") (:version "py4cl2" "2.10.0.1"))
  :pathname "src"
  :serial t
  :components ((:file "package")
               (:file "runtime")
               (:file "component"))
  :in-order-to ((test-op (test-op "python-backend-py4cl2/tests"))))

(defsystem "python-backend-py4cl2/tests"
  :depends-on ("python-backend-py4cl2" (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2") (:feature :darwin (:version "process-protocol" "0.18.0")))
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "runtime-test"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "Tests failed: ~A" (component-name c)))))
