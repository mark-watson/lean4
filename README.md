# Lean 4 Experiments

Lean 4 versions of the short, self-contained example programs from my book
[*Little Bits of Common Lisp*](https://leanpub.com/little-bits-of-common-lisp).
Each example is a single file in `source_code/` that uses only the Lean 4
standard library, so there are no dependencies to download. You can run a file
directly with `lean --run`, or build all fourteen as native programs with
`lake build` (see `source_code/lakefile.toml`).

The `manuscript/` directory holds a short book, *Little Bits of Lean 4*, that
explains each example. It is a Leanpub manuscript in Markua format, with one file per chapter;
`manuscript/Book.txt` lists the files in order.

## macOS setup

Install [elan](https://github.com/leanprover/elan), the Lean toolchain manager,
with [Homebrew](https://brew.sh):

```sh
brew install elan-init
# or the official script: curl -sSf https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh | sh
```

Then install the stable Lean 4 toolchain and make it the default:

```sh
elan toolchain install leanprover/lean4:stable
elan default leanprover/lean4:stable
```

Check that the compiler and the Lake build tool are on your `PATH`:

```sh
lean --version
lake --version
```

If you used the official script instead of Homebrew and `lean` is not found,
add `~/.elan/bin` to your `PATH` (the installer offers to do this) and open a
new terminal.

The examples were tested with Lean 4.35.0 on Apple silicon. Lean's standard
library is still evolving, so a much older or newer toolchain may need small
changes. To use exactly the tested version:

```sh
elan toolchain install leanprover/lean4:v4.35.0
elan default leanprover/lean4:v4.35.0
```

For editing, install [VS Code](https://code.visualstudio.com) and the
**Lean 4** extension (`leanprover.lean4`), which shows types, errors, and
proof goals as you type.

## Running the examples

Change to the `source_code` directory and pass any example file to
`lean --run`:

```console
$ cd source_code
$ lean --run Bayes.lean
Prior:         has-disease: 0.0100, healthy: 0.9900
After 1st (+): has-disease: 0.1610, healthy: 0.8390  -> MAP: healthy
After 2nd (+): has-disease: 0.7848, healthy: 0.2152  -> MAP: has-disease
```

`lean --run` type-checks the file, checks any proofs in it, and then runs its
`main` function. Every example works the same way:

```console
$ lean --run TripleStore.lean
Knowledge base triples count: 10

Query 1: Who is a philosopher?
  who: socrates
  who: plato
  who: descartes

Query 2: Who lives in Paris AND is a philosopher?
  who: descartes

Query 3: All people in Paris and their occupations:
  descartes is a philosopher in Paris
  monet is a painter in Paris
  voltaire is a writer in Paris
```

The examples that call a service read their API keys from environment
variables, which you can set for a single run:

```console
$ GOOGLE_API_KEY=your-key lean --run Gemini.lean
1 + 10 = 11
```

To type-check a file without running it, leave out `--run`: `lean Bayes.lean`
prints nothing if the file is correct.

### Examples that need nothing but Lean

| File | What it does |
| --- | --- |
| `Hopfield.lean` | Hopfield associative memory that recovers a pattern from a corrupted copy |
| `Autograd.lean` | Reverse-mode automatic differentiation over a scalar computation graph |
| `Bayes.lean` | Bayesian updating, shown on the medical-screening base-rate fallacy |
| `BM25.lean` | Okapi BM25 document ranking |
| `SymbolicMath.lean` | Symbolic polynomial arithmetic, derivatives, and integrals with exact rationals |
| `TripleStore.lean` | In-memory RDF-style triple store with pattern-matching join queries |
| `VectorStore.lean` | In-memory vector store with cosine-similarity search |
| `Summarizer.lean` | Extractive text summarization by word frequency |

### Examples that call external tools or services

These shell out to `curl` (preinstalled on macOS) or another command-line tool
and parse the reply with Lean's built-in JSON library.

| File | What it does | Needs |
| --- | --- | --- |
| `Gemini.lean` | Calls the Google Gemini API | `GOOGLE_API_KEY` environment variable |
| `Ollama.lean` | Calls a local model through [Ollama](https://ollama.com) | Ollama running, and `ollama pull qwen3.5:4b` |
| `AppleSystemModel.lean` | Calls Apple's on-device foundation model | The `fm` command included with recent macOS on Apple silicon |
| `Search.lean` | Web search with the Exa and Brave APIs | `EXA_SEARCH_API_KEY` and `BRAVE_SEARCH_API_KEY` |
| `Sparql.lean` | SPARQL queries against DBpedia and Wikidata | Internet access |
| `Lightpanda.lean` | Fetches JavaScript-rendered pages with a headless browser | The [`lightpanda`](https://lightpanda.io) binary on your `PATH` |

### Building native programs

The same directory is a Lake project with one executable per example:

```console
$ cd source_code
$ lake build
$ ./.lake/build/bin/Bayes
```

A compiled example starts in a few milliseconds; `lean --run` takes about
200 ms because it checks the file first.

`source_code/standalone/` is a separate Lake project for the book's chapter on
stand-alone programs. It builds `textstats`, a command-line tool that counts
words in files and calls two C functions through `@[extern]`:

```console
$ cd source_code/standalone
$ lake build
$ ./.lake/build/bin/textstats sample.txt
```

## How the Lean versions differ from the Common Lisp

The Lisp programs were a rough guide, not a line-by-line template:

- **Types replace symbols and conventions.** Hypotheses in `Bayes.lean` and
  integration bounds in `SymbolicMath.lean` are inductive types, so the
  compiler checks that every case is handled. Query variables in
  `TripleStore.lean` are a `Term` constructor rather than symbols that start
  with `?`.
- **Immutable data replaces mutation.** `Autograd.lean` records the
  computation graph on a tape in a state monad and computes gradients in one
  reverse sweep, where the Lisp version mutates structs and stores closures.
- **Failure is explicit.** The JSON examples walk the response inside
  `Except`, so a missing field or an unset API key produces an error message
  instead of a crash on `nil`.
- **Some results are checked at compile time.** `Hopfield.lean` and
  `SymbolicMath.lean` contain `example ... := by native_decide` lines. If the
  network failed to recover its pattern, or if differentiating the integral of
  `p` did not give back `p`, the file would not compile. `native_decide`
  checks these by running compiled code, which is fine for demonstrations but
  trusts the compiler more than a kernel-checked proof does.

## Common Lisp examples that were skipped

Two of the book's programs are a poor fit for dependency-free Lean 4:

- `webscraping.lisp` relies on an HTML parser, CSS selectors, and regular
  expressions (the `plump`, `clss`, and `cl-ppcre` libraries). Lean's standard
  library has none of these, and writing them would swamp the example.
- `osascript.lisp` is a set of AppleScript snippets for controlling Mail,
  Calendar, Messages, Reminders, and Safari. The content is the AppleScript
  itself; a Lean version would add only a thin process wrapper, which
  `AppleSystemModel.lean` and `Lightpanda.lean` already demonstrate.
