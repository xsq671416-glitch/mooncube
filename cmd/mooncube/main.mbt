///|
let cube_help : String = "54 letters read from the cube (U R F D L B, each face row by row), or the turns that mix a solved one, such as \"R U2 F'\""

///|
fn command() -> @argparse.Command {
  let cube = @argparse.PositionArg(
    "cube",
    about=cube_help,
    num_args=@argparse.ValueRange::single(),
  )
  Command(
    "mooncube",
    version="0.1.0",
    about="Solve, teach, draw and check Rubik's cubes.",
    subcommand_required=true,
    subcommands=[
      Command(
        "solve",
        about="Find a short solution, 20 turns or so.",
        positionals=[cube],
        options=[
          OptionArg("goal", about="Stop when a solution has this many turns.", default_values=[
            "20",
          ]),
        ],
      ),
      Command(
        "teach",
        about="Solve it the way beginners learn it, with explanations.",
        positionals=[cube],
        options=[
          OptionArg("first", about="Centre of the layer to begin with.", default_values=[
            "U",
          ]),
        ],
        flags=[FlagArg("zh", about="Explain in Chinese.")],
      ),
      Command("scramble", about="Turns that lead to a random position.", options=[
        OptionArg("count", short='n', about="How many scrambles.", default_values=[
          "1",
        ]),
      ]),
      Command(
        "check",
        about="Tell what is wrong with a cube that was typed in.",
        positionals=[
          PositionArg(
            "stickers",
            about="54 letters out of U R F D L B, each face row by row.",
            num_args=@argparse.ValueRange::single(),
          ),
        ],
      ),
      Command(
        "draw",
        about="Write the cube as an SVG picture.",
        positionals=[cube],
        flags=[
          FlagArg("net", about="Unfolded instead of solid."),
          FlagArg(
            "solution",
            about="A sheet with one picture for each turn of the solution.",
          ),
        ],
      ),
      Command(
        "review",
        about="Tell when each stage of a solution was finished.",
        positionals=[
          cube,
          PositionArg(
            "solution",
            about="The turns that were used.",
            num_args=@argparse.ValueRange::single(),
          ),
        ],
      ),
    ],
  )
}

///|
suberror Stop {
  Stop(String)
}

///|
/// The cube may be given as stickers or as a scramble.
fn read_cube(text : String) -> @cube.Cube raise {
  let letters = [
    for c in text if c is ('U' | 'R' | 'F' | 'D' | 'L' | 'B') => c
  ]
  let blank = [ for c in text if c is (' ' | '\n' | '\t') => c ]
  if letters.length() >= 48 &&
    letters.length() + blank.length() == text.char_length() {
    @cube.Cube::from_facelets(text)
  } else {
    @notation.parse(text).apply(@cube.Cube::solved())
  }
}

///|
fn number(text : String) -> Int32 raise {
  @string.parse_int(text) catch {
    _ => raise Stop("'\{text}' is not a number")
  }
}

///|
fn face(text : String) -> @cube.Face raise {
  match text.to_upper() {
    "U" => U
    "R" => R
    "F" => F
    "D" => D
    "L" => L
    "B" => B
    _ => raise Stop("'\{text}' is not one of U R F D L B")
  }
}

///|
fn run(m : @argparse.Matches) -> Unit raise {
  guard m.subcommand is Some((what, args)) else { return }
  fn value(name : String) -> String {
    match args.values.get(name) {
      Some([x, ..]) => x
      _ => ""
    }
  }

  fn flag(name : String) -> Bool {
    args.flags.get(name) is Some(true)
  }

  match what {
    "scramble" => {
      let solver = @solver.Solver::new()
      let rand = @random.Rand()
      for _ in 0..<number(value("count")) {
        println(@notation.Alg::from_moves(solver.scramble(rand)))
      }
    }
    "check" => {
      let cube = @cube.Cube::from_facelets(value("stickers"))
      println(@draw.terminal(cube))
      println("This cube can be solved.")
    }
    "solve" => {
      let cube = read_cube(value("cube"))
      let goal = number(value("goal"))
      let moves = @solver.Solver::new().solve(cube, goal~)
      println("\{@notation.Alg::from_moves(moves)}")
      println("(\{moves.length()} turns)")
    }
    "teach" => {
      let cube = read_cube(value("cube"))
      let lessons = @teach.lessons(cube, first=face(value("first")))
      let chinese = flag("zh")
      let palette = @draw.Palette::new()
      let names = if chinese { palette.chinese } else { palette.english }
      let language : @teach.Language = if chinese { Chinese } else { English }
      let mut stage : @teach.Stage? = None
      for lesson in lessons {
        if stage != Some(lesson.stage) {
          stage = Some(lesson.stage)
          println("\n== \{lesson.stage.title(language~)} ==")
        }
        let setup = lesson.setup.to_string()
        println(
          (if setup is "" { "" } else { "\{setup}  |  " }) +
          lesson.alg.to_string(),
        )
        println("    " + lesson.explain(language~, name=f => names[f.index()]))
      }
      println("\n\{@teach.whole_solution(lessons).length()} turns in all")
    }
    "draw" => {
      let cube = read_cube(value("cube"))
      println(
        if flag("solution") {
          let moves = @solver.Solver::new().solve(cube)
          @draw.sheet(cube, @notation.Alg::from_moves(moves))
        } else if flag("net") {
          @draw.net(cube)
        } else {
          @draw.solid(cube)
        },
      )
    }
    _ => {
      let cube = read_cube(value("cube"))
      let solution = @notation.parse(value("solution"))
      let found = @teach.review(cube, solution)
      let name = @draw.Palette::new().english[found.bottom.index()]
      println("first layer: \{name}")
      let mut before = 0
      for mark in found.marks {
        println("\{mark.stage}: turn \{mark.after} (+\{mark.after - before})")
        before = mark.after
      }
      if !solution.apply(cube).is_solved() {
        println("The cube is not solved by these turns.")
      }
    }
  }
}

///|
fn main {
  run(command().parse()) catch {
    Stop(text) => {
      println(text)
      @env.exit(1)
    }
    e => {
      println(e.to_string())
      @env.exit(1)
    }
  }
}
