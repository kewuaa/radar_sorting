#import "@preview/lovelace:0.3.0": no-number, indent, with-line-label
#import "@preview/fletcher:0.5.3": diagram, node, edge, shapes
#import "template.typ": algorithm


= 基于TOA的分选算法

== PRI搜索法

该方法的处理流程一般是选择两个脉冲分别作基准脉冲与参考脉冲(例如前两个脉冲)，
假设基准脉冲与参考脉冲的到达时间可分别表示为 $"TOA"_"base"$ 和 $"TOA"_"ref"$ ($"TOA"_"ref" gt "TOA"_"base"$)，
则计算二者之间的差值 $"DTOA" = "TOA"_"ref" - "TOA"_"base"$，DTOA若处于合理区间，则将DTOA视为一个准PRI。
随后，按照准PRI以一定的PRI容差(考虑实际测量等误差)进行试探性的扩展搜索，逐一将符合准则的脉冲挑选出来，直到
搜索出符合预设个数的脉冲。挑选出来的脉冲序列视为一个雷达的脉冲串，将此脉冲串进行后续处理，若无法挑选出符合的
雷达脉冲串或已经挑选出某准PRI下的脉冲串，则重新选取参考脉冲，重复此过程。PRI搜索法的关键点之一在于PRI容差的选择。

PRI搜索法在辐射源类型少、PRI参数固定的简单电磁环境中可以达到不错的分选效果，比较容易实现。但其存在不可忽略的缺点
，该方法每一次只挑选一部雷达脉冲列，且要对脉冲流不断筛选，这造成该方法的计算成本高。同时，该方法对复杂电磁环境很
难适应。特别是当面对信号密集、信噪比(Signal to Noise Ratio,SNR)低或者信号本身具有PRI捷变、随机调制等复杂情况时
，该方法的准确率下降明显。

== 直方图法

整体上，PRI直方图的基本原理是基于各个脉冲的TOA信息，计算不同级TOA差值，并通过统计得到不同级的PRI直方图，通过
设置一定的合理阈值从直方图提取出比较合理的PRI值，再通过搜索法进行分选。

=== CDIF

累积差分直方图算法(Cumulative Difference Histogram，CDIF)对统计直方图进行了改进，减少了计算量，结合了序列搜索算法，
算法的原理为： 计算相邻两个脉冲之间的差值，对其进行统计，得到一阶的统计直方图，其中检测门限为：
$ T_"threshold"(tau) = sigma "Ts"/tau $ <cdif_threshold_func>
式中$sigma$为小于1的可调参数，$"Ts"$为采样时间。

将脉冲间隔值和门限进行比较，如果脉冲间隔值大于门限并且二倍的脉冲间隔值也大于门限就对此脉冲间隔值序列搜索，搜
索到脉冲流就将搜索到的脉冲从混叠的脉冲流中去除。对剩下的混叠脉冲重新计算各级脉冲之间的差值得到一阶累积差直方图，
重复此过程，直到剩余的脉冲少于一定的数量$m$或达到了最大的累积差直方图的阶数$C_"max"$。如果搜索失败，就对当前直方图中下一
个超过门限并且二倍值也超过门限的脉冲间隔进行搜索，直到对本阶所有可能的脉冲间隔值都进行了搜索。当本阶直方图没有
符合条件的脉冲间隔的时候，计算下一阶差值直方图和本阶直方图累积，将得到的脉冲间隔值重新和门限值比较，得到符合
条件的脉冲间隔值进行搜索，直到达到一定的统计直方图的阶数或者剩余脉冲数量不足。累积差直方图搜索算法的流程图
如@CDIF 所示：

#figure(caption: [CDIF])[
  #diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      corner-radius: 5pt,
      label: [*Begin*],
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [读取脉冲序列],
    ), edge("-|>"),
    node(
      pos: (0, 2),
      label: [$C=1$，初始化空白直方图]
    ), edge("-|>"),
    node(
      pos: (0, 3),
      shape: shapes.diamond,
      label: [脉冲数 $>m$]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 4),
      label: [
        计算$C$阶TOA差值，累积至直方图\
        根据@cdif_threshold_func 计算门限
      ]
    ), edge("-|>"),
    node(
      pos: (0, 5),
      label: [在直方图中查找满足条件的脉冲间隔值作为PRI]
    ), edge("-|>"),
    node(
      pos: (0, 6),
      shape: shapes.diamond,
      label: [是否找到PRI]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 7),
      label: [
        根据PRI进行检索，并将检索出的脉冲从脉冲序列中去除\
        若有多个PRI则依次进行检索，直到能够成功分离
      ]
    ), edge("-|>"),
    node(
      pos: (0, 8),
      shape: shapes.diamond,
      label: [能否成功分离]
    ), edge("l,u,u,u,u,u,u,r", "-|>", label: [*Yes*], label-pos: 0.1),

    node(
      pos: (1, 3),
      corner-radius: 5pt,
      label: [*End*]
    ), edge((0, 3), "r", "-|>", label: [*No*]),

    node(
      pos: (1, 5),
      label: [$C = C + 1$],
    ), edge("u,l", "-|>"),

    edge((0, 6), "r,u", "-|>", label: [*No*], label-pos: 0.2),
    edge((0, 8), "r,u,u,u", "-|>", label: [*No*], label-pos: 0.2),
  )
] <CDIF>

