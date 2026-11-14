# From One File to a Lake Project

Every program in this book is one file that you run with `lean --run`. That command checks the file and then interprets it. For a program with several files, or one that needs to start fast, use Lake. Lake is the Lean build tool, and elan installs it with Lean.

Create a project:

```bash
lake new hello
cd hello
```

With Lean 4.35.0 this creates the following files, plus a README and a CI workflow:

```text
Hello.lean
Hello/Basic.lean
Main.lean
lakefile.toml
lean-toolchain
```

`lean-toolchain` records the Lean version. elan reads it and uses that version for the project. `lakefile.toml` lists what to build:

```toml
name = "hello"
version = "0.1.0"
defaultTargets = ["hello"]

[[lean_lib]]
name = "Hello"

[[lean_exe]]
name = "hello"
root = "Main"
```

Build the project and run the program:

```text
$ lake build
$ lake exe hello
Hello, world!
```

`lake build` compiles Lean to C and then to a native program at `.lake/build/bin/hello`. To turn a program from this book into a project, replace the contents of `Main.lean` with the file. The `import` lines stay the same because they name modules of the standard library.
