import pandas as pd

from .data import Reader as DataReader
from .answer import Reader as AnswerReader
from .types import EDW, PDW


def collect(
    data_reader: DataReader,
    answer_reader: AnswerReader,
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