=== SDIF

序列差直方图（Sequence Difference Histogram，SDIF）算法没有对各阶差值直
方图累积，对门限进行了优化，使得门限不再仅受一个参数的影响，计算方式如下：

$ T_"threshold" = x(E-C)exp(-tau / (g N)) $ <sdif_threshold_func>

式子中$x$为小于1的常数，由实验得出，$C$为阶数，$E$为脉冲总数，$N$为总刻度值。

算法具体的步骤如下：计算相邻两个脉冲的脉冲重复间隔得到一阶差统计直方图，
和门限进行比较得到可能为真实值的脉冲重复间隔，如果可能的脉冲重复间隔
值的个数大于一个或不存在，不进行搜索，进一步求下一阶的差值直方图，如
果脉冲间隔值只有一个进行脉冲搜索，若搜索成功将搜索到的脉冲流去除，重新
从一阶差直方图开始搜索，若搜索失败求下一阶的直方图，得到下一阶直方图后
对超过门限值的所有脉冲重复间隔进行搜索，若搜索成功去除搜索得到的脉冲，
直到脉冲数量不足$m$。序列差直方图的算法流程图如@SDIF 所示

#figure(caption: [SDIF])[
  #diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      corner-radius: 5pt,
      label: [*Begin*]
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [读取脉冲序列]
    ), edge("-|>"),
    node(
      pos: (0, 2),
      label: [$C=1$]
    ), edge("-|>"),
    node(
      pos: (0, 3),
      shape: shapes.diamond,
      label: [脉冲数 $>m$]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 4),
      label: [
        计算$C$级TOA差值,统计直方图\
        根据@sdif_threshold_func 计算门限
      ],
    ), edge("-|>"),
    node(
      pos: (0, 5),
      label: [在直方图中查找满足条件的脉冲间隔值作为PRI],
    ), edge("-|>"),
    node(
      pos: (0, 6),
      shape: shapes.diamond,
      label: [是否只有一个满足条件的PRI]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 7),
      label: [进行谐波检测，根据PRI进行检索，并将检索出来的脉冲从脉冲序列中去除]
    ), edge("-|>"),
    node(
      pos: (0, 8),
      shape: shapes.diamond,
      label: [能否成功分离],
    ), edge("l,u,u,u,u,u,u,r", "-|>", label: [*Yes*], label-pos: 0.1),

    node(
      pos: (1, 3),
      label: [*End*],
    ), edge((0, 3), "r", "-|>", label: [*No*], label-pos: 0.2),

    node(
      pos: (1, 6),
      label: [$C = C + 1$],
    ), edge("u,u,l", "-|>"),

    edge((0, 6), "r", "-|>", label: [*No*], label-pos: 0.2),
    edge((0, 8), "r,u,u", "-|>", label: [*No*], label-pos: 0.2)
  )
] <SDIF>

相比CDIF,区别在于SDIF不需要脉冲间隔值的两倍差值的个数超过门限，并且在当前级
直方图中有多个PRI值超过门限时，不进行检索，执行下一级直方图统计，若只有一个
PRI超过门限，则先进行谐波检测，具体检验方法是以超过检测门限的时差的一半作为
潜在的 PRI 进行序列搜索，如果可以搜索到脉冲，则认为其为真实的 PRI，否则就按
照原来的时差进行序列搜索。

== PRI变换

由于累计差值直方图和序列差值直方图是通过对混合雷达信号做多级时差来进行
分选，故而在实际工程应用过程中，这两种方法都不可避免地会出现谐波问题，为了解
决子谐波所带来的困扰，使用 PRI 变换法进行分选是最好的解决方法。PRI 变换法的基
本原理如下:

假设电磁环境中存在$N$个脉冲，$t_n,#h(1em)n=0,1...N-1$分别代表这$N$个脉冲的到
达时间，现在使用单位冲激函数$delta(dot.c)$来对这$N$个脉冲进行表示，具体表达式@g_t
所示。
$ g(t) = sum_(n=0)^(N-1) delta(t - t_n) $ <g_t>
接下来对$g(t)$进行自相关积分变换，所得表达式如下所示。
$ D(tau) = integral_(-infinity)^infinity g(t) g(t+tau) exp(j 2 pi t/tau)d t #h(1em) tau > 0 $
将@g_t 代入上式得到：
$ D(tau) = sum_(n=1)^(N-1)sum_(m=0)^(n-1) delta(tau-t_n+t_m)exp((2 pi i t_n) / (t_n - t_m)) $ <pri_spectrum>
从@pri_spectrum 可以看出PRI变换法和自相关函数相比仅多了一个相位因子$exp((2 pi i t_n) / (t_n - t_m))$，
而PRI变换法在实际分选过程中，之所以可以抑制子谐波的产生，本质上也是通过这个相位因子。

