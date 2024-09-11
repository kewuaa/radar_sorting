#set math.equation(numbering: "1.")
#import "@preview/lovelace:0.3.0": *


#let description = block[
改进自直方图分析方法，充分利用了直方图统计过程中产生的信息，
检测到可能的PRI后不想要进行搜索分选，而是通过脉冲序号关联的方法分选出脉冲序列，
在分选效率和分选效果上都优于传统的先直方图分析在搜索分选的PRI分选方法。
]

#let principle = block[
和直方图方法一样，需要先进行直方图统计，但是与直方图方法不一样的地方在于，
在统计PRI分布的同时记录构成每个PRI的脉冲对序列集，利用PRI与脉冲对之间的关联性实现分选。
分布在第k个PRI直方格的脉冲对序号集可以表示为：$ P_k = {(m, n), tau - b/2 < t_n - t_m <= tau + b/2} $ <Pk>

上式中$(m, n)$为脉冲对序号，满足$1 <= m <= n < N$，$N$为脉冲总数;
$k = 1,2,...,K$，$K$为PRI直方格的个数;$tau_k$为第k个直方格的中心;
b为直方格的宽度。

区别于直方图方法统计直方格中脉冲对数量是否超过阈值，
脉冲关联法通过在直方格中脉冲对中搜索足够长的脉冲链，
脉冲链顾名思义即为能够首尾相连的脉冲对序列，
而判断脉冲链是否足够长则需要手动设置一个合理的长度阈值。

#columns(
    2,
    [
        #figure(
            caption: [example pairs],
            table(
                columns: 2,
                table.header([*head*], [*tail*]),
                [1], [2],
                [1], [3],
                [2], [4],
                [3], [5],
                [4], [6],
                [5], [7],
                [7], [10],
                [8], [11],
                [10], [12],
                [10], [13],
                [12], [15]
            )
        ) <example_pairs>
        #colbreak()
        #figure(
            caption: [remained pairs],
            table(
                columns: 2,
                table.header([*head*], [*tail*]),
                [2], [4],
                [4], [6],
                [8], [11],
            )
        ) <remained_pairs>
    ]
)
在 @example_pairs 所示的脉冲对中搜索脉冲链可以得到如下：
+ #{[
    $1 -> 2 -> 4 -> 6$ \
    length = 4
]}
+ #{[
    $1 -> 3 -> 5 -> 7 -> 10 -> 12 -> 15$ \
    length = 7
]}

假设脉冲链的最小长度为5，则脉冲链1长度不满足要求，脉冲链2满足要求，
从脉冲对中提取出脉冲链2后，剩余脉冲如 @remained_pairs 所示。

重复上述步骤不断提取脉冲链，直至无法提取到满足要求的脉冲链为止。
统计所有提取出来的脉冲数量，同样可设置一个阈值，若数量超过阈值则判断此次提取有效，否则提取无效。

对每个直方格都使用同样的步骤提取，应该能够得到若干脉冲序列集合。
对于组变类型雷达，其脉冲会分布在多个直方格中，因此还需要对得到的脉冲序列集合进行一次合并操作，
通过判断脉冲序列集合之间是否在toa上存在交叠，若不存在交叠则将他们合并为一个序列集合。

总结下来可以分为以下三个步骤：
+ 直方图统计
+ 搜索脉冲链
+ 时间区间合并

算法伪代码如下：

