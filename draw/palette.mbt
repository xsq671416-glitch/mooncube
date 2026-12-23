///|
/// Colours and colour names of the six centres, in the order U R F D L B.
pub(all) struct Palette {
  /// CSS colours
  colors : FixedArray[String]
  english : FixedArray[String]
  chinese : FixedArray[String]
  /// for stickers that are left out
  grey : String
  /// the plastic between the stickers
  body : String
}

///|
/// White on top and green in front, as in competitions.
pub fn Palette::new() -> Palette {
  {
    colors: ["#f7f7f5", "#c8313a", "#1f9d55", "#f5cf2c", "#f08a24", "#2461c2"],
    english: ["white", "red", "green", "yellow", "orange", "blue"],
    chinese: ["白", "红", "绿", "黄", "橙", "蓝"],
    grey: "#9aa0a8",
    body: "#1b1d22",
  }
}

///|
pub fn Palette::color(self : Palette, face : @mooncube.Face) -> String {
  self.colors[face.index()]
}