假设脉冲串的到达时间为
$ t_n = (n + eta) p,#h(1em)n = 0,1,2... $
其中$p$为脉冲重复间隔，$eta$为常量，相位可表示为
$ theta = 2pi eta mod 2pi $
两个相位$theta_1$、$theta_2$，若满足$theta_1 = theta_2 mod 2pi$或者$exp(j theta_1) = exp(j theta_2)$，则认为
$theta_1$、$theta_2$是相等的，记为$theta_1 = theta_2$。
对于PRI为$p$的脉冲序列将其分解为$l$列PRI为$p/l$的脉冲子序列，相位分别为
$theta_i = (theta+2pi i) / l,#h(1em)i = 0,1...l-1$，其中$theta = 2pi eta,#h(1em) 0 <= theta <= 2pi$。
#figure(
  image("assets/pri_transform.excalidraw.svg", width: 80%),
  caption: [PRI变换谐波压缩]
)
如上图所示，可以发现子谐波的相位因子累加的结果为0，从而达到了抑制子谐波的效果。

而在实际分选过程中，通常使用的是一种离散的 PRI 变换法，该方法的主要思想是首
先设置 PRI 的范围$["PRI"_min,"PRI"_max]$，然后将 PRI 的范围划分为$K$个小区间，每个小区
间称为一个 PRI 箱，每个 PRI 箱的大小可以使用下式进行表示。
$ b = ("PRI"_max - "PRI"_min) / K $
每个PRI箱的中心计算如下
$ tau_k = (k-1/2) times b + "PRI"_min $
$k$为PRI箱的编号，$tau_k$代表第$k$个PRI箱的箱中心。每个PRI箱的范围为$[tau_k-b/2, tau_k+b/2]$。
#figure(
  image("assets/pri_box.excalidraw.svg", width: 80%),
  caption: [PRI箱示意图]
)
基于上述理论可以得出离散的 PRI 变换法的解析式
$ D_k &= integral_(tau_k-b/2)^(tau_k+b/2) D(tau)d tau\
      &= sum_({(m,n);tau_k-b/2 < t_n - t_m < tau_k+b/2}) exp(2pi i t_n / (t_n - t_m)) $ <D_k>
$D_k$表示PRI变换值，将每个PRI变换值的绝对值$|D_k|$定义为PRI谱峰，横轴代表每个 PRI 箱的箱中心，
当出现某个谱峰的峰值超过了 PRI 检测门限，则认为这个峰值所对应的脉冲间隔为真实的 PRI。

#figure(caption: [PRI变换])[
  #diagram(
    node-stroke: 1pt,
    edge-stroke: 1pt,
    node(
      pos: (0, 0),
      corner-radius: 5pt,
      label: [*Begin*]
    ), edge("-|>"),
    node(
      pos: (0, 1),
      label: [读取脉冲序列]
    ), edge("-|>"),
    node(
      pos: (0, 2),
      label: [$D_k = 0, 1 <= k <= K, n = 2$]
    ), edge("-|>"),
    node(
      pos: (0, 3),
      shape: shapes.diamond,
      label: [$n <= N$]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 4),
      label: [$m = 1$],
    ), edge("-|>"),
    node(
      pos: (0, 5),
      width: 7em,
      label: [$tau = t_n - t_m$]
    ), edge("-|>"),
    node(
      pos: (0, 6),
      shape: shapes.diamond,
      label: [$tau >= "PRI"_min$]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 7),
      shape: shapes.diamond,
      label: [$tau <= "PRI"_max$]
    ), edge("-|>", label: [*Yes*]),
    node(
      pos: (0, 8),
      label: [
        $k = (tau - "PRI"_min) / b + 1$\
        根据@D_k 计算$D_k$
      ]
    ), edge((0, 8), "l,u,u", "-|>"),

    node(
      pos: (-1, 6),
      label: [$m += 1$],
    ), edge("u", "-|>"),

    node(
      pos: (-1, 5),
      shape: shapes.diamond,
      label: [$m < n$]
    ), edge("r", "-|>", label: [*Yes*]),

    node(
      pos: (-1, 3),
      label: [$n += 1$]
    ), edge("r", "-|>"),

    edge((0, 6), "l", "-|>", label: [*No*]),
    edge((0, 7), "l,l,u,u,u,u,r", "-|>", label: [*No*]),
    edge((-1, 5), "u,u", "-|>", label: [*No*]),

    node(
      pos: (1, 3),
      label: [*End*],
      corner-radius: 5pt,
    ), edge((0, 3), "r", "-|>", label: [*No*]),
  )
]

