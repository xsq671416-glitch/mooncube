///|
#derive(Eq)
pub(all) enum Language {
  English
  Chinese
}

///|
/// Name of the stage in the given language.
pub fn Stage::title(self : Stage, language~ : Language = English) -> String {
  if language == English {
    return self.to_string()
  }
  match self {
    Cross => "底层十字"
    FirstLayer => "底层角块"
    SecondLayer => "中层棱块"
    TopCross => "顶层十字"
    TopFace => "顶面同色"
    TopCorners => "顶层角块归位"
    TopEdges => "顶层棱块归位"
  }
}

///|
/// Says in plain words what to look for and why the turns work.
///
/// `name` turns a face into the word used for it, normally the colour of its
/// centre. Without it the letters U R F D L B are used.
pub fn Lesson::explain(
  self : Lesson,
  language~ : Language = English,
  name~ : (@mooncube.Face) -> String = f => f.to_string(),
) -> String {
  let english = language == English
  let piece = {
    let sb = StringBuilder()
    for i, f in self.piece {
      if i > 0 && english {
        sb.write_char('-')
      }
      sb.write_string(name(f))
    }
    sb.to_string()
  }
  // the colour of the bottom layer, for the corners of that layer
  let first = match self.piece {
    [f, ..] => name(f)
    [] => ""
  }
  if english {
    match self.case {
      CrossEdge =>
        "Bring the \{piece} edge down next to its centre. Edges of the cross that are done already stay done."
      CornerRight =>
        "The \{piece} corner is right above its place and \{first} looks to the right. R lifts the empty place up, U pushes the corner into it, R' takes both down."
      CornerFront =>
        "The \{piece} corner is right above its place and \{first} looks to the front. This is the same trick from the other side: F' lifts the place, U' pushes the corner in, F takes both down."
      CornerUp =>
        "The \{piece} corner is right above its place but \{first} looks up. R U2 R' U' tips it over, then R U R' puts it in as usual."
      CornerOut =>
        "The \{piece} corner is already at the bottom, but not the way it should be. Lift it out first."
      EdgeRight =>
        "The front sticker of the \{piece} edge matches the centre and the edge has to go down to the right. First move it away, take out the corner in front of its place, join the two at the top, then put them back together."
      EdgeLeft =>
        "The front sticker of the \{piece} edge matches the centre and the edge has to go down to the left. It is the mirror image of the turns for the right side."
      EdgeOut =>
        "The \{piece} edge is in the middle layer but not where it belongs. Put any other edge into that place to push it out."
      Dot =>
        "No edge shows the top colour. These turns flip two of them, so do them once and look again."
      Elbow =>
        "Two neighbouring edges show the top colour. Hold them at the back and on the left; the turns flip the other two."
      Line =>
        "Two opposite edges show the top colour. Hold the line from left to right; the turns flip the other two."
      NoCorner =>
        "No corner shows the top colour. Turn the top until the front left corner shows it on its left side, do the turns and look again."
      OneCorner =>
        "One corner shows the top colour. Hold it at the front left. The turns twist the other three; if the top is not finished after that, look again."
      TwoCorners =>
        "Two corners show the top colour. Turn the top until the front left corner shows it at the front, do the turns and look again."
      Pair =>
        "Two corners on one side have the same colour there, so they stand right. Hold them on the left; the turns exchange the two on the right."
      NoPair =>
        "No side has two equal corners. Do the turns from any side, then there will be one."
      ThreeEdges =>
        "One edge matches its corners. Hold it at the back; the turns send the other three round in a circle."
      FourEdges =>
        "No edge matches its corners. Do the turns from any side, then one of them will."
      LastTurn => "Turn the top layer until everything matches."
    }
  } else {
    match self.case {
      CrossEdge =>
        "把\{piece}棱块放到底层，挨着自己的中心块。已经放好的十字棱块不会被打乱。"
      CornerRight =>
        "\{piece}角块就在目标位置的正上方，\{first}朝右。R 把空位抬上来，U 把角块推进去，R' 再一起放下去。"
      CornerFront =>
        "\{piece}角块就在目标位置的正上方，\{first}朝前。道理和朝右时一样，换成从前面做：F' 抬起空位，U' 推进去，F 放下去。"
      CornerUp =>
        "\{piece}角块就在目标位置的正上方，但\{first}朝上。先用 R U2 R' U' 把它翻到侧面，再照常用 R U R' 放进去。"
      CornerOut =>
        "\{piece}角块已经在底层，但位置或方向不对，先把它取出来。"
      EdgeRight =>
        "\{piece}棱块前面的颜色已经和中心块对上，要放到右边。先把它移开，取出目标位置前面的角块，让两块在顶层碰头，再一起放回去。"
      EdgeLeft =>
        "\{piece}棱块前面的颜色已经和中心块对上，要放到左边。做法和放右边左右对称。"
      EdgeOut =>
        "\{piece}棱块在中层，但不在自己的位置。随便放一块进去，就能把它顶出来。"
      Dot =>
        "顶面没有一条棱块朝上。这组转动会翻好两条，做完再看。"
      Elbow =>
        "顶面有两条相邻的棱块朝上。把它们放在后面和左面，这组转动会翻好另外两条。"
      Line =>
        "顶面有两条相对的棱块朝上。让它们左右横放，这组转动会翻好另外两条。"
      NoCorner =>
        "没有一个角块的顶色朝上。转动顶层，让左前角的顶色朝左，做完再看。"
      OneCorner =>
        "只有一个角块的顶色朝上。把它放在左前方，这组转动会扭动另外三个；如果还没全好，就再看一次。"
      TwoCorners =>
        "有两个角块的顶色朝上。转动顶层，让左前角的顶色朝前，做完再看。"
      Pair =>
        "有一面的两个角块颜色相同，说明它们的顺序是对的。把这一面放在左边，这组转动会交换右边两个角块。"
      NoPair =>
        "四面都没有颜色相同的两个角块。随便从哪面做一次，就会出现一对。"
      ThreeEdges =>
        "有一条棱块和两边的角块颜色一致。把它放在后面，这组转动会让另外三条依次换位。"
      FourEdges =>
        "没有一条棱块对得上。随便从哪面做一次，就会有一条对上。"
      LastTurn => "转动顶层，直到每一面都对齐。"
    }
  }
}
