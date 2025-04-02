from pathlib import Path

from reader import EDW
from reader import AnswerReader


def match(edw: EDW, answer: list[EDW]) -> tuple[float, float]:
    for ans_edw in answer:
        if abs(edw.doa - ans_edw.doa) < 1 and abs(edw.rf.mean - ans_edw.rf.mean) < 10:
            count = (set(edw.used_pdw_id) & set(ans_edw.used_pdw_id)).__len__()
            return count / ans_edw.used_pdw_count, (edw.used_pdw_count - count) / edw.used_pdw_count
        #endif
    #endfor
    return 0, 1
#enddef


if __name__ == "__main__":
    edw_path = Path("data/RESULT/002/002_PC_Competition_Data_3_new.EDW")
    answer_path = Path("data/ANSWER/PC_Competition_Data_3.RadarAnswer")
    answer = AnswerReader(answer_path)
    total_perc = 0
    total_err = 0
    count = 0
    with open(edw_path, "rb") as f:
        while True:
            try:
                edws = EDW.read_batch(f)
            except Exception:
                break
            #endtry
            if edws is None:
                break
            #endif
            ans = answer.read()
            assert ans is not None

            perc = 0
            err = 0
            for edw in edws:
                p, e = match(edw, ans)
                perc += p
                err += e
            #endfor
            total_perc += perc / len(edws)
            total_err += err / len(edws)
            count += 1
        #endwhile
    #endwith
    print(total_perc / count)
    print(total_err / count)
#endif