PRI 变换法的检测门限设置主要依据三个原则:
+ 观察时间原则

  现在假设存在一串脉冲重复间隔为$tau_k$的常规雷达信号，以$tau_k$为脉冲重复周期的脉冲个数为$|D_k|$ ，
  观测时间为$T$，那么在观测时间$T$内应该观测到的脉冲个数为$T/tau_k$ 。理论上$|D_k|$应该等于$T/tau_k$ 。
  但是在实际情况下，考虑到电磁环境中存在脉冲丢失的问题，所以此时的门限判决表达式如下，其中$alpha$
  是一个和脉冲丢失率有关的参数，一般设置范围为$(0, 1]$
  $ |D_k| >= alpha times (T/tau_k) $
+ 抑制子谐波原则

  设在观测时间T 内存在一串脉冲重复周期为$tau_k$的雷达信号，若$tau_k$为雷达信号的真实 PRI，
  则脉冲个数$|D_k|$近似等于$C_k$，即$|D_k| approx C_k$ ，$C_k$等于该雷达脉冲串的脉冲个数，
  但是如果$tau_k$为雷达信号的子谐波，由于 PRI 子谐波的大小大于真实 PRI，所以在观测时间T 内
  以$tau_k$为脉冲重复周期的脉冲个数$|D_k|$就应该小于雷达脉冲串的个数$C_k$，即$|D_k| < C_k$
  故而可以使用下式来区分真实 PRI 和谐波 PRI。
  $ |D_k| >= beta times C_k $
  式中$beta$是一个可调参数，一般设置为0.15。

+ 抑制噪声原则

  为了可以准确的从 PRI 变换的结果中检测到真实的 PRI，与真实 PRI 所对应的 PRI
  箱中的 PRI 累计值必须要大于噪声的累计值，这样才可以保证真实 PRI 不淹没在噪声之
  中。因此可以依据抑制噪声准则，对真实 PRI 和噪声进行区分，具体判决表达式如下
  $ |D_k| >= gamma times sqrt(T rho^2 b_k) $
  式中参数$gamma$依据#quote([3$sigma$原则])进行设定，一般设置为3，其中$rho$代表单位时间
  内的脉冲流密度，$b_k$代表第$k$个PRI箱的长度。

PRI 变换法的门限最终需要同时满足上述三个门限设置原则，故而 PRI 变换法的最
终的门限设置解析式可以使用下式进行表示。
$ T_"threshold" = max{alpha times (T / tau_k), beta times C_k, gamma times sqrt(T rho^2 b_k)} $
在实际分选过程中，通常需要通过调节$alpha, beta, gamma$这三个参数来提高分选准确率，降低虚警概率。

== 脉冲关联法 <pulse_correlation_chapter>

改进自PRI直方图法，充分利用了直方图统计过程中产生的信息，
检测到可能的PRI后不想要进行搜索分选，而是通过脉冲序号关联的方法分选出脉冲序列，
在分选效率和分选效果上都优于传统的先直方图分析在搜索分选的PRI分选方法。

#figure(
  image("assets/pulse_correlation.excalidraw.svg", width: 90%),
  caption: [脉冲关联示意图]
) <pulse_correlation>

和直方图方法一样，需要先进行直方图统计，但是与直方图方法不一样的地方在于，
在统计PRI分布的同时记录构成每个PRI的脉冲对序列集，利用PRI与脉冲对之间的关联性实现分选。
分布在第k个PRI直方格的脉冲对序号集可以表示为：

$ P_k = {(m, n), tau - b/2 < t_n - t_m <= tau + b/2} $ <Pk>

上式中$(m, n)$为脉冲对序号，满足$1 <= m <= n < N$，$N$为脉冲总数;
$k = 1,2,...,K$，$K$为PRI直方格的个数;$tau_k$为第k个直方格的中心;
b为直方格的宽度。

#figure(
  ```cpp
  struct Pair {
    int head;
    int tail;
  }
  ```,
  caption: [Pair结构体]
) <pair_struct>

#algorithm(
  title: [直方图统计],
  inputs: (
    "toa(n)": [TOA序列 ```cpp // std::vector<double>```],
    bin_width: [直方格宽度],
    combine_width: [如需合并相邻直方格，合并的直方格个数]
  ),
  outputs: (
    stat: [结果列表，列表中的每一项形如@Pk ```cpp // std::vector<std::vector<Pair>>```]
  ),
  [`durarion = toa(n-1) - toa(0)`],
  [`stat_len = durarion // bin_width + 1`],
  [`stat = [[], [], ... , []]`],
  [*for* `tail = 1` *to* $n$ *do*],
  indent(
    [*for* `head = 0` *to* `tail` *do*],
    indent(
      [`dtoa = t(tail) - t(head)`],
      [`index = dtoa // bin_width`],
      [*for* $i = 0$ *to* `min(index, combine_width)`],
      indent(
        [add (head, tail) to stat[i]],
      ),
      [*end for*],
    ),
    [*end for*]
  ),
  [*end for*],
  [*return* stat]
) <cal_stat>
对应函数声明如下
#figure(
  ```cpp
  std::vector<std::vector<Pair>> stat(
    std::vector<double>& toa,
    double bin_width,
    int combine_width
  );
  ```,
  caption: [直方图统计函数声明]
)

