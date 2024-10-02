import argparse

import pandas as pd
from matplotlib import pyplot as plt

import reader.data
import reader.answer


def collect(
    data_reader: reader.data.Reader,
    answer_reader: reader.answer.Reader,
    beats: list[int]
) -> tuple[pd.DataFrame, dict[int, list[int]]]:
    data: list[pd.DataFrame] = []
    edws: dict[int, list[int]] = {}
    max_beat_num = max(beats)
    for beat in range(1, max_beat_num+1):
        answer = answer_reader.read()
        if answer is None:
            break
        #endif
        pdw_count = sum(edw.used_pdw_count for edw in answer)
        if beat in beats:
            for edw in answer:
                if edw.id in edws:
                    edws[edw.id].extend(edw.used_pdw_id)
                else:
                    edws[edw.id] = edw.used_pdw_id
                #endif
            #endfor
            data.append(data_reader.read(n=pdw_count))
        else:
            data_reader.skip(n=pdw_count)
        #endif
    #endfor
    df = pd.concat(data)
    df.set_index("ID", inplace=True)
    return df, edws
#enddef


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
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--data-path",
        type=str,
        help="data path",
        required=True
    )
    parser.add_argument(
        "--answer-path",
        type=str,
        help="answer path",
        required=True
    )
    args = parser.parse_args()
    data_reader = reader.data.Reader(
        args.data_path,
        duration_once=1e8,
        skip_first_line=True
    )
    answer_reader = reader.answer.Reader(args.answer_path)
    data, edws = collect(data_reader, answer_reader, [1])
    # stat(data, edws)
    show(data, edws)
#endif
