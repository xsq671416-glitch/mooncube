///|
/// What a turn takes hold of: one face, a face together with the layer behind
/// it, one of the three middle layers, or the whole cube.
#derive(Eq)
pub(all) enum Grip {
  Outer(@mooncube.Face)
  Wide(@mooncube.Face)
  M
  E
  S
  X
  Y
  Z
}

///|
pub impl Show for Grip with fn output(self, logger) {
  match self {
    Outer(f) => logger.write_char(f.letter())
    Wide(f) => {
      logger.write_char(f.letter())
      logger.write_char('w')
    }
    M => logger.write_char('M')
    E => logger.write_char('E')
    S => logger.write_char('S')
    X => logger.write_char('x')
    Y => logger.write_char('y')
    Z => logger.write_char('z')
  }
}

///|
/// One piece of an algorithm, as it was written. The number at the end is how
/// often the piece is done; a negative number means backwards, so `R'` is
/// `Turn(Outer(R), -1)`.
#derive(Eq)
pub(all) enum Node {
  Turn(Grip, Int)
  /// `(R U R' U')3`
  Group(Array[Node], Int)
  /// `[A, B]`, short for `A B A' B'`
  Commutator(Array[Node], Array[Node], Int)
  /// `[A: B]`, short for `A B A'`
  Conjugate(Array[Node], Array[Node], Int)
}

///|
/// An algorithm in cube notation. It keeps brackets and repeats the way they
/// were written; use `expand` to get plain turns.
#derive(Eq)
struct Alg {
  nodes : Array[Node]
}

///|
pub fn Alg::new(nodes : Array[Node]) -> Alg {
  { nodes, }
}

///|
pub fn Alg::nodes(self : Alg) -> ArrayView[Node] {
  self.nodes[:]
}

///|
/// Wraps the output of the solver.
pub fn Alg::from_moves(moves : ArrayView[@mooncube.Move]) -> Alg {
  {
    nodes: [
      for m in moves => Turn(
        Outer(m.face),
        if m.turns == 3 {
          -1
        } else {
          m.turns
        },
      )
    ],
  }
}

///|
/// One algorithm after another.
pub impl Add for Alg with fn add(self, other) {
  { nodes: [..self.nodes, ..other.nodes] }
}

///|
fn write_amount(logger : &Logger, n : Int) -> Unit {
  let a = n.abs()
  if a != 1 {
    logger.write_string(a.to_string())
  }
  if n < 0 {
    logger.write_char('\'')
  }
}

///|
fn write_nodes(logger : &Logger, nodes : Array[Node]) -> Unit {
  for i, node in nodes {
    if i > 0 {
      logger.write_char(' ')
    }
    match node {
      Turn(g, n) => {
        Show::output(g, logger)
        write_amount(logger, n)
      }
      Group(a, n) => {
        logger.write_char('(')
        write_nodes(logger, a)
        logger.write_char(')')
        write_amount(logger, n)
      }
      Commutator(a, b, n) => {
        logger.write_char('[')
        write_nodes(logger, a)
        logger.write_string(", ")
        write_nodes(logger, b)
        logger.write_char(']')
        write_amount(logger, n)
      }
      Conjugate(a, b, n) => {
        logger.write_char('[')
        write_nodes(logger, a)
        logger.write_string(": ")
        write_nodes(logger, b)
        logger.write_char(']')
        write_amount(logger, n)
      }
    }
  }
}

///|
/// Standard notation. Reading the result again gives an equal algorithm.
pub impl Show for Alg with fn output(self, logger) {
  write_nodes(logger, self.nodes)
}

///|
fn invert(nodes : Array[Node]) -> Array[Node] {
  let out = []
  for node in nodes.rev_iter() {
    out.push(
      match node {
        Turn(g, n) => Turn(g, -n)
        Group(a, n) => Group(a, -n)
        // [A, B]' is [B, A], and [A: B]' is [A: B']
        Commutator(a, b, n) => Commutator(b, a, n)
        Conjugate(a, b, n) => Conjugate(a, invert(b), n)
      },
    )
  }
  out
}

///|
/// The algorithm that undoes this one. Commutators and conjugates stay short.
pub fn Alg::inverse(self : Alg) -> Alg {
  { nodes: invert(self.nodes) }
}

///|
fn expand_into(out : Array[Turn], nodes : Array[Node]) -> Unit {
  for node in nodes {
    match node {
      Turn(grip, n) => {
        let turns = (n % 4 + 4) % 4
        if turns != 0 {
          out.push({ grip, turns })
        }
      }
      Group(a, n) => repeat_into(out, a, n)
      Commutator(a, b, n) =>
        repeat_into(out, [..a, ..b, ..invert(a), ..invert(b)], n)
      Conjugate(a, b, n) => repeat_into(out, [..a, ..b, ..invert(a)], n)
    }
  }
}

///|
fn repeat_into(out : Array[Turn], nodes : Array[Node], n : Int) -> Unit {
  let nodes = if n < 0 { invert(nodes) } else { nodes }
  for _ in 0..<n.abs() {
    expand_into(out, nodes)
  }
}

///|
/// All turns one by one, with every bracket worked out.
pub fn Alg::expand(self : Alg) -> Array[Turn] {
  let out = []
  expand_into(out, self.nodes)
  out
}

///|
fn mirror_nodes(nodes : Array[Node]) -> Array[Node] {
  nodes.map(node => {
    match node {
      Turn(g, n) =>
        match g {
          Outer(f) => Turn(Outer(mirror_face(f)), -n)
          Wide(f) => Turn(Wide(mirror_face(f)), -n)
          // the mirror stands across this axis, so these look the same
          M | X => Turn(g, n)
          _ => Turn(g, -n)
        }
      Group(a, n) => Group(mirror_nodes(a), n)
      Commutator(a, b, n) => Commutator(mirror_nodes(a), mirror_nodes(b), n)
      Conjugate(a, b, n) => Conjugate(mirror_nodes(a), mirror_nodes(b), n)
    }
  })
}

///|
fn mirror_face(f : @mooncube.Face) -> @mooncube.Face {
  match f {
    R => L
    L => R
    _ => f
  }
}

///|
/// The same algorithm for the other hand: left and right change places.
pub fn Alg::mirror(self : Alg) -> Alg {
  { nodes: mirror_nodes(self.nodes) }
}
