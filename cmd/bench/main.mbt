// Measures how long the tables take, how long an answer takes and how many
// turns it has. The cubes are the same on every run.

///|
fn main {
  let start = @env.now()
  let solver = @solver.Solver::new()
  println("tables: \{@env.now() - start} ms")
  for setting in [(22, 1000), (20, 1000), (19, 200)] {
    let (goal, count) = setting
    let rand = @random.Rand::chacha8()
    let start = @env.now()
    let mut slowest = 0UL
    let mut turns = 0
    let mut longest = 0
    for _ in 0..<count {
      let cube = @solver.random_cube(rand)
      let before = @env.now()
      let moves = solver.solve(cube, goal~)
      slowest = @cmp.maximum(slowest, @env.now() - before)
      turns += moves.length()
      longest = @cmp.maximum(longest, moves.length())
      if !cube.apply(moves).is_solved() {
        println("not solved: \{cube}")
      }
    }
    let n = count.to_double()
    println(
      "goal \{goal}, \{count} cubes: \{turns.to_double() / n} turns on average, \{longest} at most, \{(@env.now() - start).to_double() / n} ms each, slowest \{slowest} ms",
    )
  }
}
