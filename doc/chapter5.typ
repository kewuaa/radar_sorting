#import "@preview/lovelace:0.3.0": no-number, indent, with-line-label
#import "@preview/fletcher:0.5.3": diagram, node, edge, shapes

#import "template.typ": algorithm, diagraph

= 复杂电磁环境中密集脉冲分选工程实现

$ "PDW"_i = {"TOA"_i, "DOA"_i, "RF"_i, "PW"_i, "PA"_i}#h(1em)i = 0,1,...,N $ <PDW_structure>
算法接受输入为如@PDW_structure 的PDW流和EDW数据库。PDW中各个字段具体见@PDW_introduce。
EDW数据库主要用于预分选，其中保存了雷达的关键信息，可看作
一个列表，包含多个条目，每个条目的结构如下

#figure(caption: [EDW数据库条目结构])[
  #table(
    columns: 3,
    [PRI_list], [RF_list], [PW_list],
    [脉冲重复间隔的有效值列表], [载波频率的有效值列表], [脉宽的有效值列表]
  )
]

对应`c++`中的结构体如下：
#figure(
  ```cpp
  struct EDWLib {
    std::vector<double> rf;
    std::vector<double> pw;
    std::vector<double> pri;
  }
  ```,
  caption: [EDW库数据条目]
) <EDWLibItem>

其中有效值列表的有效值顺序也有意义，并非随机的，如参差类型的参数，有效值列表的
顺序为有效值出现的先后顺序。

算法输出为标签数组和一个或多个EDW结构体，并会根据输出的EDW对EDW数据库进行更新。

标签数组为对应输入PDW流中每个脉冲的标签，用于区分每个脉冲的雷达归属，数组长度与
输入PDW流的长度一致。

EDW为辐射源描述字，用于描述一个辐射源。其数据格式定义如下：

#figure(caption: [EDW数据格式])[
  #set block(breakable: true)
  #set table.cell(align: horizon + center)
  #table(
    columns: 3,
    table.header(
      [], [名称], [说明],
    ),
    table.cell(rowspan: 6)[载频],
    [RF_min], [最小载波频率，单位：MHz],
    [RF_mean], [载波频率均值，单位：MHz],
    [RF_max], [最大载波频率，单位：MHz],
    [RF_list_size], [有效载波频率数量],
    [RF_list], [有效载波频率列表],
    [RF_mode], [载波频率变化模式],
    table.cell(rowspan: 7)[脉冲重复间隔], [PRI_min], [最小脉冲重复间隔，单位： $mu s$],
    [PRI_mean], [脉冲重复间隔均值，单位： $mu s$],
    [PRI_max], [最大脉冲重复间隔，单位： $mu s$],
    [PRI_list_size], [有效脉冲重复间隔数量],
    [PRI_list], [有效脉冲重复间隔列表],
    [PRI_T#footnote([类似@uneven_pri 提到的帧周期])], [脉冲重复间隔框架周期],
    [PRI_mode], [脉冲重复间隔变化模式],
    table.cell(rowspan: 6)[脉宽], [PW_min], [最小脉宽，单位：$mu s$],
    [PW_mean], [脉宽均值，单位：$mu s$],
    [PW_max], [最大脉宽，单位：$mu s$],
    [PW_list_size], [有效脉宽数量],
    [PW_list], [有效脉宽列表],
    [PW_mode], [脉宽变化模式],
    table.cell(rowspan: 2)[方位角], [DOA_mean], [方位角均值],
    [DOA_std], [方位角标准差],
    table.cell(rowspan: 2)[幅值], [PA_max], [最大幅值，单位：dbm],
    [PA_list], [幅值列表，单位：dbm],
    [脉冲数量], [pulse_num], [M个，生成当前EDW使用的PDW个数]
  )
] <EDW_table>

对应`c++`中的结构体如下：
#figure(
  ```cpp
  struct Detail {
    double min, mean, max;
    std::vector<double> list;
  };
  enum class Mode {
    Fixed,
    Slip,
    Uneven,
    Group,
    Jitter,
  };
  struct EDW {
    Detail pri, rf, pw;
    double doa, pa;
    size_t used_pdw_num;
    std::vector<uint64_t> id_list;
    Mode mode;
  }
  ```,
  caption: [EDW结构体]
) <EDW>

总体流程如下：

