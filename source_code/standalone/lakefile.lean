import Lake
open System Lake DSL

package textstats

lean_lib TextStats

-- Compile c/native.c with the Lean headers on the include path.
target native.o pkg : FilePath := do
  let oFile := pkg.buildDir / "c" / "native.o"
  let srcJob ← inputTextFile <| pkg.dir / "c" / "native.c"
  let weakArgs := #["-I", (← getLeanIncludeDir).toString]
  buildO oFile srcJob weakArgs #["-fPIC", "-O2"] "cc"

@[default_target]
lean_exe textstats where
  root := `Main
  moreLinkObjs := #[native.o]
