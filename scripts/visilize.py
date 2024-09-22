import pandas as pd
from matplotlib import pyplot as plt

import reader.data
import reader.answer


if __name__ == "__main__":
    data_reader = reader.data.Reader(
        "data/PC_Competition_Data_1.txt",
        duration_once=1e8,
        skip_first_line=True
    )
    answer_reader = reader.answer.Reader("data/ANSWER/PC_Competition_Data_1.RadarAnswer")
    data = data_reader.read()
    answer = answer_reader.read()
    data.set_index("ID", inplace=True)
    bins = 30
    for edw in answer:
        part: pd.DataFrame = data.loc[edw.used_pdw_id]
        print(part.describe())
        fig, axes = plt.subplots(1, 2)
        fig.suptitle(f"RADAR {edw.id}")
        axes[0].set_title("RF")
        axes[0].hist(part.RF, bins=bins)
        axes[1].set_title("PW")
        axes[1].hist(part.PW, bins=bins)
        plt.show()
    #endfor
#endif