#figure(caption: [算法总体流程])[
  #diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      label: [PDW, EDW_lib],
      stroke: none,
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [EDW_lib是否为空],
      shape: shapes.diamond,
    ), edge("-|>", label: [*No*]),
    node(
      pos: (0, 2),
      label: [预分选],
    ), edge("-|>"),
    node(
      pos: (0, 3),
      label: [主分选],
    ), edge("-|>"),
    node(
      pos: (0, 4),
      label: [参数提取],
    ), edge("-|>"),
    node(
      pos: (0, 5),
      label: [更新EDW_lib],
    ), edge("-|>"),
    node(
      pos: (0, 6),
      corner-radius: 5pt,
      label: [*End*],
    ),

    edge((0, 1), "r,d,d,l", "-|>", label: [*Yes*], label-pos: 0.2),
  )
]

若输入EDW数据库非空，则根据EDW数据库先进行一次预分选，
反之直接进入主分选，随后将分选得到的结果进行参数提取，
并更新EDW数据库。

== 预分选

预分选作为主分选之前的步骤，主要作用在于借助与已有的雷达数据库，
提前提取出部分雷达，降低后续主分选的难度，也大大减少了主分选的时间。

流程如下：

#figure(caption: [预分选])[
  #diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      label: [PDW, EDW_lib],
      stroke: none
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [
        计算EDW_lib的中记录的EDW数量length\
        初始化循环变量i=0
      ],
    ), edge("-|>"),
    node(
      pos: (0, 2),
      shape: shapes.diamond,
      label: [$i<"length"$]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 3),
      label: [
        根据@near_algo 提取PDW中与EDW_lib[i]保存数据相近的部分，\
        记作part
      ],
    ), edge("-|>"),
    node(
      pos: (0, 4),
      label: [根据@cal_pri_perc 计算EDW_lib[i]的有效pri在part中的占比perc]
    ), edge("-|>"),
    node(
      pos: (0, 5),
      shape: shapes.diamond,
      label: [perc是否大于一定阈值]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 6),
      label: [给part打上EDW_lib[i]的对应标签]
    ), edge("-|>"),
    node(
      pos: (0, 7),
      label: [$i+=1$]
    ), edge("l,u,u,u,u,u,r", "-|>"),

    node(
      pos: (1, 2),
      label: [*End*],
    ), edge((0, 2), "r", "-|>", label: [*No*]),

    edge((0, 5), "r,d,d,l", "-|>", label: [*No*])
  )
]

接下来详细介绍上图中的细节，首先如何提取PDW中与EDW库中接近的部分,
主要是通过设置一个容许误差值，比较PDW中脉冲的RF,PW和EDW库中保存的RF,PW，
若在设置的误差范围内，则判定为接近。

$ abs("PDW"."RF" - "EDW"."RF") < "threshold"_"RF" and\
abs("PDW"."PW" - "EDW"."PW") < "threshold"_"PW" $ <near_algo>

其次是在对提取出的部分计算pri并判断其是否满足条件，这个条件是什么，
其实是将pri与EDW中保存的pri有效值进行对比，计算EDW中pri有效值在计算出来的pri中的占比，
当占比超过特定阈值，则判定其满足条件，这一步可以有效防止发生错误的预提取。

#algorithm(
    title: [计算pri有效值在某pri序列中的占比],
    inputs: (
      "pri(n)": [PDW提取出脉冲的pri序列 ```cpp // std::vector<double>```],
      pri_valid_list: [EDW中的pri有效值列表 ```cpp // std::vector<double>```]
    ),
    outputs: (
      perc: [占比值]
    ),
    [$"num" = 0$],
    [*for* $i=0$ *to* $n$ *do*],
    indent(
      [*if* $"pri"(i) in "pri_valid_list"$ *then*],
      indent(
        [num += 1],
      ),
      [*end if*]
    ),
    [*end for*],
    [*return* $"num" / n$]
) <cal_pri_perc>
函数声明如下
#figure(
  ```cpp
  double cal_pri_perc(
    std::vector<double>& pri,
    std::vector<pri>& pri_valid_list
  );
  ```,
  caption: [pri占比计算函数声明]
)

默认情况下$"threshold"_"rf"$设定为10，$"threshold"_"pw"$设定为1.5，pri占比的阈值设定为0.9。

预分选过后，剩余的脉冲再送入后续的主分选流程。

== 主分选

主分选的步骤如下：

#figure(
  diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      label: [DBSCAN聚类]
    ), edge("-|>"),
    node(
      pos: (1, 0),
      label: [脉冲关联提取]
    ), edge("-|>"),
    node(
      pos: (2, 0),
      label: [剩余脉冲处理]
    ),
    node(
      enclose: ((1, 0), (2, 0)),
      inset: 20pt,
      snap: false,
      stroke: yellow
    ),
    node(
      pos: (1.5, -0.5),
      label: [#text(yellow)[雷达提取]],
      stroke: none,
    )
  ),
  caption: [主分选总览]
)

