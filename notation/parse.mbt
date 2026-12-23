///|
/// Why a text is not an algorithm. The number is the position of the
/// character, counted from 0.
pub(all) suberror ParseError {
  Unexpected(Int32, Char)
  /// A bracket was opened here and never closed.
  Unclosed(Int32)
  /// `[A]`: a comma or a colon is needed.
  NeedsTwoParts(Int32)
}

///|
pub impl Show for ParseError with fn output(self, logger) {
  let s = match self {
    Unexpected(i, c) => "character \{i + 1}: '\{c}' is not cube notation"
    Unclosed(i) => "character \{i + 1}: this bracket is never closed"
    NeedsTwoParts(i) =>
      "character \{i + 1}: write [A, B] or [A: B] inside square brackets"
  }
  logger.write_string(s)
}

///|
priv struct Reader {
  text : Array[Char]
  mut pos : Int32
}

///|
fn Reader::peek(self : Reader) -> Char? {
  self.text.get(self.pos)
}

///|
/// Jumps over white space and `// comments`.
fn Reader::skip(self : Reader) -> Unit {
  while self.peek() is Some(c) {
    match c {
      ' ' | '\n' | '\r' | '\t' | '\u{3000}' => self.pos += 1
      '/' if self.text.get(self.pos + 1) is Some('/') =>
        while self.peek() is Some(c) && c != '\n' {
          self.pos += 1
        }
      _ => break
    }
  }
}

///|
/// The part behind a letter or a bracket: `2`, `'`, `2'` or nothing.
fn Reader::amount(self : Reader) -> Int32 {
  let mut n = 0
  let mut any = false
  while self.peek() is Some('0'..<='9' as c) && n < 1000 {
    n = n * 10 + (c.to_int() - '0'.to_int())
    any = true
    self.pos += 1
  }
  if !any {
    n = 1
  }
  if self.peek() is Some('\'' | '’' | '‘' | '′' | '`') {
    self.pos += 1
    n = -n
  }
  n
}

///|
fn grip_of(c : Char) -> Grip? {
  match c {
    'U' => Some(Outer(U))
    'R' => Some(Outer(R))
    'F' => Some(Outer(F))
    'D' => Some(Outer(D))
    'L' => Some(Outer(L))
    'B' => Some(Outer(B))
    'u' => Some(Wide(U))
    'r' => Some(Wide(R))
    'f' => Some(Wide(F))
    'd' => Some(Wide(D))
    'l' => Some(Wide(L))
    'b' => Some(Wide(B))
    'M' => Some(M)
    'E' => Some(E)
    'S' => Some(S)
    'x' => Some(X)
    'y' => Some(Y)
    'z' => Some(Z)
    _ => None
  }
}

///|
fn Reader::nodes(self : Reader) -> Array[Node] raise ParseError {
  let out = []
  for ;; {
    self.skip()
    let start = self.pos
    match self.peek() {
      None | Some(')' | ']' | ',' | ':') => break
      Some('(') => {
        self.pos += 1
        let inside = self.nodes()
        self.close(')', start)
        out.push(Group(inside, self.amount()))
      }
      Some('[') => {
        self.pos += 1
        let a = self.nodes()
        let colon = match self.peek() {
          Some(',') => false
          Some(':') => true
          Some(']') => raise NeedsTwoParts(start)
          Some(c) => raise Unexpected(self.pos, c)
          None => raise Unclosed(start)
        }
        self.pos += 1
        let b = self.nodes()
        self.close(']', start)
        let n = self.amount()
        out.push(if colon { Conjugate(a, b, n) } else { Commutator(a, b, n) })
      }
      Some(c) => {
        guard grip_of(c) is Some(grip) else { raise Unexpected(start, c) }
        self.pos += 1
        let grip = match (grip, self.peek()) {
          (Outer(f), Some('w')) => {
            self.pos += 1
            Wide(f)
          }
          _ => grip
        }
        out.push(Turn(grip, self.amount()))
      }
    }
  }
  out
}

///|
fn Reader::close(
  self : Reader,
  c : Char,
  start : Int32,
) -> Unit raise ParseError {
  match self.peek() {
    Some(d) if d == c => self.pos += 1
    Some(d) => raise Unexpected(self.pos, d)
    None => raise Unclosed(start)
  }
}

///|
/// Reads cube notation: `R U2 F'`, wide turns `Rw` or `r`, middle layers
/// `M E S`, rotations `x y z`, repeats `(R U R' U')3`, commutators `[A, B]`,
/// conjugates `[A: B]` and `// comments`.
pub fn parse(text : StringView) -> Alg raise ParseError {
  let r : Reader = { text: text.iter().collect(), pos: 0, }
  let nodes = r.nodes()
  if r.peek() is Some(c) {
    raise Unexpected(r.pos, c)
  }
  { nodes, }
}
