#import "@preview/lovelace:0.3.0": no-number, indent, with-line-label

#import "template.typ": algorithm


= 基于PDW参数聚类的分选算法

== K-Means

基本思想：将数据集$X = {x_1, x_2, ..., x_N}$按照数据点与中心点的距离大小划分为$k$个类$C_1,C_2,...,C_k$
，下图展示了数据点归属划分的过程
#figure(
  image("assets/kmeans.excalidraw.svg", width: 90%),
  caption: [K-Means数据点归属示意图]
)
K-Means通常使用误差平方和准则函数作为判断收敛的准则，计算方式如下
$ J_k &= sum_(j=1)^k sum_(i=1)^c_j x_j^((i)) - m_j^2\
m_j &= 1/c_j sum_(i=1)^c_j x_i^((j)) $
$J_k$为误差平方和，$m_j(j = 1,2...k)$为第$k$类数据集合的均值。

具体算法如下

#algorithm(
  title: [K-Means],
  inputs: (
    "x(n)": [$n$个数据点],
    k: [聚类数],
    threshold: [收敛阈值]
  ),
  outputs: (
    "clusters(k)": [$k$个簇]
  ),
  [$c(k) = 0$],
  with-line-label(<recluster>)[`clusters(k) = []`],
  [*for* $i = 0$ *to* $k$ *do*],
  indent(
    [$c(i) = x("random"(1, n))$]
  ),
  [*end for*],
  [*for* $i = 0$ *to* $n$ *do*],
  indent(
    [$d(k)$ is distance between $x(i)$ and $c(k)$],
    [$j = min(d(k))$],
    [`clusters(j).append(x(i))`]
  ),
  [*end for*],
  [*for* $i = 0$ *to* $k$ *do*],
  indent(
    [$o(i) = 1/"clusters"(i) sum_(x in "clusters"(i))x$],
    [*if* $abs(o(i)-c(i)) < "threshold"$ *then*],
    indent(
      [*return* clusters(k)],
    ),
    [*end if*],
    [$c(i) = o(i)$],
  ),
  [*end for*],
  [*goto* @recluster]
)

== DBSCAN <DBSCAN>

DBSCAN 算法是一种基于邻域半径和最小数目的密度聚类算法，通过数据
点之间的高密度连通性得到簇，簇的最终个数不确定，Eps 表示搜索的邻域半径，
MinPts 表示邻域中的数据个数。

+ Eps邻域

  给定数据集中某 $p$ 点，以 $p$ 点为中心点，Eps 为半径长的圆形区域内的点集合
  记为$N_"Eps"(p)$表示：
  $ N_"Eps"(p) = {q in D | "dist"(p, q) <= "Eps"} $

+ 三种点

  在 DBSCAN 聚类任务中根据 Eps 和 MinPts 会将数据集划分为三种点：核心
  点、边界点和噪声点。如果一个点在 Eps 邻域内具有大于等于 MinPts 数量的点，
  则为核心点；若一个点在核心点邻域内且在 Eps 邻域内具有小于 MinPts 数量的点，
  称为边界点；而既不是核心点也不是边界点的点为噪声点。假设 `Eps=r` 和 `MinPts=5`，
  下图模拟了这三个点的关系，d 为噪声点，a 和 c 为核心点，b 为边界点。
  #figure(
    image("assets/DBSCAN.excalidraw.svg", width: 90%),
    caption: [核心点-噪声点-边界点]
  )

+ 密度可达

  在数据集中，$p$ 为核心点，点 $q$ 在点 $p$ 的 Eps 领域内，则称 $p$ 到 $q$ 密度直达,
  用下式表示。如果存在系列点$p_1,p_2,...,p_n$，其中满足任意点$p_i$ 到$p_(i+1)$是密度直
  达，那么$p_1$到$p_n$为密度可达；对于$p_i$ 和$p_(i+1)$ ，若存在核心点$p_k$ 使得$p_i$ 和$p_(i+1)$均由$p_k$
  密度可达，则称$p_i$和$p_(i+1)$密度相连。
  $ cases(
    q in N_"Eps"(p),
    |N_"Eps"(p)| >= "MinPts"
  ) $

具体步骤如下：
#table(
  stroke: none,
  columns: 1,
  table.hline(),
  [*输入:* $n$个数据点$x_1,x_2,...,x_n$；邻域半径 Eps；个数阈值 MinPts。],
  [*输出:* 所有生成簇。],
  table.hline(),
  [*步骤一:* 随机选取一个数据点。],
  [*步骤二:* 根据设置的参数，在该点 Eps 邻域内若搜索到的点数大于等于 MinPts，
则将 Eps 邻域内的点归为一个簇，继续找到与该点密度可达的核心点；若搜索到
的点数小于 MinPts，则将该点记为噪声点；],
  [*步骤三:* 检查未被处理的数据。如果有，则重复步骤 1 和 2，直至所有数据都
被处理。],
  table.hline()
)

== 仿真实验

#figure(
  caption: [数据集描述],
  table(
    columns: 7,
    stroke: none,
    table.hline(stroke: 2pt),
    [], [std], [Radar 0], [Radar 1], [Radar 2], [Radar 3], [Radar 4],
    table.hline(),
    [DOA ($degree$)], [1], [13], [11], [12], [10], [20],
    [RF (MHz)], [1], [1121], [1115], [1111], [1100], [1110],
    [PW ($mu$s)], [0.1], [1], [2], [3], [1], [2],
    table.hline(stroke: 2pt),
  )
)<chapter4_data>