流程图如下：

#figure(caption: [主分选])[
  #diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      label: [PDW],
      stroke: none
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [根据@normalize 归一化DOA,RF,PA记作norm_data],
    ), edge("-|>"),
    node(
      pos: (0, 2),
      label: [
        对norm_data做DBSCAN聚类\
        得到一系列簇clusters
      ],
    ), edge("-|>"),
    node(
      pos: (0, 3),
      label: [利用DOA根据@cluster_combine 对clusters中的簇进行合并],
    ), edge("-|>"),
    node(
      pos: (0, 4),
      label: [
        初始化循环变量$i = 0$，\
        计算簇的数量cluster_num
      ],
    ), edge("-|>"),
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
        根据@pulse_correlation_chapter 使用脉冲关联法提取脉冲，\
        并计算剩余脉冲数量remained_num
      ],
      stroke: yellow,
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
    ),
    edge(
      (0, 7), (1, 7), (1, 9), (0, 9),
      "-|>",
      label: [*No*],
      label-pos: 0.2
    ),
    edge(
      (0, 8), (0, 9),
      "-|>",
    ),
    node(
      pos: (0, 9),
      label: [$i += 1$],
    ),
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
      stroke: none,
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
      stroke: none,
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
      stroke: none
    )
  )
]

=== DBSCAN聚类

聚类使用DOA，RF，PA三个特征，并且为了方便聚类，还需要对他们进行一次归一化，
归一化方式如下：

$ "down" &= min("origin_data") \
"up" &= max("origin_data") \
"norm_data" &= ("data" - "down") / ("up" - "down")
$ <normalize>

其中`origin_data`表示预分选之前的原始数据，使用原始数据的上下边界对预分选后的数据进行
归一化，有利于保留数据的尺度特征，避免尺度特征发生变化后导致聚类结果异常。

其中DBSCAN的最小聚类数默认为4,邻域半径设置为0.15,使用欧式距离进行距离度量。

此外，由于到打角度DOA具有0和360等价的特殊性，还需要对DBSCAN得到的簇进行合并，
具体方式如下：

#figure(caption: [聚类合并])[
  #diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      label: [cluster1, cluster2],
      stroke: none
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [
        分别计算DOA和RF的均值\
        记作doa1,doa2和rf1,rf2
      ],
    ), edge("-|>"),
    node(
      pos: (0, 2),
      label: [
        $abs("doa1" - "doa2") > 300$\
        $and$\
        $abs("rf1" - "rf2") < 2000$
      ],
      shape: shapes.diamond
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 3),
      label: [
        计算DOA的真实差值

        real_diff = doa1 + doa2 - 360
      ]
    ), edge("-|>"),
    node(
      pos: (0, 4),
      label: [real_diff < 10],
      shape: shapes.diamond,
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (1, 4),
      label: [需要合并],
      corner-radius: 5pt
    ),

    node(
      pos: (2, 2),
      label: [
        $abs("doa1" - "doa2") < 6$\
        $and$\
        $abs("rf1" - "rf2") < 200$
      ],
      shape: shapes.diamond,
    ), edge("d,d,l", "-|>", label: [*Yes*]),

    edge((0, 2), "r,r", "-|>", label: [*No*], label-pos: 0.2),
  )
] <cluster_combine>

其中涉及到对角度均值的计算，一种办法是使用极坐标圆来表示角度，使用$sin$和$cos$两个维度来计算
均值。

$ "mean"("degree") = arctan("mean"(sin("degree")) / "mean"(cos("degree"))) $

另一种办法是随即取一个角度作为基准值，将其他角度都换算到基准值的$plus.minus 180$以内，
即超过基准值180则减去360，小于基准值180则加上360,换算完成后再来计算均值。

#algorithm(
  title: [角度均值计算],
  inputs: (
    "doa(n)": [DOA序列 ```cpp // std::vector<double>```],
  ),
  outputs: (
    doa_mean: [DOA均值]
  ),
  [$"base" = "doa"(0)$],
  [$"sum" = 0$],
  [*for* $i = 1$ *to* $n$ *do*],
  indent(
    [*if* $"doa"(i) - "base" > 180$ *then*],
    indent(
      [$"sum" += "doa"(i) - 360$],
    ),
    [*else if* $"doa"(i) - "base" < 180$ *then*],
    indent(
      [$"sum" += "doa"(i) + 360$],
    ),
    [*else*],
    indent(
      [$"sum" += "doa"(i)$],
    ),
    [*endif*]
  ),
  [*endfor*],
  [*return* $"sum" / n$],
)
函数声明如下
#figure(
  ```cpp
  double doa_mean(std::vector<double>& doa);
  ```,
  caption: [DOA均值计算函数声明]
)