区别于直方图方法统计直方格中脉冲对数量是否超过阈值，
脉冲关联法通过在直方格中脉冲对中搜索足够长的脉冲链。
脉冲链顾名思义即为能够首尾相连的脉冲对序列，
而判断脉冲链是否足够长则需要手动设置一个合理的长度阈值。

@pulse_correlation 中$1 -> 2 -> 4 -> 6 -> 9$和$1 -> 2 -> 5$均为脉冲链，但要求脉冲链长度超过一定阈值
才将其提取出来，因此$1 -> 2 -> 5$无法进入下一个步骤。此外，由于PRI为组变类型的雷达信号
脉冲可能分布在不同的直方格中，因此还需对不同直方格中提取出来的脉冲链进行时间区间合并，
简单来说就是判断他们在时间上有无交叠，不存在交叠则可以进行合并。
如@pulse_correlation 中满足长度要求的$1 -> 2 -> 4 -> 6 -> 9$和$11 -> 13 -> 15 -> 17 -> 19$，经过时间区间合并
归到了一起。

#algorithm(
  title: [时间区间合并],
  inputs: (
    radars: [需要进行合并的PDW流 ```cpp // std::vector<std::vector<Pair>>```]
  ),
  [*for* $i = 0$ *to* radars.len - 1 *do*],
  indent(
    [*if* radars[i] is empty *then*],
    indent(
      [*continue*]
    ),
    [*end if*],
    [*for* $j = i + 1$ *to* radars.len *do*],
    indent(
      [*if* radars[j] is empty *then*],
      indent(
        [*continue*]
      ),
      [*end if*],
      [*if* radars[i] not overlap with radars[j] over toa *then*],
      indent(
        [merge radars[j] to radars[i]],
        [clear radars[j], remove later(@remove_empty_radar)]
      ),
      [*end if*]
    ),
    [*end for*]
  ),
  with-line-label(<remove_empty_radar>)[remove empty radar in radars],
  [*end for*]
) <try_combine>
对应函数声明如下
#figure(
  ```cpp
  void merge_by_toa(std::vector<std::vector<Pair>>& radars);
  ```,
  caption: [时间区间合并函数声明]
)

#figure(
  image("assets/pulse_correlation_first_search.excalidraw.svg", width: 50%),
  caption: [优先搜索最长链]
) <first_search>

算法整体伪代码如下：

