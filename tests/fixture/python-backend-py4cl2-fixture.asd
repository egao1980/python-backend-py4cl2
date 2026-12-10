(defsystem "python-backend-py4cl2-fixture"
  :defsystem-depends-on ("python-backend-py4cl2")
  :components ((:python-requirements "python" :packages ("pyb-demo"))
               (:py4cl2-python "py4cl2")))

(defsystem "python-backend-py4cl2-fixture/named"
  :defsystem-depends-on ("python-backend-py4cl2")
  :components ((:python-requirements "first" :packages ("pyb-demo") :venv "one")
               (:python-requirements "second" :packages ("pyb-demo") :venv "two")
               (:py4cl2-python "py4cl2" :from "second")))

(defsystem "python-backend-py4cl2-fixture/none"
  :defsystem-depends-on ("python-backend-py4cl2")
  :components ((:py4cl2-python "py4cl2")))