=== 雷达提取

对于上一节得到的一系列聚类簇，需要依次对每个簇进行进一步的提取。

#algorithm(
  title: [雷达提取],
  inputs: (
    cluster: [聚类簇],
    threshold: [剩余脉冲阈值],
  ),
  outputs: (
    radars: [数组，数组每一项对应一部雷达的PDW流 ```cpp // std::vector<std::vector<Pair>>```]
  ),
  [`radars` = *call* #ref(<pulse_correlation_algo>, supplement: "Algorithm") with `cluster`],
  [calculate remain pdw size of cluster],
  [*if* remain size > threshold *than*],
  indent(
    [`radars.append(remain pdw)`],
  ),
  [*end if*],
  [*return* `radars`]
)
#figure(
  ```cpp
  /// @param cluster: 每个聚类簇对应的下标数组，
  ///   因此元素为int类型
  std::vector<std::vector<Pair>> radar_extract(
    std::vector<int>& cluster,
    int threshold
  );
  ```,
  caption: [雷达提取函数声明]
)
+ 首先，根据@pulse_correlation_algo 对簇中的脉冲进行提取
+ 其次，计算剩余脉冲数量，若大于一定阈值，则将其判定为抖动雷达，反之视作干扰脉冲，直接略过。

== 雷达EDW特征参数提取

整体流程如下：
#figure(
  diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      label: [数据预处理]
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [判断参数变化类型],
    ), edge("-|>"),
    node(
      pos: (0, 2),
      label: [根据参数类型进行提取]
    )
  ),
  caption: [参数提取流程]
)

=== 预处理

预处理的目的在于去除参数中可能存在的异常值或者离群值，防止其影响后续对参数变化类型的判断。

对于一个由$N$个标量组成的有限长度向量$A$，定义其中的离群值为与其中位数差值超过3倍中位数绝对偏差(MAD)的值。
其中MAD定义如下：
$ "MAD" = "median"(|A_i - "median"(A)|),#h(1em)i=1,2,...,N $
也可根据下式进行计算：
$ c times "median"(abs(A - "median"(A)))\
c = (-1)/(sqrt(2) times "erfcinv"(3/2)) $
其中erfcinv(inverse complementary error function)为互补误差函数的反函数。

=== 参数变化类型判断

参数类型判断通常需要借助一系列统计方法来完成，如
- 参数的ptp(peak to peak)，即最大值-最小值，体现了参数的分布范围大小。

- 直方图(histogram)统计

  是一种对数据分布情况的图形表示，是一种二维统计图表，它的两个坐标分别是统计样本和
  该样本对应的某个属性的度量，以长条图（bar）的形式具体表现。
  因为直方图的长度及宽度很适合用来表现数量上的变化，所以较容易解读差异小的数值。

  把直方图上每个属性的计数除以所有属性的计数之和，就得到了归一化直方图。
  之所以叫“归一”，是因为归一化直方图的所有属性的计数之和为1，也就是说，
  每个属性对应计数都是0到1之间的一个数（百分比）。 

- 核密度估计(Kernel density estimation,KDE)。

  是一种非参数方法，用于估计数据的概率密度函数。KDE基于核函数，以一定的带宽参数，
  通过对每个数据点附近的核函数进行加权平均来估计数据点的概率密度，即根据有限的数据样本对总体进行推断。

  核函数通常选择高斯核函数（Gaussian kernel），它是KDE中最常用的核函数之一。高斯核函数的公式如下：
  $ K(x) = 1/(sqrt(2pi))exp(-x^2/2) $
  $x$为输入值，$K(x)$表示高斯核函数的值。
  $ limits(f)^arrowhead.t (x) = 1/(n h)sum_(i=1)^n K((x - x_i)/h) $
  其中，$limits(f)^arrowhead.t (x)$为在$x$处的概率密度函数，$n$为样本大小，$K(X)$为核函数，$h$为带宽。

  KDE的基本思想是，假设数据点是从未知概率密度函数（PDF）中独立采样产生的，我们的目标是估计这个未知的
  概率密度函数。KDE不依赖于任何特定的概率分布假设，因此可以适用于任何类型的数据。

  KDE的估计过程如下：
  + 对于每个数据点，以该点为中心，使用核函数（如高斯核函数）构建一个核密度函数。
  + 通过计算每个数据点的核密度函数值，并对它们进行加权平均，得到整体的概率密度函数估计值。

  带宽（bandwidth）是一个重要的参数，带宽的选择会影响估计的平滑性和敏感性。较大的带宽会导致平滑的估计结果
  ，但可能会掩盖细节。较小的带宽会导致更精细的估计结果，但可能会引入噪声和过拟合。

  KDE可以提供关于数据分布的重要信息，例如数据的峰值、数据的分布形状。此外，KDE还可以作为其他机器学习和
  统计方法的基础，例如聚类、异常检测等。

