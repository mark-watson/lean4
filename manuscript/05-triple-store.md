# A Tiny Triple Store

File: `TripleStore.lean`

A triple is a fact with three parts: subject, predicate, object. "Socrates is a philosopher" is the triple `(socrates, is-a, philosopher)`. This program stores triples in a list and answers queries that contain variables. A query with two patterns that share a variable is a join.

The store holds ten triples:

| Subject | Predicate | Object |
|---|---|---|
| socrates | is-a | philosopher |
| socrates | lives-in | athens |
| plato | is-a | philosopher |
| plato | lives-in | athens |
| descartes | is-a | philosopher |
| descartes | lives-in | paris |
| monet | is-a | painter |
| monet | lives-in | paris |
| voltaire | is-a | writer |
| voltaire | lives-in | paris |

RDF names these parts subject, predicate, and object. This program uses strings for all three and one graph. It does not handle blank nodes, datatype literals such as `"42"^^xsd:integer`, or named graphs.

## The Code

```lean
-- lean --run TripleStore.lean   (in-memory RDF triple store)

inductive Term where
  | const (name : String)
  | var (name : String)

-- A string literal becomes a Term. A leading ? marks a variable.
instance : Coe String Term where
  coe s := if s.startsWith "?" then .var s else .const s

abbrev Triple := String × String × String
abbrev Pattern := Term × Term × Term
abbrev Env := List (String × String)

def matchTerm (env : Env) : Term → String → Option Env
  | .const c, x => if c == x then some env else none
  | .var v, x =>
    match env.lookup v with
    | some bound => if bound == x then some env else none
    | none => some ((v, x) :: env)

def matchTriple (pat : Pattern) (triple : Triple) (env : Env) :
    Option Env := do
  let env ← matchTerm env pat.1 triple.1
  let env ← matchTerm env pat.2.1 triple.2.1
  matchTerm env pat.2.2 triple.2.2

-- Each pattern is joined against the bindings found so far.
def query (store : List Triple) (patterns : List Pattern)
    (envs : List Env := [[]]) : List Env :=
  match patterns with
  | [] => envs
  | pat :: rest =>
    query store rest (envs.flatMap fun env =>
      store.filterMap (matchTriple pat · env))

def Env.get (env : Env) (v : String) : String :=
  (env.lookup v).getD "?"

def store : List Triple := [
  ("socrates",  "is-a", "philosopher"),
  ("socrates",  "lives-in", "athens"),
  ("plato",     "is-a", "philosopher"),
  ("plato",     "lives-in", "athens"),
  ("descartes", "is-a", "philosopher"),
  ("descartes", "lives-in", "paris"),
  ("monet",     "is-a", "painter"),
  ("monet",     "lives-in", "paris"),
  ("voltaire",  "is-a", "writer"),
  ("voltaire",  "lives-in", "paris")]

def main : IO Unit := do
  IO.println s!"Knowledge base triples count: {store.length}"

  IO.println "\nQuery 1: Who is a philosopher?"
  for b in query store [("?who", "is-a", "philosopher")] do
    IO.println s!"  who: {b.get "?who"}"

  IO.println "\nQuery 2: Who lives in Paris AND is a philosopher?"
  for b in query store [("?who", "lives-in", "paris"),
                        ("?who", "is-a", "philosopher")] do
    IO.println s!"  who: {b.get "?who"}"

  IO.println "\nQuery 3: All people in Paris and their occupations:"
  for b in query store [("?person", "lives-in", "paris"),
                        ("?person", "is-a", "?job")] do
    IO.println s!"  {b.get "?person"} is a {b.get "?job"} in Paris"
```

## How It Works

- A `Term` is a constant or a variable. The Common Lisp version tests each symbol at run time to see if its name starts with `?`. Here that test runs once, when a string becomes a `Term`.
- `instance : Coe String Term` defines that conversion. Where Lean expects a `Term` and finds a `String`, it applies `coe`. That is why `main` can write a pattern as three plain strings.

