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
