# python-backend-py4cl2

Call Python from Common Lisp through [py4cl2](https://github.com/digikar99/py4cl2),
in the venv [asdf-python](https://github.com/egao1980/asdf-python) installed.

On macOS, use a recent Bash on `PATH` or disable brace expansion for the
Lisp invocation. Apple's Bash 3.2 can expand dictionary literals in the
Python startup code sent by py4cl2 2.10.0. From this checkout, for example,
run `BASH_ENV="$PWD/tests/fixture/py4cl2-bash.sh" sbcl`. The macOS tests
apply this setting temporarily and restore the previous value.

Nothing to write but the `.asd`:

```lisp
(defsystem "music-analysis"
  :defsystem-depends-on ("python-backend-py4cl2")      ; brings asdf-python and py4cl2
  :components ((:python-requirements "python" :packages ("numpy>=2" "librosa"))
               (:py4cl2-python "py4cl2")
               (:file "analysis")))
```

`(asdf:load-system "music-analysis")` installs the packages, then points py4cl2
at that venv's Python. `analysis.lisp` calls Python with no init code:

```lisp
(py4cl2:pycall "numpy.linspace" 0 1 5)   ; → #(0.0d0 0.25d0 0.5d0 0.75d0 1.0d0)
```

py4cl2 runs Python as a subprocess and passes values as text (large numpy
arrays as `.npy` files). It needs no libpython and works on any Lisp py4cl2
supports.

## The component

`(:py4cl2-python "name" …)`:

- `:from "python"`: which `:python-requirements` component's venv to use. Default: the system's first one.
- `:restart t`: if py4cl2's Python already runs from another environment, stop it. Without it, that case signals `python-running-elsewhere`.

It loads after the `:python-requirements` component, so `:serial` is not
needed. The setting lives in the image: py4cl2's own `.config` file is not
written, and every fresh image sets it again at load.

## From the REPL

```lisp
(python-backend-py4cl2:use-system-venv "music-analysis")   ; → "/…/venvs/default/bin/python"
(python-backend-py4cl2:use-venv "scratch")                 ; any asdf-python venv
(python-backend-py4cl2:python-command)                     ; what py4cl2 starts now
```

## One Python at a time

py4cl2 has one Python process per image. Two systems that share a venv (the
asdf-python default) share it without trouble. When a system asks for another
venv while Python runs, `use-venv` signals `python-running-elsewhere`:

| Restart | Effect |
| --- | --- |
| `restart-python` | stop the running Python; the next call starts the wanted one (Python-side state is lost) |
| `continue` | keep the running Python; the venv applies from the next start |

## Tests

```sh
cl-repo test
```

The live test needs Python and uv. It builds a wheel offline, installs it
through a fixture system, and calls it through py4cl2.

OCI: `ghcr.io/egao1980/cl-systems/python-backend-py4cl2:0.1.0`

## License

MIT
