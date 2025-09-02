#import "@preview/cuti:0.3.0": show-cn-fakebold
#import "@preview/lovelace:0.3.0": pseudocode, no-number, indent
#import "@preview/fletcher:0.5.3": diagram as fletcher_diagram
#import "@preview/diagraph:0.3.0": raw-render, render


#let font_size = (
  chuhao : 42pt,
  xiaochu: 36pt,
  yi     : 26pt,
  xiaoyi : 24pt,
  er     : 22pt,
  xiaoer : 18pt,
  san    : 16pt,
  xiaosan: 15pt,
  si     : 14pt,
  zhongsi: 13pt,
  xiaosi : 12pt,
  wu     : 10.5pt,
  xiaowu : 9pt,
  liu    : 7.5pt,
  xiaoliu: 6.5pt,
  qi     : 5.5pt,
  xiaoqi : 5pt,
)
#let font = (
  fangsong: ("Times New Roman", "FangSong"),
  song    : ("Times New Roman", "SimSun"),
  hei     : ("Times New Roman", "SimHei"),
  kai     : ("Times New Roman", "SimKai"),
  code    : ("New Computer Modern Mono", "Times New Roman", "SimSun"),
)
#let fakepar = context{
  let b = par(box())
  b
  v(-measure(b + b).height)
}


#let numbering-figure(kind: auto, ..nums) = {
  context {
    let num = nums.at(0)
    let figs = query(
      selector(figure)
    ).filter(fig => fig.kind == kind)
    let heads = query(
      heading.where(level: 1)
      .before(figs.at(num - 1).location())
    )
    let head_pos = heads.last().location().position()
    let before_count = 0
    for fig in figs {
      let pos = fig.location().position()
      if (
        pos.page < head_pos.page
        or (
          pos.page == head_pos.page
          and pos.y < head_pos.y
        )
      ) {
        before_count += 1
      } else {
        break
      }
    }
    str(heads.len()) + "-" + str(num - before_count)
  }
}


#let algorithm(
  caption: none,
  title: none,
  inputs: (:),
  outputs: (:),
  ..children
) = {
  let headers = ()
  // add headers such as Input: ... and Output: ...
  for (prefix, dict) in (
    ("Input", inputs),
    ("Output", outputs)
  ) {
    if dict.len() > 0 {
      headers.push(
        no-number()[#strong(prefix)]
      )
      headers.push(
        indent(
          ..dict.pairs().map(
            ((k, v)) => no-number()[#raw(k): #v]
          )
        )
      )
    }
  }
  if headers.len() > 0 {
    headers.push(no-number()[])
  }
  return figure(
    caption: if caption == none { title } else { caption },
    kind: "algorithm",
    supplement: [算法],
    numbering: numbering-figure.with(kind: "algorithm")
  )[
    #pseudocode(
      booktabs: true,
      title: [*Algorithm:* ] + title + h(1fr),
      ..headers,
      ..children
    )
  ]
}


#let diagraph(
  dot,
  labels: (:),
  xlabels: (:),
  edges: (:),
  clusters: (:),
) = {
  return align(center)[
    #raw-render(
      dot,
      labels: labels,
      xlabels: xlabels,
      edges: edges,
      clusters: clusters,
    )
  ] + fakepar
}


#let chinese_outline(depth: none) = {
  align(center)[
    #text(
      font: font.hei,
      size: font_size.xiaosan,
    )[目#h(1em)录]
  ]

  set text(font: font.song, size: font_size.xiaosi)
  // 临时取消目录的首行缩进
  set par(leading: 1em, first-line-indent: 0pt)
  context {
    let before_headings = query(
      heading.where(outlined: true).before(here())
    )
    let elements = query(heading.where(outlined: true))
    for el in elements {
      if depth != none {
        if el.level > depth {
          continue
        }
      }

      // 是否有 el 位于前面，前面的目录中用拉丁数字，后面的用阿拉伯数字
      let before_toc = before_headings.find(
        (one) => {one.body == el.body}
      ) != none
      let page_num = if before_toc {
        numbering("I", counter(page).at(el.location()).first())
      } else {
        counter(page).at(el.location()).first()
      }

      link(el.location())[#{
        // acknoledgement has no numbering
        let chapt_num = if el.numbering != none {
          numbering(el.numbering, ..counter(heading).at(el.location()))
        } else {none}

        h((el.depth - 1) * 1em)
        if el.level == 1 {
          set text(font: font.hei)
          if chapt_num != none {
            chapt_num
            h(2em)
          }
          el.body
        } else {
          chapt_num
          h(1em)
          el.body
        }
      }]

      // 填充 ......
      box(width: 1fr, h(0.5em) + box(width: 1fr, repeat[.]) + h(0.5em))
      str(page_num)
      linebreak()
    }
  }
  // pagebreak()
}