#pseudocode(booktabs: true, title: [*Algorithm*: 脉冲关联算法],
    no-number[*Input*:],
    indent(
        no-number[$t(n)$: TOA序列],
        no-number[$"bin_width"$: 直方格宽度],
        no-number[$"combine_width"$: 需要合并的直方格个数],
        no-number[$"min_chain_len"$: 脉冲链的最短长度],
        no-number[$"threshold"$: 雷达的提取阈值]
    ),
    no-number[*Output*:],
    indent(
        no-number[$"radars"$: 提取的PDW流],
    ),
    no-number[],
    [stat = *cal_stat*(t(n), bin_width, combine_width)],
    [radars = []],
    [*while* stat.len > 0 *then*],
    indent(
        [radar = []],
        [pairs $<-$ pop the longest pairs of stat],
        [*if* pairs.len < min_chain_len *then*],
        indent(
            [*break*],
        ),
        [*end if*],
        [*while* pairs.len $>=$ min_chain_len *then*],
        indent(
            [chain = []],
            [*foreach* pair *in* pairs *do*],
            indent(
                [add pair to the chain as the last one],
                [*while* chain.len > 0 *then*],
                indent(
                    [search next pair that connected end to end with the last pair in chain],
                    [*if* searched *then*],
                    indent(
                        [add the next pair to the chain as the last one],
                    ),
                    [*else*],
                    indent(
                        [*break*]
                    ),
                    [*end if*]
                ),
                [*end while*],
                [*if* chain.len $>=$ min_chain_len *then*],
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
            [*end foreach*],
        ),
        [*end while*],
        [*if* radar.len > threshold *then*],
        indent(
            [add radar to radars]
        ),
        [*end if*],
    ),
    [*end while*],
    [*if* radars.len > 1 *then*],
    indent(
        [*try_combine*(radars)],
    ),
    [*end if*],
    [*return* radars]
)

其中的cal_stat函数与try_combine如下：

#pseudocode(booktabs: true, title: [*Algorithm*: 直方图统计（cal_stat）],
    no-number[*Input*:],
    indent(
        no-number[$t(n)$: TOA序列],
        no-number[$"bin_width"$: 直方格宽度],
        no-number[$"combine_width"$: 需要合并的直方格个数],
    ),
    no-number[*Output*:],
    indent(
        no-number[$"stat"$: 统计结果，形式如前文的@Pk],
    ),
    no-number[],
    [durarion = toa(n-1) - toa(0)],
    [$"stat_len" = "durarion" \/\/ "bin_width" + 1$],
    [stat = [[], [], ... , []]],
    [*for* $"tail" = 1$ *to* $n$ *do*],
    indent(
        [*for* $"head" = 0$ *to* $"tail"$ *do*],
        indent(
            [$"dtoa" = t("tail") - t("head")$],
            [$"index" = "dtoa" \/\/ "bin_width"$],
            [*for* i = 0 *to* *min*(index, combine_width)],
            indent(
                [add (head, tail) pair to stat[i]],
            ),
            [*end for*],
        ),
        [*end for*]
    ),
    [*end for*],
    [*return* stat]
)

#pseudocode(booktabs: true, title: [*Algorithm*: 尝试进行时间区间合并（try_combine）],
    no-number[*Input*:],
    indent(
        no-number[$"radars"$: 需要进行合并的PDW流],
    ), 
    no-number[],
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
                [clear radars[j]]
            ),
            [*end if*]
        ),
        [*end for*]
    ),
    [remove empty radar in radars],
    [*end for*]
)

算法中存在一些需要手动设置的参数，比如直方格的宽度，
宽度设置的越小，提取的越精细，但同时也更容易受到噪声的影响，
而宽度过大，又容易造成误提取。
此外在统计脉冲对时，添加了一步合并直方格的步骤，将相邻的直方格合并到一起。
该步骤可以帮助解决直方格宽度的设置问题，上面已经提到，直方格宽度小容易受到噪声的影响，
而合并的步骤则可以帮助解决该问题，合并相邻直方格某种程度上就是在局部扩大了直方格宽度。

对于最小脉冲链的长度，既不能太小也不能太大，太小容易受到噪声的影响而导致误提取，
若存在脉冲丢失阈值设置过大则容易漏提取。

而雷达提取阈值也可以在一定程度上降低误提取的概率。

默认情况下直方格宽度为1ms，合并直方格个数为2，脉冲链的最短长度为4，雷达的提取阈值为4
]


// page start
= 算法介绍

#description

= 算法原理

#principle