#figure(image("assets/fixed_params.svg"), caption: [固定类型参数]) <fixed_params>
对于固定类型参数，如图所示，参数大小固定，但是由于测量误差等原因存在一定波动。
根据其特性，可以通过计算参数ptp值，来判断参数的分布范围是否在一定
阈值内，若满足条件则判定其为固定类型参数。

#figure(image("assets/slip_params.svg"), caption: [滑变类型参数]) <slip_params>
#figure(image("assets/uneven_params.svg"), caption: [参差类型参数]) <uneven_params>
#figure(image("assets/group_params.svg"), caption: [组变类型参数]) <group_params>
对于滑变，参差和组变类型的参数，其模式都比较接近，都是
参数在$k$个值$v(i) = {v_1, v_2,...,v_k}$之间按顺序周期变化。
- @slip_params 对应$v(i) = {10, 20, 30, 40}$
- @uneven_params 对应$v(i) = {10, 30, 40, 20}$
- @group_params 对应\
  $v(i) = {
    10, 10, 10, 10, 10,
    30, 30, 30, 30, 30,
    40, 40, 40, 40, 40,
    20, 20, 20, 20, 20
  }$
因此具体区分这三种类型需要对参数进行进一步的分析从而完成判断。
#figure(image("assets/jitter_params.svg"), caption: [抖动类型参数]) <jitter_params>
对于抖动类型参数，根据上图可以发现其与固定类型参数相比区别在于参数的分布范围较大，
但是完全根据ptp值来判断抖动类型参数并不合适，因为滑变，参差和组变类型参数的变化范围同样可能很大。
故还需要用上直方图和概率密度估计的方法。

抖动类型参数的变化范围大且参数在范围内均匀分布，因此可以通过直方图和概率密度估计的方法来查看
参数在范围内的分布。

#grid(
  columns: 2,
  [#figure(image("assets/jitter_hist.svg"), caption: [抖动参数直方图结果]) <jitter_hist>],
  [#figure(image("assets/uneven_hist.svg"), caption: [参差参数直方图结果]) <uneven_hist>]
)
其中@jitter_hist 为@jitter_params 的直方图结果，@uneven_hist 为@uneven_params 的直方图结果，

#grid(
  columns: 2,
  [#figure(image("assets/jitter_kde.svg"), caption: [抖动参数KDE结果]) <jitter_kde>],
  [#figure(image("assets/uneven_kde.svg"), caption: [参差参数KDE结果]) <uneven_kde>]
)
其中@jitter_kde 为@jitter_kde 的直方图结果，@uneven_kde 为@uneven_kde 的KDE结果。

对比可以发现#link(<jitter_params>)[抖动参数]和#link(<uneven_params>)[参差参数]的直方图与KDE均有明显的区别，抖动类型参数直方图和
KDE结果明显分布更为均匀，因此通过计算直方图或KDE的ptp结果的ptp值，若小于一定阈值，则说明其分布
较为均匀，判定其为抖动类型参数。

对于前面提到的滑变，参差和组变类的参数需要对进一步分析，因此需要观察参数是否存在某些特殊的性质，
由@uneven_hist 可以发现，参数存在显著的聚集性，因此可以考虑通过聚类算法如DBSCAN来提取出每个参数簇。

#grid(
  columns: 2,
  [#figure(image("assets/slip_dbscan.svg"), caption: [滑变参数DBSCAN结果]) <slip_dbscan>],
  [#figure(image("assets/uneven_dbscan.svg"), caption: [参差参数DBSCAN结果]) <uneven_dbscan>],
)
其中@slip_dbscan 为@slip_params 的DBSCAN结果，@uneven_dbscan 为@uneven_params 的DBSCAN结果。
#figure(image("assets/group_dbscan.svg"), caption: [组变参数DBSCAN结果]) <group_dbscan>
@group_dbscan 为@group_params DBSCAN结果。

可以发现，对于滑变和参差类型参数，每个聚类簇的均值就对应一个有效值，因此可以简单的通过DBSCAN聚类后
计算每个簇的簇内均值即可求得有效值，而有效值的顺序可以通过取出每个簇中的第一个值，根据对应的TOA进行
排序即可得到有效值的正确顺序，进而区分滑变和参差类型参数，有效值单调递增或者单调递减的为滑变，反之为参差。

#figure(image("assets/valid_list_sorting.excalidraw.svg"), caption: [有效值顺序确定])

而对于组变类型参数，从@group_dbscan 可以发现，DBSCAN虽然可以将不同的有效值区分开来，但是对于相同的
有效值，就无法区分。从组变类型参数的特性我们可以知道，相同的有效值会邻近出现，同时观察@group_dbscan
我们就可以发现，DBSCAN得到的每个簇内的参数在横坐标上也存在聚集性，因此借助TOA，我们对初次聚类的每个簇
在使用TOA进行一次聚类，如下
#figure(image("assets/group_dbscan_toa.svg"), caption: [TOA作为横坐标的组变参数聚类结果])
#figure(image("assets/toa_dbscan.svg"), caption: [TOA二次聚类]) <toa_recluster>
如@toa_recluster，单独取出一个聚类簇后在对TOA进行聚类，可以发现这样能将组变参数的每个组区分开，进而可以
得到相同有效值的个数，完成参数提取。

所以我们就得到了整个参数变化类型的判断流程，为了看的更清晰，总结了如下的流程图：

#figure(
  diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (1, 0),
      stroke: none,
      label: [输入参数$P(n)$，以及对应的TOA序列$t(n)$]
    ), edge("-|>"),
    node(
      pos: (1, 1),
      label: [计算ptp值]
    ), edge("-|>"),
    node(
      pos: (1, 2),
      shape: shapes.diamond,
      label: [$"ptp"(P(n)) < "threshold"_"ptp"$]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (-1, 2),
      label: [固定类型]
    ),

    edge((1, 2), "d", "-|>", label: [*No*]),
    node(
      pos: (1, 3),
      label: [
        直方图统计，并计算直方图的ptp值(对于DOA)\
        或者计算KDE(对于RF)，并计算概率密度的ptp值
      ]
    ), edge("-|>"),
    node(
      pos: (1, 4),
      shape: shapes.diamond,
      label: [$"ptp"("hist"(P(n))) < "threshold"_"hist_ptp"$]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (-1, 4),
      label: [抖动类型]
    ),

    edge((1, 4), "d", "-|>", label: [*No*]),
    node(
      pos: (1, 5),
      label: [根据@judge_slip_uneven_group 做出进一步判断]
    )
  ),
  caption: [参数类型判断]
)