#let paper(
  title: "",
  authors: (),
  abstract_zh: none,
  keywords_zh: (),
  abstract_en: none,
  keywords_en: (),
  toc: false,
  bib: none,
  body
) = {
  set page(
    paper: "a4",
    margin: (
      top: 2.54cm,
      bottom: 2.54cm,
      left: 3.18cm,
      right: 3.18cm
    )
  )

  set document(
    author: authors,
    title: title,
  )

  // 修复中文因换行产生的空格
  show regex("[\p{sc=Hani} 。 ； ， ： “ ”（ ） 、 ？ 《 》] [\p{sc=Hani} 。 ； ， ： “ ”（ ） 、 ？ 《 》]"): it => {
    let (a, _, b) = it.text.clusters()
    a + b
  }

  // 修复中文字体无法加粗
  show: show-cn-fakebold

  set text(
    font: font.song,
    size: font_size.xiaosi,
    lang: "zh",
    region: "cn"
  )

  set page(
    numbering: "I",
    number-align: center
  )

  // Title
  align(center)[
    #set text(font: font.hei, weight: "bold", size: font_size.er)
    #title
    #v(0.5em)
  ]

  set heading(numbering: "1.1")
  show heading.where(level: 1): set heading(numbering: "第一章")
  show heading: it => {
    set text(font: font.hei)
    set block(above: 1em, below: 1em)
    if it.level == 1 {
      pagebreak()
      set align(center)
      set text(size: font_size.xiaosan)
      it
    } else if it.level == 2 {
      set text(size: font_size.si)
      it
    } else if it.level == 3 {
      set text(size: font_size.si)
      it
    } else {
      set text(size: font_size.xiaosi)
      it
    }
  }

  set par(
    justify: true,
    leading: 10pt,
    first-line-indent: 2em
  )

  // 修复首段缩进错误
  show math.equation.where(block: true): it => it+fakepar // 公式后缩进
  show heading: it => it+fakepar // 标题后缩进
  show figure: it => it+fakepar // 图表后缩进
  show enum: it => it+fakepar
  show list: it => it+fakepar
  show grid: it => it+fakepar

  // Abstract
  if abstract_zh != none [
    #align(center)[
      #heading(numbering: none, level: 1)[摘要]
    ]

    #abstract_zh

    #if keywords_zh != () {
      par(first-line-indent: none)[
        *关键字：*#keywords_zh.join("; ")
      ]
    }
    #pagebreak()
  ]
  if abstract_en != none [
    #align(center)[
      #heading(numbering: none, level: 1)[Abstract]
    ]

    #abstract_en

    #if keywords_en != () {
      par(first-line-indent: none)[
        *Keywords:*#keywords_en.join("; ")
      ]
    }
    #pagebreak()
  ]

  if toc {
    chinese_outline()
    pagebreak(weak: true)
  }

  // reset page to 1 and set numbering of page to "1"
  counter(page).update(1)
  set page(numbering: "1")

  set math.equation(numbering: (..nums) => {
    let num = nums.at(0)
    context {
      let eqs = query(
        math.equation.where(block: true),
      )
      let heads = query(
        heading.where(level: 1)
        .before(eqs.at(num - 1).location())
      )
      let head_pos = heads.last().location().position()
      let before_count = 0
      for eq in eqs {
        let pos = eq.location().position()
        if (
          pos.page < head_pos.page
          or (
            pos.page == head_pos.page
            and pos.y < head_pos.y
          )
        ) {
          before_count += 1
        } else {
          break
        }
      }
      "(" + str(heads.len()) + "-" + str(num - before_count) + ")"
    }
  })


  show figure.where(kind: image): set figure(numbering: numbering-figure.with(kind: image))
  show figure.where(kind: table): set figure(numbering: numbering-figure.with(kind: table))
  show figure.where(kind: table): set figure.caption(position: top)

  set footnote(numbering: "①")
  show footnote: it => {
    set text(font: font.song, size: font_size.xiaowu)
    it
  }
  set enum(indent: 2em, numbering: "(1)")
  set list(indent: 2em)
  set figure(gap: 0.8cm)
  show figure: set align(center)
  show figure: set block(breakable: true)
  show figure.where(kind: image): set block(breakable: false)

  body

  if bib != none {
    heading(numbering: none, level: 1)[参考文献]
    bibliography(
      bib,
      style: "gb-7714-2015-numeric",
      title: none
    )
  }
}
