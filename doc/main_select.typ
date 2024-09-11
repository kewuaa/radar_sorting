#import "@preview/fletcher:0.5.1": diagram, node, edge, shapes

#import "pulse_correlation.typ" as pulse_correlation


#let core = block()[
= 主分选

主分选的步骤主要为：

+ DBSCAN聚类
+ 雷达提取：
    + 脉冲关联提取
    + 剩余脉冲处理

流程图如下：

#diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
        pos: (0, 0),
        label: [PDW],
        stroke: 0pt
    ),
    edge("-|>"),
    node(
        pos: (0, 1),
        label: [归一化DOA,RF,PA记作norm_data],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 2),
        label: [
            对norm_data做DBSCAN聚类\
            得到一系列簇clusters
        ],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 3),
        label: [根据DOA对clusters中的簇进行合并],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 4),
        label: [
            初始化循环变量$i = 0$，\
            计算簇的数量cluster_num
        ],
        corner-radius: 2pt,
    ),
    edge("-|>"),
    node(
        pos: (0, 5),
        label: [$i < "cluster_num"$],
        shape: shapes.diamond
    ),
    edge(
        (0, 5), (0, 6),
        "-|>",
        label: [Yes],
        label-pos: 0.2
    ),
    node(
        pos: (0, 6),
        label: [
            使用脉冲关联法提取脉冲，\
            并计算剩余脉冲数量remained_num
        ],
        stroke: yellow,
        corner-radius: 2pt,
    ),
    edge(
        (0, 5), (1, 5),
        "-|>",
        label: [No],
        label-pos: 0.2,
    ),
    node(
        pos: (1, 5),
        label: [*End*],
        corner-radius: 2pt
    ),
    edge(
        (0, 6), (0, 7),
        "-|>"
    ),
    node(
        pos: (0, 7),
        label: [
            判断remained_num\
            是否超过某个阈值
        ],
        shape: shapes.diamond
    ),
    edge(
        (0, 7), (0, 8),
        "-|>",
        label: [Yes],
        label-pos: 0.2
    ),
    node(
        pos: (0, 8),
        label: [
            去除剩余脉冲中的异常值\
            后提取为抖动雷达
        ],
        corner-radius: 2pt
    ),
    edge(
        (0, 7), (1, 7), (1, 9), (0, 9),
        "-|>",
        label: [No],
        label-pos: 0.2
    ),
    edge(
        (0, 8), (0, 9),
        "-|>",
    ),
    node(
        pos: (0, 9),
        label: [$i += 1$],
        corner-radius: 2pt,
    ),
    //
    edge(
        (0, 9), (-1, 9), (-1, 5), (0, 5),
        "-|>"
    ),
    node(
        enclose: ((0, 1), (0, 2), (0, 3)),
        inset: 20pt,
        snap: false,
        stroke: teal,
    ),
    node(
        pos: (1, 2),
        label: [#text(teal)[DBSCAN聚类]],
        stroke: 0pt,
    ),
    node(
        enclose: ((0, 6), (0, 7), (0, 8)),
        inset: 20pt,
        snap: false,
        stroke: teal,
    ),
    node(
        pos: (1, 6),
        label: [#text(teal)[雷达提取]],
        stroke: 0pt,
    ),
    node(
        enclose: ((0, 6.7), (0, 8)),
        inset: 10pt,
        snap: false,
        stroke: yellow,
    ),
    node(
        pos: (0.5, 7.5),
        label: [#text(yellow)[剩余脉冲处理]],
        stroke: 0pt
    )
)

== DBSCAN聚类

首先为了方便DBSCAN聚类，对DOA,PW,PA做归一化，
$ "DOA"_norm = ("DOA" - min("DOA")) / (max("DOA") - min("DOA")) $
$ "PW"_norm = ("PW" - min("PW")) / (max("PW") - min("PW")) $
$ "PA"_norm = ("PA" - min("PA")) / (max("PA") - min("PA")) $
然后对归一化后的DOA,PW,PA进行DBSCAN，并且由于DOA在$0-360$之间，且实际上0和360是相邻的，
故需要根据DOA对DBSCAN得到的簇进行合并。
判断两个簇是否需要合并的过程如下：

#diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
        pos: (0, 0),
        label: [cluster1, cluster2],
        stroke: 0pt
    ),
    edge("-|>"),
    node(
        pos: (0, 1),
        label: [
            分别计算DOA和RF的均值\
            记作doa1,doa2和rf1,rf2
        ],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 2),
        label: [
            $abs("doa1" - "doa2") > 300$\
            $and$\
            $abs("rf1" - "rf2") < 2000$
        ],
        corner-radius: 2pt,
        shape: shapes.diamond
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
        计算DOA的真实差值

        real_diff = doa1 + doa2 - 360
        ]
    ),
    edge(
        (0, 2), (2, 2),
        "-|>",
        label: [No],
        label-pos: 0.2
    ),
    node(
        pos: (2, 2),
        label: [
            $abs("doa1" - "doa2") < 6$\
            $and$\
            $abs("rf1" - "rf2") < 200$
        ],
        shape: shapes.diamond,
    ),
    edge(
        (0, 3), (0, 4),
        "-|>",
    ),
    node(
        pos: (0, 4),
        label: [real_diff < 10],
        shape: shapes.diamond,
    ),
    node(
        pos: (1, 4),
        label: [需要合并],
        corner-radius: 2pt
    ),
    edge(
        (0, 4), (1, 4),
        "-|>",
        label: [Yes],
        label-pos: 0.2
    ),
    edge(
        (2, 2), (2, 4), (1, 4),
        "-|>",
        label: [Yes],
        label-pos: 0.2
    ),
)

其中DBSCAN的最小聚类数默认为4，领域半径eps设置为0.15，使用欧式距离进行距离度量。

前面的DBSCAN只是进行了一次”粗提取“，接下来需要做的就是对每个簇进行”细提取“，使用的方法就是脉冲关联法。

== 雷达提取

=== 脉冲关联提取

==== 介绍

#pulse_correlation.description

==== 原理

#pulse_correlation.principle

=== 剩余脉冲处理

由于脉冲关联法无法提取抖动雷达，故对簇使用脉冲关联法提取过后，抖动雷达可能会剩余，
故需要对剩余脉冲进行处理，若剩余脉冲数量超过某个阈值，则认为他们属于抖动雷达，
进行一次异常值剔除后提取作为抖动雷达。
默认情况下阈值设置为25。
]


#core