#figure(
  diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    spacing: 2em,
    node(
      pos: (0, 0),
      stroke: none,
      label: [
        输入参数$P(n)$，\
        以及对应的TOA序列$t(n)$
      ]
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [
        使用@DBSCAN 的DBSCAN\
        对$P(n)$进行聚类
      ]
    ), edge("-|>"),
    node(
      pos: (0, 2),
      shape: shapes.diamond,
      label: [是否成功聚类]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 3),
      label: [
        得到$k$个簇$C_k$，\
        并对$t(n)$属于$C_0$中\
        的部分进行DBSCAN聚类
      ]
    ), edge("-|>"),
    node(
      pos: (0, 4),
      shape: shapes.diamond,
      label: [是否成功聚类]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 5),
      label: [
        得到$m$个簇$D_m$，\
        计算$D_0$的脉冲数量$g$
      ]
    ), edge("-|>"),
    node(
      pos: (0, 7),
      label: [
        组变类型，聚类簇$C_k$\
        的簇中心分别对应一个有效值\
        根据$C_k$中的第一个脉冲\
        对应的TOA对有效值进行排序\
        每个有效值重复出现$g$次
      ]
    ),

    edge((0, 2), "r", "-|>", label: [*No*]),
    node(
      pos: (1, 2),
      label: [回退为抖动类型]
    ),

    edge((0, 4), "r", "-|>", label: [*No*]),
    node(
      pos: (1, 4),
      label: [滑变或者参差类型]
    ), edge("-|>"),
    node(
      pos: (1, 5),
      label: [
        聚类簇$C_k$的簇中心\
        分别对应一个有效值\
        根据$C_k$中的第一个\
        脉冲对应的TOA对有效值进行排序
      ]
    ), edge("-|>"),
    node(
      pos: (1, 6),
      shape: shapes.diamond,
      label: [有效值递增或递减]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (1, 7),
      label: [滑变类型]
    ),

    edge((1, 6), "r", "-|>", label: [*No*]),
    node(
      pos: (2, 6),
      label: [参差类型]
    )
  ),
  caption: [滑变、参差、组变类型判断]
) <judge_slip_uneven_group>

=== EDW特征参数提取

