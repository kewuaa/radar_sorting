from dataclasses import dataclass

import numpy as np
import pandas as pd
from sklearn.cluster import DBSCAN


@dataclass(eq=False, order=False)
class Stat:
    """ doc."""

    mean: float
    std: float
    mask: np.ndarray
#endclass


@dataclass(eq=False, order=False)
class EDW:
    """ doc."""

    doa: Stat
    pri: list[Stat]
    rf: list[Stat]
    pw: list[Stat]
#endclass


def pri2toa(pri: np.ndarray, start: float) -> np.ndarray:
    toa = np.empty([pri.size+1,])
    toa[0] = start
    for i in range(pri.size):
        toa[i+1] = toa[i] + pri[i]
    #endfor
    return toa
#enddef


def rmoutliers(array: np.ndarray) -> np.ndarray:
    assert array.ndim > 1
    base = array[:, 0]
    median = np.median(base)
    mad = np.median(np.abs(base - median)) * 1.4826022185056018
    threshold = max(mad.item(0) * 3., 1e-9)
    mask = np.abs(base - median) < threshold
    return mask
#enddef


_pri_model = DBSCAN(eps=1, min_samples=3)
_rf_model = DBSCAN(eps=5, min_samples=5)
_pw_model = DBSCAN(eps=0.2, min_samples=5)
def stat(data: pd.DataFrame) -> EDW:
    times = 4
    doa = data["DOA"].to_numpy()
    if doa.std() > 100:
        doa[doa > 180] = doa[doa > 180] - 360
    #endif
    doa_mean = doa.mean()
    if doa_mean < 0:
        doa_mean += 360
    #endif
    doa_stat = Stat(
        doa_mean,
        doa.std(),
        np.full((data.shape[0],), True, dtype=np.bool)
    )
    print("doa:")
    print(f"mean: {doa_stat.mean}, std: {doa_stat.std}")
    print("===========================================")
    # data["DOA"] = (doa - doa_mean)*times + doa_mean

    toa = data["TOA"].to_numpy() / 1e3 # us
    begin = toa[0]
    init_pri = np.convolve(toa, [1, -1], "valid")
    arr = np.hstack([
        init_pri.reshape(-1, 1),
        toa[:-1].reshape(-1, 1),
    ])
    m = rmoutliers(arr)
    pri, toa = arr[m].T
    pri_stat: list[Stat] = []
    labels = _pri_model.fit_predict(pri.reshape(-1, 1))
    label_count = labels.max() + 1
    if label_count == 1:
        mask = labels == 0
        pri_mean = pri[mask].mean()
        pri_std = pri[mask].std()
        if pri_std > 10:
            print("pri(jitter):")
        else:
            print("pri(fixed):")
        #endif
        print(f"mean: {pri_mean}, std: {pri_std}")
        pri_stat.append(Stat(pri_mean, pri_std, mask))
        # pri[mask] = (pri[mask] - pri_mean)*times + pri_mean
    else:
        print(f"pri({label_count}):")
        for label in np.unique(labels):
            if label < 0:
                continue
            #endif
            mask = labels == label
            pri_stat.append(Stat(pri[mask].mean(), pri[mask].std(), mask))
            print(f"mean: {pri_stat[-1].mean}, std: {pri_stat[-1].std}")
            # pri[mask] = (pri[mask] - pri_stat[-1].mean)*times + pri_stat[-1].mean
        #endfor
    #endif
    print("===========================================")
    # init_pri[m] = pri
    # data["TOA"] = pri2toa(init_pri, begin) * 1e3

    rf = data["RF"].to_numpy()
    rf_stat: list[Stat] = []
    labels = _rf_model.fit_predict(rf.reshape(-1, 1))
    print(f"rf({labels.max() + 1}):")
    for label in np.unique(labels):
        if label < 0:
            continue
        #endif
        mask = labels == label
        rf_stat.append(Stat(rf[mask].mean(), rf[mask].std(), mask))
        print(f"mean: {rf_stat[-1].mean}, std: {rf_stat[-1].std}")
        # rf[mask] = (rf[mask] - rf_stat[-1].mean)*times + rf_stat[-1].mean
    #endfor
    print("===========================================")
    # data["RF"] = rf

    pw = data["PW"].to_numpy()
    pw_stat: list[Stat] = []
    labels = _pw_model.fit_predict(pw.reshape(-1, 1))
    print(f"pw({labels.max() + 1}):")
    for label in np.unique(labels):
        if label < 0:
            continue
        #endif
        mask = labels == label
        pw_stat.append(Stat(pw[mask].mean(), pw[mask].std(), mask))
        print(f"mean: {pw_stat[-1].mean}, std: {pw_stat[-1].std}")
        # pw[mask] = (pw[mask] - pw_stat[-1].mean)*times + pw_stat[-1].mean
    #endfor
    print("===========================================")
    # data["PW"] = pw

    import seaborn as sns
    from matplotlib import pyplot as plt
    plt.subplot(221)
    plt.xlabel("TOA")
    plt.ylabel("PW")
    sns.scatterplot(data, x="TOA", y="PW")
    plt.subplot(222)
    plt.xlabel("TOA")
    plt.ylabel("RF")
    sns.scatterplot(data, x="TOA", y="RF")
    plt.subplot(223)
    plt.xlabel("TOA")
    plt.ylabel("PRI")
    plt.scatter(toa, pri)
    plt.show()
    return EDW(
        doa=doa_stat,
        pri=pri_stat,
        rf=rf_stat,
        pw=pw_stat
    )
#enddef
