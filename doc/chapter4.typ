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