#let extract_tabel(
  min,
  mean,
  max,
  valid_num,
  valid_list,
  caption: none,
) = {
  set table(align: center + horizon)
  figure(
    caption: caption,
    table(
      columns: (1fr, 1fr),
      [最大值], [#min],
      [均值], [#mean],
      [最小值], [#max],
      [有效值个数], [#valid_num],
      [有效值列表], [#valid_list.map(str).join(", ")]
    )
  )
}

EDW特征参数提取即得到如@EDW_table 的一张表。

- DOA

  计算DOA的整体均值以及标准差。

- PA

  计算PA的整体最大值，并保存其序列。

- PRI, RF, PW

  这三个雷达参数的特征提取较DOA和PA略微复杂，需要应用前文提到的
  方法先进行参数类型判断，在进一步提取参数特征参数。

  首先对于固定类型参数，由于实际参数测量存在一定误差，因此参数值并不是完全固定的，存在一定程度的波动，
  如@fixed_params 所示。要提取参数可通过计算整体的均值，同时作为最大最小值和唯一有效值。
  #extract_tabel(
    caption: [@fixed_params 的参数提取结果],
    10, 10, 10, 1, (10,),
  )

  对于滑变，参差和组变类型的参数，在判断参数类型的部分已经得到了参数的有效值列表。
  只需要在此基础上进行最大最小和均值的计算，并记录参数类型。

  @slip_params 的参数提取结果如下
  #extract_tabel(
    caption: [滑变参数的参数提取结果],
    40, 25, 10, 4, (10, 20, 30, 40)
  )
  @uneven_params 的参数提取结果如下
  #extract_tabel(
    caption: [参差参数的参数提取结果],
    40, 25, 10, 4, (10, 30, 40, 20)
  )
  @group_params 的参数提取结果如下
  #extract_tabel(
    caption: [组变参数的参数提取结果],
    40, 25, 10, 4, {
      let values = ()
      for v in (10, 30, 40, 20) {
        for _ in range(5) {
          values.push(v)
        }
      }
      values
    }
  )

  对于抖动类型参数，直接计算其最大最小值以及均值即可。
  @jitter_params 的参数提取结果如下
  #extract_tabel(
    caption: [抖动参数的参数提取结果],
    110, 100, 90, 0, ()
  )

  除此之外，PRI还有一个特有的特征参数，即框架周期，通过对有效值列表中的有效值进行求和，即可得到。
  例如
  - PRI有效值为${10, 30, 40, 20}$时，对应的框架周期为$10+30+40+20=100$，
  - PRI有效值为${10, 10, 30, 30, 40, 40, 20, 20}$时，对应的框架周期为$10+10+30+30+40+40+20+20=200$

- 脉冲数量

  统计生成当前EDW使用的脉冲数量。

== EDW库更新

EDW数据库中保存的实际上就是一系列已知雷达的RF,PW和pri三者的有效值列表。
更新首先需要比对雷达是否已经存在于数据库中，或者说数据库中是否已经存在类似雷达，
存在的话对其进行更新，不存在的话将其加入数据库。

最关键的点在与如何判断雷达与数据库中的雷达的相似性。

#algorithm(
  title: [EDW数据库更新],
  inputs: (
    EDW: [EDW结构体，如@EDW],
    item: [EDW数据库中保存的条目, 如@EDWLibItem]
  ),
  [rf_sect_len = *len*($"EDW"."rf"."list" sect "item"."rf"$)],
  [pw_sect_len = *len*($"EDW"."pw"."list" sect "item"."pw"$)],
  [rf_union_len = *len*($"EDW"."rf"."list" union "item"."rf"$)],
  [pw_union_len = *len*($"EDW"."pw"."list" union "item"."pw"$)],
  [*if* rf_sect_len / rf_union_len $>= 0.5$ *and* pw_sect_len / pw_union_len $>= 0.5$ *then*],
  indent(
    [EDW.rf_list = $"item"."rf" union "EDW"."rf"."list"$],
    [EDW.pw_list = $"imte"."pw" union "EDW"."pw"."list"$],
    [EDW.pri_list = $"item"."pri" union "EDW"."pri"."list"$],
  ),
  [*end if*]
)
函数声明如下
#figure(
  ```cpp
  void EDW_update(EDW& edw, EDWLibItem& item);
  ```,
  caption: [EDW数据库更新函数声明]
)

更新数据库的过程就是遍历EDW数据库，利用该算法尝试进行更新，若遍历完也没有找到相似的，则应当将其新增到EDW数据库中。

== 算法性能边界测试

数据集描述如下

