# Preface

My book *Little Bits of Common Lisp* collects short, complete Common Lisp programs. This book ports fourteen of those programs to Lean 4.

Lean 4 is a functional programming language and a theorem prover. Most Lean books start with proofs. This one starts with programs. Each chapter lists one working file, explains the Lean features it uses, and shows the output.

Dear reader, you may have heard that Lean 4 is a system for mathematical proofs. This book uses it as a programming language. My interest in Lean as a programming language came from reading David Thrane Christiansen's free book on Lean, [Functional Programming in Lean](https://lean-lang.org/functional_programming_in_lean/), which I recommend: short, clear, and rewarding.

You can read the chapters in any order. If you are new to Lean, read "A Short Tour of Lean 4" first.

The chapters fall into three groups. Start with the tour and the eight pure programs, which need nothing but Lean: Bayesian inference, a triple store, BM25, a summarizer, a vector store, a Hopfield network, symbolic calculus, and automatic differentiation. The six chapters that follow call an external tool or service: Apple's on-device model, Lightpanda, Ollama, Gemini, SPARQL, and web search. The last three chapters cover Lake, common errors, and next steps.

No Lean experience is needed, though some experience with functional programming helps. Every listing is an exact copy of a file that ran under Lean 4.35.0, so the output printed here is what you get. The helpers `fixed` and `run` repeat in several files on purpose: each file stands alone, so you can copy one without a project.

You can find my other books, software, and articles at <https://markwatson.com>. I have worked in the general field of AI since 1982.

## What’s Up With Lean 4?

Dear reader, I thought that we might start by comparing Lean 4 with Python:

### A program is also a claim (Lean) vs. a program is an instruction (Python)

Lean lives inside the Curry–Howard correspondence: a term of type `T` is a proof of `T`. Writing `estimatePi` isn't just "make the machine print a number"; it's constructing an object the kernel will accept. The type checker is not a linter; it is an authority. Python's philosophy is the opposite: code is a message to the interpreter and to the next human reader, and its meaning is established by *running* it. In Python, correctness is discovered empirically; in Lean, correctness is asserted up front and the compiler refuses to proceed until you've justified it.

### Totality vs. partiality

Lean will not accept a function it cannot prove terminates. That is why our `arctanSeries` needed a `remaining` counter that structurally decreases, so the `k`-increasing loop had to be re-expressed for the kernel to see a well-founded measure. Python has no such obligation: `while True:` is legal, and an infinite loop is a runtime problem, not a type error.

This is a deep design difference, not a nuisance. Totality pushes you toward folds, structural recursion, and induction-shaped code: the same shapes that make proofs easy. Python's freedom pushes you toward mutable state, sentinel loops, and exceptions. Lean's friction is *where the guarantees live*; Python's frictionlessness is *where the iteration speed lives*.

### Purity and explicit effects

In Lean, pure functions are the default and `IO` is a marked type; effects are visible in the signature. In Python, everything is implicitly effectual and mutable: a function can print, mutate a global, and raise, and its signature says nothing. Lean's design lets you reason about a pure core and confine impurity to a boundary; Python's design lets you weave effects through everything for convenience. The philosophical bet: Lean says *reasoning is the primary activity, so make it easy*; Python says *doing is the primary activity, so make it easy*.

### Types as specification vs. types as annotation

Lean's dependent types can encode invariants in the type itself: a vector of length `n`, a sorted list, a state machine transition. Python's type hints are advisory: they document intent, are checked by external tools if at all, and never constrain runtime behavior. Lean treats a type as a *contract the compiler enforces*; Python treats it as *documentation the team agrees on*. One is specification-first design; the other is prototype-first design.

### Ceremony is meaningful in Lean, noise in Python

Our Lean file needed `module`/`prelude`, an explicit `public meta import` just so `#eval` could print a `Float`, `Float.ofNat` casts between `Nat` and `Float`, and a termination-shaped loop. Python needed none of that: `4*(4*atan(1/5)-atan(1/239))` is one line. The ceremony isn't accidental: each piece is a place where Lean records *why* something is allowed (which instance is visible, which measure decreases, which numeric domain you're in). Python's philosophy is that ceremony is cost with no payoff for scripts; Lean's is that ceremony is the receipt for a guarantee.

### Two different feedback loops

Python is REPL-driven: write, run, observe, revise. The loop is fast and empirical. Lean's loop is the type checker and the kernel: slower, but the feedback is *authoritative*, that is, a successful check is not "it seemed to work," it's "this cannot be wrong under the stated assumptions." Python optimizes for the number of experiments per hour; Lean optimizes for the strength of each conclusion.

### Who the code is addressed to

Lean code is addressed simultaneously to a mathematician and a machine: the same text is a computation and a proof, so it must be readable as an argument. Python code is addressed primarily to humans as "executable pseudocode" with the machine as a secondary reader. That's why Python tolerates ambiguity and Lean does not: ambiguity in Lean is an unproven obligation.

### Failure philosophy

Python fails *at runtime*, loudly, with a traceback so we fail-fast and recover. Lean fails *at compile time*, silently refusing: reject rather than run something unjustified. Python assumes errors are normal and recoverable; Lean assumes an unjustified program should never exist.