#algorithm(
  title: [脉冲关联算法],
  inputs: (
    "t(n)": [TOA序列 ```cpp // std::vector<double>```],
    bin_width: [直方格宽度],
    combine_width: [需要合并的直方格个数],
    min_chain_len: [脉冲链的最短长度],
    threshold: [雷达的提取阈值]
  ),
  outputs: (
    radars: [数组，数组每一项对应一部雷达的PDW流 ```cpp // std::vector<std::vector<Pair>>```]
  ),
  [stat = *call* #ref(<cal_stat>, supplement: [Algorithm])],
  [`radars = []`],
  [*while* stat.len > 0 *then*],
  indent(
    [`radar = []`],
    [pairs $<-$ the longest pairs of stat(#ref(<first_search>, supplement: [Figure]))],
    [*if* pairs.len < min_chain_len *then*],
    indent(
      [*break*],
    ),
    [*end if*],
    [*while* pairs.len $>=$ min_chain_len *then*],
    indent(
      [chain = []],
      [*for* $i = 0$ *to* pairs.len *do*],
      indent(
        [`chain.append(pairs[i])`],
        [*for* $j = i+1$ *to* pairs.len *do*],
        indent(
          [*if* pairs[j] connected to chain[-1] *then*],
          indent(
            [`chain.append(pairs[j])`]
          ),
          [*end if*],
        ),
        [*end for*],
        [*if* `chain.len >= min_chain_len` *then*],
        indent(
          [remove all pulse in chain from pairs],
          [extend all pulse in chain to radar],
          [*break*],
        ),
        [*else*],
        indent(
          [clear chain],
        ),
        [*end if*]
      ),
      [*end for*],
    ),
    [*end while*],
    [*if* radar.len > threshold *then*],
    indent(
      [add radar to radars]
    ),
    [*end if*],
  ),
  [*end while*],
  [*if* `radars.len > 1` *then*],
  indent(
    [*call* #ref(<try_combine>, supplement: [Algorithm])],
  ),
  [*end if*],
  [*return* `radars`]
) <pulse_correlation_algo>
对应函数声明如下
#figure(
  ```cpp
  std::vector<std::vector<Pair>> pulse_correlation(
    std::vector<double>& toa,
    double bin_width,
    int combine_width,
    int min_chain_length,
    int threshold
  );
  ```,
  caption: [脉冲关联法函数声明]
)

算法中存在一些需要手动设置的参数，比如直方格的宽度，
宽度设置的越小，提取的越精细，但同时也更容易受到噪声的影响，
而宽度过大，又容易造成误提取。
此外在统计脉冲对时，添加了一步合并直方格的步骤，将相邻的直方格合并到一起。
该步骤可以帮助解决直方格宽度的设置问题，上面已经提到，直方格宽度小容易受到噪声的影响，
而合并的步骤则可以帮助解决该问题，合并相邻直方格某种程度上就是在局部扩大了直方格宽度。

对于最小脉冲链的长度，既不能太小也不能太大，太小容易受到噪声的影响而导致误提取，
若存在脉冲丢失阈值设置过大则容易漏提取。

算法中增加了雷达提取阈值的判断，即脉冲数不超过阈值则认为其无效，一定程度上也能降低误提取的概率。

默认情况下直方格宽度为1$mu$s，合并直方格个数为2，脉冲链的最短长度为4，雷达的提取阈值为4。

== 仿真实验

由于CDIF,SDIF和PRI变换法本质上都是先找出可能的PRI，然后通过序列检索进行分选，因此
三者检验这三个算法的准确程度主要在于检验他们找到的PRI和真实PRI的相似程度。

首先对于单步雷达的情况，有以下数据集

#figure(
  caption: [数据集描述],
  table(
    columns: 5,
    stroke: none,
    table.hline(stroke: 2pt),
    [], [Radar 0], [Radar 1], [Radar 2], [Radar 3],
    table.hline(),
    [模式], [固定], [参差], [滑变], [组变],
    [PRI有效值($mu$s)], [10], [10, 5, 15], [5, 10, 15], [5, 5, 10, 10],
    table.hline(stroke: 2pt),
  )
)

覆盖了固定，参差，滑变和组变四种类型，现在通过仿真比较，三种算法对PRI估计的准确程度。

#figure(
  caption: [
    CDIF ($sigma = 0.5, C_"max" = 6$)
  ],
  table(
    columns: 9,
    [], table.cell(colspan: 4)[std = 0.5], table.cell(colspan: 4)[std = 1],
    [直方格宽度($mu$s)],[Radar 0],[Radar 1],[Radar 2],[Radar 3], [Radar 0],[Radar 1],[Radar 2],[Radar 3],
    [0.5]              ,[20.25]  ,[29.75]  ,[29.75]  ,[-]      , [-]      ,[-]      ,[-]      ,[-]      ,
    [1]                ,[19.5]   ,[29.5]   ,[29.5]   ,[19.5]   , [19.5]   ,[29.5]   ,[29.5]   ,[-]      ,
    [1.5]              ,[9.75]   ,[15.75]  ,[15.75]  ,[9.75]   , [9.75]   ,[27.75]  ,[29.25]  ,[18.75]  ,
    [2]                ,[11.0]   ,[15.0]   ,[15.0]   ,[11.0]   , [11.0]   ,[15.0]   ,[15.0]   ,[19.0]   ,
    [2.5]              ,[11.25]  ,[16.25]  ,[16.25]  ,[11.25]  , [11.25]  ,[16.25]  ,[16.25]  ,[11.25]  ,
    [3]                ,[10.5]   ,[16.5]   ,[16.5]   ,[10.5]   , [10.5]   ,[16.5]   ,[16.5]   ,[10.5]   ,
  )
)

#figure(
  caption: [SDIF ($x = 0.15, g = 0.5, C_"max" = 6$)],
  table(
    columns: 9,
    [], table.cell(colspan: 4)[std = 0.5], table.cell(colspan: 4)[std = 1],
    [直方格宽度($mu$s)],[Radar 0],[Radar 1],[Radar 2],[Radar 3],[Radar 0],[Radar 1],[Radar 2],[Radar 3],
    [0.5]              ,[19.25]  ,[29.75]  ,[29.75]  ,[29.75]  ,[19.75]  ,[-]      ,[-]      ,[-]      ,
    [1]                ,[19.5]   ,[15.5]   ,[29.5]   ,[14.5]   ,[19.5]   ,[28.5]   ,[28.5]   ,[29.5]   ,
    [1.5]              ,[18.75]  ,[15.75]  ,[14.25]  ,[9.75]   ,[18.75]  ,[29.25]  ,[27.75]  ,[14.25]  ,
    [2]                ,[19.0]   ,[15.0]   ,[15.0]   ,[15.0]   ,[19.0]   ,[15.0]   ,[15.0]   ,[15.0]   ,
    [2.5]              ,[18.75]  ,[16.25]  ,[13.75]  ,[13.75]  ,[18.75]  ,[16.25]  ,[16.25]  ,[13.75]  ,
    [3]                ,[10.5]   ,[16.5]   ,[13.5]   ,[10.5]   ,[10.5]   ,[13.5]   ,[13.5]   ,[10.5]   ,
  )
)