#figure(
  caption: [数据集],
  image("assets/chapter1_data.jpg")
)

如@chapter4_data，每行代表一个雷达，最后一行代表参数的标准差。

#figure(
  caption: [
    使用DOA, RF, PW进行三维聚类\
    第一行为真实标签\
    第二行为DBSCAN聚类结果, 领域半径为1，最小聚类点数为5\
    第三行为KMEANS聚类结果, 聚类数设置为5
  ],
  image("assets/chapter1_cluster_result_no_norm.svg")
)

#figure(
  caption: [聚类结果],
  table(
    columns: 7,
    table.header(
      [], [算法], [Radar 0], [Radar 1], [Radar 2], [Radar 3], [Radar 4],
    ),
    [真实脉冲数], [], [1409], [1192], [911], [815], [673],
    table.cell(rowspan: 2)[#align(center+horizon)[分选脉冲数]],
      [DBSCAN], [3510], [0], [0], [814], [672],
      [KMEANS], [1408], [1181], [923], [815], [673],
    table.cell(rowspan: 2)[#align(center+horizon)[正确脉冲数]],
      [DBSCAN], [1407], [0], [0], [814], [672],
      [KMEANS], [1407], [1168], [899], [815], [673],
    table.cell(rowspan: 2)[#align(center+horizon)[召回率]],
      [DBSCAN], [0.9985], [0], [0], [0.9987], [0.9985],
      [KMEANS], [0.9985], [0.9806], [0.9868], [1], [1],
    table.cell(rowspan: 2)[#align(center+horizon)[精确率]],
      [DBSCAN], [0.4008], [0], [0], [1], [1],
      [KMEANS], [0.9992], [0.9889], [0.9739], [1], [1],
    table.hline(stroke: 2pt)
  )
)

从上图中可以发现，DBSCAN的聚类数相比真实雷达数量减少了，而KMEANS
由于通过先验信息设置了正确的聚类数量，但是从图中可以发现他的分类并不
准确，存在很多错误的分类。

考虑到DBSCAN是通过数据密度进行聚类的，邻域半径的选取很大程度上影响了
聚类的准确性，而用于聚类的雷达参数DOA, RF, PW的尺度不同，领域半径的设置
很难同时满足每个参数。因此通过对每个参数进行归一化统一参数的尺度后在进行聚类，
得到的结果如下。

#figure(
  caption: [
    对DOA, RF, PW进行归一化后聚类\
    第一行为真实标签\
    第二行为DBSCAN聚类结果, 领域半径为0.15，最小聚类点数为5\
    第三行为KMEANS聚类结果, 聚类数设置为5
  ],
  image("assets/chapter1_cluster_result_with_norm.svg")
)

#figure(
  caption: [聚类结果],
  table(
    columns: 7,
    table.header(
      [], [算法], [Radar 0], [Radar 1], [Radar 2], [Radar 3], [Radar 4],
    ),
    [真实脉冲数], [], [1409], [1192], [911], [815], [673],
    table.cell(rowspan: 2)[#align(center+horizon)[分选脉冲数]],
      [DBSCAN], [1409], [1192], [911], [815], [673],
      [KMEANS], [1409], [1192], [911], [815], [673],
    table.cell(rowspan: 2)[#align(center+horizon)[正确脉冲数]],
      [DBSCAN], [1409], [1192], [911], [815], [673],
      [KMEANS], [1409], [1192], [911], [815], [673],
    table.cell(rowspan: 2)[#align(center+horizon)[召回率]],
      [DBSCAN], [1], [1], [1], [1], [1],
      [KMEANS], [1], [1], [1], [1], [1],
    table.cell(rowspan: 2)[#align(center+horizon)[精确率]],
      [DBSCAN], [1], [1], [1], [1], [1],
      [KMEANS], [1], [1], [1], [1], [1],
    table.hline(stroke: 2pt)
  )
)

可以发现归一化后，DBSCAN和KMEANS都能很好的完成分类，但是由于KMEANS需要先验设置聚类数，
相比之下DBSCAN具有更好的自适应性，能够满足提前不知道聚类数的情况。


#figure(
  caption: [数据集描述],
  table(
    columns: 7,
    stroke: none,
    table.hline(stroke: 2pt),
    [], [std], [Radar 0], [Radar 1], [Radar 2], [Radar 3], [Radar 4],
    table.hline(),
    [DOA ($degree$)], [1], [13], [11], [12], [10], [20],
    [RF (MHz)], [1], [1121], [1115], [1111], [1100], [1113],
    [PW ($mu$s)], [0.1], [1], [2], [3], [1], [2],
    table.hline(stroke: 2pt),
  )
)<chapter4_data_new>


#figure(
  caption: [对RF和PW进行聚类的结果],
  image("assets/chapter4_cluster_result.svg"),
)

可以发现，由于KMEANS设置了聚类数量，尽管在RF和PW两个维度上数据不能分成5类，
KMEANS仍然会得到五个簇,会错误的将一个簇分开，而DBSCAN不会有这样的错误，尽管
不能正确将两个混在一起的簇分开，但是不会将同一个簇拆分开。
