# Introduction

Every chapter in this book covers one Lean 4 file. Most files have fewer than 100 lines. Each chapter prints the whole program, explains how it works, shows a real run, and suggests changes you can try.

The programs use only the Lean standard library. You do not need a build file or any packages. You run each file with one command:

```bash
$ lean --run Bayes.lean
```

The first eight programs are pure Lean: Bayesian inference, a triple store, BM25 document ranking, a text summarizer, a vector store, a Hopfield network, symbolic polynomial calculus, and automatic differentiation. The last six programs call other tools: Apple's on-device model, the Lightpanda browser, Ollama, Google Gemini, SPARQL endpoints, and two web search APIs. Those six run `curl` or another command-line program and read the reply with Lean's JSON library.

## Installing Lean on macOS

Install elan, the Lean toolchain manager, with Homebrew:

```bash
brew install elan-init
```

You can use the official install script in place of Homebrew:

```bash
curl -sSf https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh | sh
```

Then install the stable toolchain and make it the default:

```bash
elan toolchain install leanprover/lean4:stable
elan default leanprover/lean4:stable
```

Check that both tools run:

```bash
lean --version
lake --version
```

I tested every program in this book with Lean 4.35.0 on an Apple silicon Mac. The Lean standard library still changes between releases. If a program fails to compile on a newer release, install the version I used:

```bash
elan toolchain install leanprover/lean4:v4.35.0
elan default leanprover/lean4:v4.35.0
```

For editing, I suggest VS Code with the Lean 4 extension. It shows types, errors, and proof goals as you type.

## Running the examples

The source files are in the `source_code` directory of this book's repository. Change to that directory and pass a file to `lean --run`:

```text
$ cd source_code
$ lean --run Bayes.lean
Prior:         has-disease: 0.0100, healthy: 0.9900
After 1st (+): has-disease: 0.1610, healthy: 0.8390  -> MAP: healthy
After 2nd (+): has-disease: 0.7848, healthy: 0.2152  -> MAP: has-disease
```

`lean --run` checks the types in the file, checks any proofs, and then runs the `main` function. To check a file without running it, leave out `--run`. A correct file prints nothing.

## What each chapter needs

| Chapter | Needs beyond Lean | Output in this book |
|---|---|---|
| Bayes, triple store, BM25, summarizer, vector store, Hopfield, symbolic math, autograd | Nothing | Real run, complete |
| Apple Foundation Models | macOS, Apple Intelligence, the `fm` tool | Real run |
| Lightpanda | The `lightpanda` program | Real run, cut short |
| Ollama | A local Ollama server and one model | Real run |
| Gemini | `GOOGLE_API_KEY` | Real run |
| SPARQL | Internet access | Real run |
| Web search (Exa, Brave) | Two API keys | Real run, cut short |

The six network chapters all need `curl`, which macOS includes.

## Two Common Lisp programs I left out

The Common Lisp book has a web scraping chapter that uses an HTML parser, CSS selectors, and regular expressions. The Lean standard library has none of these, so I skipped that program. I also skipped the AppleScript chapter. Its content is AppleScript text, and a Lean version would add only the code that starts a process. Two chapters in this book already show that code.
