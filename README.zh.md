# mooncube

[English](README.mbt.md)

用纯 MoonBit 写的魔方工具库，不依赖别的包。写一个魔方程序要用到的，这里都有：
从照片的颜色认出魔方、检查有没有录错、约 20 步还原、按新手的方法一步步讲解，再把过程画出来。

![一个打乱的还原过程，每一步一张图](docs/solution.svg)

| 包 | 用来做什么 |
| --- | --- |
| `mooncube` | 魔方状态、转动、54 个色块的读写和报错、48 种对称 |
| `mooncube/notation` | 读写魔方公式：`Rw`、`M'`、`y2`、`(R U R' U')3`、`[R, U]`、`[F: [R, U]]` |
| `mooncube/solver` | 二阶段还原算法，随机状态打乱 |
| `mooncube/teach` | 层先法分步讲解（中文、英文），以及对一份解法的复盘 |
| `mooncube/scan` | 由 54 个颜色找出最吻合的魔方，不用事先校准 |
| `mooncube/draw` | SVG 图（展开图、立体图、带箭头的步骤图），终端彩色显示 |

所有 MoonBit 后端都能用。还原要用的表在启动时现算，不用附带数据文件。

## 安装

```sh
moon add xsq671416-glitch/mooncube
```

在 `moon.pkg` 里写上要用的包：

```
import {
  "xsq671416-glitch/mooncube",
  "xsq671416-glitch/mooncube/notation",
  "xsq671416-glitch/mooncube/solver",
}
```

## 还原

```mbt nocheck
let cube = @notation.parse("R U2 F' L D B2").apply(@mooncube.Cube::solved())
let solver = @solver.Solver::new()   // 建表要一点时间，建好留着反复用
let moves = solver.solve(cube)       // 约 20 步
```

`goal` 是“够短就停”的步数，`effort` 是最多找多久：

```mbt nocheck
solver.solve(cube, goal=22)                  // 快
solver.solve(cube, goal=18, effort=3000000)  // 多找一会儿，争取更短
```

## 检查录入的魔方

字母表示和哪个中心块同色，按 U R F D L B 的顺序，每一面一行一行地读。
录错了会说明错在哪里，比如某个颜色多了一块、某个角的三种颜色不可能碰在一起、
有一个角被拧过、有两块被装反了。

## 从照片认魔方

给 `@scan.read` 每个色块一个颜色（比如色块中间的平均色）。灯光下红和橙、白和黄很容易看混，
所以这里不是一块一块地猜，而是在所有“真的存在”的魔方里，找出和 54 个颜色最吻合的那一个，
同时推算出每一面有多亮。

用 100 个随机魔方测试（加噪点，有的面暗到只剩 45% 的亮度），认对 97 个；
每个色块各自取最接近的中心色，只能认对 2 个。

## 教学

`@teach.lessons` 按新手学的层先法还原，每一步都有：处在哪个阶段、先怎么转到位、做哪一组转动、
为什么这样做。`@teach.next_lesson` 只给下一步，适合跟着真魔方走的程序。
`@teach.review` 反过来，看别人的一份解法，说出十字、前两层、顶层各步分别在第几步完成。

## 画图

```mbt nocheck
@draw.net(cube)          // 展开图
@draw.solid(cube, turn~) // 立体图，可以带一个转动箭头
@draw.sheet(cube, alg)   // 每一步一张图
@draw.terminal(cube)     // 终端里显示
```

## 命令行

```sh
moon run cmd/mooncube -- solve "R U2 F' L D B2"
moon run cmd/mooncube -- teach --zh "R U2 F' L D B2"
moon run cmd/mooncube -- scramble -n 5
moon run cmd/mooncube -- draw --solution "R U2 F' L D B2" > solution.svg
moon run cmd/mooncube -- review "R U F" "F' U' R'"
moon run cmd/mooncube -- check UUUUUUUUURRRRRRRRRFFFFFFFFFDDDDDDDDDLLLLLLLLLBBBBBBBBB
```

## 还原算法怎么做的

用的是 Kociemba 的二阶段思路。第一阶段把所有角块的扭转、棱块的翻转都消掉，
并让中层的四条棱回到中层；第二阶段只用不破坏这些条件的转动做完。
四张距离表（每张约一百万格）告诉搜索哪些路已经不可能，可以早点放弃。
同一个魔方从三个方向、正着和倒着各看一遍，六路轮流搜，因为总有一路会比较早碰到短的解。

| `goal` | 魔方个数 | 平均 | 最长 | 每个用时 |
| --- | --- | --- | --- | --- |
| 22 | 1000 | 20.05 步 | 22 | 28 毫秒 |
| 20（默认） | 1000 | 19.77 步 | 21 | 68 毫秒 |
| 19 | 200 | 19.47 步 | 21 | 284 毫秒 |

随机状态，JavaScript 后端（Node 22），一台很小的云主机。建表约一秒，只建一次。

## 不做什么

- 只支持三阶魔方。
- 不保证给出的是最短解。
- 不管中心块的朝向（带图案的魔方才需要）。
- `scan` 从颜色开始，在照片里找出色块的位置要由程序自己做。

## 可以点着玩的页面

`web/` 里有给 JavaScript 用的函数，和一个会转动的 3D 魔方页面。可以看电脑用约 20 步还原，可以跟着新手方法一步步学（每一步都有大白话），也可以自己动手：按住一格拨，那一层就跟着手指转。还原好以后会告诉你每一段走了几步，能回放，也能和电脑的解法比；以前的成绩留在浏览器里。运行：

```sh
moon build --target js --release
cp _build/js/release/build/web/web.js web/
python3 -m http.server -d web
```

## 开发

```sh
moon check --target all
moon test
```

大部分代码和测试由 AI 助手（Claude）在作者的指导下编写，每次改动都会自动跑上面这些检查。

## 许可证

Apache-2.0
