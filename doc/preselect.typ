#import "@preview/fletcher:0.5.1": diagram, node, edge, shapes
#import "@preview/lovelace:0.3.0": no-number, indent, pseudocode


#let core = block()[
= 预分选

预分选作为主分选之前的步骤，主要作用在于借助与已有的雷达数据库，
提前提取出部分雷达，降低后续主分选的难度，也大大减少了主分选的时间。

大致的流程如下：

#diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
        pos: (0, 0),
        label: [PDW, EDW_lib],
        stroke: 0pt
    ),
    edge("-|>"),
    node(
        pos: (0, 1),
        label: [
            计算EDW_lib的中记录的EDW数量length\
            初始化循环变量i=0
        ],
        corner-radius: 2pt,
    ),
    edge("-|>"),
    node(
        pos: (0, 2),
        label: [$i<"length"$],
        corner-radius: 2pt,
        shape: shapes.diamond
    ),
    edge(
        (0, 2), (1, 2),
        "-|>",
        label: [No],
        label-pos: 0.2
    ),
    node(
        pos: (1, 2),
        label: [*End*],
        corner-radius: 2pt
    ),
    edge(
        (0, 2), (0, 3),
        "-|>",
        label: [Yes],
        label-pos: 0.2
    ),
    node(
        pos: (0, 3),
        label: [
            提取PDW中与EDW_lib[i]保存数据相近的部分，\
            记作part
        ],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 4),
        label: [
            计算part的pri，\
            判断是否满足一定条件
        ],
        corner-radius: 2pt,
        shape: shapes.diamond
    ),
    edge(
        (0, 4), (1, 4), (1, 6), (0, 6),
        "-|>",
        label: [No],
        label-pos: 0.2
    ),
    edge(
        (0, 4), (0, 5),
        "-|>",
        label: [Yes],
        label-pos: 0.2
    ),
    node(
        pos: (0, 5),
        label: [将part与EDW_lib[i]视作同一部雷达],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 6),
        label: [$i+=1$],
        corner-radius: 2pt
    ),
    edge(
        (0, 6), (-1, 6), (-1, 2), (0, 2),
        "-|>"
    )
)

接下来详细介绍上图中的细节，首先如何提取PDW中与EDW库中接近的部分,
主要是通过设置一个容许误差值，比较PDW中脉冲的RF,PW和EDW库中保存的RF,PW，
若在设置的误差范围内，则判定为接近。
$ abs("PDW"."RF" - "EDW"."RF") < "threshold"_"RF" and abs("PDW"."PW" - "EDW"."PW") < "threshold"_"PW" $

其次是在对提取出的部分计算pri并判断其是否满足条件，这个条件是什么，
其实是将pri与EDW中保存的pri有效值进行对比，计算EDW中pri有效值在计算出来的pri中的占比，
当占比超过特定阈值，则判定其满足条件，这一步可以有效防止发生错误的预提取。

#pseudocode(booktabs: true, title: [*Algorithm*: 计算pri有效值在某pri序列中的占比],
    no-number[*Input*:],
    indent(
        no-number[pri(n): PDW提取出脉冲的pri序列],
        no-number[pri_valid_list: EDW中的pri有效值列表],
    ),
    no-number[*Output*:],
    indent(
        no-number[perc: 占比值]
    ),
    no-number[],
    [num = 0],
    [*for* $i=0$ *to* $n$ *do*],
    indent(
        [*if* pri(i) *in* pri_valid_list *then*],
        indent(
            [num += 1],
        ),
        [*end if*]
    ),
    [*end for*],
    [*return* num / n]
)

默认情况下$"threshold"_"rf"$设定为10，$"threshold"_"pw"$设定为1.5，pri占比的阈值设定为0.9。

预分选过后，剩余的脉冲再送入后续的主分选流程。
]


#core