#let data = table(
  columns: 5,
  [型号], [DOA($degree$)], [PRI($mu$s)], [RF(MHz)], [PW($mu$s)],
  [334], [80.32], [参差(479, 175)], [参差(1297, 1245, 1230)], [参差(303, 67, 175)],
  [335], [79.64], [参差(3655, 3229, 3335, 3441, 3120, 3763, 3051, 3549, 2907)], [固定1318], [固定303],
  [336], [80.254], [参差(570, 578, 559)], [固定3832], [参差(53, 59, 52, 55)],
  [337], [83.947], [参差(2200, 1900, 1843, 2065, 2006, 2178, 1998, 2110)], [固定2976], [固定55],
  [338], [84.716], [参差(810, 790)], [组变(2975, 3157, 2832)], [固定23],
  [346], [343.054], [组变(89, 65, 96, 84, 72)], [固定1318], [固定5.4],
  [347], [351.483], [固定6.2], [固定9556], [固定1.5],
  [348], [44.538], [参差(1657, 1432, 1598)], [固定9709], [参差(86, 67, 79)],
  [349], [43.416], [组变(87.6, 70.6, 80.8, 90.2, 110.1, 103.4)], [固定9782], [参差(1.45, 2.44)],
  [350], [63.121], [参差(1145, 1263, 1053, 263, 245, 252)], [固定9550], [参差(151, 5)],
  [352], [71.608], [组变(38.68, 44.32, 52.00, 36.00, 41.00)], [参差(9780, 9848, 9916, 9848, 10052, 10120, 10188, 10256, 10323, 10391, 10460, 10528, 10596, 10663, 10732, 10800)], [固定3.45],
  [353], [79.774], [参差(1196, 1060, 1216, 1007, 1247)], [固定16341], [参差(11, 13)],
  [354], [84.446], [参差(1147, 55, 210, 290, 1215)], [参差(3242, 3157)], [参差(55, 210, 290)],
  [355], [61.174], [参差(335, 367, 409, 314, 338, 310)], [组变(9774, 9824, 9875, 9924, 9975)], [固定0.948],
  [362], [80.2], [抖动1669], [抖动5660], [固定1.96],
  [363], [83.83], [参差(920, 40)], [固定5690], [参差(21, 2)],
  [365], [351.126], [固定1236], [固定1245], [固定19],
  [366], [60.309], [参差(2370, 2580, 2460)], [参差(1297, 1245, 1230)], [参差(175, 5.4)],
  [367], [61.274], [参差(887, 1044, 860, 988, 835, 895, 939, 870, 1009, 843, 905, 1070, 877, 1029, 852, 944, 1091)], [固定5739], [固定1.996],
  [413], [347.11], [抖动310], [固定1297], [固定19.6]
)
#figure(
  caption: [数据集描述],
  data
)

其中总共有20部雷达，参数变化类型复杂，囊括固定，抖动，参差，组变等多种相互组合。
总共有6000个节拍，每个节拍长度为100ms。

#figure(
  caption: [算法评分系统],
  image("assets/algo_score.png")
)

使用本算法进行分选，并通过如上图的评分系统进行评分。该评分系统会综合分选输出稳定性，信号脉冲使用率，参数提取准确性，分选虚警率，分选漏警率
等对分选结果进行打分。

=== 单变量影响

#figure(
  caption: [DOA标准差的影响],
  image("assets/doa_score.png")
)

#figure(
  caption: [PRI标准差的影响],
  image("assets/pri_score.png")
)

#figure(
  caption: [RF标准差的影响],
  image("assets/rf_score.png")
)

#figure(
  caption: [PW标准差的影响],
  image("assets/pw_score.png")
)

=== 多变量影响

#figure(
  caption: [PRI标准差为0.1us的情况下，RF标准差的影响],
  image("assets/rf_score_2pri.png")
)

#figure(
  caption: [DOA标准差为4度的情况下，PRI标准差的影响],
  image("assets/pri_score_4doa.png")
)

#figure(
  caption: [],
  table(
    columns: 6,
    [DOA($degree$)], [PRI($mu$s)], [RF(MHz)], [PW($mu$s)], [得分], [运行时间(s)],
    [1], [0.05], [0.5], [0.05], [96.6816], [123],
    [2], [0.1], [1], [0.1], [93.6306], [169],
    [3], [0.15], [1.5], [0.15], [80.7421], [#{33*60+53}],
    [4], [0.2], [2], [0.2], [67.9769], [#{36*60+46}],
  )
)

=== 算法速度测量

#figure(
  caption: [DOA标准差的影响],
  image("assets/doa_time.png")
)

#figure(
  caption: [PRI标准差的影响],
  image("assets/pri_time.png")
)

#figure(
  caption: [RF标准差的影响],
  image("assets/rf_time.png")
)

#figure(
  caption: [PW标准差的影响],
  image("assets/pw_time.png")
)
