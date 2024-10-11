import pandas as pd
from matplotlib import pyplot as plt

if __name__ == "__main__":
    from reader import DataReader, AnswerReader, collect
else:
    from .reader import DataReader, AnswerReader, collect
#endif


def stat(
    data: pd.DataFrame,
    edws: dict[int, list[int]],
    bins: int = 30
) -> None:
    for radar_id, used_pdw_id in edws.items():
        part = data.loc[used_pdw_id]
        fig, axes = plt.subplots(2, 2)
        fig.suptitle(f"RADAR {radar_id}")
        axes[0, 0].set_title("RF")
        axes[0, 0].hist(part.RF, bins=bins)
        axes[0, 1].set_title("PW")
        axes[0, 1].hist(part.PW, bins=bins)
        axes[1, 0].set_title("PA")
        axes[1, 0].hist(part.PA, bins=bins)
        axes[1, 1].set_title("DOA")
        axes[1, 1].hist(part.DOA, bins=bins)
    #endfor
    plt.show()
#enddef


def show(data: pd.DataFrame, edws: dict[int, list[int]]) -> None:
    fig = plt.figure()
    ax = fig.add_subplot(projection="3d")
    ax.set_xlabel("DOA")
    ax.set_ylabel("RF")
    ax.set_zlabel("PW")
    for radar_id, used_pdw_id in edws.items():
        part = data.loc[used_pdw_id]
        ax.scatter(
            part.DOA,
            part.RF,
            part.PW,
            label=f"RADAR {radar_id}"
        )
    #endfor
    ax.legend()
    plt.show()
#enddef


if __name__ == "__main__":
    data_reader = DataReader(
        "data/PC_Competition_Data_1.txt",
        duration_once=1e8,
        skip_first_line=True
    )
    answer_reader = AnswerReader("data/ANSWER/PC_Competition_Data_1.RadarAnswer")
    data, edws = collect(data_reader, answer_reader, [9])
    # stat(data, edws)
    show(data, edws)
#endif
