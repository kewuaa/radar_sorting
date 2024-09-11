#set math.equation(numbering: "1.")
#import "@preview/fletcher:0.5.1": diagram, edge, node, shapes
#import "preselect.typ" as preselect
#import "main_select.typ" as main_select
#import "update_edw_lib.typ" as update_edw_lib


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
        label: [EDW_lib是否为空],
        corner-radius: 2pt,
        shape: shapes.diamond,
    ),
    edge(
        (0, 1), (0, 2),
        "-|>",
        label: [Yes],
        label-pos: 0.2
    ),
    node(
        pos: (0, 2),
        label: [预分选],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 3),
        label: [主分选],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 4),
        label: [根据主分选结果更新EDW_lib],
        corner-radius: 2pt
    ),
    edge("-|>"),
    node(
        pos: (0, 5),
        label: [*End*],
        corner-radius: 2pt
    ),
    edge(
        (0, 1), (1, 1), (1, 3), (0, 3),
        "-|>",
        label: [No],
        label-pos: 0.2
    ),
)

#preselect.core

#main_select.core

#update_edw_lib.core