可以发现CDIF和SDIF算法的直方格宽度与数据的标准差有密切关系，标准差大的时候，适当增大直方格的宽度有助于
算法找到更为准确的PRI, 在数据标准差大且直方格宽度小的时候，算法可能无法找到满足条件的PRI, 并且从上面的表格
中可以发现SDIF找到的PRI有更大的概率为准确PRI的倍数，因此也说明了子谐波检测对SDIF算法的必要性。

#figure(
  caption: [PRI 变换 ($alpha = 0.01, beta = 0.01, gamma = 3$)],
  table(
    columns: 9,
    [], table.cell(colspan: 4)[std = 0.5], table.cell(colspan: 4)[std = 1],
    [直方格宽度($mu$s)],[Radar 0],[Radar 1],[Radar 2],[Radar 3] ,[Radar 0],[Radar 1],[Radar 2],[Radar 3],
    [0.5]              ,[9.75]   ,[29.25]  ,[14.75]  ,[10.25]   ,[10.25]  ,[-]      ,[-]      ,[-]      ,
    [1]                ,[9.5]    ,[29.5]   ,[14.5]   ,[10.5]    ,[10.5]   ,[-]      ,[-]      ,[-]      ,
    [1.5]              ,[10.25]  ,[29.75]  ,[14.75]  ,[-]       ,[10.25]  ,[29.75]  ,[29.25]  ,[-]      ,
    [2]                ,[9.0]    ,[29.0]   ,[15.0]   ,[29.75]   ,[-]      ,[-]      ,[-]      ,[-]      ,
    [2.5]              ,[10.75]  ,[-]      ,[15.75]  ,[-]       ,[10.75]  ,[-]      ,[-]      ,[-]      ,
    [3]                ,[9.5]    ,[30.5]   ,[15.5]   ,[-]       ,[9.5]    ,[30.5]   ,[-]      ,[-]      ,
  )
)

对于PRI变换方法，可以发现其在数据比较精确即标准差较小的情况下表现更好，因为当数据偏差较大的情况下，谐波分量可能不会
分布在同一个PRI箱中，导致子谐波不会相互抵消，导致无法得到正确的结果，甚至得不到结果。

#figure(
  caption: [控制直方图宽度为1$mu$s，逐步增加丢失率],
  table(
    columns: 13,
    table.cell(rowspan: 2)[丢失率],
    table.cell(colspan: 4)[CDIF\ ($sigma = 0.5, C_"max" = 6$)],
    table.cell(colspan: 4)[SDIF\ ($x = 0.15, g = 0.5, C_"max" = 6$)],
    table.cell(colspan: 4)[PRI 变换\ ($alpha = 0.01, beta = 0.01, gamma = 3$)],
    [Radar 0], [Radar 1], [Radar 2], [Radar 3], [Radar 0], [Radar 1], [Radar 2], [Radar 3], [Radar 0], [Radar 1], [Radar 2], [Radar 3],

    [0.02], [19.5] , [29.5], [29.5], [19.5], [19.5], [29.5], [14.5], [14.5], [10.5], [9.5]    , [-]      , [20.5],
    [0.04], [19.5] , [29.5], [29.5], [19.5], [19.5], [29.5], [29.5], [14.5], [10.5], [30.5]   , [-]      , [20.5],
    [0.06], [19.5] , [29.5], [29.5], [19.5], [19.5], [29.5], [29.5], [14.5], [10.5], [9.5]    , [-]      , [20.5],
    [0.08], [19.5] , [30.5], [29.5], [19.5], [19.5], [29.5], [29.5], [14.5], [10.5], [-]      , [30.5]   , [-]   ,
    [0.1] , [19.5] , [29.5], [29.5], [19.5], [19.5], [29.5], [29.5], [14.5], [10.5], [9.5]    , [30.5]   , [20.5],
  )
)

从上表可以发现，CDIF,SDIF和PRI变换对PRI的估计受丢失率的影响不大，丢失率主要会影响序列检索的结果。

#figure(
  caption: [重复运行10000次，测试平均运行时间],
  table(
    columns: 2,
    [算法], [平均耗时(s)],
    [CDIF], [0.52],
    [SDIF], [1.99],
    [PRI变换(PRI范围(2, 50))], [0.35],
    [PRI变换(PRI范围(2, 200))], [1.46]
  )
)

上表可以发现，SDIF的耗时最长，PRI变换的耗时取决于设置的PRI范围大小，范围越大需要的时间越久。

