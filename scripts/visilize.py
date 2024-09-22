import pandas as pd
from matplotlib import pyplot as plt

import reader.data
import reader.answer


def plot_edw(
    title: str,
    data: pd.DataFrame,
    *, bins: int = 50
) -> None:
    fig, axes = plt.subplots(2, 2)
    fig.suptitle(title)
    axes[0, 0].set_title("RF")
    axes[0, 0].hist(data.RF, bins=bins)
    axes[0, 1].set_title("PW")
    axes[0, 1].hist(data.PW, bins=bins)
    axes[1, 0].set_title("PA")
    axes[1, 0].hist(data.PA, bins=bins)
    axes[1, 1].set_title("DOA")
    axes[1, 1].hist(data.DOA, bins=bins)
    plt.show()
#enddef


def stat_specify_beat(
    data_reader: reader.data.Reader,
    answer_reader: reader.answer.Reader,
    beat: int,
) -> None:
    for _ in range(beat-1):
        data_reader.skip()
        answer_reader.read()
    #endfor
    data = data_reader.read()
    data.set_index("ID", inplace=True)
    answer = answer_reader.read()
    for edw in answer:
        part: pd.DataFrame = data.loc[edw.used_pdw_id]
        print(part.describe())
        plot_edw(
            f"RADAR {edw.id} ({edw.used_pdw_count} pdw)",
            part,
        )
    #endfor
#enddef


def stat_to_specify_beat(
    data_reader: reader.data.Reader,
    answer_reader: reader.answer.Reader,
    beat: int,
) -> None:
    all_data = []
    stat: dict[int, list[int]] = {}
    for _ in range(beat):
        all_data.append(data_reader.read())
        for edw in answer_reader.read():
            if edw.id in stat:
                stat[edw.id].extend(edw.used_pdw_id)
            else:
                stat[edw.id] = edw.used_pdw_id
            #endif
        #endfor
    #endfor
    data = pd.concat(all_data)
    data.set_index("ID", inplace=True)
    for (id, used_pdw_id) in stat.items():
        part: pd.DataFrame = data.loc[used_pdw_id]
        print(part.describe())
        plot_edw(
            f"RADAR {id} ({len(used_pdw_id)} pdw)",
            part
        )
    #endfor
#enddef


if __name__ == "__main__":
    data_reader = reader.data.Reader(
        "data/PC_Competition_Data_1.txt",
        duration_once=1e8,
        skip_first_line=True
    )
    answer_reader = reader.answer.Reader("data/ANSWER/PC_Competition_Data_1.RadarAnswer")
    # stat_specify_beat(data_reader, answer_reader, 5)
    stat_to_specify_beat(data_reader, answer_reader, 10)
#endif
