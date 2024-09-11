#import "@preview/lovelace:0.3.0": *


#let core = block()[
= 更新EDW数据库

EDW数据库中保存的实际上就是一系列已知雷达的RF,PW和pri三者的有效值列表。
更新首先需要比对雷达是否已经存在于数据库中，或者说数据库中是否已经存在类似雷达，
存在的话对其进行更新，不存在的话将其加入数据库。

最关键的点在与如何判断雷达与数据库中的雷达的相似性。

#pseudocode(booktabs: true, title: [*Algorithm*: EDW数据库更新],
    no-number[*Input*:],
    indent(
        no-number[radar_info: 雷达信息，包含雷达的RF,PW,pri三者的有效值列表],
        no-number[EDW: EDW数据库中保存的EDW],
    ),
    no-number[],
    [rf_sect_len = *len*($"radar_info"."rf_list" sect "EDW"."rf_list"$)],
    [pw_sect_len = *len*($"radar_info"."pw_list" sect "EDW"."pw_list"$)],
    [rf_union_len = *len*($"radar_info"."rf_list" union "EDW"."rf_list"$)],
    [pw_union_len = *len*($"radar_info"."pw_list" union "EDW"."pw_list"$)],
    [*if* rf_sect_len / rf_union_len $>= 0.5$ *and* pw_sect_len / pw_union_len $>= 0.5$ *then*],
    indent(
        [EDW.rf_list = $"EDW"."rf_list" union "radar_info"."rf_list"$],
        [EDW.pw_list = $"EDW"."pw_list" union "radar_info"."pw_list"$],
        [EDW.pri_list = $"EDW"."pri_list" union "radar_info"."pri_list"$],
    ),
    [*end if*]
)

更新数据库的过程就是遍历EDW数据库，利用该算法尝试进行更新，若遍历完也没有找到相似的，则应当将其新增到EDW数据库中。
]
