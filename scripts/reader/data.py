import pandas as pd
from pathlib import Path


class Reader:
    """ data reader."""

    def __init__(self, data_path: str | Path, *, duration_once: float, skip_first_line: bool) -> None:
        if not Path(data_path).exists():
            raise RuntimeError("invalid data path")
        #endif
        self._file = open(data_path, "rb")
        self._iter = iter(self._file)
        self._duration = duration_once
        if skip_first_line:
            next(self._iter)
        #endif
        self._start_toa = 0.
        self._cache_pdw: list | None = None
    #enddef

    def skip(
        self, *,
        duration: float | None = None,
        n: int | None = None
    ) -> None:
        if duration is not None:
            self._start_toa += duration
            end = self._start_toa
            def work() -> None:
                line = next(self._iter)
                toa, id, doa, rf, pw, pa, *_ = [float(v) for v in line.decode().split()]
                if toa > end:
                    self._cache_pdw = [int(id), toa, doa, rf, pw, pa]
                    raise StopIteration
                #endif
            #enddef
        elif n is not None:
            count = 0
            def work() -> None:
                nonlocal count
                next(self._iter)
                count += 1
                if count >= n:
                    raise StopIteration
                #endif
            #enddef
        else:
            raise RuntimeError("at least one of duration and n should be passed")
        #endif

        while True:
            try:
                work()
            except StopIteration:
                break
            #endtry
        #endwhile
    #enddef

    def read(
        self, *,
        duration: float | None = None,
        n: int | None = None
    ) -> pd.DataFrame:
        data = {"ID": [], "TOA": [], "DOA": [], "RF": [], "PW": [], "PA": []}
        if n is not None:
            count = 0
            def work() -> None:
                nonlocal count
                line = next(self._iter)
                toa, id, doa, rf, pw, pa, *_ = [float(v) for v in line.decode().split()]
                for name, value in zip(
                    ["ID", "TOA", "DOA", "RF", "PW", "PA"],
                    [int(id), toa, doa, rf, pw, pa]
                ):
                    data[name].append(value)
                #endfor
                count += 1
                if count >= n:
                    raise StopIteration
                #endif
            #enddef
        else:
            duration = duration or self._duration
            self._start_toa += duration
            end = self._start_toa
            def work() -> None:
                line = next(self._iter)
                toa, id, doa, rf, pw, pa, *_ = [float(v) for v in line.decode().split()]
                if toa > end:
                    self._cache_pdw = [int(id), toa, doa, rf, pw, pa]
                    raise StopIteration
                #endif
                for name, value in zip(
                    ["ID", "TOA", "DOA", "RF", "PW", "PA"],
                    [int(id), toa, doa, rf, pw, pa]
                ):
                    data[name].append(value)
                #endfor
            #enddef
        #endif

        if self._cache_pdw is not None:
            for name, value in zip(["ID", "TOA", "DOA", "RF", "PW", "PA"], self._cache_pdw):
                data[name].append(value)
            #endfor
        #endif
        while True:
            try:
                work()
            except StopIteration:
                break
            #endtry
        #endwhile
        return pd.DataFrame(data)
    #enddef

    def read_to_end(self) -> pd.DataFrame:
        def parse_line(line: bytes) -> list:
            toa, id, doa, rf, pw, pa, *_ = [float(v) for v in line.decode().split()]
            return [int(id), toa, doa, rf, pw, pa]
        #enddef
        data = pd.DataFrame([parse_line(line) for line in self._iter])
        data.columns = ["ID", "TOA", "DOA", "RF", "PW", "PA"]
        return data
    #enddef

    def __del__(self) -> None:
        if hasattr(self, "_file") and not self._file.closed:
            self._file.close()
        #endif
    #enddef
#endclass


if __name__ == "__main__":
    reader = Reader(
        "data/PC_Competition_Data_1.txt",
        duration_once=1e8,
        skip_first_line=True
    )
    pdw = reader.read()
    assert pdw is not None
#endif