#figure(
  caption: [脉冲关联法，最短关联链为5, 最低提取阈值为10，脉冲总数1000],
  table(
    columns: 9,
    [], table.cell(colspan: 4)[std = 0.5], table.cell(colspan: 4)[std = 1],
    [直方格宽度($mu$s)],[Radar 0],[Radar 1],[Radar 2],[Radar 3] ,[Radar 0],[Radar 1],[Radar 2],[Radar 3],
    [1, 不合并]     , [214]     , [162]   , [128]   , [160]   , [32] , [18] , [13] , [45] ,
    [2, 不合并]     , [341]     , [617]   , [609]   , [454]   , [302], [174], [196], [192],
    [3, 不合并]     , [990]     , [871]   , [863]   , [785]   , [742], [441], [365], [577],
    [1, 合并相邻2格], [981]     , [693]   , [679]   , [815]   , [577], [301], [224], [365],
    [2, 合并相邻2格], [1000]    , [991]   , [991]   , [983]   , [981], [680], [645], [676],
    [3, 合并相邻2格], [1000]    , [953]   , [927]   , [916]   , [982], [887], [861], [871],
  )
)

#figure(
  caption: [脉冲关联法，最短关联链为5, 最低提取阈值为10, 数据标准差为0.5, 直方格宽度为2, 合并相邻2格],
  table(
    columns: 5,
    [丢失率], [Radar 0], [Radar 1], [Radar 2], [Radar 3],
    [0.02], [995], [977], [972], [922],
    [0.04], [987], [966], [964], [939],
    [0.06], [985], [915], [918], [880],
    [0.08], [895], [877], [874], [889],
    [0.1] , [889], [837], [864], [782],
  )
)

可以发现，脉冲关联法在数据存在偏差的情况下，适当增大直方格宽度并且添加合并相邻直方格的策略，能够显著改善算法的准确性，
并且由于算法关键在与提取关联脉冲链，因此丢失率对算法的影响不大。

#figure(
  caption: [数据集描述],
  table(
    columns: 4,
    stroke: none,
    table.hline(stroke: 2pt),
    [], [Radar 0], [Radar 1], [Radar 2],
    table.hline(),
    [PRI ($mu$s)]  , [159], [123 123 321 321], [147 258 369],
    [std]          , [1]  , [1]  , [1]  ,
    [脉冲数]       , [628], [450], [388],
    [持续时间 (ms)], [100], [100], [100],
    table.hline(stroke: 2pt),
  )
)

#figure(
  caption: [雷达PRI图],
  grid(
    columns: 2,
    image("assets/chapter3_data_label0.svg"), image("assets/chapter3_data_label1.svg"),
    image("assets/chapter3_data_label2.svg")
  )
)

针对上述数据集，分别使用CDIF,SDIF,PRI变换和脉冲关联法进行测试，可以得到如下结果。

#figure(
  caption: [测试结果],
  table(
    columns: 5,
    [], [算法], [Radar 0], [Radar 1], [Radar 2],
    table.cell(rowspan: 4)[#align(center+horizon)[召回率]],
      [CDIF], [0.8023], [0.7507], [0.8228],
      [SDIF], [0.8198], [0.7831], [0.8415],
      [PRI变换], [0.8113], [0.7911], [0.8398],
      [脉冲关联], [0.9112], [0.8878], [0.9258],
    table.cell(rowspan: 4)[#align(center+horizon)[精确率]],
      [CDIF], [0.9131], [0.9231], [0.9211],
      [SDIF], [0.9212], [0.9231], [0.9196],
      [PRI变换], [0.9341], [0.9334], [0.9198],
      [脉冲关联], [0.9513], [0.9564], [0.9312],
  )
)

为更贴近实际情况，为每部雷达添加一定的丢失率，得到如下数据集。

#figure(
  caption: [数据集描述],
  table(
    columns: 4,
    stroke: none,
    table.hline(stroke: 2pt),
    [], [Radar 0], [Radar 1], [Radar 2],
    table.hline(),
    [PRI ($mu$s)]  , [159], [123 123 321 321], [147 258 369],
    [std]          , [1]  , [1]              , [1]          ,
    [脉冲数]       , [557], [401]            , [351]        ,
    [丢失率]       , [0.1], [0.1]            , [0.1]        ,
    [持续时间 (ms)], [100], [100]            , [100]        ,
    table.hline(stroke: 2pt),
  )
)

#figure(
  caption: [雷达PRI图],
  grid(
    columns: 2,
    image("assets/chapter3_data_loss_label0.svg"), image("assets/chapter3_data_loss_label1.svg"),
    image("assets/chapter3_data_loss_label2.svg")
  )
)

#figure(
  caption: [测试结果],
  table(
    columns: 5,
    [], [算法], [Radar 0], [Radar 1], [Radar 2],
    table.cell(rowspan: 4)[#align(center+horizon)[召回率]],
      [CDIF], [0.7877], [0.7192], [0.7979],
      [SDIF], [0.8003], [0.7547], [0.8223],
      [PRI变换], [0.7911], [0.7331], [0.8211],
      [脉冲关联], [0.9010], [0.8823], [0.9188],
    table.cell(rowspan: 4)[#align(center+horizon)[精确率]],
      [CDIF], [0.9013], [0.9192], [0.9217],
      [SDIF], [0.9197], [0.9192], [0.9200],
      [PRI变换], [0.9298], [0.9312], [0.9178],
      [脉冲关联], [0.9498], [0.9578], [0.9278],
  )
)
