import os
from io import TextIOWrapper
from pathlib import Path

import pandas as pd

import reader.answer
import reader.data


if __name__ == "__main__":
    data_path = Path("data/PC_Competition_Data_1.txt")
    answer_reader = reader.answer.Reader("data/ANSWER/PC_Competition_Data_1.RadarAnswer")
    data_reader = reader.data.Reader(str(data_path), duration_once=1e8, skip_first_line=True)
    out_dir = data_path.parent / data_path.stem
    if out_dir.exists():
        yes = input(f"ensure to delete `{out_dir}`(y/n):") == "y"
        if yes:
            res = os.popen(f"rm -r {out_dir}")
            msg = res.read()
            if msg != "":
                raise RuntimeError()
            #endif
        else:
            yes = input("if continue?(y/n)") == "y"
            if not yes:
                exit()
            #endif
        #endif
    #endif
    file_handles: dict[int, TextIOWrapper] = {}
    try:
        beat = 0
        while True:
            beat += 1
            data = data_reader.read()
            data.set_index("ID", drop=False, inplace=True)
            answer = answer_reader.read()
            for edw in answer:
                part: pd.DataFrame = data.loc[edw.used_pdw_id]
                if edw.id not in file_handles:
                    dest_dir = out_dir / str(edw.id)
                    if not dest_dir.exists():
                        dest_dir.mkdir(parents=True, exist_ok=True)
                    #endif
                    file_handles[edw.id] = open(dest_dir / "data.txt", "a")
                    part.to_string(file_handles[edw.id], index=False, header=True)
                else:
                    part.to_string(file_handles[edw.id], index=False, header=False)
                #endif
                file_handles[edw.id].write("\n")
            #endfor
            print(f"BEAT {beat} done")
        #endwhile
    finally:
        for f in file_handles.values():
            f.close()
        #endfor
    #endtry
#endif