The conversion runs when the program runs, and it decides by the first character. A constant cannot begin with `?`, and a misspelled variable name becomes a new variable instead of an error. For a fixed vocabulary, use a `Term` constructor directly and let the compiler check the name.
- An `Env` is a list of bindings from variable names to values.
- `matchTerm` returns `Option Env`. A constant matches only an equal value. A bound variable matches only the value it is bound to. A free variable matches any value and adds a binding. `none` means no match.
- `matchTriple` is a `do` block in `Option`. Each `←` passes the bindings to the next step. If any part fails, the result is `none`.
- `query` takes the first pattern and tries it against every triple for every set of bindings found so far. `filterMap` keeps the `some` results and drops each `none`. `flatMap` joins the lists into one. Then `query` calls itself on the rest of the patterns.

`query` joins patterns left to right. Each pattern filters the current binding list, so a selective pattern first costs less than a broad one. The cost is O(patterns × triples × bindings), because every pattern scans the whole store. In Query 2 either pattern returns three people, so the order does not matter; with a larger store, start with the predicate that has fewer triples. Try this: swap the two patterns in Query 2 and print the binding count after the first pattern.
- Lean accepts only functions that it can show will stop, unless you mark them `partial`. `query` calls itself on a shorter list each time, and Lean finds that proof with no help.

## Lean 4 Notes

**What `do` means for `Option`.** A `do` block is shorter syntax for nested matches. `matchTriple` without `do` looks like this:

```lean
def matchTriple' (pat : Pattern) (triple : Triple) (env : Env) :
    Option Env :=
  match matchTerm env pat.1 triple.1 with
  | none => none
  | some env =>
    match matchTerm env pat.2.1 triple.2.1 with
    | none => none
    | some env => matchTerm env pat.2.2 triple.2.2
```

Each `let env ← ...` line in the original stands for one `match` with a `none => none` case. Note that each line defines a new `env` that hides the one before it. Lean allows this, and it is common in `do` blocks. The shadowing is deliberate: each step must see the bindings from the step before it, and reusing the old name would mislead a reader.

**Coercions.** `Coe String Term` is a type class instance like `ToString`. Lean uses it when the type it expects and the type it finds differ. In `main`, the list of patterns has the type `List Pattern`, so Lean expects a `Term` at each position of each triple and inserts the conversion. The conversion is an ordinary function. It runs when the program runs.

**The centered dot.** `(matchTriple pat · env)` is a function of one argument. The dot marks where the argument goes. It is the same as `fun triple => matchTriple pat triple env`. The parentheses set the limits of the function.

**Recursion.** `query` calls itself. Lean must know that a recursive function stops, because you could use a function that loops forever to prove a false statement. Here the `match` splits `patterns` into `pat :: rest`, and the recursive call receives `rest`. Lean sees that the argument is a part of the original and accepts the definition. When Lean cannot find such an argument, you can prove that the function stops, or mark it `partial` and give up the ability to reason about it in proofs.

**Default arguments.** `(envs : List Env := [[]])` gives `envs` a default: a list that holds one empty set of bindings. The first call in `main` leaves it out. The recursive call passes it.

**Dot calls on an abbreviation.** `Env` is an `abbrev` for a list of pairs. `Env.get` is a function in the `Env` namespace, so `b.get "?who"` works when `b` is an `Env`. The list functions such as `lookup` still work on it too.

**Two kinds of equality test.** `c == x` calls the `BEq` instance for `String` and returns a `Bool`. The code could also use `c = x`. The tour chapter explains the difference under "Bool and Prop".

## Running It

```text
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

`query` returns environments, not answers. To print one value per person, map `Env.get "?who"` over the results and call `eraseDups`; the order follows the store. Query 3 prints each person once because each has one occupation in the store. Try this: add a second occupation for descartes and use `eraseDups` to remove the duplicate.

## Using It

Add your own triples and queries. To keep one answer per person, map `Env.get` over the results and call `eraseDups`. For a large store, replace the list with a `Std.HashMap` from predicate to triples so a query does not scan every triple.
